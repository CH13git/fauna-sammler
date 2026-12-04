import Foundation
import CoreLocation

/// Langfristige Ziele für drei verschiedene Spielweisen. Niemand muss alle drei verfolgen:
/// **Tiefe** heißt genau bestimmen, **Breite** heißt viele Tiergruppen, **Treue** heißt
/// denselben Ort über Monate beobachten. Jedes Ziel hat Stufen; jede Stufe gibt einmalig EP.
struct Ziel: Identifiable {
    enum Art: String, CaseIterable, Identifiable {
        case tiefe, breite, treue
        var id: String { rawValue }

        var name: String {
            switch self {
            case .tiefe: return "Tiefe"
            case .breite: return "Breite"
            case .treue: return "Treue"
            }
        }

        var erklaerung: String {
            switch self {
            case .tiefe: return "Genau bestimmen statt viel sammeln. Arten, Fragenschlüssel, geprüfte Sichtungen."
            case .breite: return "Viele verschiedene Tiergruppen, nicht nur Vögel oder nur Falter."
            case .treue: return "Denselben Ort über Monate beobachten. Genau das macht Daten wertvoll."
            }
        }

        var symbol: String {
            switch self {
            case .tiefe: return "scope"
            case .breite: return "square.grid.3x3.fill"
            case .treue: return "calendar.badge.clock"
            }
        }
    }

    let id: String
    let art: Art
    let name: String
    let einheit: String
    let symbol: String
    /// Schwellen der Stufen, aufsteigend.
    let stufen: [Int]
    /// EP je erreichter Stufe, gleiche Reihenfolge wie `stufen`.
    let ep: [Int]
    let wert: ([Sichtung]) -> Int

    /// Erreichte Stufe (0 = keine) und der Wert dazu.
    func stand(_ sichtungen: [Sichtung]) -> (wert: Int, stufe: Int) {
        let w = wert(sichtungen)
        return (w, stufen.filter { w >= $0 }.count)
    }

    // MARK: Hilfsrechnungen

    private static func wild(_ s: [Sichtung]) -> [Sichtung] { s.filter { !$0.istHaustierOderZoo } }

    private static func arten(_ s: [Sichtung]) -> Int {
        Set(wild(s).filter { $0.rang == .art }.map(\.scientificName)).count
    }

    /// Monate (Jahr-Monat), in denen überhaupt gesammelt wurde.
    private static func monate(_ s: [Sichtung]) -> Int {
        let cal = Calendar.current
        return Set(wild(s).map { d -> String in
            let k = cal.dateComponents([.year, .month], from: d.eventDate)
            return "\(k.year ?? 0)-\(k.month ?? 0)"
        }).count
    }

    /// Längste Serie aufeinanderfolgender Monate mit mindestens einer Sichtung im gleichen Revier
    /// (Kachel, siehe `Kachel`). Das ist die eigentliche Treue: ein Ort, viele Monate.
    static func treueMonate(_ s: [Sichtung]) -> (monate: Int, kachel: String?) {
        let cal = Calendar.current
        var nachKachel: [String: Set<Int>] = [:]
        for d in wild(s) {
            guard let b = d.decimalLatitude, let l = d.decimalLongitude else { continue }
            let k = Kachel(CLLocationCoordinate2D(latitude: b, longitude: l)).kennung
            let komp = cal.dateComponents([.year, .month], from: d.eventDate)
            guard let j = komp.year, let m = komp.month else { continue }
            nachKachel[k, default: []].insert(j * 12 + m)
        }
        var besteZahl = 0
        var besteKachel: String?
        for (kachel, menge) in nachKachel {
            let sortiert = menge.sorted()
            guard !sortiert.isEmpty else { continue }
            var laenge = 1
            var beste = 1
            for i in 1..<sortiert.count {
                laenge = sortiert[i] == sortiert[i - 1] + 1 ? laenge + 1 : 1
                beste = max(beste, laenge)
            }
            if beste > besteZahl {
                besteZahl = beste
                besteKachel = kachel
            }
        }
        return (besteZahl, besteKachel)
    }

    /// Verschiedene Orte (Reviere), an denen gesammelt wurde.
    private static func reviere(_ s: [Sichtung]) -> Int {
        Set(wild(s).compactMap { d -> String? in
            guard let b = d.decimalLatitude, let l = d.decimalLongitude else { return nil }
            return Kachel(CLLocationCoordinate2D(latitude: b, longitude: l)).kennung
        }).count
    }

    // MARK: Die Ziele

    static let alle: [Ziel] = [
        // Tiefe
        Ziel(id: "tiefe-arten", art: .tiefe, name: "Bis zur Art bestimmt", einheit: "Arten",
             symbol: "checkmark.seal", stufen: [10, 25, 50, 100, 200], ep: [100, 200, 350, 600, 1000],
             wert: { liste in Ziel.arten(liste) }),
        Ziel(id: "tiefe-schluessel", art: .tiefe, name: "Mit Fragenschlüssel bestimmt", einheit: "Sichtungen",
             symbol: "list.bullet.indent", stufen: [5, 15, 40, 80], ep: [100, 250, 500, 900],
             wert: { liste in Ziel.wild(liste).filter { s in s.identificationRemarks.contains("Fragenschlüssel") }.count }),
        Ziel(id: "tiefe-geprueft", art: .tiefe, name: "Von Experten geprüft", einheit: "Sichtungen",
             symbol: "person.crop.circle.badge.checkmark", stufen: [1, 5, 20], ep: [100, 300, 700],
             wert: { liste in Ziel.wild(liste).filter { s in s.identificationVerificationStatus != "unverified" }.count }),
        Ziel(id: "tiefe-stadien", art: .tiefe, name: "Entwicklungsstufen dokumentiert", einheit: "Stufen",
             symbol: "arrow.triangle.branch", stufen: [5, 15, 30], ep: [150, 350, 700],
             wert: { liste in
                 Set(Ziel.wild(liste).compactMap { s -> String? in
                     guard let st = s.lifeStage, st != Lebensstadium.erwachsen.rawValue else { return nil }
                     return s.scientificName + "|" + st
                 }).count
             }),

        // Breite
        Ziel(id: "breite-ordnungen", art: .breite, name: "Verschiedene Ordnungen", einheit: "Ordnungen",
             symbol: "square.stack.3d.up", stufen: [5, 12, 20, 30], ep: [150, 300, 600, 1000],
             wert: { liste in Set(Ziel.wild(liste).compactMap(\.ordnung)).count }),
        Ziel(id: "breite-klassen", art: .breite, name: "Verschiedene Tierklassen", einheit: "Klassen",
             symbol: "square.grid.2x2", stufen: [3, 5, 8], ep: [150, 400, 900],
             wert: { liste in Set(Ziel.wild(liste).compactMap(\.klasse)).count }),
        Ziel(id: "breite-familien", art: .breite, name: "Verschiedene Familien", einheit: "Familien",
             symbol: "rectangle.3.group", stufen: [10, 30, 60, 120], ep: [150, 350, 700, 1200],
             wert: { liste in Set(Ziel.wild(liste).compactMap(\.familie)).count }),
        Ziel(id: "breite-reviere", art: .breite, name: "Verschiedene Orte", einheit: "Orte",
             symbol: "map", stufen: [3, 10, 25], ep: [100, 300, 700],
             wert: { liste in Ziel.reviere(liste) }),

        // Treue
        Ziel(id: "treue-monate", art: .treue, name: "Monate in Folge am gleichen Ort", einheit: "Monate",
             symbol: "calendar.badge.clock", stufen: [2, 3, 6, 12], ep: [150, 300, 800, 1500],
             wert: { liste in Ziel.treueMonate(liste).monate }),
        Ziel(id: "treue-jahr", art: .treue, name: "Monate überhaupt gesammelt", einheit: "Monate",
             symbol: "calendar", stufen: [3, 6, 12], ep: [100, 300, 800],
             wert: { liste in Ziel.monate(liste) }),
        Ziel(id: "treue-wiederkehr", art: .treue, name: "Dieselbe Art zu zwei Jahreszeiten", einheit: "Arten",
             symbol: "arrow.triangle.2.circlepath", stufen: [3, 10, 25], ep: [150, 400, 900],
             wert: { liste in
                 let cal = Calendar.current
                 var jahreszeiten: [String: Set<Int>] = [:]
                 for s in Ziel.wild(liste) where s.rang == .art {
                     let m = cal.component(.month, from: s.eventDate)
                     jahreszeiten[s.scientificName, default: []].insert((m % 12) / 3)
                 }
                 return jahreszeiten.values.filter { $0.count >= 2 }.count
             }),
    ]

    static func alle(_ art: Art) -> [Ziel] { alle.filter { $0.art == art } }

    /// Kennung für den EP-Bonus einer erreichten Stufe.
    static func bonusKennung(_ ziel: Ziel, stufe: Int) -> String { "ziel-\(ziel.id)-\(stufe)" }
}

/// Dinge, die mit dem Level dazukommen. Steht offen im Profil, damit klar ist, was als Nächstes kommt
/// und was es kostet. Nichts davon ist käuflich.
struct Freischaltung: Identifiable {
    let level: Int
    let name: String
    let symbol: String
    var id: String { "\(level)-\(name)" }

    static let alle: [Freischaltung] = [
        Freischaltung(level: 1, name: "Sammeln, Album und Lexikon", symbol: "square.grid.2x2"),
        Freischaltung(level: 2, name: "Fragenschlüssel für genaue Bestimmung", symbol: "list.bullet.indent"),
        Freischaltung(level: 3, name: "Karte mit deinen Revieren", symbol: "map"),
        Freischaltung(level: 4, name: "Wochenaufgaben", symbol: "checklist"),
        Freischaltung(level: 5, name: "Kämpfe gegen wilde Tiere", symbol: "bolt.shield"),
        Freischaltung(level: 6, name: "Werkstatt: Marken ausgeben", symbol: "hammer"),
        Freischaltung(level: 8, name: "Arenen und Gegner", symbol: "flag.2.crossed"),
        Freischaltung(level: 10, name: "Natur-Saisons mit Abzeichen", symbol: "calendar.badge.clock"),
        Freischaltung(level: 12, name: "Entwicklungsketten im Lexikon", symbol: "arrow.triangle.branch"),
        Freischaltung(level: 15, name: "Datenexport nach Darwin Core", symbol: "square.and.arrow.up"),
    ]

    static func naechste(level: Int) -> Freischaltung? { alle.first { $0.level > level } }
}
