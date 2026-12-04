import Foundation
import SwiftData

/// Der Spielstand neben den Sichtungen: WildMark, Fundstücke, Designs, Meilensteine.
/// Die Felder heißen aus Altlastgründen noch `marken`; gemeint ist die WildMark.
/// Es gibt genau einen Datensatz; `laden(_:)` legt ihn beim ersten Start an.
@Model
final class Spieler {
    var marken: Int
    var ausgegebeneMarken: Int
    /// Kennungen gefundener Fundstücke (siehe `Fundstueck`).
    var fundstuecke: [String]
    /// Gekaufte Designs und Lexikon-Extras (siehe `Werkstatt`).
    var gekauft: [String]
    var albumrahmen: String
    var kartenstil: String
    var einstiegGesehen: Bool
    var toeneAn: Bool
    var haptikAn: Bool
    /// Meilensteine mit Datum, neueste zuerst angezeigt.
    var meilensteine: [String]
    var meilensteinDaten: [Date]

    init() {
        marken = 0
        ausgegebeneMarken = 0
        fundstuecke = []
        gekauft = []
        albumrahmen = "schlicht"
        kartenstil = "spiel"
        einstiegGesehen = false
        toeneAn = true
        haptikAn = true
        meilensteine = []
        meilensteinDaten = []
    }

    static func laden(_ kontext: ModelContext) -> Spieler {
        if let da = try? kontext.fetch(FetchDescriptor<Spieler>()), let erster = da.first {
            return erster
        }
        let neu = Spieler()
        kontext.insert(neu)
        try? kontext.save()
        return neu
    }

    func merke(_ text: String, _ datum: Date = Date()) {
        guard !meilensteine.contains(text) else { return }
        meilensteine.append(text)
        meilensteinDaten.append(datum)
    }

    var meilensteinListe: [(text: String, datum: Date)] {
        zip(meilensteine, meilensteinDaten).map { (text: $0, datum: $1) }.reversed()
    }

    func hat(_ kennung: String) -> Bool { gekauft.contains(kennung) }
}
