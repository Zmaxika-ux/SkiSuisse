import SwiftUI
import MapKit

/// Les pistes d'une catégorie sont regroupées dans un seul overlay : des milliers de lignes restent fluides.
final class CategoryOverlay: MKMultiPolyline {
    var category: LineCategory = .unknown
}

final class HighlightOverlay: MKPolyline {}

final class AreaAnnotation: NSObject, MKAnnotation {
    let area: SkiArea
    init(_ area: SkiArea) { self.area = area }
    var coordinate: CLLocationCoordinate2D { area.coordinate }
    var title: String? { area.displayName }
    var subtitle: String? {
        area.downhillKm > 0 ? L("{0} de pistes", Fmt.km(area.downhillKm)) : nil
    }
}

struct SkiMapView: UIViewRepresentable {
    @ObservedObject var store: SkiStore

    func makeCoordinator() -> Coordinator { Coordinator(store: store) }

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView(frame: .zero)
        map.delegate = context.coordinator
        map.isPitchEnabled = true
        map.isRotateEnabled = true
        map.showsCompass = true
        map.showsScale = true
        map.showsUserLocation = true
        map.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "area")
        map.register(MKMarkerAnnotationView.self,
                     forAnnotationViewWithReuseIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier)

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tap.delegate = context.coordinator
        map.addGestureRecognizer(tap)

        context.coordinator.map = map
        context.coordinator.applyStyle(store.mapStyle)
        let sw = SkiStore.switzerland
        map.camera = MKMapCamera(lookingAtCenter: sw.center, fromDistance: sw.distance, pitch: 0, heading: 0)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        let c = context.coordinator
        c.store = store
        if c.currentStyle != store.mapStyle { c.applyStyle(store.mapStyle) }
        if store.loaded && !c.didLoadData { c.loadData() }
        if c.didLoadData && c.shownCategories != store.visible { c.syncOverlays() }
        if c.currentSelectionID != store.highlightKey { c.syncHighlight() }
        if let req = store.camera, req.id != c.lastCameraID {
            c.lastCameraID = req.id
            let cam = MKMapCamera(lookingAtCenter: req.center, fromDistance: req.distance,
                                  pitch: req.pitch, heading: req.heading)
            UIView.animate(withDuration: 1.6, delay: 0, options: [.curveEaseInOut]) {
                map.camera = cam
            }
        }
        if let loc = store.locateRequest, loc != c.lastLocateID {
            c.lastLocateID = loc
            map.setUserTrackingMode(.follow, animated: true)
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
        var store: SkiStore
        weak var map: MKMapView?
        var currentStyle: MapStyleChoice?
        var didLoadData = false
        var shownCategories: Set<LineCategory> = []
        var currentSelectionID: String?
        var lastCameraID: UUID?
        var lastLocateID: UUID?
        private var overlays: [LineCategory: CategoryOverlay] = [:]
        private var highlight: HighlightOverlay?

        init(store: SkiStore) { self.store = store }

        func applyStyle(_ s: MapStyleChoice) {
            guard let map else { return }
            currentStyle = s
            switch s {
            case .hybrid:
                let cfg = MKHybridMapConfiguration(elevationStyle: .realistic)
                cfg.pointOfInterestFilter = .excludingAll
                map.preferredConfiguration = cfg
            case .satellite:
                map.preferredConfiguration = MKImageryMapConfiguration(elevationStyle: .realistic)
            case .standard:
                let cfg = MKStandardMapConfiguration(elevationStyle: .realistic, emphasisStyle: .default)
                cfg.pointOfInterestFilter = .excludingAll
                map.preferredConfiguration = cfg
            }
        }

        func loadData() {
            guard let map else { return }
            didLoadData = true
            var groups: [LineCategory: [MKPolyline]] = [:]
            for r in store.runs {
                let coords = r.pts.coordinates
                guard coords.count >= 2 else { continue }
                groups[r.category, default: []].append(MKPolyline(coordinates: coords, count: coords.count))
            }
            for l in store.lifts where l.isOperating {
                let coords = l.pts.coordinates
                guard coords.count >= 2 else { continue }
                groups[.lift, default: []].append(MKPolyline(coordinates: coords, count: coords.count))
            }
            for (cat, lines) in groups {
                let o = CategoryOverlay(lines)
                o.category = cat
                overlays[cat] = o
            }
            map.addAnnotations(store.areas.map { AreaAnnotation($0) })
            syncOverlays()
        }

        /// Ordre de dessin : remontées par-dessus les pistes, pistes difficiles par-dessus les faciles.
        private let drawOrder: [LineCategory] = [.tour, .sled, .nordic, .unknown, .novice, .easy, .intermediate,
                                                 .freeride, .advanced, .expert, .lift]

        func syncOverlays() {
            guard let map else { return }
            map.removeOverlays(map.overlays.filter { $0 is CategoryOverlay })
            for cat in drawOrder where store.visible.contains(cat) {
                if let o = overlays[cat] { map.addOverlay(o, level: .aboveLabels) }
            }
            shownCategories = store.visible
            if let highlight {
                map.removeOverlay(highlight)
                map.insertOverlay(highlight, at: 0, level: .aboveLabels)
            }
        }

        func syncHighlight() {
            guard let map else { return }
            currentSelectionID = store.highlightKey
            if let highlight { map.removeOverlay(highlight) }
            highlight = nil
            if let coords = store.highlightPoints?.coordinates, coords.count >= 2 {
                let h = HighlightOverlay(coordinates: coords, count: coords.count)
                highlight = h
                map.insertOverlay(h, at: 0, level: .aboveLabels) // halo blanc sous la ligne colorée
            }
        }

        // MARK: Rendu

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let o = overlay as? CategoryOverlay {
                let r = MKMultiPolylineRenderer(multiPolyline: o)
                r.strokeColor = o.category.uiColor
                r.lineWidth = o.category.lineWidth
                r.lineCap = .round
                r.lineJoin = .round
                if o.category == .lift {
                    r.lineDashPattern = [6, 4]
                } else if o.category.isDashed {
                    r.lineDashPattern = [8, 5]
                }
                return r
            }
            if let h = overlay as? HighlightOverlay {
                let r = MKPolylineRenderer(polyline: h)
                r.strokeColor = UIColor.white.withAlphaComponent(0.95)
                r.lineWidth = 8
                r.lineCap = .round
                r.lineJoin = .round
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation { return nil }
            if let cluster = annotation as? MKClusterAnnotation {
                let v = mapView.dequeueReusableAnnotationView(
                    withIdentifier: MKMapViewDefaultClusterAnnotationViewReuseIdentifier, for: cluster)
                if let m = v as? MKMarkerAnnotationView {
                    m.markerTintColor = UIColor(red: 0.85, green: 0.1, blue: 0.12, alpha: 1)
                    m.glyphText = "\(cluster.memberAnnotations.count)"
                    m.titleVisibility = .hidden
                    m.subtitleVisibility = .hidden
                }
                return v
            }
            guard let a = annotation as? AreaAnnotation else { return nil }
            let v = mapView.dequeueReusableAnnotationView(withIdentifier: "area", for: a)
            if let m = v as? MKMarkerAnnotationView {
                m.clusteringIdentifier = "area"
                m.markerTintColor = a.area.downhillKm > 0
                    ? UIColor(red: 0.85, green: 0.1, blue: 0.12, alpha: 1)
                    : LineCategory.nordic.uiColor
                m.glyphImage = UIImage(systemName: a.area.downhillKm > 0 ? "figure.skiing.downhill"
                                                                        : "figure.skiing.crosscountry")
                m.displayPriority = a.area.downhillKm > 40 ? .required
                    : MKFeatureDisplayPriority(rawValue: Float(min(999, 400 + a.area.downhillKm * 10)))
                m.titleVisibility = .adaptive
                m.subtitleVisibility = .hidden
                m.canShowCallout = false
            }
            return v
        }

        func mapView(_ mapView: MKMapView, didSelect annotation: MKAnnotation) {
            if let cluster = annotation as? MKClusterAnnotation {
                mapView.deselectAnnotation(cluster, animated: false)
                mapView.showAnnotations(cluster.memberAnnotations, animated: true)
                return
            }
            if let a = annotation as? AreaAnnotation {
                mapView.deselectAnnotation(a, animated: false)
                store.select(.area(a.area))
            }
        }

        // MARK: Toucher une piste ou une remontée

        func gestureRecognizer(_ g: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var v: UIView? = touch.view
            while let cur = v {
                if cur is MKAnnotationView { return false }
                v = cur.superview
            }
            return true
        }

        @objc func handleTap(_ g: UITapGestureRecognizer) {
            guard let map, store.loaded else { return }
            let p = g.location(in: map)
            let tolerance: CGFloat = 22
            let coord = map.convert(p, toCoordinateFrom: map)
            let edge = map.convert(CGPoint(x: p.x + tolerance * 2, y: p.y + tolerance * 2), toCoordinateFrom: map)
            let pad = max(abs(edge.latitude - coord.latitude), abs(edge.longitude - coord.longitude), 0.0005)
            guard pad < 0.2 else { return } // trop dézoomé pour viser une piste

            var best: (dist: CGFloat, sel: SkiSelection)?

            func consider(_ pts: [[Double]], _ sel: SkiSelection) {
                let screen = pts.coordinates.map { map.convert($0, toPointTo: map) }
                guard screen.count >= 2 else { return }
                for i in 0..<(screen.count - 1) {
                    let d = Self.distance(p, screen[i], screen[i + 1])
                    if d < tolerance, d < (best?.dist ?? .greatestFiniteMagnitude) { best = (d, sel) }
                }
            }

            if store.visible.contains(.lift) {
                for (i, box) in store.liftBoxes.enumerated() where box.contains(coord, pad: pad) {
                    let l = store.lifts[i]
                    if l.isOperating { consider(l.pts, .lift(l)) }
                }
            }
            for (i, box) in store.runBoxes.enumerated() where box.contains(coord, pad: pad) {
                let r = store.runs[i]
                if store.visible.contains(r.category) { consider(r.pts, .run(r)) }
            }
            if let best { store.select(best.sel, fly: false) }
        }

        private static func distance(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
            let dx = b.x - a.x, dy = b.y - a.y
            let len2 = dx * dx + dy * dy
            if len2 == 0 { return hypot(p.x - a.x, p.y - a.y) }
            let t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / len2))
            return hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))
        }
    }
}
