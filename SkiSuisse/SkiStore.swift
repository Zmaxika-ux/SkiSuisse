import SwiftUI
import MapKit
import CoreLocation

enum SkiSelection: Identifiable {
    case area(SkiArea)
    case run(Run)
    case lift(Lift)

    var id: String {
        switch self {
        case .area(let a): return "area-" + a.id
        case .run(let r): return "run-" + r.id
        case .lift(let l): return "lift-" + l.id
        }
    }
}

enum MapStyleChoice: String, CaseIterable, Identifiable {
    case hybrid, satellite, standard
    var id: String { rawValue }
    var label: String {
        switch self {
        case .hybrid: return L("Satellite + noms")
        case .satellite: return L("Satellite")
        case .standard: return L("Plan")
        }
    }
    var symbol: String {
        switch self {
        case .hybrid: return "globe.europe.africa.fill"
        case .satellite: return "mountain.2.fill"
        case .standard: return "map.fill"
        }
    }
}

struct CameraRequest: Equatable {
    let id = UUID()
    let center: CLLocationCoordinate2D
    let distance: Double
    let pitch: Double
    let heading: Double

    static func == (a: CameraRequest, b: CameraRequest) -> Bool { a.id == b.id }
}

private struct Prepared {
    let areas: [SkiArea]
    let areaByID: [String: SkiArea]
    let runs: [Run]
    let lifts: [Lift]
    let runBoxes: [GeoBox]
    let liftBoxes: [GeoBox]
    let runsByArea: [String: [Int]]
    let liftsByArea: [String: [Int]]
}

final class SkiStore: ObservableObject {
    @Published private(set) var loaded = false
    @Published private(set) var loadError: String?
    @Published private(set) var areas: [SkiArea] = []

    private(set) var areaByID: [String: SkiArea] = [:]
    private(set) var runs: [Run] = []
    private(set) var lifts: [Lift] = []
    private(set) var runBoxes: [GeoBox] = []
    private(set) var liftBoxes: [GeoBox] = []
    private(set) var runsByArea: [String: [Int]] = [:]
    private(set) var liftsByArea: [String: [Int]] = [:]

    // Filtres et fond de carte : gardés d'un lancement à l'autre.
    @Published var visible: Set<LineCategory> = SkiStore.savedVisible() {
        didSet { UserDefaults.standard.set(visible.map(\.rawValue), forKey: "visible") }
    }
    @Published var mapStyle: MapStyleChoice = SkiStore.savedMapStyle() {
        didSet { UserDefaults.standard.set(mapStyle.rawValue, forKey: "mapStyle") }
    }
    @Published var selection: SkiSelection?
    @Published var camera: CameraRequest?
    @Published var locateRequest: UUID?
    @Published private(set) var highlightKey: String?
    private(set) var highlightPoints: [[Double]]?

    private let locationManager = CLLocationManager()

    static let switzerland = CameraRequest(
        center: CLLocationCoordinate2D(latitude: 46.45, longitude: 8.25),
        distance: 420_000, pitch: 0, heading: 0)

    private static func savedVisible() -> Set<LineCategory> {
        guard let saved = UserDefaults.standard.stringArray(forKey: "visible") else { return LineCategory.defaultVisible }
        return Set(saved.compactMap { LineCategory(rawValue: $0) })
    }

    private static func savedMapStyle() -> MapStyleChoice {
        MapStyleChoice(rawValue: UserDefaults.standard.string(forKey: "mapStyle") ?? "") ?? .hybrid
    }

    @MainActor
    func load() async {
        guard !loaded else { return }
        do {
            let prepared = try await Task.detached(priority: .userInitiated) { () throws -> Prepared in
                guard let url = Bundle.main.url(forResource: "swiss_ski", withExtension: "json") else {
                    throw NSError(domain: "SkiSuisse", code: 1,
                                  userInfo: [NSLocalizedDescriptionKey: "swiss_ski.json introuvable dans l'app"])
                }
                let data = try Data(contentsOf: url)
                let ds = try JSONDecoder().decode(SkiDataset.self, from: data)

                let areas = ds.areas
                    .filter { $0.isOperating && ($0.downhillKm > 0 || $0.nordicKm > 0 || $0.liftCount > 0) }
                    .sorted { ($0.downhillKm, $0.nordicKm) > ($1.downhillKm, $1.nordicKm) }
                var byID: [String: SkiArea] = [:]
                for a in ds.areas { byID[a.id] = a }

                var runsByArea: [String: [Int]] = [:]
                for (i, r) in ds.runs.enumerated() {
                    for a in r.areas { runsByArea[a, default: []].append(i) }
                }
                var liftsByArea: [String: [Int]] = [:]
                for (i, l) in ds.lifts.enumerated() {
                    for a in l.areas { liftsByArea[a, default: []].append(i) }
                }
                return Prepared(
                    areas: areas, areaByID: byID, runs: ds.runs, lifts: ds.lifts,
                    runBoxes: ds.runs.map { GeoBox($0.pts) },
                    liftBoxes: ds.lifts.map { GeoBox($0.pts) },
                    runsByArea: runsByArea, liftsByArea: liftsByArea)
            }.value

            areaByID = prepared.areaByID
            runs = prepared.runs
            lifts = prepared.lifts
            runBoxes = prepared.runBoxes
            liftBoxes = prepared.liftBoxes
            runsByArea = prepared.runsByArea
            liftsByArea = prepared.liftsByArea
            areas = prepared.areas
            loaded = true
        } catch {
            loadError = error.localizedDescription
        }
    }

    // MARK: Requêtes

    func runsIn(_ area: SkiArea) -> [Run] {
        (runsByArea[area.id] ?? []).map { runs[$0] }
    }

    func liftsIn(_ area: SkiArea) -> [Lift] {
        (liftsByArea[area.id] ?? []).map { lifts[$0] }.filter { $0.isOperating }
    }

    func area(for ids: [String]) -> SkiArea? {
        for id in ids { if let a = areaByID[id] { return a } }
        return nil
    }

    var regions: [String] {
        Array(Set(areas.compactMap { $0.region })).sorted()
    }

    // MARK: Caméra

    func highlight(_ key: String?, _ pts: [[Double]]?) {
        guard key != highlightKey else { return }
        highlightPoints = pts
        highlightKey = key
    }

    func select(_ s: SkiSelection, fly: Bool = true) {
        switch s {
        case .area: highlight(nil, nil)
        case .run(let r): highlight(s.id, r.pts)
        case .lift(let l): highlight(s.id, l.pts)
        }
        selection = s
        guard fly else { return }
        switch s {
        case .area(let a): flyTo(a)
        case .run(let r): flyTo(points: r.pts)
        case .lift(let l): flyTo(points: l.pts)
        }
    }

    func flyTo(_ a: SkiArea) {
        let d = min(max(a.span * 2.0, 4_000), 45_000)
        camera = CameraRequest(center: a.coordinate, distance: d, pitch: 62, heading: 0)
    }

    /// Cadre une ligne en regardant vers le haut de la pente.
    func flyTo(points: [[Double]]) {
        guard let first = points.first, let last = points.last, first.count >= 3, last.count >= 3 else { return }
        let box = GeoBox(points)
        let lowFirst = first[2] <= last[2]
        let low = lowFirst ? first : last
        let high = lowFirst ? last : first
        let heading = bearing(from: CLLocationCoordinate2D(latitude: low[0], longitude: low[1]),
                              to: CLLocationCoordinate2D(latitude: high[0], longitude: high[1]))
        let d = min(max(box.sizeMeters * 2.4, 900), 25_000)
        camera = CameraRequest(center: box.center, distance: d, pitch: 60, heading: heading)
    }

    func resetView() {
        camera = CameraRequest(center: Self.switzerland.center, distance: Self.switzerland.distance, pitch: 0, heading: 0)
    }

    var locationRefused: Bool {
        let status = locationManager.authorizationStatus
        return status == .denied || status == .restricted
    }

    func locateMe() {
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
        locateRequest = UUID()
    }

    func toggle(_ c: LineCategory) {
        if visible.contains(c) { visible.remove(c) } else { visible.insert(c) }
    }
}
