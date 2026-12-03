import SwiftUI
import MapLibre
import CoreLocation

/// Karte im Spielstil: OpenStreetMap-Daten (OpenFreeMap, kostenlos, ohne Schlüssel) über MapLibre,
/// zur Laufzeit umgefärbt. Darüber die eroberten Kacheln und die eigenen Sichtungen.
struct SpielKarte: UIViewRepresentable {
    struct Punkt: Equatable {
        let id: String
        let titel: String
        let koordinate: CLLocationCoordinate2D

        static func == (a: Punkt, b: Punkt) -> Bool {
            a.id == b.id && a.titel == b.titel
        }
    }

    let punkte: [Punkt]
    let reviere: [Revier.Stand]
    let ausgewaehlt: (String) -> Void

    static let stilURL = URL(string: "https://tiles.openfreemap.org/styles/liberty")!

    func makeUIView(context: Context) -> MLNMapView {
        let karte = MLNMapView(frame: .zero, styleURL: Self.stilURL)
        karte.delegate = context.coordinator
        karte.showsUserLocation = true
        karte.userTrackingMode = .follow
        karte.setZoomLevel(14, animated: false)
        karte.compassViewPosition = .topRight
        karte.logoView.isHidden = false
        context.coordinator.karte = karte
        return karte
    }

    func updateUIView(_ karte: MLNMapView, context: Context) {
        context.coordinator.eltern = self
        context.coordinator.aktualisieren()
    }

    func makeCoordinator() -> Koordinator { Koordinator(eltern: self) }

    final class SichtungsPunkt: MLNPointAnnotation {
        var kennung = ""
    }

    final class Koordinator: NSObject, MLNMapViewDelegate {
        var eltern: SpielKarte
        weak var karte: MLNMapView?
        private var stilGeladen = false
        private var letztePunkte: [Punkt] = []
        private var letzteReviere: [String: Int] = [:]

        init(eltern: SpielKarte) { self.eltern = eltern }

        func mapView(_ mapView: MLNMapView, didFinishLoading style: MLNStyle) {
            Spielstil.anwenden(auf: style)
            stilGeladen = true
            letztePunkte = []
            letzteReviere = [:]
            aktualisieren()
        }

        func aktualisieren() {
            guard stilGeladen, let karte, let style = karte.style else { return }

            // Kacheln
            let reviere = Dictionary(uniqueKeysWithValues: eltern.reviere.map { ($0.kachel.kennung, $0.stufe) })
            if reviere != letzteReviere {
                letzteReviere = reviere
                let flaechen: [MLNPolygonFeature] = eltern.reviere.map { r in
                    var ecken = r.kachel.ecken
                    let f = MLNPolygonFeature(coordinates: &ecken, count: UInt(ecken.count))
                    f.attributes = ["stufe": r.stufe]
                    return f
                }
                if let quelle = style.source(withIdentifier: "kacheln") as? MLNShapeSource {
                    quelle.shape = MLNShapeCollectionFeature(shapes: flaechen)
                } else {
                    let quelle = MLNShapeSource(identifier: "kacheln", features: flaechen, options: nil)
                    style.addSource(quelle)
                    let farben: [(Int, UIColor)] = [
                        (1, UIColor(red: 0.95, green: 0.75, blue: 0.30, alpha: 1)),
                        (2, UIColor(red: 0.30, green: 0.75, blue: 0.95, alpha: 1)),
                        (3, UIColor(red: 0.55, green: 0.35, blue: 0.95, alpha: 1)),
                    ]
                    for (stufe, farbe) in farben {
                        let flaeche = MLNFillStyleLayer(identifier: "kacheln-\(stufe)", source: quelle)
                        flaeche.predicate = NSPredicate(format: "stufe == %d", stufe)
                        flaeche.fillColor = NSExpression(forConstantValue: farbe)
                        flaeche.fillOpacity = NSExpression(forConstantValue: 0.28)
                        style.addLayer(flaeche)
                        let rand = MLNLineStyleLayer(identifier: "kacheln-rand-\(stufe)", source: quelle)
                        rand.predicate = NSPredicate(format: "stufe == %d", stufe)
                        rand.lineColor = NSExpression(forConstantValue: farbe)
                        rand.lineWidth = NSExpression(forConstantValue: 2)
                        rand.lineDashPattern = NSExpression(forConstantValue: [2, 1])
                        style.addLayer(rand)
                    }
                }
            }

            // Sichtungen
            if eltern.punkte != letztePunkte {
                letztePunkte = eltern.punkte
                if let alte = karte.annotations { karte.removeAnnotations(alte.filter { $0 is SichtungsPunkt }) }
                let neue: [SichtungsPunkt] = eltern.punkte.map { p in
                    let a = SichtungsPunkt()
                    a.coordinate = p.koordinate
                    a.title = p.titel
                    a.kennung = p.id
                    return a
                }
                karte.addAnnotations(neue)
            }
        }

        func mapView(_ mapView: MLNMapView, viewFor annotation: MLNAnnotation) -> MLNAnnotationView? {
            guard annotation is SichtungsPunkt else { return nil }
            let id = "sichtung"
            if let v = mapView.dequeueReusableAnnotationView(withIdentifier: id) { return v }
            let v = MLNAnnotationView(reuseIdentifier: id)
            v.frame = CGRect(x: 0, y: 0, width: 26, height: 26)
            v.layer.cornerRadius = 13
            v.layer.borderWidth = 3
            v.layer.borderColor = UIColor.white.cgColor
            v.backgroundColor = UIColor(red: 0.20, green: 0.65, blue: 0.30, alpha: 1)
            v.layer.shadowOpacity = 0.3
            v.layer.shadowRadius = 2
            v.layer.shadowOffset = CGSize(width: 0, height: 1)
            return v
        }

        func mapView(_ mapView: MLNMapView, annotationCanShowCallout annotation: MLNAnnotation) -> Bool {
            annotation is SichtungsPunkt
        }

        func mapView(_ mapView: MLNMapView, tapOnCalloutFor annotation: MLNAnnotation) {
            guard let p = annotation as? SichtungsPunkt else { return }
            mapView.deselectAnnotation(annotation, animated: true)
            eltern.ausgewaehlt(p.kennung)
        }
    }
}

/// Färbt die OpenStreetMap-Karte im Stil des Spiels: kräftige Wiesen und Wälder, türkises Wasser,
/// helle Wege, keine Geschäfte und Werbung.
enum Spielstil {
    static let wiese = UIColor(red: 0.62, green: 0.85, blue: 0.45, alpha: 1)
    static let wald = UIColor(red: 0.30, green: 0.66, blue: 0.36, alpha: 1)
    static let wasser = UIColor(red: 0.33, green: 0.78, blue: 0.86, alpha: 1)
    static let boden = UIColor(red: 0.93, green: 0.92, blue: 0.80, alpha: 1)
    static let gebaeude = UIColor(red: 0.86, green: 0.80, blue: 0.70, alpha: 1)
    static let weg = UIColor(red: 1.00, green: 0.97, blue: 0.88, alpha: 1)

    static func anwenden(auf style: MLNStyle) {
        for layer in style.layers {
            let id = layer.identifier.lowercased()
            switch layer {
            case let l as MLNBackgroundStyleLayer:
                l.backgroundColor = NSExpression(forConstantValue: boden)
            case let l as MLNFillStyleLayer:
                if id.contains("water") {
                    l.fillColor = NSExpression(forConstantValue: wasser)
                } else if id.contains("wood") || id.contains("forest") {
                    l.fillColor = NSExpression(forConstantValue: wald)
                } else if id.contains("park") || id.contains("grass") || id.contains("landcover") || id.contains("meadow") {
                    l.fillColor = NSExpression(forConstantValue: wiese)
                } else if id.contains("building") {
                    l.fillColor = NSExpression(forConstantValue: gebaeude)
                } else if id.contains("landuse") || id.contains("residential") {
                    l.fillColor = NSExpression(forConstantValue: boden)
                }
            case let l as MLNFillExtrusionStyleLayer:
                l.fillExtrusionColor = NSExpression(forConstantValue: gebaeude)
            case let l as MLNLineStyleLayer:
                if id.contains("water") || id.contains("river") || id.contains("stream") {
                    l.lineColor = NSExpression(forConstantValue: wasser)
                } else if id.contains("road") || id.contains("highway") || id.contains("street") || id.contains("path") {
                    if id.contains("casing") {
                        l.lineColor = NSExpression(forConstantValue: UIColor(red: 0.78, green: 0.70, blue: 0.55, alpha: 1))
                    } else {
                        l.lineColor = NSExpression(forConstantValue: weg)
                    }
                }
            case is MLNSymbolStyleLayer:
                if id.contains("poi") {
                    style.removeLayer(layer)
                }
            default:
                break
            }
        }
    }
}
