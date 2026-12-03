import Foundation
import SwiftData

/// EP, die nicht an einer einzelnen Sichtung hängen (z. B. Wochenaufgaben, vollständige Entwicklungskette).
@Model
final class Bonus {
    /// Eindeutiger Schlüssel, damit eine Belohnung nur einmal abgeholt werden kann (z. B. "woche-2026-49-1").
    @Attribute(.unique) var kennung: String
    var grund: String
    var ep: Int
    var datum: Date

    init(kennung: String, grund: String, ep: Int, datum: Date = Date()) {
        self.kennung = kennung
        self.grund = grund
        self.ep = ep
        self.datum = datum
    }
}
