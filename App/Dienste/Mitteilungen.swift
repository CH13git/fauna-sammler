import Foundation
import UserNotifications

/// Lokale Mitteilungen für selbst angelegte Erinnerungen. Die App fragt die Erlaubnis erst,
/// wenn man die erste Erinnerung anlegt, und schickt nie etwas von sich aus.
enum Mitteilungen {
    static func erlaubnis() async -> Bool {
        let mitte = UNUserNotificationCenter.current()
        let stand = await mitte.notificationSettings()
        switch stand.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .denied: return false
        default:
            return (try? await mitte.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    static func abgelehnt() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Plant eine Erinnerung. Nimmt nur Werte, damit nichts aus der Datenbank über Threads wandert.
    static func plane(kennung: String, titel: String, text: String, zeitpunkt: Date,
                      art: Erinnerung.Wiederholung) async {
        loesche(kennung)
        guard await erlaubnis() else { return }
        let inhalt = UNMutableNotificationContent()
        inhalt.title = titel
        inhalt.body = text.isEmpty ? "Zeit für eine Runde Fauna-Sammler." : text
        inhalt.sound = .default

        let cal = Calendar.current
        let z = cal.dateComponents([.year, .month, .day, .hour, .minute, .weekday], from: zeitpunkt)
        var teile = DateComponents()
        teile.hour = z.hour
        teile.minute = z.minute
        var wiederholt = true
        switch art {
        case .einmal:
            teile = cal.dateComponents([.year, .month, .day, .hour, .minute], from: zeitpunkt)
            wiederholt = false
        case .taeglich:
            break
        case .wochentag:
            teile.weekday = z.weekday
        case .monatlich:
            teile.day = z.day
        }
        let ausloeser = UNCalendarNotificationTrigger(dateMatching: teile, repeats: wiederholt)
        let anfrage = UNNotificationRequest(identifier: kennung, content: inhalt, trigger: ausloeser)
        try? await UNUserNotificationCenter.current().add(anfrage)
    }

    static func loesche(_ kennung: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [kennung])
    }
}
