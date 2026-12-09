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
    static let schluesselBonus = 0.5
    static let neueStufeBonus = 50
    /// Bonus für eine neue Gestalt derselben Art (Männchen, Weibchen, Jungtier).
    static let variantenBonus = 15
    static let ketteBonus = 200
    static let pruefungBonus = 20

    static func seltenheitsFaktor(_ sterne: Int) -> Double {
        switch sterne {
        case ...1: return 1
        case 2: return 1.25
        case 3: return 1.5
        case 4: return 2
        default: return 3
        }
    }

    struct Ergebnis {
        var ep: Int
        var gruende: [String]
    }

    static func berechne(taxon: Taxon,
                         ausKamera: Bool,
                         haustier: Bool,
                         zeit: Date,
                         ort: CLLocation?,
                         bestehende: [Sichtung],
                         mitSchluessel: Bool = false,
                         stadium: Lebensstadium = .erwachsen,
                         sterne: Int? = nil,
                         fotoSterne: Int? = nil,
                         revierBonus: (anteil: Double, grund: String?) = (0, nil),
                         neueVariante: String? = nil,
                         stammgast: (ep: Int, name: String)? = nil) -> Ergebnis {
        if haustier {
            return Ergebnis(ep: 0, gruende: ["Haus- oder Zootier: gespeichert, aber ohne EP"])
        }
        let gleiche = bestehende.filter { !$0.istHaustierOderZoo && $0.scientificName == taxon.wissenschaftlich }

        // Gleiches Taxon am gleichen Ort innerhalb einer Stunde bringt keine neuen EP.
        let doppelt = gleiche.contains { s in
            guard (s.lifeStage ?? Lebensstadium.erwachsen.rawValue) == stadium.rawValue else { return false }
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
        } else if taxon.rang == .art,
                  !gleiche.contains(where: { ($0.lifeStage ?? Lebensstadium.erwachsen.rawValue) == stadium.rawValue }) {
            ep += neueStufeBonus
            gruende.append("Neue Entwicklungsstufe: +\(neueStufeBonus) EP")
        }
        if taxon.rang == .art, let sterne, sterne > 1 {
            let faktor = seltenheitsFaktor(sterne)
            let vorher = ep
            ep = Int((Double(ep) * faktor).rounded())
            gruende.append("Seltenheit \(String(repeating: "★", count: sterne)): ×\(faktor.formatted()) (+\(ep - vorher) EP)")
        }
        if mitSchluessel {
            let bonus = Int((Double(ep) * schluesselBonus).rounded())
            ep += bonus
            gruende.append("Mit Fragenschlüssel bestimmt: +\(bonus) EP (+50 %)")
        }
        if revierBonus.anteil > 0, let grund = revierBonus.grund {
            let bonus = Int((Double(ep) * revierBonus.anteil).rounded())
            ep += bonus
            gruende.append("\(grund) im Revier: +\(bonus) EP")
        }
        if let v = neueVariante {
            ep += variantenBonus
            gruende.append("Neue Variante (\(v)): +\(variantenBonus) EP")
        }
        if let stammgast {
            ep += stammgast.ep
            gruende.append("Stammgast \(stammgast.name) wiedergefunden: +\(stammgast.ep) EP")
        }
        if let st = fotoSterne, st >= 2 {
            let anteil = st == 3 ? 0.25 : 0.10
            let bonus = Int((Double(ep) * anteil).rounded())
            ep += bonus
            gruende.append("Belegfoto \(String(repeating: "★", count: st)): +\(bonus) EP")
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

    /// Abzeichen: ab 5 bzw. 20 verschiedenen Tieren einer Gruppe.
    struct Abzeichen: Identifiable {
        var id: String { name }
        let name: String
        let symbol: String
        let anzahl: Int
        let stufe: Int  // 0 = noch nicht, 1 = Bronze (5), 2 = Gold (20)
    }

    static func abzeichen(_ sichtungen: [Sichtung]) -> [Abzeichen] {
        let wild = sichtungen.filter { !$0.istHaustierOderZoo }
        let gruppen: [(String, String, (Sichtung) -> Bool)] = [
            ("Käferkenner", "ladybug", { $0.ordnung == "Coleoptera" }),
            ("Falterfreund", "leaf", { $0.ordnung == "Lepidoptera" }),
            ("Vogelkenner", "bird", { $0.klasse == "Aves" }),
            ("Säugetier-Spurensucher", "pawprint", { $0.klasse == "Mammalia" }),
            ("Amphibienretter", "drop", { $0.klasse == "Amphibia" }),
            ("Spinnenforscher", "circle.hexagongrid", { $0.klasse == "Arachnida" }),
            ("Insektensammler", "ant", { $0.klasse == "Insecta" }),
        ]
        return gruppen.map { name, symbol, passt in
            let n = Set(wild.filter(passt).map(\.scientificName)).count
            return Abzeichen(name: name, symbol: symbol, anzahl: n, stufe: n >= 20 ? 2 : (n >= 5 ? 1 : 0))
        }
    }

    static func level(fuer ep: Int) -> Int {
        var l = 1
        while ep >= benoetigteEP(level: l + 1) { l += 1 }
        return l
    }
}
