import UIKit

/// Verbindet beide Erkenner: BioCLIP für die Bestimmung (wenn eingebaut), Apple Vision für die
/// Vorprüfung (Haustier? überhaupt ein Tier?).
enum Erkennung {
    static var bioclipVerfuegbar: Bool { Bundle.main.url(forResource: "BioCLIPBild", withExtension: "mlmodelc") != nil }

    static func erkenne(_ bild: UIImage) async -> ErkennungsErgebnis {
        let vision = await AppleVisionErkenner().erkenne(bild)
        let bio: [Vorschlag] = await withCheckedContinuation { fortsetzung in
            DispatchQueue.global(qos: .userInitiated).async {
                fortsetzung.resume(returning: BioCLIPErkenner.geteilt?.erkenne(bild) ?? [])
            }
        }
        guard !bio.isEmpty else { return vision }

        // Haustier mit hoher Sicherheit laut Apple Vision: dann diesen Vorschlag nehmen.
        if let v = vision.bester, v.haustier, v.sicherheit >= 0.6 {
            return ErkennungsErgebnis(vorschlaege: [v] + bio, rohLabels: vision.rohLabels, bester: v)
        }

        // Tiefste Stufe, die sicher genug ist; sonst die gröbste (Klasse).
        let sicher = bio.filter { $0.sicherheit >= BioCLIPErkenner.schwelle }
        let bester = sicher.max { $0.taxon.rang.tiefe < $1.taxon.rang.tiefe } ?? bio.last
        let sortiert = bio.sorted {
            $0.taxon.rang.tiefe == $1.taxon.rang.tiefe ? $0.sicherheit > $1.sicherheit : $0.taxon.rang.tiefe > $1.taxon.rang.tiefe
        }
        return ErkennungsErgebnis(vorschlaege: sortiert, rohLabels: vision.rohLabels, bester: bester)
    }
}
