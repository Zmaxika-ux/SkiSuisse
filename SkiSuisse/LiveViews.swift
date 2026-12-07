import SwiftUI
import CoreLocation

// MARK: - En direct : pistes ouvertes / fermées (LiftRadar, CC BY 4.0) et webcams (Windy)
// LiftRadar (https://liftradar.eu) n'est pas une source officielle : bulletins repris des stations quelques fois par jour.

struct LRReport: Decodable {
    struct Count: Decodable {
        let open: Int?
        let total: Int?
        let open_km: Double?
        let total_km: Double?
    }
    struct Day: Decodable { let date: String? }
    struct Season: Decodable {
        let opens: Day?
        let closes: Day?
    }
    struct Source: Decodable {
        let url: String?
        let attribution_required: Bool?
    }
    struct Sources: Decodable { let conditions: [Source]? }

    let name: String
    let status: String?
    let lifts: Count?
    let slopes: Count?
    let season: Season?
    let details: String?
    let lifts_updated_at: String?
    let website: String?
    let source_details: Sources?
}

struct LRItem: Decodable {
    let id: String
    let ref: String?
    let name: String?
    let status: String?
    let difficulty: String?
    let map_top_m: Double?
    let map_bottom_m: Double?
    let top_m: Double?
    let bottom_m: Double?
}

struct LRDetails: Decodable {
    let lifts: [LRItem]?
    let slopes: [LRItem]?
}

struct LiveResort: Identifiable {
    let id: String
    let report: LRReport
    let details: LRDetails?
}

struct WindyCam: Decodable, Identifiable {
    struct Current: Decodable { let preview: String? }
    struct Images: Decodable { let current: Current? }
    struct Urls: Decodable { let detail: String? }
    let webcamId: Int
    let title: String
    let status: String?
    let lastUpdatedOn: String?
    let images: Images?
    let urls: Urls?
    var id: Int { webcamId }
}

private struct WindyList: Decodable { let webcams: [WindyCam] }

enum LiveStatus {
    case open, closed, preparation

    init?(_ s: String?) {
        switch s {
        case "open": self = .open
        case "closed": self = .closed
        case "preparation": self = .preparation
        default: return nil
        }
    }

    var color: Color {
        switch self {
        case .open: return Color(red: 0.18, green: 1.0, blue: 0.43)
        case .closed: return Color(red: 1.0, green: 0.23, blue: 0.19)
        case .preparation: return Color(red: 1.0, green: 0.69, blue: 0.13)
        }
    }
}

// MARK: - Téléchargement (gardé en mémoire : LiftRadar 30 min, Windy 8 min car ses liens d'images expirent après 10 min)

actor LiveCache {
    static let shared = LiveCache()
    private var store: [URL: (at: Date, data: Data)] = [:]

    func data(_ url: URL, ttl: TimeInterval, headers: [String: String] = [:]) async throws -> Data {
        if let hit = store[url], Date().timeIntervalSince(hit.at) < ttl { return hit.data }
        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        store[url] = (Date(), data)
        return data
    }
}

enum LiveAPI {
    static let base = "https://liftradar.eu/"

    static func resort(_ id: String) async throws -> LiveResort {
        guard let url = URL(string: base + "json/ch/\(id).json") else { throw URLError(.badURL) }
        let data = try await LiveCache.shared.data(url, ttl: 1800)
        let report = try JSONDecoder().decode(LRReport.self, from: data)
        var details: LRDetails?
        if let path = report.details, let durl = URL(string: base + path),
           let d = try? await LiveCache.shared.data(durl, ttl: 1800) {
            details = try? JSONDecoder().decode(LRDetails.self, from: d)
        }
        return LiveResort(id: id, report: report, details: details)
    }

    static func webcams(lat: Double, lon: Double, radiusKm: Int) async throws -> [WindyCam] {
        guard var c = URLComponents(string: "https://api.windy.com/webcams/api/v3/webcams") else { return [] }
        c.queryItems = [
            URLQueryItem(name: "nearby", value: String(format: "%.4f,%.4f,%d", lat, lon, radiusKm)),
            URLQueryItem(name: "limit", value: "12"),
            URLQueryItem(name: "include", value: "images,urls"),
            URLQueryItem(name: "sortKey", value: "popularity"),
            URLQueryItem(name: "sortDirection", value: "desc")
        ]
        guard let url = c.url else { return [] }
        let data = try await LiveCache.shared.data(url, ttl: 480, headers: ["x-windy-api-key": Config.windyKey])
        return try JSONDecoder().decode(WindyList.self, from: data).webcams
            .filter { $0.status == "active" && $0.images?.current?.preview != nil }
    }
}

// MARK: - Relier les pistes de la carte à celles du bulletin (même numéro ou même nom, altitudes proches)

enum LiveMatch {
    struct Piece {
        let key: String
        let ref: String?
        let name: String?
        let top: Int?
        let bottom: Int?
        let diff: String?
    }

    /// « 51 • Weisse Perle » → ("51", "weisse perle")
    static func split(_ full: String) -> (ref: String, name: String) {
        guard let r = full.range(of: " • ") else { return ("", full.searchKey) }
        let ref = String(full[..<r.lowerBound]).searchKey
        var name = String(full[r.upperBound...]).searchKey
        if !ref.isEmpty, name.hasPrefix(ref + " ") { name = String(name.dropFirst(ref.count + 1)) }
        return (ref, name)
    }

    static func match(_ ours: [Piece], _ theirs: [LRItem], lift: Bool) -> [String: LRItem] {
        struct Target {
            let item: LRItem
            let ref: String
            let name: String
            let top: Double?
            let bottom: Double?
        }
        let targets = theirs.map { t -> Target in
            let s = split(t.name ?? "")
            let ref = (t.ref ?? "").searchKey
            return Target(item: t, ref: ref.isEmpty ? s.ref : ref, name: s.name,
                          top: t.map_top_m ?? t.top_m, bottom: t.map_bottom_m ?? t.bottom_m)
        }
        var out: [String: LRItem] = [:]
        for e in ours {
            let eref = (e.ref ?? "").searchKey, ename = (e.name ?? "").searchKey
            var best: LRItem?
            var bestPen = Double.infinity
            for t in targets {
                let byRef = !eref.isEmpty && eref == t.ref
                var byName = ename.count > 2 && ename == t.name
                if lift && !byName && ename.count >= 6 && t.name.count >= 6 {
                    byName = t.name.contains(ename) || ename.contains(t.name)
                }
                if !byRef && !byName { continue }
                var pen = 200.0
                if let tt = t.top, let tb = t.bottom, let et = e.top, let eb = e.bottom {
                    pen = abs(Double(et) - tt) + abs(Double(eb) - tb)
                    if pen > 400 { continue } // même numéro, mais pas au même endroit
                }
                if byName { pen -= 300 }
                if byRef { pen -= 100 }
                if !lift, let d1 = t.item.difficulty, let d2 = e.diff, d1 != d2 { pen += 150 }
                if pen < bestPen {
                    bestPen = pen
                    best = t.item
                }
            }
            if let best, LiveStatus(best.status) != nil { out[e.key] = best }
        }
        return out
    }
}

// MARK: - Le panneau lumineux : plan des pistes, vallée en bas, un point vert ou rouge par piste et remontée

struct BoardGeometry {
    struct Line {
        let pts: [CGPoint]
        let color: Color
        let dashed: Bool
        let lift: Bool
    }
    struct Dot {
        let p: CGPoint
        let color: Color
    }
    var lines: [Line] = []
    var dots: [Dot] = []
    var size = CGSize(width: 1, height: 1)
    var counts: [LiveStatus: Int] = [:]

    init(runs: [Run], lifts: [Lift], lat: Double, runStatus: [String: LRItem], liftStatus: [String: LRItem]) {
        let k = cos(lat * .pi / 180)
        // Sens de la pente (du haut vers le bas des pistes), tourné pour pointer vers le bas de l'image
        var vx = 0.0, vy = 0.0
        for r in runs where r.pts.count > 1 {
            let s = r.pts[0], e = r.pts[r.pts.count - 1]
            let hi = s[2] >= e[2] ? s : e, lo = s[2] >= e[2] ? e : s
            vx += (lo[1] - hi[1]) * k
            vy += hi[0] - lo[0]
        }
        let ang = hypot(vx, vy) > 1e-6 ? Double.pi / 2 - atan2(vy, vx) : 0
        let cs = cos(ang), sn = sin(ang)
        func proj(_ p: [Double]) -> CGPoint {
            let x = p[1] * k, y = -p[0]
            return CGPoint(x: x * cs - y * sn, y: x * sn + y * cs)
        }

        struct Item {
            let pts: [CGPoint]
            let len: Int
            let lift: Bool
            let key: String
            let color: Color
            let dashed: Bool
            let lowFirst: Bool
        }
        var items: [Item] = []
        for r in runs where r.pts.count > 1 {
            items.append(Item(pts: r.pts.map(proj), len: r.len, lift: false, key: r.id,
                              color: r.category.color, dashed: r.category.isDashed, lowFirst: true))
        }
        for l in lifts where l.pts.count > 1 {
            items.append(Item(pts: l.pts.map(proj), len: l.len, lift: true, key: l.id, color: .white, dashed: true,
                              lowFirst: l.pts[0][2] <= l.pts[l.pts.count - 1][2]))
        }
        guard items.count >= 2 else { return }
        let all = items.flatMap { $0.pts }
        let x0 = all.map { $0.x }.min() ?? 0, x1 = all.map { $0.x }.max() ?? 1
        let y0 = all.map { $0.y }.min() ?? 0, y1 = all.map { $0.y }.max() ?? 1
        let bw = max(x1 - x0, 1e-6), bh = max(y1 - y0, 1e-6)
        size = CGSize(width: 1, height: bh / bw)
        func unit(_ p: CGPoint) -> CGPoint { CGPoint(x: (p.x - x0) / bw, y: (p.y - y0) / bw) }

        // Une piste coupée en plusieurs tronçons n'a qu'un point, sur son plus long tronçon
        var lit = Set<String>()
        for it in items.sorted(by: { $0.len > $1.len }) {
            let pts = it.pts.map(unit)
            lines.append(Line(pts: pts, color: it.color, dashed: it.dashed, lift: it.lift))
            guard let m = (it.lift ? liftStatus : runStatus)[it.key], let st = LiveStatus(m.status),
                  !lit.contains(m.id) else { continue }
            lit.insert(m.id)
            counts[st, default: 0] += 1
            let p = it.lift ? (it.lowFirst ? pts[0] : pts[pts.count - 1]) : pts[pts.count / 2]
            dots.append(Dot(p: p, color: st.color))
        }
    }

    var isEmpty: Bool { dots.isEmpty }
}

struct StatusBoardView: View {
    let geo: BoardGeometry

    var body: some View {
        Canvas { ctx, size in
            let m: CGFloat = 14
            let s = min((size.width - 2 * m) / geo.size.width, (size.height - 2 * m) / geo.size.height)
            let ox = (size.width - geo.size.width * s) / 2, oy = (size.height - geo.size.height * s) / 2
            func path(_ pts: [CGPoint]) -> Path {
                var p = Path()
                p.addLines(pts.map { CGPoint(x: ox + $0.x * s, y: oy + $0.y * s) })
                return p
            }
            let halo = StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round)
            for l in geo.lines where !l.lift {
                ctx.stroke(path(l.pts), with: .color(.white.opacity(0.16)), style: halo)
            }
            for l in geo.lines {
                if l.lift {
                    ctx.stroke(path(l.pts), with: .color(.white.opacity(0.8)),
                               style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [5, 3]))
                } else {
                    ctx.stroke(path(l.pts), with: .color(l.color),
                               style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round, dash: l.dashed ? [6, 4] : []))
                }
            }
            for d in geo.dots {
                let c = CGPoint(x: ox + d.p.x * s, y: oy + d.p.y * s)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14)), with: .color(d.color.opacity(0.28)))
                let led = Path(ellipseIn: CGRect(x: c.x - 3.6, y: c.y - 3.6, width: 7.2, height: 7.2))
                ctx.fill(led, with: .color(d.color))
                ctx.stroke(led, with: .color(.white.opacity(0.55)), lineWidth: 0.8)
            }
        }
        .aspectRatio(CGSize(width: 1, height: min(1.1, max(0.55, geo.size.height + 0.08))), contentMode: .fit)
        .background(
            RadialGradient(colors: [Color(red: 0.106, green: 0.169, blue: 0.267), Color(red: 0.043, green: 0.071, blue: 0.125)],
                           center: UnitPoint(x: 0.5, y: 0.3), startRadius: 0, endRadius: 340)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private struct Led: View {
    let color: Color?
    var body: some View {
        Circle()
            .fill(color ?? Color(white: 0.45))
            .frame(width: 10, height: 10)
            .shadow(color: color ?? .clear, radius: 3)
    }
}

enum LiveFmt {
    static func time(_ iso: String?) -> String? {
        guard let iso else { return nil }
        let frac = ISO8601DateFormatter()
        frac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let d = frac.date(from: iso) ?? ISO8601DateFormatter().date(from: iso) else { return nil }
        let out = DateFormatter()
        out.locale = Lang.locale
        out.dateFormat = "EEE HH:mm"
        return out.string(from: d)
    }

    static func day(_ s: String?) -> String? {
        guard let s else { return nil }
        let zone = TimeZone(identifier: "Europe/Zurich")
        let p = DateFormatter()
        p.locale = Locale(identifier: "en_US_POSIX")
        p.timeZone = zone
        p.dateFormat = "yyyy-MM-dd"
        guard let d = p.date(from: s) else { return nil }
        let out = DateFormatter()
        out.locale = Lang.locale
        out.timeZone = zone
        out.dateFormat = "d MMMM yyyy"
        return out.string(from: d)
    }
}

// MARK: - Bloc « En direct » de la fiche d'une station

struct LiveSection: View {
    @EnvironmentObject var store: SkiStore
    let area: SkiArea
    @State private var resorts: [LiveResort]?
    @State private var board: BoardGeometry?
    @State private var cams: [WindyCam] = []

    private let ink = Color(red: 0.914, green: 0.933, blue: 0.961)
    private let mute = Color(red: 0.624, green: 0.690, blue: 0.776)

    private var hasLive: Bool { !(area.lr ?? []).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if hasLive {
                statusCard
                hoursRow
                if let resorts, resorts.contains(where: { $0.details != nil }) { bulletinList(resorts) }
                if let resorts, !resorts.isEmpty { credits(resorts) }
            }
            if !cams.isEmpty { webcamStrip }
        }
        .task(id: area.id) { await load() }
    }

    // MARK: Chargement

    private func load() async {
        if hasLive, resorts == nil {
            var got: [LiveResort] = []
            for id in area.lr ?? [] {
                if let r = try? await LiveAPI.resort(id) { got.append(r) }
            }
            let runs = store.runsIn(area).filter { $0.use == "downhill" || $0.use == "snow_park" }
            let lifts = store.liftsIn(area)
            let rs = LiveMatch.match(runs.map {
                LiveMatch.Piece(key: $0.id, ref: $0.ref, name: $0.name, top: $0.top, bottom: $0.bottom, diff: $0.diff)
            }, got.flatMap { $0.details?.slopes ?? [] }, lift: false)
            let ls = LiveMatch.match(lifts.map {
                LiveMatch.Piece(key: $0.id, ref: $0.ref, name: $0.name, top: $0.top, bottom: $0.bottom, diff: nil)
            }, got.flatMap { $0.details?.lifts ?? [] }, lift: true)
            if !rs.isEmpty || !ls.isEmpty {
                let g = BoardGeometry(runs: runs, lifts: lifts, lat: area.lat, runStatus: rs, liftStatus: ls)
                board = g.isEmpty ? nil : g
            }
            resorts = got
        }
        if !Config.windyKey.isEmpty {
            cams = (try? await LiveAPI.webcams(lat: area.lat, lon: area.lon, radiusKm: radiusKm())) ?? []
        }
    }

    private func radiusKm() -> Int {
        let c = CLLocation(latitude: area.lat, longitude: area.lon)
        var r = 0.0
        for run in store.runsIn(area) {
            for p in run.pts where p.count >= 2 {
                r = max(r, c.distance(from: CLLocation(latitude: p[0], longitude: p[1])))
            }
        }
        return min(20, max(4, Int((r / 1000 + 1.5).rounded())))
    }

    // MARK: Vues

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(L("État des pistes")).font(.headline)
                Spacer()
                if let t = LiveFmt.time(resorts?.compactMap({ $0.report.lifts_updated_at }).max()) {
                    Text(L("Bulletin {0}", t)).font(.caption).foregroundStyle(mute)
                }
            }
            if let resorts {
                if resorts.isEmpty {
                    Text(L("État des pistes indisponible pour le moment (pas de connexion ?)."))
                        .font(.subheadline).foregroundStyle(mute)
                }
                ForEach(resorts) { r in resortRow(r, many: resorts.count > 1) }
                if let board {
                    StatusBoardView(geo: board)
                    legend(board)
                } else if !resorts.isEmpty && resorts.allSatisfy({ $0.details == nil }) {
                    Text(L("Le détail piste par piste n'est pas publié pour cette station."))
                        .font(.subheadline).foregroundStyle(mute)
                }
            } else {
                HStack(spacing: 8) {
                    ProgressView().tint(ink)
                    Text(L("Chargement de l'état des pistes…")).font(.subheadline).foregroundStyle(mute)
                }
            }
        }
        .padding(12)
        .foregroundStyle(ink)
        .background(Color(red: 0.051, green: 0.086, blue: 0.149), in: RoundedRectangle(cornerRadius: 14))
    }

    private func resortRow(_ r: LiveResort, many: Bool) -> some View {
        let st = LiveStatus(r.report.status)
        let word = L(st == .open ? "ouverte" : st == .closed ? "fermée" : "pas de bulletin")
        let title = L(st == .open ? "Station ouverte" : st == .closed ? "Station fermée" : "Pas de bulletin")
        return VStack(alignment: .leading, spacing: 3) {
            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
            HStack(spacing: 8) {
                Led(color: st?.color)
                Text(many ? r.report.name : title).font(.subheadline.bold())
                if many {
                    Spacer()
                    Text(word).font(.caption).foregroundStyle(mute)
                }
            }
            HStack(spacing: 16) {
                Text(L("Remontées") + " ") + Text(count(r.report.lifts)).bold()
                Text(L("Pistes") + " ") + Text(count(r.report.slopes)).bold() + Text(km(r.report.slopes))
            }
            .font(.subheadline)
            if let s = season(r.report.season) {
                Text(s).font(.footnote).foregroundStyle(mute)
            }
        }
    }

    private func count(_ c: LRReport.Count?) -> String {
        "\(c?.open.map(String.init) ?? "—")/\(c?.total.map(String.init) ?? "—")"
    }

    private func km(_ c: LRReport.Count?) -> String {
        guard let total = c?.total_km, total > 0 else { return "" }
        // Certains bulletins ne donnent pas les km ouverts (0 alors que des pistes sont ouvertes) : on n'affiche que le total
        if (c?.open_km ?? 0) == 0 && (c?.open ?? 0) > 0 { return " · \(Fmt.km(total))" }
        return " · \(Fmt.km(c?.open_km ?? 0)) / \(Fmt.km(total))"
    }

    private func season(_ s: LRReport.Season?) -> String? {
        let from = LiveFmt.day(s?.opens?.date), to = LiveFmt.day(s?.closes?.date)
        if from == nil && to == nil { return nil }
        if let from, let to { return L("Saison : du {0} au {1}", from, to) }
        if let from { return L("Saison : dès le {0}", from) }
        return L("Saison : jusqu'au {0}", to ?? "")
    }

    private func legend(_ b: BoardGeometry) -> some View {
        HStack(spacing: 6) {
            Led(color: LiveStatus.open.color)
            Text(L("{0} ouvertes", b.counts[.open] ?? 0)).padding(.trailing, 8)
            Led(color: LiveStatus.closed.color)
            Text(L("{0} fermées", b.counts[.closed] ?? 0))
            if let p = b.counts[.preparation], p > 0 {
                Led(color: LiveStatus.preparation.color).padding(.leading, 8)
                Text(L("{0} en préparation", p))
            }
        }
        .font(.footnote)
        .foregroundStyle(ink.opacity(0.85))
    }

    private var webURL: URL? {
        let s = area.web ?? resorts?.compactMap({ $0.report.website }).first
        return s.flatMap { URL(string: $0) }
    }

    private var hoursRow: some View {
        HStack {
            Text(L("Horaires des remontées")).foregroundStyle(.secondary)
            Spacer()
            if let url = webURL {
                Link(destination: url) { Text(L("Site de la station ›")).bold() }
            } else {
                Text(L("Non publiés")).bold()
            }
        }
        .font(.subheadline)
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func bulletinList(_ resorts: [LiveResort]) -> some View {
        let lifts = resorts.flatMap { $0.details?.lifts ?? [] }
        let slopes = resorts.flatMap { $0.details?.slopes ?? [] }
        return DisclosureGroup(L("Toutes les remontées et pistes du bulletin")) {
            VStack(alignment: .leading, spacing: 5) {
                if !lifts.isEmpty {
                    Text(L("Remontées")).font(.subheadline.bold()).foregroundStyle(.secondary).padding(.top, 6)
                    ForEach(Array(lifts.enumerated()), id: \.offset) { _, x in itemRow(x) }
                }
                if !slopes.isEmpty {
                    Text(L("Pistes")).font(.subheadline.bold()).foregroundStyle(.secondary).padding(.top, 6)
                    ForEach(Array(slopes.enumerated()), id: \.offset) { _, x in itemRow(x) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.subheadline.weight(.semibold))
        .tint(.primary)
    }

    private func itemRow(_ x: LRItem) -> some View {
        HStack(spacing: 8) {
            Led(color: LiveStatus(x.status)?.color)
            Text(x.name ?? "—").font(.subheadline).fontWeight(.regular)
        }
    }

    private func credits(_ resorts: [LiveResort]) -> some View {
        var links = ["[LiftRadar (CC BY 4.0)](https://liftradar.eu/)"]
        var seen = Set<String>()
        for r in resorts {
            for s in r.report.source_details?.conditions ?? [] where s.attribution_required != false {
                guard let u = s.url, let host = URL(string: u)?.host, seen.insert(host).inserted else { continue }
                links.append("[\(host.replacingOccurrences(of: "www.", with: ""))](\(u))")
            }
        }
        let md = L("État en direct : {0}. Source non officielle, mise à jour quelques fois par jour : vérifie auprès de la station avant de partir. Les points sur le plan sont placés en reliant les pistes par leur numéro, certaines restent sans point.",
                   links.joined(separator: ", "))
        return Text((try? AttributedString(markdown: md)) ?? AttributedString(md))
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private var webcamStrip: some View {
        let md = L("Webcams fournies par {0} — {1}. Touche une image pour la voir en grand et en accéléré.",
                   "[windy.com](https://www.windy.com/)", "[\(L("ajouter une webcam"))](https://www.windy.com/webcams/add)")
        return VStack(alignment: .leading, spacing: 8) {
            Text(L("Webcams")).font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(cams) { cam in
                        if let url = URL(string: cam.urls?.detail ?? "https://www.windy.com/webcams/\(cam.webcamId)") {
                            Link(destination: url) { camCard(cam) }.buttonStyle(.plain)
                        }
                    }
                }
            }
            Text((try? AttributedString(markdown: md)) ?? AttributedString(md))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func camCard(_ cam: WindyCam) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            AsyncImage(url: URL(string: cam.images?.current?.preview ?? "")) { phase in
                if let img = phase.image {
                    img.resizable().scaledToFill()
                } else {
                    Color.secondary.opacity(0.15)
                }
            }
            .frame(width: 240, height: 134)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(cam.title).font(.footnote.bold()).lineLimit(1)
            if let t = LiveFmt.time(cam.lastUpdatedOn) {
                Text(t).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(width: 240, alignment: .leading)
    }
}
