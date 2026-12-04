import Foundation

/// Die **WildMark** (Kurzform WM) ist das Geld des Spiels. Es gibt sie für **Qualität**,
/// nicht für Masse: für genaue Bestimmung, abgeschlossene Fragenschlüssel, geprüfte Sichtungen,
/// vollständige Entwicklungsketten, gute Belegfotos, Aufgaben, Saisons, Ziele und Kämpfe.
/// Ausgeben kann man sie in der Werkstatt und später beim Forscher-Avatar.
/// Mit echtem Geld hat sie nichts zu tun: kaufen kann man sie nicht.
enum Marken {
    static let fuerArt = 2
    static let fuerGattung = 1
    static let fuerSchluessel = 3
    static let fuerPruefung = 5
    static let fuerKette = 10
    static let fuerFoto = [1: 0, 2: 1, 3: 3]

    /// WildMark für eine einzelne Sichtung.
    static func fuer(rang: Rang, mitSchluessel: Bool, haustier: Bool,
                     fotoSterne: Int? = nil) -> (anzahl: Int, grund: String?) {
        guard !haustier else { return (0, nil) }
        var n = 0
        var gruende: [String] = []
        if rang == .art {
            n += fuerArt
            gruende.append("bis zur Art bestimmt")
        } else if rang == .gattung {
            n += fuerGattung
            gruende.append("bis zur Gattung bestimmt")
        }
        if mitSchluessel {
            n += fuerSchluessel
            gruende.append("Fragenschlüssel")
        }
        if let st = fotoSterne, let f = fuerFoto[st], f > 0 {
            n += f
            gruende.append("gutes Belegfoto")
        }
        return (n, gruende.isEmpty ? nil : gruende.joined(separator: ", "))
    }
}

struct WerkstattWare: Identifiable {
    enum Art: String, CaseIterable {
        case albumrahmen, kartenstil, titel, werkzeug

        var name: String {
            switch self {
            case .albumrahmen: return "Albumrahmen"
            case .kartenstil: return "Kartenstil"
            case .titel: return "Titel"
            case .werkzeug: return "Ausrüstung"
            }
        }
    }

    let id: String
    let art: Art
    let name: String
    let beschreibung: String
    let symbol: String
    let preis: Int

    static let alle: [WerkstattWare] = [
        WerkstattWare(id: "rahmen-holz", art: .albumrahmen, name: "Holzrahmen",
                      beschreibung: "Warmes Braun um jede Karte.", symbol: "square.dashed", preis: 15),
        WerkstattWare(id: "rahmen-messing", art: .albumrahmen, name: "Messingrahmen",
                      beschreibung: "Wie im alten Naturkundemuseum.", symbol: "square.dashed.inset.filled", preis: 40),
        WerkstattWare(id: "rahmen-herbar", art: .albumrahmen, name: "Herbarbogen",
                      beschreibung: "Gelbliches Papier mit Etikett.", symbol: "doc.plaintext", preis: 70),

        WerkstattWare(id: "karte-nacht", art: .kartenstil, name: "Nachtkarte",
                      beschreibung: "Dunkle Karte für Touren in der Dämmerung.", symbol: "moon.stars.fill", preis: 30),
        WerkstattWare(id: "karte-alt", art: .kartenstil, name: "Alte Landkarte",
                      beschreibung: "Sepia, wie aus einem alten Wanderbuch.", symbol: "map.fill", preis: 50),

        WerkstattWare(id: "titel-spurenleser", art: .titel, name: "Spurenleser",
                      beschreibung: "Steht im Profil unter deinem Level.", symbol: "pawprint", preis: 20),
        WerkstattWare(id: "titel-feldforscher", art: .titel, name: "Feldforscher",
                      beschreibung: "Steht im Profil unter deinem Level.", symbol: "binoculars", preis: 45),
        WerkstattWare(id: "titel-kustos", art: .titel, name: "Kustos",
                      beschreibung: "Der Titel für Sammlungsverwalter.", symbol: "building.columns", preis: 90),

        WerkstattWare(id: "werkzeug-notizbuch", art: .werkzeug, name: "Feldnotizbuch",
                      beschreibung: "Zusätzliche Felder bei der Sichtung: Lebensraum, Verhalten und Wetter. Diese Angaben gehen später als Darwin-Core-Felder mit in den Export.",
                      symbol: "square.and.pencil", preis: 35),
    ]

    static func nach(_ id: String) -> WerkstattWare? { alle.first { $0.id == id } }
    static func alle(_ art: Art) -> [WerkstattWare] { alle.filter { $0.art == art } }
}
