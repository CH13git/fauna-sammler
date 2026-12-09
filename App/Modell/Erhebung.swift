import Foundation
import SwiftUI
import SwiftData

/// Eine Erhebung ist eine echte Methode aus dem Monitoring: eine feste Zeit, ein festes
/// Vorgehen, alles wird notiert. Aus einzelnen Fotos wird so ein Datensatz, den man vergleichen
/// kann. Die Funde einer Erhebung bekommen im Darwin-Core-Export dasselbe `eventID` und das
/// `samplingProtocol` der Methode.
struct Erhebungsart: Identifiable {
    let id: String
    let name: String
    let text: String
    let anleitung: [String]
    let minuten: Int
    let symbol: String
    let farbe: Color

    /// So heißt die Methode im Export.
    var protokoll: String { "\(name), \(minuten) Minuten" }

    static func nach(_ id: String) -> Erhebungsart? { alle.first { $0.id == id } }

    static let alle: [Erhebungsart] = [
        Erhebungsart(id: "transekt", name: "Transekt",
                     text: "Die Standardmethode für Tagfalter: immer dieselbe Strecke, immer gleich langsam, und notiert wird alles im Streifen zwei Meter links und rechts.",
                     anleitung: ["Such dir eine Strecke von etwa 200 Metern, die du wiederfindest.",
                                 "Geh langsam und gleichmäßig, etwa so schnell wie ein Spaziergang.",
                                 "Zähle nur, was im Streifen zwei Meter links und rechts und fünf Meter vor dir ist.",
                                 "Nicht umdrehen und nichts nachzählen. Sonne und Windstille sind ideal."],
                     minuten: 20, symbol: "arrow.forward.to.line", farbe: Color(red: 0.90, green: 0.62, blue: 0.24)),
        Erhebungsart(id: "punkt", name: "Punktzählung",
                     text: "So werden Vögel gezählt: ein Standort, zehn Minuten, alles was man sieht und hört. Gezählt wird die höchste Zahl, die gleichzeitig da ist.",
                     anleitung: ["Stell dich an einen Punkt mit freier Sicht und bleib dort stehen.",
                                 "Zähle alles, was du siehst und hörst, auch über dir.",
                                 "Von jeder Art nur die höchste gleichzeitige Zahl eintragen.",
                                 "Am frühen Morgen bei Windstille hörst du am meisten."],
                     minuten: 10, symbol: "mappin.and.ellipse", farbe: Color(red: 0.38, green: 0.62, blue: 0.80)),
        Erhebungsart(id: "kescher", name: "Kescherrunde",
                     text: "Mit dem Streifnetz durch die Wiese oder mit dem Küchensieb durch den Teichrand. In fünfzehn Minuten findet man mehr Arten als in einer Stunde Hinsehen.",
                     anleitung: ["Zwanzig Mal durch die Vegetation streifen, dann ins Glas schauen.",
                                 "Alles bestimmen, fotografieren und sofort wieder freilassen.",
                                 "Am Teich nur am Rand keschern und den Grund nicht aufwühlen.",
                                 "Tiere nie in der Sonne im Glas lassen."],
                     minuten: 15, symbol: "circle.grid.cross.fill", farbe: Color(red: 0.32, green: 0.66, blue: 0.58)),
        Erhebungsart(id: "leuchten", name: "Leuchtnacht",
                     text: "Eine Lampe an einem weißen Tuch zieht Nachtfalter an. Eine Stunde reicht, danach wird das Licht ausgemacht, damit die Tiere weiterfliegen.",
                     anleitung: ["Weißes Tuch aufhängen und eine Lampe dahinter oder davor stellen.",
                                 "Eine Stunde beobachten, fotografieren, nichts einsammeln.",
                                 "Warme, windstille und mondlose Nächte bringen am meisten.",
                                 "Danach Licht aus. Ein Dauerlicht schadet mehr als es bringt."],
                     minuten: 60, symbol: "lightbulb.fill", farbe: Color(red: 0.56, green: 0.48, blue: 0.80)),
        Erhebungsart(id: "totholz", name: "Steine und Totholz",
                     text: "Unter Steinen, Brettern und Totholz lebt die halbe Tierwelt. Wichtig ist, alles genau so zurückzulegen, wie es lag.",
                     anleitung: ["Zehn Objekte umdrehen, jedes einzeln anschauen.",
                                 "Alles fotografieren, nichts mitnehmen.",
                                 "Jedes Objekt exakt zurücklegen, sonst zerstört man den Lebensraum.",
                                 "Feuchte Tage nach Regen sind am besten."],
                     minuten: 15, symbol: "square.stack.3d.down.right.fill", farbe: Color(red: 0.62, green: 0.48, blue: 0.34)),
        Erhebungsart(id: "futterhaus", name: "Zählstunde am Futterhaus",
                     text: "Im Winter die verlässlichste Methode: eine Futterstelle, fünfzehn Minuten, und von jeder Art die höchste gleichzeitige Zahl.",
                     anleitung: ["Immer derselbe Platz, immer dieselbe Uhrzeit.",
                                 "Von jeder Art nur die höchste Zahl eintragen, die gleichzeitig da ist.",
                                 "Futterstelle sauber halten, sonst überträgt man Krankheiten.",
                                 "Auch Greifvögel notieren, die dort jagen."],
                     minuten: 15, symbol: "house.fill", farbe: Color(red: 0.46, green: 0.58, blue: 0.74)),
    ]
}

/// Ein Durchgang: läuft, bis man ihn beendet. Die Funde währenddessen gehören dazu.
@Model
final class Erhebungslauf {
    @Attribute(.unique) var kennung: String
    var artID: String
    var start: Date
    var ende: Date?
    var kachel: String?

    init(artID: String, kachel: String?) {
        self.kennung = "erhebung:" + UUID().uuidString
        self.artID = artID
        self.start = Date()
        self.ende = nil
        self.kachel = kachel
    }

    var art: Erhebungsart? { Erhebungsart.nach(artID) }

    /// Wie lange noch, in Sekunden. Kann negativ werden, dann ist die Zeit um.
    func restSekunden(_ jetzt: Date = Date()) -> Int {
        let dauer = Double((art?.minuten ?? 15) * 60)
        return Int(dauer - jetzt.timeIntervalSince(start))
    }

    /// Ein Lauf, der noch offen ist. Alles, was älter als vier Stunden ist, zählt als vergessen.
    static func laufend(_ laeufe: [Erhebungslauf], jetzt: Date = Date()) -> Erhebungslauf? {
        laeufe.first { $0.ende == nil && jetzt.timeIntervalSince($0.start) < 4 * 3600 }
    }

    /// Die Funde dieses Durchgangs.
    func funde(_ sichtungen: [Sichtung]) -> [Sichtung] {
        sichtungen.filter { $0.eventID == kennung }
    }

    /// EP für einen Durchgang: Grundbetrag plus Betrag je Art. Methoden, die länger dauern,
    /// bringen mehr, weil man auch länger draußen ist.
    static func belohnung(art: Erhebungsart, arten: Int) -> (ep: Int, wm: Int) {
        let ep = 20 + art.minuten + 25 * arten
        return (ep, Belohnungen.wildmark(fuer: ep))
    }
}
