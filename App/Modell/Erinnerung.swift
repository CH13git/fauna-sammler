import Foundation
import SwiftData

/// Erinnerungen, die **du selbst** anlegst. Die App schickt von sich aus nie etwas.
/// Jede Erinnerung ist eine lokale Mitteilung auf dem Gerät, kein Push aus dem Netz.
@Model
final class Erinnerung {
    @Attribute(.unique) var kennung: String
    var titel: String
    var text: String
    /// Uhrzeit (Stunde/Minute) und bei einmaligen Erinnerungen auch das Datum.
    var zeitpunkt: Date
    /// "einmal", "taeglich", "wochentag" oder "monatlich"
    var wiederholung: String
    var aktiv: Bool

    init(titel: String, text: String = "", zeitpunkt: Date, wiederholung: Wiederholung) {
        self.kennung = UUID().uuidString
        self.titel = titel
        self.text = text
        self.zeitpunkt = zeitpunkt
        self.wiederholung = wiederholung.rawValue
        self.aktiv = true
    }

    enum Wiederholung: String, CaseIterable, Identifiable {
        case einmal, taeglich, wochentag, monatlich
        var id: String { rawValue }

        var name: String {
            switch self {
            case .einmal: return "Einmal"
            case .taeglich: return "Jeden Tag"
            case .wochentag: return "Jede Woche"
            case .monatlich: return "Jeden Monat"
            }
        }
    }

    var art: Wiederholung { Wiederholung(rawValue: wiederholung) ?? .einmal }

    var beschreibung: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        switch art {
        case .einmal:
            f.dateFormat = "d. MMMM, HH:mm"
            return "Einmal am \(f.string(from: zeitpunkt)) Uhr"
        case .taeglich:
            f.dateFormat = "HH:mm"
            return "Jeden Tag um \(f.string(from: zeitpunkt)) Uhr"
        case .wochentag:
            f.dateFormat = "EEEE, HH:mm"
            return "Jeden \(f.string(from: zeitpunkt)) Uhr"
        case .monatlich:
            f.dateFormat = "d., HH:mm"
            return "Jeden Monat am \(f.string(from: zeitpunkt)) Uhr"
        }
    }

    /// Vorschläge, die man mit einem Tippen anlegen kann. Nichts davon ist voreingestellt.
    struct Vorlage: Identifiable {
        let id: String
        let titel: String
        let text: String
        let wiederholung: Wiederholung
        let stunde: Int
        let minute: Int
        let symbol: String
    }

    static let vorlagen: [Vorlage] = [
        Vorlage(id: "abendrunde", titel: "Abendrunde", text: "Dämmerung ist die beste Zeit für Säugetiere und Nachtfalter.",
                wiederholung: .taeglich, stunde: 19, minute: 0, symbol: "moon.stars"),
        Vorlage(id: "wochenaufgaben", titel: "Neue Wochenaufgaben", text: "Montags gibt es drei neue Aufgaben.",
                wiederholung: .wochentag, stunde: 9, minute: 0, symbol: "checklist"),
        Vorlage(id: "revier", titel: "Mein Revier zählen", text: "Denselben Ort jeden Monat zu zählen macht die Daten wertvoll.",
                wiederholung: .monatlich, stunde: 10, minute: 0, symbol: "map"),
        Vorlage(id: "regen", titel: "Amphibien bei Regen", text: "Milde, regnerische Abende im Frühjahr: Krötenwanderung.",
                wiederholung: .taeglich, stunde: 20, minute: 30, symbol: "drop"),
    ]
}
