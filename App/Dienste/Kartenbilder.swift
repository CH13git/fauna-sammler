import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision

/// Macht aus dem Beispielfoto einer Art ein Comic-Bild für die Sammelkarte.
///
/// Gezeichnete Bilder für knapp 4000 Arten gibt es nicht und kosten Geld. Darum rechnet die App
/// sie sich selbst: Vision schneidet das Tier aus dem Foto frei, Core Image macht daraus eine
/// Comic-Zeichnung mit wenigen Farbflächen. Dadurch sehen alle Karten gleich aus, egal wie
/// verschieden die Fotos sind. Das Ergebnis liegt danach auf der Platte, also nur einmal Rechnen
/// und nur einmal Laden pro Art.
///
/// Aus demselben Freischnitt entsteht der **Schatten** für noch nicht gefundene Arten.
enum Kartenbilder {
    enum Art: String {
        case comic, schatten
    }

    private static let ci = CIContext(options: [.useSoftwareRenderer: false])
    private static let speicher = NSCache<NSString, UIImage>()
    /// Höchstens zwei Bilder gleichzeitig rechnen, damit das Blättern flüssig bleibt.
    private static let bremse = Bremse(anzahl: 2)

    private static var ordner: URL {
        let u = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Kartenbilder", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    private static func datei(_ key: Int, _ art: Art) -> URL {
        ordner.appendingPathComponent("\(key)-\(art.rawValue).png")
    }

    /// Sofort verfügbares Bild aus dem Zwischenspeicher oder von der Platte, ohne Netz.
    static func vorhanden(_ key: Int, _ art: Art) -> UIImage? {
        let schluessel = "\(key)-\(art.rawValue)" as NSString
        if let b = speicher.object(forKey: schluessel) { return b }
        guard let d = try? Data(contentsOf: datei(key, art)), let b = UIImage(data: d) else { return nil }
        speicher.setObject(b, forKey: schluessel)
        return b
    }

    /// Holt das Bild und rechnet es bei Bedarf. Braucht beim ersten Mal Netz.
    static func bild(fuer eintrag: ArtEintrag, art: Art) async -> UIImage? {
        if let b = vorhanden(eintrag.key, art) { return b }
        guard let roh = eintrag.bild, let url = URL(string: roh.url) else { return nil }
        await bremse.betrete()
        defer { Task { await bremse.verlasse() } }
        if let b = vorhanden(eintrag.key, art) { return b }
        guard let daten = try? await URLSession.shared.data(from: url).0,
              let foto = UIImage(data: daten) else { return nil }
        let fertig = await rechne(foto, key: eintrag.key)
        return art == .comic ? fertig.comic : fertig.schatten
    }

    // MARK: Rechnen

    private static func rechne(_ foto: UIImage, key: Int) async -> (comic: UIImage?, schatten: UIImage?) {
        let klein = verkleinere(foto, auf: 600)
        guard let quelle = CIImage(image: klein) else { return (nil, nil) }

        let maske = freischnitt(klein)
        let gezeichnet = zeichne(quelle)

        // Comic: freigeschnittenes Tier, sonst das ganze gezeichnete Bild.
        var comic: UIImage?
        if let maske {
            comic = bildAus(maskiere(gezeichnet, maske: maske), groesse: quelle.extent)
        } else {
            comic = bildAus(gezeichnet, groesse: quelle.extent)
        }

        // Schatten: dieselbe Form, nur dunkel gefüllt.
        var schatten: UIImage?
        if let maske {
            let dunkel = CIImage(color: CIColor(red: 0.10, green: 0.11, blue: 0.13))
                .cropped(to: quelle.extent)
            schatten = bildAus(maskiere(dunkel, maske: maske), groesse: quelle.extent)
        } else if let c = comic {
            schatten = abgedunkelt(c)
        }

        if let c = comic, let d = c.pngData() {
            try? d.write(to: datei(key, .comic))
            speicher.setObject(c, forKey: "\(key)-comic" as NSString)
        }
        if let s = schatten, let d = s.pngData() {
            try? d.write(to: datei(key, .schatten))
            speicher.setObject(s, forKey: "\(key)-schatten" as NSString)
        }
        return (comic, schatten)
    }

    /// Comic-Look: Kanten betonen und die Farben auf wenige Flächen zusammenfassen.
    private static func zeichne(_ bild: CIImage) -> CIImage {
        var b = bild
        let satter = CIFilter.colorControls()
        satter.inputImage = b
        satter.saturation = 1.45
        satter.contrast = 1.15
        b = satter.outputImage ?? b

        let flaechen = CIFilter.colorPosterize()
        flaechen.inputImage = b
        flaechen.levels = 7
        b = flaechen.outputImage ?? b

        let comic = CIFilter.comicEffect()
        comic.inputImage = b
        let gezeichnet = comic.outputImage ?? b

        // Comic-Filter allein wird grau; darum halb mit den Farbflächen mischen.
        let mischen = CIFilter.multiplyBlendMode()
        mischen.inputImage = gezeichnet
        mischen.backgroundImage = b
        return mischen.outputImage ?? gezeichnet
    }

    /// Schneidet das Tier mit Vision frei (iOS 17). Gibt nil, wenn kein Motiv gefunden wird.
    private static func freischnitt(_ bild: UIImage) -> CIImage? {
        guard let cg = bild.cgImage else { return nil }
        let anfrage = VNGenerateForegroundInstanceMaskRequest()
        let leser = VNImageRequestHandler(cgImage: cg, options: [:])
        do {
            try leser.perform([anfrage])
            guard let ergebnis = anfrage.results?.first, !ergebnis.allInstances.isEmpty else { return nil }
            let puffer = try ergebnis.generateScaledMaskForImage(forInstances: ergebnis.allInstances,
                                                                 from: leser)
            return CIImage(cvPixelBuffer: puffer)
        } catch {
            return nil
        }
    }

    private static func maskiere(_ bild: CIImage, maske: CIImage) -> CIImage {
        let passend = maske.transformed(by: CGAffineTransform(
            scaleX: bild.extent.width / max(maske.extent.width, 1),
            y: bild.extent.height / max(maske.extent.height, 1)))
        let filter = CIFilter.blendWithMask()
        filter.inputImage = bild
        filter.maskImage = passend
        filter.backgroundImage = CIImage.empty()
        return filter.outputImage ?? bild
    }

    private static func abgedunkelt(_ bild: UIImage) -> UIImage? {
        guard let quelle = CIImage(image: bild) else { return nil }
        let f = CIFilter.colorControls()
        f.inputImage = quelle
        f.brightness = -0.75
        f.saturation = 0
        f.contrast = 0.4
        guard let aus = f.outputImage else { return nil }
        return bildAus(aus, groesse: quelle.extent)
    }

    private static func bildAus(_ bild: CIImage, groesse: CGRect) -> UIImage? {
        guard let cg = ci.createCGImage(bild, from: groesse) else { return nil }
        return UIImage(cgImage: cg)
    }

    private static func verkleinere(_ bild: UIImage, auf kante: CGFloat) -> UIImage {
        let gross = max(bild.size.width, bild.size.height)
        guard gross > kante else { return bild }
        let faktor = kante / gross
        let neu = CGSize(width: bild.size.width * faktor, height: bild.size.height * faktor)
        let zeichner = UIGraphicsImageRenderer(size: neu)
        return zeichner.image { _ in bild.draw(in: CGRect(origin: .zero, size: neu)) }
    }

    /// Lässt im Hintergrund die Bilder für eine Liste von Arten rechnen, in der Reihenfolge der Liste.
    static func vorbereiten(_ eintraege: [ArtEintrag]) {
        Task.detached(priority: .utility) {
            for e in eintraege where vorhanden(e.key, .comic) == nil {
                _ = await bild(fuer: e, art: .comic)
            }
        }
    }
}

/// Einfache Zählsperre, damit nicht hunderte Bilder gleichzeitig gerechnet werden.
actor Bremse {
    private let anzahl: Int
    private var laufend = 0
    private var warteschlange: [CheckedContinuation<Void, Never>] = []

    init(anzahl: Int) { self.anzahl = anzahl }

    func betrete() async {
        if laufend < anzahl {
            laufend += 1
            return
        }
        await withCheckedContinuation { weiter in
            warteschlange.append(weiter)
        }
    }

    func verlasse() {
        if let naechster = warteschlange.first {
            warteschlange.removeFirst()
            naechster.resume()
        } else {
            laufend = max(laufend - 1, 0)
        }
    }
}
