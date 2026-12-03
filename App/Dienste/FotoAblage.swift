import UIKit
import ImageIO
import CoreLocation

/// Speichert Fotos im App-Ordner (Dokumente/Fotos). Fotos verlassen das iPhone nicht.
enum FotoAblage {
    static var ordner: URL {
        let u = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Fotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    private static let cache = NSCache<NSString, UIImage>()

    static func speichere(_ bild: UIImage, name: String) -> String? {
        guard let daten = bild.jpegData(compressionQuality: 0.85) else { return nil }
        let datei = name + ".jpg"
        do {
            try daten.write(to: ordner.appendingPathComponent(datei), options: .atomic)
            return datei
        } catch {
            return nil
        }
    }

    static func lade(_ datei: String?) -> UIImage? {
        guard let datei else { return nil }
        return UIImage(contentsOfFile: ordner.appendingPathComponent(datei).path)
    }

    static func vorschau(_ datei: String?) -> UIImage? {
        guard let datei else { return nil }
        if let b = cache.object(forKey: datei as NSString) { return b }
        guard let voll = lade(datei),
              let klein = voll.preparingThumbnail(of: CGSize(width: 160, height: 160)) else { return nil }
        cache.setObject(klein, forKey: datei as NSString)
        return klein
    }

    static func loesche(_ datei: String?) {
        guard let datei else { return }
        cache.removeObject(forKey: datei as NSString)
        try? FileManager.default.removeItem(at: ordner.appendingPathComponent(datei))
    }

    /// Liest Aufnahmezeit und GPS-Position aus den Bilddaten eines importierten Fotos.
    static func metadaten(aus daten: Data) -> (zeit: Date?, ort: CLLocation?) {
        guard let quelle = CGImageSourceCreateWithData(daten as CFData, nil),
              let eig = CGImageSourceCopyPropertiesAtIndex(quelle, 0, nil) as? [CFString: Any] else {
            return (nil, nil)
        }
        var zeit: Date?
        if let exif = eig[kCGImagePropertyExifDictionary] as? [CFString: Any],
           let text = exif[kCGImagePropertyExifDateTimeOriginal] as? String {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "yyyy:MM:dd HH:mm:ss"
            zeit = f.date(from: text)
        }
        var ort: CLLocation?
        if let gps = eig[kCGImagePropertyGPSDictionary] as? [CFString: Any],
           var breite = gps[kCGImagePropertyGPSLatitude] as? Double,
           var laenge = gps[kCGImagePropertyGPSLongitude] as? Double {
            if (gps[kCGImagePropertyGPSLatitudeRef] as? String) == "S" { breite = -breite }
            if (gps[kCGImagePropertyGPSLongitudeRef] as? String) == "W" { laenge = -laenge }
            ort = CLLocation(latitude: breite, longitude: laenge)
        }
        return (zeit, ort)
    }
}
