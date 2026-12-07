import Foundation
import CoreLocation
import MapKit
import SwiftUI

// MARK: - Données brutes (swiss_ski.json, généré depuis OpenSkiMap / OpenStreetMap)

struct SkiDataset: Decodable {
    let generated: String
    let areas: [SkiArea]
    let runs: [Run]
    let lifts: [Lift]
}

struct DiffStat: Decodable {
    let n: Int
    let km: Double
}

struct SkiArea: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let lat: Double
    /// Nom affiché : les stations sans nom sont traduites
    var displayName: String { name == "Sans nom" ? L("Sans nom") : name }
    let lon: Double
    let region: String?
    let locality: String?
    let status: String?
    let activities: [String]
    let web: String?
    let minE: Double?
    let maxE: Double?
    let runs: [String: DiffStat]
    let liftCount: Int
    let liftKm: Double
    let span: Double
    /// Stations LiftRadar correspondantes (état des pistes en direct), ajoutées par liftradar_ids.py
    let lr: [String]?

    static func == (a: SkiArea, b: SkiArea) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }

    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: lat, longitude: lon) }

    var downhillKm: Double {
        runs.filter { $0.key.hasPrefix("downhill:") }.values.reduce(0) { $0 + $1.km }
    }
    var nordicKm: Double {
        runs.filter { $0.key.hasPrefix("nordic:") }.values.reduce(0) { $0 + $1.km }
    }
    var downhillCount: Int {
        runs.filter { $0.key.hasPrefix("downhill:") }.values.reduce(0) { $0 + $1.n }
    }
    func km(_ d: Difficulty) -> Double { runs["downhill:\(d.rawValue)"]?.km ?? 0 }
    func count(_ d: Difficulty) -> Int { runs["downhill:\(d.rawValue)"]?.n ?? 0 }

    var isOperating: Bool { status != "abandoned" }
    var subtitle: String {
        [locality, region].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

struct Run: Decodable, Identifiable {
    let id: String
    let name: String?
    let ref: String?
    let use: String
    let diff: String?
    let groom: String?
    let lit: Bool?
    let snow: Bool?
    let status: String?
    let areas: [String]
    let len: Int
    let top: Int?
    let bottom: Int?
    let pts: [[Double]]

    var difficulty: Difficulty { Difficulty(rawValue: diff ?? "") ?? .unknown }

    var category: LineCategory {
        switch use {
        case "downhill", "snow_park": return LineCategory(difficulty: difficulty)
        case "nordic": return .nordic
        case "sled": return .sled
        default: return .tour
        }
    }

    var title: String {
        if let name, !name.isEmpty {
            if let ref, !ref.isEmpty, ref != name { return "\(ref) · \(name)" }
            return name
        }
        if let ref, !ref.isEmpty { return L("Piste {0}", ref) }
        return category.label
    }

    var drop: Int { max(0, (top ?? 0) - (bottom ?? 0)) }
}

struct Lift: Decodable, Identifiable {
    let id: String
    let name: String?
    let ref: String?
    let type: String?
    let cap: Int?
    let dur: Int?
    let occ: Int?
    let heat: Bool?
    let bubble: Bool?
    let status: String?
    let areas: [String]
    let len: Int
    let top: Int?
    let bottom: Int?
    let pts: [[Double]]

    var kind: LiftKind { LiftKind(rawValue: type ?? "") ?? .other }
    var title: String {
        if let name, !name.isEmpty { return name }
        if let ref, !ref.isEmpty { return "\(kind.label) \(ref)" }
        return kind.label
    }
    var rise: Int { max(0, (top ?? 0) - (bottom ?? 0)) }
    var isOperating: Bool { status == nil || status == "operating" }
}

// MARK: - Catégories

enum Difficulty: String, CaseIterable {
    case novice, easy, intermediate, advanced, expert, extreme, freeride, other, unknown

    var label: String {
        switch self {
        case .novice: return L("Débutant")
        case .easy: return L("Bleue")
        case .intermediate: return L("Rouge")
        case .advanced: return L("Noire")
        case .expert: return L("Experte")
        case .extreme: return L("Extrême")
        case .freeride: return L("Itinéraire / freeride")
        case .other: return L("Autre")
        case .unknown: return L("Non classée")
        }
    }

    static let shown: [Difficulty] = [.novice, .easy, .intermediate, .advanced, .expert, .freeride]
}

enum LineCategory: String, CaseIterable, Identifiable {
    case novice, easy, intermediate, advanced, expert, freeride, unknown, nordic, sled, tour, lift

    var id: String { rawValue }

    init(difficulty: Difficulty) {
        switch difficulty {
        case .novice: self = .novice
        case .easy: self = .easy
        case .intermediate: self = .intermediate
        case .advanced: self = .advanced
        case .expert, .extreme: self = .expert
        case .freeride: self = .freeride
        case .other, .unknown: self = .unknown
        }
    }

    var label: String {
        switch self {
        case .novice: return L("Pistes débutant")
        case .easy: return L("Pistes bleues")
        case .intermediate: return L("Pistes rouges")
        case .advanced: return L("Pistes noires")
        case .expert: return L("Pistes expertes")
        case .freeride: return L("Itinéraires / freeride")
        case .unknown: return L("Pistes non classées")
        case .nordic: return L("Ski de fond")
        case .sled: return L("Luge")
        case .tour: return L("Randonnée / raquettes")
        case .lift: return L("Remontées mécaniques")
        }
    }

    var uiColor: UIColor {
        switch self {
        case .novice: return UIColor(red: 0.15, green: 0.72, blue: 0.30, alpha: 1)
        case .easy: return UIColor(red: 0.10, green: 0.45, blue: 0.95, alpha: 1)
        case .intermediate: return UIColor(red: 0.92, green: 0.15, blue: 0.15, alpha: 1)
        case .advanced: return UIColor(red: 0.05, green: 0.05, blue: 0.07, alpha: 1)
        case .expert: return UIColor(red: 0.35, green: 0.0, blue: 0.45, alpha: 1)
        case .freeride: return UIColor(red: 1.0, green: 0.58, blue: 0.0, alpha: 1)
        case .unknown: return UIColor(white: 0.6, alpha: 1)
        case .nordic: return UIColor(red: 0.0, green: 0.75, blue: 0.78, alpha: 1)
        case .sled: return UIColor(red: 0.62, green: 0.38, blue: 0.18, alpha: 1)
        case .tour: return UIColor(red: 0.85, green: 0.35, blue: 0.85, alpha: 1)
        case .lift: return UIColor(red: 1.0, green: 0.88, blue: 0.1, alpha: 1)
        }
    }

    var color: Color { Color(uiColor: uiColor) }

    var lineWidth: CGFloat {
        switch self {
        case .lift: return 2.5
        case .nordic, .sled, .tour: return 2.5
        default: return 3.5
        }
    }

    var isDashed: Bool { self == .freeride || self == .tour || self == .lift }

    static let defaultVisible: Set<LineCategory> = [.novice, .easy, .intermediate, .advanced, .expert, .freeride, .unknown, .lift]
}

enum LiftKind: String {
    case cable_car, gondola, mixed_lift, chair_lift, t_bar = "t-bar", j_bar = "j-bar", platter
    case drag_lift, rope_tow, magic_carpet, funicular, railway, other

    var label: String {
        switch self {
        case .cable_car: return L("Téléphérique")
        case .gondola: return L("Télécabine")
        case .mixed_lift: return L("Télémix")
        case .chair_lift: return L("Télésiège")
        case .t_bar: return L("Téléski (archet)")
        case .j_bar: return L("Téléski (ancre)")
        case .platter: return L("Téléski (assiette)")
        case .drag_lift: return L("Téléski")
        case .rope_tow: return L("Fil-neige")
        case .magic_carpet: return L("Tapis roulant")
        case .funicular: return L("Funiculaire")
        case .railway: return L("Train de montagne")
        case .other: return L("Remontée")
        }
    }

    var symbol: String {
        switch self {
        case .cable_car, .gondola, .mixed_lift: return "cablecar.fill"
        case .chair_lift: return "chair.lounge.fill"
        case .funicular, .railway: return "tram.fill"
        case .magic_carpet: return "figure.walk"
        default: return "arrow.up.right"
        }
    }
}

// MARK: - Géométrie utilitaire

struct GeoBox {
    var minLat = 90.0, maxLat = -90.0, minLon = 180.0, maxLon = -180.0

    init(_ pts: [[Double]]) {
        for p in pts where p.count >= 2 {
            minLat = min(minLat, p[0]); maxLat = max(maxLat, p[0])
            minLon = min(minLon, p[1]); maxLon = max(maxLon, p[1])
        }
    }

    func contains(_ c: CLLocationCoordinate2D, pad: Double) -> Bool {
        c.latitude >= minLat - pad && c.latitude <= maxLat + pad &&
        c.longitude >= minLon - pad && c.longitude <= maxLon + pad
    }

    var center: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
    }

    var sizeMeters: Double {
        let a = CLLocation(latitude: minLat, longitude: minLon)
        let b = CLLocation(latitude: maxLat, longitude: maxLon)
        return a.distance(from: b)
    }
}

extension Array where Element == [Double] {
    var coordinates: [CLLocationCoordinate2D] {
        compactMap { $0.count >= 2 ? CLLocationCoordinate2D(latitude: $0[0], longitude: $0[1]) : nil }
    }

    /// Profil (distance cumulée en m, altitude en m)
    var profile: [(d: Double, z: Double)] {
        var out: [(d: Double, z: Double)] = []
        var dist = 0.0
        var prev: CLLocation?
        for p in self where p.count >= 3 {
            let loc = CLLocation(latitude: p[0], longitude: p[1])
            if let prev { dist += loc.distance(from: prev) }
            out.append((d: dist, z: p[2]))
            prev = loc
        }
        return out
    }

    /// Pente maximale en %, mesurée sur des tronçons d'au moins 40 m
    var maxSlopePercent: Double {
        let prof = profile
        guard prof.count >= 2 else { return 0 }
        var best = 0.0
        var i = 0
        for j in 1..<prof.count {
            while i < j - 1 && prof[j].d - prof[i + 1].d >= 40 { i += 1 }
            let dd = prof[j].d - prof[i].d
            if dd >= 40 { best = Swift.max(best, abs(prof[j].z - prof[i].z) / dd * 100) }
        }
        return best
    }
}

func bearing(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D) -> Double {
    let la1 = a.latitude * .pi / 180, la2 = b.latitude * .pi / 180
    let dl = (b.longitude - a.longitude) * .pi / 180
    let y = sin(dl) * cos(la2)
    let x = cos(la1) * sin(la2) - sin(la1) * cos(la2) * cos(dl)
    let deg = atan2(y, x) * 180 / .pi
    return (deg + 360).truncatingRemainder(dividingBy: 360)
}

// MARK: - Recherche

extension String {
    /// Sans accents, majuscules ni ponctuation : « Crans-Montana » devient « crans montana ».
    var searchKey: String {
        folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

// MARK: - Formatage

enum Fmt {
    static func km(_ v: Double) -> String {
        v >= 10 ? String(format: "%.0f km", v) : String(format: "%.1f km", v)
    }
    static func meters(_ v: Int) -> String {
        v >= 1000 ? String(format: "%.2f km", Double(v) / 1000) : "\(v) m"
    }
    static func alt(_ v: Double?) -> String {
        guard let v else { return "—" }
        return "\(Int(v.rounded())) m"
    }
    static func alt(_ v: Int?) -> String {
        guard let v else { return "—" }
        return "\(v) m"
    }
    static func duration(_ s: Int) -> String {
        let m = s / 60, r = s % 60
        if m == 0 { return "\(s) s" }
        return r == 0 ? "\(m) min" : "\(m) min \(r) s"
    }
    static func grooming(_ g: String?) -> String? {
        switch g {
        case "classic": return L("Classique")
        case "skating": return L("Skating")
        case "classic+skating": return L("Classique + skating")
        case "backcountry": return L("Non damée (hors-piste)")
        case "mogul": return L("Bosses")
        case "scooter": return L("Tracée en motoneige")
        case nil: return nil
        default: return g
        }
    }
}
