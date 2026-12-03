import UIKit
import Vision
import ImageIO

/// Ein Vorschlag der Fotoerkennung.
struct Vorschlag: Identifiable, Hashable {
    let id = UUID()
    let taxon: Taxon
    let sicherheit: Double
    let quelle: String
    let haustier: Bool
}

struct ErkennungsErgebnis {
    var vorschlaege: [Vorschlag]
    /// Rohe Bezeichnungen von Apple Vision mit Sicherheit (zur Kontrolle in der App).
    var rohLabels: [(String, Double)]
    /// Der Vorschlag, der vorausgewählt wird: die tiefste Rangstufe mit genug Sicherheit.
    var bester: Vorschlag?
}

/// Erste, grobe Erkennung mit der in iOS eingebauten Bildklassifikation (kostenlos, offline).
/// Sie erkennt meist nur Tiergruppen (Vogel, Käfer, Hirsch …). BioCLIP für Arten kommt als nächster Schritt.
final class AppleVisionErkenner {
    static let schwelle = 0.4

    func erkenne(_ bild: UIImage) async -> ErkennungsErgebnis {
        guard let cg = bild.cgImage else { return ErkennungsErgebnis(vorschlaege: [], rohLabels: [], bester: nil) }
        let orientierung = CGImagePropertyOrientation(bild.imageOrientation)
        return await withCheckedContinuation { fortsetzung in
            DispatchQueue.global(qos: .userInitiated).async {
                let anfrage = VNClassifyImageRequest()
                let handler = VNImageRequestHandler(cgImage: cg, orientation: orientierung, options: [:])
                do {
                    try handler.perform([anfrage])
                } catch {
                    fortsetzung.resume(returning: ErkennungsErgebnis(vorschlaege: [], rohLabels: [], bester: nil))
                    return
                }
                let beobachtungen = (anfrage.results as? [VNClassificationObservation]) ?? []
                let sortiert = beobachtungen
                    .filter { $0.confidence >= 0.05 }
                    .sorted { $0.confidence > $1.confidence }
                let roh = sortiert.prefix(8).map { ($0.identifier, Double($0.confidence)) }

                var gesehen = Set<String>()
                var vorschlaege: [Vorschlag] = []
                for b in sortiert where Double(b.confidence) >= 0.1 {
                    guard let eintrag = Taxonomie.visionLabels[b.identifier] else { continue }
                    guard !gesehen.contains(eintrag.taxon.wissenschaftlich) else { continue }
                    gesehen.insert(eintrag.taxon.wissenschaftlich)
                    vorschlaege.append(Vorschlag(taxon: eintrag.taxon,
                                                 sicherheit: Double(b.confidence),
                                                 quelle: "Apple Vision (\(b.identifier))",
                                                 haustier: eintrag.haustier))
                }
                let sicher = vorschlaege.filter { $0.sicherheit >= Self.schwelle }
                let bester = sicher.max { a, b in
                    a.taxon.rang.tiefe == b.taxon.rang.tiefe ? a.sicherheit < b.sicherheit : a.taxon.rang.tiefe < b.taxon.rang.tiefe
                } ?? vorschlaege.first
                fortsetzung.resume(returning: ErkennungsErgebnis(vorschlaege: Array(vorschlaege.prefix(6)),
                                                                 rohLabels: roh,
                                                                 bester: bester))
            }
        }
    }
}

extension CGImagePropertyOrientation {
    init(_ o: UIImage.Orientation) {
        switch o {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
