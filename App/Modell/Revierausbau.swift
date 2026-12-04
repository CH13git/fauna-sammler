import Foundation
import SwiftData
import CoreLocation
import SwiftUI

/// Ausbau eines Reviers: echte Hilfsmittel der Feldbiologie, mit WildMark bezahlt und auf der
/// Karte sichtbar. Jeder Ausbau hilft wirklich bei dem, was er verspricht, und gibt im Spiel
/// einen Bonus auf passende Funde in diesem Revier.
struct Ausbau: Identifiable {
    let id: String
    let name: String
    let was: String
    let symbol: String
    let preis: Int
    /// Ab dieser Revierstufe kaufbar (siehe `Revier.Stand.stufe`).
    let abStufe: Int
    /// Welche Funde hier mehr EP bringen.
    let bonusAuf: String
    let bonus: Double

    static let alle: [Ausbau] = [
        Ausbau(id: "nistkasten", name: "Nistkasten", symbol: "house.fill", preis: 30, abStufe: 1,
               was: "Ein Kasten für Höhlenbrüter wie Meisen und Stare. Im Herbst aufhängen, im Winter säubern.",
               bonusAuf: "Vögel", bonus: 0.15),
        Ausbau(id: "totholz", name: "Totholzhaufen", symbol: "tree.fill", preis: 25, abStufe: 1,
               was: "Aufgeschichtete Äste. Darin leben Käferlarven, Asseln, Spinnen und Igel.",
               bonusAuf: "Käfer und Spinnentiere", bonus: 0.15),
        Ausbau(id: "wildblumen", name: "Wildblumenstreifen", symbol: "sun.max.fill", preis: 35, abStufe: 1,
               was: "Heimische Blühpflanzen statt Rasen. Die Nahrungsgrundlage für fast alle Insekten.",
               bonusAuf: "Falter, Bienen und Hummeln", bonus: 0.2),
        Ausbau(id: "insektenhotel", name: "Wildbienenhaus", symbol: "square.grid.3x3.fill", preis: 45, abStufe: 2,
               was: "Hartholzblöcke mit glatten Bohrlöchern von 2 bis 8 mm. Nicht die bunten Kästen mit Kiefernzapfen, die funktionieren nicht.",
               bonusAuf: "Bienen und Wespen", bonus: 0.2),
        Ausbau(id: "tuempel", name: "Kleingewässer", symbol: "drop.fill", preis: 60, abStufe: 2,
               was: "Eine flache Wasserstelle, auch eine Wanne reicht. Innerhalb eines Jahres finden Libellen und Amphibien sie von selbst.",
               bonusAuf: "Libellen und Amphibien", bonus: 0.25),
        Ausbau(id: "lichtfalle", name: "Leuchtturm", symbol: "lightbulb.fill", preis: 70, abStufe: 2,
               was: "Eine Lampe an einem weißen Tuch, für ein oder zwei Stunden. Danach ausmachen, damit die Falter weiterfliegen.",
               bonusAuf: "Nachtfalter", bonus: 0.25),
        Ausbau(id: "hochsitz", name: "Beobachtungsstand", symbol: "binoculars.fill", preis: 90, abStufe: 3,
               was: "Ein erhöhter, gedeckter Platz. Wer ruhig sitzt und wartet, sieht die scheuen Tiere, die sonst vorher weglaufen.",
               bonusAuf: "Säugetiere", bonus: 0.3),
        Ausbau(id: "wildkamera", name: "Wildkamera", symbol: "camera.fill", preis: 120, abStufe: 3,
               was: "Eine Kamera mit Bewegungsmelder. Zeigt, was nachts vorbeikommt, wenn niemand da ist.",
               bonusAuf: "Säugetiere und nachtaktive Tiere", bonus: 0.3),
    ]

    static func nach(_ id: String) -> Ausbau? { alle.first { $0.id == id } }

    /// Passt ein Fund zu diesem Ausbau?
    func passt(klasse: String?, ordnung: String?, familie: String?) -> Bool {
        switch id {
        case "nistkasten": return klasse == "Aves"
        case "totholz": return ordnung == "Coleoptera" || klasse == "Arachnida"
        case "wildblumen": return ordnung == "Lepidoptera" || ordnung == "Hymenoptera"
        case "insektenhotel": return ordnung == "Hymenoptera"
        case "tuempel": return ordnung == "Odonata" || klasse == "Amphibia"
        case "lichtfalle":
            return ["Noctuidae", "Geometridae", "Sphingidae", "Erebidae"].contains(familie ?? "")
        case "hochsitz": return klasse == "Mammalia"
        case "wildkamera": return klasse == "Mammalia" || ordnung == "Chiroptera"
        default: return false
        }
    }

    func passt(_ s: Sichtung) -> Bool { passt(klasse: s.klasse, ordnung: s.ordnung, familie: s.familie) }
    func passt(_ t: Taxon) -> Bool { passt(klasse: t.klasse, ordnung: t.ordnung, familie: t.familie) }

    var farbe: Color {
        switch id {
        case "nistkasten", "hochsitz", "wildkamera": return Color(red: 0.80, green: 0.56, blue: 0.28)
        case "tuempel": return Color(red: 0.22, green: 0.70, blue: 0.80)
        case "wildblumen", "insektenhotel": return Color(red: 0.95, green: 0.74, blue: 0.24)
        case "lichtfalle": return Color(red: 0.62, green: 0.50, blue: 0.86)
        default: return Color(red: 0.36, green: 0.62, blue: 0.38)
        }
    }
}

/// Ein gebauter Ausbau in einem bestimmten Revier.
@Model
final class Revierbau {
    @Attribute(.unique) var kennung: String
    /// Kachel-Kennung, siehe `Kachel.kennung`.
    var kachel: String
    var ausbauID: String
    var datum: Date

    init(kachel: String, ausbauID: String, datum: Date = Date()) {
        self.kennung = "\(kachel)|\(ausbauID)"
        self.kachel = kachel
        self.ausbauID = ausbauID
        self.datum = datum
    }

    var ausbau: Ausbau? { Ausbau.nach(ausbauID) }
}

enum Revierausbau {
    /// Alle Ausbauten eines Reviers.
    static func im(_ kachel: String, bauten: [Revierbau]) -> [Ausbau] {
        bauten.filter { $0.kachel == kachel }.compactMap(\.ausbau)
    }

    /// EP-Bonus für einen Fund durch die Ausbauten des Reviers, in dem er gemacht wurde.
    static func bonus(taxon: Taxon?, ort: CLLocation?, haustier: Bool,
                      bauten: [Revierbau]) -> (anteil: Double, grund: String?) {
        guard let taxon, let ort, !haustier else { return (0, nil) }
        let kachel = Kachel(ort.coordinate).kennung
        let passend = im(kachel, bauten: bauten).filter { $0.passt(taxon) }
        guard !passend.isEmpty else { return (0, nil) }
        let anteil = min(0.5, passend.reduce(0) { $0 + $1.bonus })
        return (anteil, passend.map(\.name).joined(separator: " und "))
    }

    /// Mittelpunkt eines Reviers, für die Karte.
    static func mitte(_ kennung: String) -> CLLocationCoordinate2D? {
        let teile = kennung.split(separator: "/")
        guard teile.count == 3, let x = Int(teile[1]), let y = Int(teile[2]) else { return nil }
        let ecken = Kachel(x: x, y: y).ecken
        guard ecken.count >= 3 else { return nil }
        return CLLocationCoordinate2D(latitude: (ecken[0].latitude + ecken[2].latitude) / 2,
                                      longitude: (ecken[0].longitude + ecken[2].longitude) / 2)
    }
}
