import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision

/// Bewertet ein Tierfoto mit einem bis drei Sternen. Gemessen wird, was auch wissenschaftlich
/// zählt: ist das Bild scharf, und ist das Tier groß genug im Bild, um Merkmale zu erkennen.
/// Nichts davon geht ins Internet, alles rechnet das Telefon selbst.
enum Fotobewertung {
    struct Ergebnis {
        let sterne: Int
        /// 0 bis 1, Maß für die Kantenschärfe.
        let schaerfe: Double
        /// Anteil des Bildes, den das Tier einnimmt (0 bis 1).
        let anteil: Double

        var text: String {
            switch sterne {
            case 3: return "Sehr gutes Belegfoto: scharf und das Tier groß im Bild."
            case 2: return "Gutes Belegfoto. Näher dran oder ruhiger halten gibt den dritten Stern."
            default: return "Als Beleg knapp. Näher ran und das Tier mittig halten."
            }
        }

        var bonus: Double {
            switch sterne {
            case 3: return 0.25
            case 2: return 0.10
            default: return 0
            }
        }
    }

    private static let ci = CIContext(options: [.useSoftwareRenderer: false])

    static func bewerte(_ bild: UIImage) async -> Ergebnis {
        let klein = verkleinere(bild, auf: 800)
        let schaerfe = schaerfewert(klein)
        let anteil = tieranteil(klein)

        var punkte = 0
        if schaerfe > 0.055 { punkte += 1 }
        if schaerfe > 0.110 { punkte += 1 }
        if anteil > 0.08 { punkte += 1 }
        if anteil > 0.22 { punkte += 1 }
        let sterne = punkte <= 1 ? 1 : (punkte <= 2 ? 2 : 3)
        return Ergebnis(sterne: sterne, schaerfe: schaerfe, anteil: anteil)
    }

    /// Kantenenergie als Maß für Schärfe: ein unscharfes Bild hat kaum Kanten.
    private static func schaerfewert(_ bild: UIImage) -> Double {
        guard let quelle = CIImage(image: bild) else { return 0 }
        let grau = CIFilter.photoEffectMono()
        grau.inputImage = quelle
        guard let s = grau.outputImage else { return 0 }
        let kanten = CIFilter.convolution3X3()
        kanten.inputImage = s
        kanten.weights = CIVector(values: [0, -1, 0, -1, 4, -1, 0, -1, 0], count: 9)
        kanten.bias = 0
        guard let k = kanten.outputImage?.cropped(to: s.extent) else { return 0 }
        return mittelwert(k)
    }

    /// Anteil der Fläche, die Vision als Motiv erkennt.
    private static func tieranteil(_ bild: UIImage) -> Double {
        guard let cg = bild.cgImage else { return 0 }
        let anfrage = VNGenerateForegroundInstanceMaskRequest()
        let leser = VNImageRequestHandler(cgImage: cg, options: [:])
        guard (try? leser.perform([anfrage])) != nil,
              let ergebnis = anfrage.results?.first, !ergebnis.allInstances.isEmpty,
              let puffer = try? ergebnis.generateScaledMaskForImage(forInstances: ergebnis.allInstances,
                                                                    from: leser)
        else { return 0 }
        return mittelwert(CIImage(cvPixelBuffer: puffer))
    }

    /// Mittlere Helligkeit eines Bildes (0 bis 1).
    private static func mittelwert(_ bild: CIImage) -> Double {
        let f = CIFilter.areaAverage()
        f.inputImage = bild
        f.extent = bild.extent
        guard let aus = f.outputImage else { return 0 }
        var werte = [UInt8](repeating: 0, count: 4)
        ci.render(aus, toBitmap: &werte, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                  format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        let hell = (Double(werte[0]) + Double(werte[1]) + Double(werte[2])) / (3 * 255)
        return hell
    }

    private static func verkleinere(_ bild: UIImage, auf kante: CGFloat) -> UIImage {
        let gross = max(bild.size.width, bild.size.height)
        guard gross > kante else { return bild }
        let faktor = kante / gross
        let neu = CGSize(width: bild.size.width * faktor, height: bild.size.height * faktor)
        let zeichner = UIGraphicsImageRenderer(size: neu)
        return zeichner.image { _ in bild.draw(in: CGRect(origin: .zero, size: neu)) }
    }
}
