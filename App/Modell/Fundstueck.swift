import Foundation

/// Fundstücke: Kleinigkeiten, die man beim Sammeln findet. Reine Deko, nichts davon kostet Geld
/// und nichts davon macht Tiere im Kampf stärker.
struct Fundstueck: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let text: String
    /// Je größer, desto häufiger. Wird im Spiel nicht angezeigt.
    let gewicht: Int

    static let alle: [Fundstueck] = [
        Fundstueck(id: "feder", name: "Feder", symbol: "feather", text: "Am Wegrand gefunden.", gewicht: 30),
        Fundstueck(id: "eichel", name: "Eichel", symbol: "leaf.fill", text: "Fest und glatt.", gewicht: 30),
        Fundstueck(id: "kastanie", name: "Kastanie", symbol: "circle.fill", text: "Glänzt wie poliert.", gewicht: 30),
        Fundstueck(id: "schneckenhaus", name: "Leeres Schneckenhaus", symbol: "tornado", text: "Die Bewohnerin ist längst weg.", gewicht: 25),
        Fundstueck(id: "kiefernzapfen", name: "Kiefernzapfen", symbol: "tree.fill", text: "Riecht nach Harz.", gewicht: 25),
        Fundstueck(id: "lupe", name: "Alte Lupe", symbol: "magnifyingglass.circle.fill", text: "Jemand hat sie im Moos liegen lassen.", gewicht: 12),
        Fundstueck(id: "notizbuch", name: "Nasses Notizbuch", symbol: "book.closed.fill", text: "Nur noch einzelne Artnamen lesbar.", gewicht: 12),
        Fundstueck(id: "vogelei", name: "Leere Eischale", symbol: "oval.fill", text: "Blassblau, unter einer Hecke.", gewicht: 10),
        Fundstueck(id: "geweih", name: "Abwurfstange", symbol: "mountain.2.fill", text: "Ein Rehbock hat sie abgeworfen.", gewicht: 5),
        Fundstueck(id: "bernstein", name: "Bernsteinsplitter", symbol: "sparkle", text: "Etwas Winziges ist darin eingeschlossen.", gewicht: 3),
        Fundstueck(id: "fossil", name: "Versteinerte Muschel", symbol: "shell.fill", text: "Älter als alles, was du heute gesehen hast.", gewicht: 2),
        Fundstueck(id: "fernglas", name: "Verlorenes Fernglas", symbol: "binoculars.fill", text: "Noch erstaunlich klar.", gewicht: 1),
    ]

    static func nachKennung(_ id: String) -> Fundstueck? { alle.first { $0.id == id } }

    /// Chance, nach einer Sichtung überhaupt etwas zu finden.
    private static let chance = 0.22

    /// Zieht ein Fundstück oder nichts. Seltene Stücke, die man schon hat, kommen nur halb so oft nochmal.
    static func ziehe(vorhanden: [String]) -> Fundstueck? {
        guard Double.random(in: 0..<1) < chance else { return nil }
        var gewichte: [(Fundstueck, Int)] = alle.map { f in
            let g = vorhanden.contains(f.id) && f.gewicht <= 12 ? max(1, f.gewicht / 2) : f.gewicht
            return (f, g)
        }
        // Noch fehlende Stücke etwas bevorzugen, damit die Sammlung voll wird.
        gewichte = gewichte.map { f, g in (f, vorhanden.contains(f.id) ? g : g * 2) }
        let summe = gewichte.reduce(0) { $0 + $1.1 }
        var wurf = Int.random(in: 0..<max(summe, 1))
        for (f, g) in gewichte {
            wurf -= g
            if wurf < 0 { return f }
        }
        return gewichte.first?.0
    }
}
