import AudioToolbox
import UIKit

/// Töne und Vibration. Nutzt die in iOS eingebauten Klänge, damit die App keine Audiodateien braucht.
enum Klang {
    enum Art {
        case treffer        // Sichtung gespeichert
        case neueArt        // Art zum ersten Mal
        case levelAuf
        case fundstueck
        case schlag         // Treffer im Kampf
        case sieg
        case niederlage
        case tippen

        var systemKlang: SystemSoundID {
            switch self {
            case .treffer: return 1103      // Tink
            case .neueArt: return 1025      // Fanfare-artig
            case .levelAuf: return 1025
            case .fundstueck: return 1013
            case .schlag: return 1104
            case .sieg: return 1025
            case .niederlage: return 1053
            case .tippen: return 1104
            }
        }
    }

    static var toeneAn = true
    static var haptikAn = true

    private static let leicht = UIImpactFeedbackGenerator(style: .light)
    private static let mittel = UIImpactFeedbackGenerator(style: .medium)
    private static let schwer = UIImpactFeedbackGenerator(style: .heavy)
    private static let hinweis = UINotificationFeedbackGenerator()

    static func spiele(_ art: Art) {
        if toeneAn { AudioServicesPlaySystemSound(art.systemKlang) }
        guard haptikAn else { return }
        switch art {
        case .tippen: leicht.impactOccurred()
        case .treffer, .schlag: mittel.impactOccurred()
        case .fundstueck: schwer.impactOccurred()
        case .neueArt, .levelAuf, .sieg: hinweis.notificationOccurred(.success)
        case .niederlage: hinweis.notificationOccurred(.error)
        }
    }

    /// Nur Vibration, ohne Ton (z. B. beim Weiterblättern im Fragenschlüssel).
    static func tippen() {
        guard haptikAn else { return }
        leicht.impactOccurred()
    }

    static func uebernehme(_ spieler: Spieler) {
        toeneAn = spieler.toeneAn
        haptikAn = spieler.haptikAn
    }
}
