import Foundation
import CoreLocation

/// Gebiete zum Erobern: Kacheln nach dem üblichen Karten-Kachelraster (Zoomstufe 14,
/// in Deutschland etwa 1,5 × 1,5 km).
struct Kachel: Hashable {
    let x: Int
    let y: Int
    static let zoom = 14

    init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    init(_ c: CLLocationCoordinate2D) {
        let n = Double(1 << Kachel.zoom)
        let breite = c.latitude * .pi / 180
        x = Int(floor((c.longitude + 180) / 360 * n))
        y = Int(floor((1 - log(tan(breite) + 1 / cos(breite)) / .pi) / 2 * n))
    }

    private static func ecke(_ x: Int, _ y: Int) -> CLLocationCoordinate2D {
        let n = Double(1 << zoom)
        let laenge = Double(x) / n * 360 - 180
        let breite = atan(sinh(.pi * (1 - 2 * Double(y) / n))) * 180 / .pi
        return CLLocationCoordinate2D(latitude: breite, longitude: laenge)
    }

    /// Die vier Ecken (im Uhrzeigersinn, geschlossen).
    var ecken: [CLLocationCoordinate2D] {
        [Kachel.ecke(x, y), Kachel.ecke(x + 1, y), Kachel.ecke(x + 1, y + 1), Kachel.ecke(x, y + 1), Kachel.ecke(x, y)]
    }

    var kennung: String { "\(Kachel.zoom)/\(x)/\(y)" }
}

enum Revier {
    struct Stand {
        let kachel: Kachel
        let arten: Int
        let sichtungen: Int
        /// 1 = Entdecker (1–4 Arten), 2 = Kenner (5–14), 3 = Revierförster (ab 15)
        var stufe: Int { arten >= 15 ? 3 : (arten >= 5 ? 2 : 1) }
        var titel: String { ["", "Entdecker", "Kenner", "Revierförster"][stufe] }
    }

    static func staende(_ sichtungen: [Sichtung]) -> [Kachel: Stand] {
        var gruppen: [Kachel: [Sichtung]] = [:]
        for s in sichtungen where !s.istHaustierOderZoo {
            guard let b = s.decimalLatitude, let l = s.decimalLongitude else { continue }
            gruppen[Kachel(CLLocationCoordinate2D(latitude: b, longitude: l)), default: []].append(s)
        }
        return gruppen.mapValues { liste in
            Stand(kachel: Kachel(x: 0, y: 0), arten: Set(liste.map(\.scientificName)).count, sichtungen: liste.count)
        }.reduce(into: [:]) { r, e in
            r[e.key] = Stand(kachel: e.key, arten: e.value.arten, sichtungen: e.value.sichtungen)
        }
    }
}
