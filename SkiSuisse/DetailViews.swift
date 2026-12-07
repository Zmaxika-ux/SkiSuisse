import SwiftUI
import Charts

// MARK: - Composants

struct StatTile: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.vertical, 6)
    }
}

struct DifficultyBadge: View {
    let category: LineCategory
    let text: String?
    var body: some View {
        RoundedRectangle(cornerRadius: 7)
            .fill(category.color)
            .frame(width: 34, height: 34)
            .overlay(
                Text(text ?? "")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(2)
            )
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(.white.opacity(0.6), lineWidth: 1))
    }
}

private let statColumns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

private func yesNo(_ b: Bool?) -> String? {
    guard let b else { return nil }
    return L(b ? "Oui" : "Non")
}

// MARK: - Station

struct AreaDetailView: View {
    @EnvironmentObject var store: SkiStore
    let area: SkiArea
    @State private var tab = 0
    @State private var query = ""

    private var runs: [Run] {
        let all = store.runsIn(area)
        let key = query.searchKey
        let order = LineCategory.allCases
        return all
            .filter { key.isEmpty || $0.title.searchKey.contains(key) }
            .sorted {
                let a = order.firstIndex(of: $0.category) ?? 0, b = order.firstIndex(of: $1.category) ?? 0
                return a != b ? a < b : $0.title.localizedStandardCompare($1.title) == .orderedAscending
            }
    }

    private var lifts: [Lift] {
        let key = query.searchKey
        return store.liftsIn(area)
            .filter { key.isEmpty || $0.title.searchKey.contains(key) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(area.displayName).font(.title2.bold())
                    if !area.subtitle.isEmpty {
                        Text(area.subtitle).foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 10) {
                    Button { store.flyTo(area) } label: {
                        Label(L("Vue 3D"), systemImage: "view.3d").frame(maxWidth: .infinity)
                    }
                    .prominentButtonStyle()
                    .tint(.red)
                    if let web = area.web, let url = URL(string: web) {
                        Link(destination: url) {
                            Label(L("Site web"), systemImage: "safari").frame(maxWidth: .infinity)
                        }
                        .secondaryButtonStyle()
                    }
                }
                .controlSize(.large)

                LiveSection(area: area)

                LazyVGrid(columns: statColumns, spacing: 10) {
                    StatTile(title: L("Pistes alpines"), value: Fmt.km(area.downhillKm), symbol: "figure.skiing.downhill")
                    StatTile(title: L("Remontées"), value: "\(area.liftCount)", symbol: "cablecar.fill")
                    StatTile(title: L("Altitude"), value: "\(Fmt.alt(area.minE)) – \(Fmt.alt(area.maxE))",
                             symbol: "mountain.2.fill")
                    if area.nordicKm > 0 {
                        StatTile(title: L("Ski de fond"), value: Fmt.km(area.nordicKm), symbol: "figure.skiing.crosscountry")
                    } else {
                        StatTile(title: L("Dénivelé"), value: "\(Int(((area.maxE ?? 0) - (area.minE ?? 0)).rounded())) m",
                                 symbol: "arrow.up.and.down")
                    }
                }

                difficultyBars

                Picker(L("Liste"), selection: $tab) {
                    Text(L("Pistes ({0})", store.runsIn(area).count)).tag(0)
                    Text(L("Remontées ({0})", store.liftsIn(area).count)).tag(1)
                }
                .pickerStyle(.segmented)

                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField(L("Filtrer par nom ou numéro"), text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

                LazyVStack(spacing: 0) {
                    if tab == 0 {
                        ForEach(runs) { r in
                            NavigationLink { RunDetailView(run: r, autoFly: true) } label: { RunRow(run: r) }
                            Divider()
                        }
                        if runs.isEmpty { emptyRow }
                    } else {
                        ForEach(lifts) { l in
                            NavigationLink { LiftDetailView(lift: l, autoFly: true) } label: { LiftRow(lift: l) }
                            Divider()
                        }
                        if lifts.isEmpty { emptyRow }
                    }
                }
                .buttonStyle(.plain)

                Text(L("Données : © contributeurs OpenStreetMap, via OpenSkiMap."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { store.highlight(nil, nil) }
    }

    private var emptyRow: some View {
        Text(L("Rien à afficher")).foregroundStyle(.secondary).padding(.vertical, 20)
    }

    private var difficultyBars: some View {
        let rows = Difficulty.shown.filter { area.count($0) > 0 }
        let maxKm = rows.map { area.km($0) }.max() ?? 1
        return VStack(alignment: .leading, spacing: 8) {
            ForEach(rows, id: \.self) { d in
                let cat = LineCategory(difficulty: d)
                HStack(spacing: 10) {
                    Circle().fill(cat.color).frame(width: 12, height: 12)
                        .overlay(Circle().stroke(.secondary.opacity(0.4), lineWidth: 0.5))
                    Text(d.label).font(.subheadline).frame(width: 130, alignment: .leading)
                    GeometryReader { geo in
                        Capsule().fill(cat.color.opacity(0.85))
                            .frame(width: max(4, geo.size.width * area.km(d) / max(maxKm, 0.01)))
                    }
                    .frame(height: 8)
                    Text("\(area.count(d)) · \(Fmt.km(area.km(d)))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 84, alignment: .trailing)
                }
            }
        }
    }
}

struct RunRow: View {
    let run: Run
    var body: some View {
        HStack(spacing: 12) {
            DifficultyBadge(category: run.category, text: run.ref)
            VStack(alignment: .leading, spacing: 2) {
                Text(run.title).font(.body).lineLimit(1)
                Text("\(Fmt.meters(run.len)) · " + L("{0} m de dénivelé", run.drop))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}

struct LiftRow: View {
    let lift: Lift
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: lift.kind.symbol)
                .frame(width: 34, height: 34)
                .background(LineCategory.lift.color.opacity(0.9), in: RoundedRectangle(cornerRadius: 7))
                .foregroundStyle(.black)
            VStack(alignment: .leading, spacing: 2) {
                Text(lift.title).font(.body).lineLimit(1)
                Text("\(lift.kind.label) · \(Fmt.meters(lift.len)) · +\(lift.rise) m")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}

// MARK: - Piste

struct ProfilePoint: Identifiable {
    let id: Int
    let d: Double
    let z: Double
}

private func chartPoints(_ prof: [(d: Double, z: Double)]) -> [ProfilePoint] {
    prof.enumerated().map { ProfilePoint(id: $0.offset, d: $0.element.d, z: $0.element.z) }
}

struct RunDetailView: View {
    @EnvironmentObject var store: SkiStore
    let run: Run
    var autoFly = false

    private var profile: [(d: Double, z: Double)] {
        var pts = run.pts
        if let f = pts.first, let l = pts.last, f.count >= 3, l.count >= 3, f[2] < l[2] { pts.reverse() }
        return pts.profile
    }

    var body: some View {
        let prof = profile
        let total = prof.last?.d ?? Double(run.len)
        let avgSlope = total > 0 ? Double(run.drop) / total * 100 : 0
        let zs = prof.map(\.z)
        let lo = (zs.min() ?? 0) - 20, hi = (zs.max() ?? 0) + 20

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    DifficultyBadge(category: run.category, text: run.ref)
                        .scaleEffect(1.25)
                        .frame(width: 44, height: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(run.title).font(.title2.bold())
                        Text(subtitle).foregroundStyle(.secondary)
                    }
                }

                Button { store.flyTo(points: run.pts) } label: {
                    Label(L("Voir la piste en 3D"), systemImage: "view.3d").frame(maxWidth: .infinity)
                }
                .prominentButtonStyle()
                .tint(run.category == .advanced ? .gray : run.category.color)
                .controlSize(.large)

                LazyVGrid(columns: statColumns, spacing: 10) {
                    StatTile(title: L("Longueur"), value: Fmt.meters(run.len), symbol: "ruler")
                    StatTile(title: L("Dénivelé"), value: "\(run.drop) m", symbol: "arrow.down.right")
                    StatTile(title: L("Pente moyenne"), value: String(format: "%.0f %%", avgSlope), symbol: "angle")
                    StatTile(title: L("Pente max"), value: String(format: "%.0f %%", run.pts.maxSlopePercent),
                             symbol: "exclamationmark.triangle")
                    StatTile(title: L("Départ"), value: Fmt.alt(run.top), symbol: "flag")
                    StatTile(title: L("Arrivée"), value: Fmt.alt(run.bottom), symbol: "flag.checkered")
                }

                if prof.count >= 2 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("Profil")).font(.headline)
                        Chart {
                            ForEach(chartPoints(prof)) { p in
                                AreaMark(x: .value("Distance", p.d / 1000),
                                         yStart: .value("Base", lo),
                                         yEnd: .value("Altitude", p.z))
                                .foregroundStyle(LinearGradient(colors: [run.category.color.opacity(0.55),
                                                                         run.category.color.opacity(0.05)],
                                                                startPoint: .top, endPoint: .bottom))
                                LineMark(x: .value("Distance", p.d / 1000), y: .value("Altitude", p.z))
                                    .foregroundStyle(run.category == .advanced ? Color.primary : run.category.color)
                                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                            }
                        }
                        .chartYScale(domain: lo...max(hi, lo + 50))
                        .chartXAxisLabel("km")
                        .chartYAxisLabel("m")
                        .frame(height: 180)
                    }
                }

                VStack(spacing: 0) {
                    InfoRow(label: L("Type"), value: run.category.label)
                    if let g = Fmt.grooming(run.groom) { Divider(); InfoRow(label: L("Préparation"), value: g) }
                    if let l = yesNo(run.lit) { Divider(); InfoRow(label: L("Éclairée la nuit"), value: l) }
                    if let s = yesNo(run.snow) { Divider(); InfoRow(label: L("Enneigement artificiel"), value: s) }
                }
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                Text(L("Altitudes issues d'un modèle de terrain : elles peuvent différer de quelques mètres du balisage officiel. Données © OpenStreetMap / OpenSkiMap."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.highlight("run-" + run.id, run.pts)
            if autoFly { store.flyTo(points: run.pts) }
        }
    }

    private var subtitle: String {
        var parts = [run.category.label]
        if let a = store.area(for: run.areas) { parts.append(a.displayName) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Remontée

struct LiftDetailView: View {
    @EnvironmentObject var store: SkiStore
    let lift: Lift
    var autoFly = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: lift.kind.symbol)
                        .font(.title2)
                        .frame(width: 44, height: 44)
                        .background(LineCategory.lift.color, in: RoundedRectangle(cornerRadius: 9))
                        .foregroundStyle(.black)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lift.title).font(.title2.bold())
                        Text(subtitle).foregroundStyle(.secondary)
                    }
                }

                Button { store.flyTo(points: lift.pts) } label: {
                    Label(L("Voir en 3D"), systemImage: "view.3d").frame(maxWidth: .infinity)
                }
                .prominentButtonStyle()
                .tint(.orange)
                .controlSize(.large)

                LazyVGrid(columns: statColumns, spacing: 10) {
                    StatTile(title: L("Longueur"), value: Fmt.meters(lift.len), symbol: "ruler")
                    StatTile(title: L("Dénivelé"), value: "+\(lift.rise) m", symbol: "arrow.up.right")
                    StatTile(title: L("Gare aval"), value: Fmt.alt(lift.bottom), symbol: "arrow.down.to.line")
                    StatTile(title: L("Gare amont"), value: Fmt.alt(lift.top), symbol: "arrow.up.to.line")
                    if let d = lift.dur, d > 0 {
                        StatTile(title: L("Durée du trajet"), value: Fmt.duration(d), symbol: "timer")
                        StatTile(title: L("Vitesse moyenne"),
                                 value: String(format: "%.1f m/s", Double(lift.len) / Double(d)),
                                 symbol: "speedometer")
                    }
                    if let c = lift.cap {
                        StatTile(title: L("Débit"), value: L("{0} pers./h", c), symbol: "person.3.fill")
                    }
                    if let o = lift.occ {
                        StatTile(title: L("Places"), value: "\(o)", symbol: "person.fill")
                    }
                }

                let rows = [(L("Chauffé"), yesNo(lift.heat)), (L("Bulle de protection"), yesNo(lift.bubble))]
                    .compactMap { r in r.1.map { (r.0, $0) } }
                if !rows.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(rows, id: \.0) { r in
                            InfoRow(label: r.0, value: r.1)
                        }
                    }
                    .padding(.horizontal, 12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                }

                Text(L("Débit, durée et places sont saisis par la communauté OpenStreetMap et peuvent manquer."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.highlight("lift-" + lift.id, lift.pts)
            if autoFly { store.flyTo(points: lift.pts) }
        }
    }

    private var subtitle: String {
        var parts = [lift.kind.label]
        if let a = store.area(for: lift.areas) { parts.append(a.displayName) }
        return parts.joined(separator: " · ")
    }
}
