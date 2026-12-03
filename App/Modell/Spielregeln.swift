import Foundation
import CoreLocation

/// Spielregeln aus dem Konzept (Schritt 1): Erfahrungspunkte (EP) und Level.
enum Spielregeln {
    static func basisEP(_ rang: Rang) -> Int {
        switch rang {
        case .art: return 50
        case .gattung: return 35
        case .familie, .unterordnung: return 20
        case .ordnung: return 10
        case .klasse, .stamm, .reich: return 5
        }
    }

    static let neueArtBonus = 100

    struct Ergebnis {
        var ep: Int
        var gruende: [String]
    }

    static func berechne(taxon: Taxon,
                         ausKamera: Bool,
                         haustier: Bool,
                         zeit: Date,
                         ort: CLLocation?,
                         bestehende: [Sichtung]) -> Ergebnis {
        if haustier {
            return Ergebnis(ep: 0, gruende: ["Haus- oder Zootier: gespeichert, aber ohne EP"])
        }
        let gleiche = bestehende.filter { !$0.istHaustierOderZoo && $0.scientificName == taxon.wissenschaftlich }

        // Gleiches Taxon am gleichen Ort innerhalb einer Stunde bringt keine neuen EP.
        let doppelt = gleiche.contains { s in
            guard abs(s.eventDate.timeIntervalSince(zeit)) < 3600 else { return false }
            guard let ort, let b = s.decimalLatitude, let l = s.decimalLongitude else { return true }
            return CLLocation(latitude: b, longitude: l).distance(from: ort) < 200
        }
        if doppelt {
            return Ergebnis(ep: 0, gruende: ["Gleiches Tier hier vor kurzem schon gesammelt: keine neuen EP"])
        }

        var ep = basisEP(taxon.rang)
        var gruende = ["Bestimmt bis \(taxon.rang.deutsch): \(ep) EP"]
        if taxon.rang == .art && gleiche.isEmpty {
            ep += neueArtBonus
            gruende.append("Neue Art im Album: +\(neueArtBonus) EP")
        }
        if !ausKamera {
            ep = Int((Double(ep) / 2).rounded())
            gruende.append("Foto importiert: halbe EP")
        }
        return Ergebnis(ep: ep, gruende: gruende)
    }

    /// EP, die man für ein Level braucht: 100 × Level^1,5 (Level 1 = 0 EP).
    static func benoetigteEP(level: Int) -> Int {
        level <= 1 ? 0 : Int((100.0 * pow(Double(level), 1.5)).rounded())
    }

    static func level(fuer ep: Int) -> Int {
        var l = 1
        while ep >= benoetigteEP(level: l + 1) { l += 1 }
        return l
    }
}
