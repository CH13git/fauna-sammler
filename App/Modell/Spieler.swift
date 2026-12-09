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
    /// Forscher-Avatar (siehe `Ausstattung`). Mit Vorgabewerten, damit alte Spielstände weiterlaufen.
    var avatarKopf: String = "kopf-keiner"
    var avatarKoerper: String = "koerper-shirt"
    var avatarHand: String = "hand-keine"
    var avatarHintergrund: String = "grund-wiese"
    /// Arten, die man nur im Kampf gewonnen hat: die Begegnungskarten im Sammelheft.
    var begegnungen: [String] = []
    /// Gemeisterte Verwechslungspaare (siehe `Verwechslung`).
    var gelernt: [String] = []
    var trainingRunden: Int = 0
    var trainingBeste: Int = 0
    /// Verdiente Glanzkarten voller Sammelserien (siehe `Serie`).
    var glanzkarten: [String] = []
    /// Wissenschaftlicher Name des Begleittiers, leer heißt keiner (siehe `Begleiter`).
    var begleiter: String = ""
    /// Besiegte Figuren, einmal pro Sieg eingetragen (siehe `Gegnerfigur`).
    var siegeIDs: [String] = []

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
        avatarKopf = Ausstattung.standard(.kopf)
        avatarKoerper = Ausstattung.standard(.koerper)
        avatarHand = Ausstattung.standard(.hand)
        avatarHintergrund = Ausstattung.standard(.hintergrund)
    }

    /// Setzt ein Ausstattungsstück, wenn es gekauft (oder kostenlos) ist.
    func trage(_ stueck: Ausstattung) {
        guard stueck.preis == 0 || hat(stueck.id) else { return }
        switch stueck.platz {
        case .kopf: avatarKopf = stueck.id
        case .koerper: avatarKoerper = stueck.id
        case .hand: avatarHand = stueck.id
        case .hintergrund: avatarHintergrund = stueck.id
        }
    }

    func traegt(_ platz: Ausstattung.Platz) -> String {
        switch platz {
        case .kopf: return avatarKopf
        case .koerper: return avatarKoerper
        case .hand: return avatarHand
        case .hintergrund: return avatarHintergrund
        }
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
