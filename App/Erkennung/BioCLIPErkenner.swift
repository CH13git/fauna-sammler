import UIKit
import CoreML
import Vision
import Accelerate

/// Artbestimmung mit BioCLIP (imageomics/bioclip, MIT-Lizenz), offline auf dem iPhone.
/// Das Foto wird in 512 Zahlen übersetzt und mit vorberechneten Vektoren aller Arten verglichen,
/// die in Deutschland laut GBIF am häufigsten gefunden wurden. Die Dateien kommen beim Bauen aus dem
/// GitHub-Release "bioclip-v1"; fehlen sie, gibt es diesen Erkenner nicht (init liefert nil).
final class BioCLIPErkenner {
    struct Art: Decodable {
        let key: Int
        let art: String
        let reich: String
        let stamm: String
        let klasse: String
        let ordnung: String
        let familie: String
        let gattung: String
        let deutsch: String?

        enum CodingKeys: String, CodingKey {
            case key, art, deutsch
            case reich = "kingdom", stamm = "phylum", klasse = "class", ordnung = "order"
            case familie = "family", gattung = "genus"
        }
    }

    private struct Meta: Decodable {
        let dimension: Int
        let logit_scale: Double
        let arten: [Art]
    }

    /// Ab dieser Sicherheit gilt eine Stufe als sicher (aus dem Konzept: 70 %).
    static let schwelle = 0.7

    static let geteilt: BioCLIPErkenner? = BioCLIPErkenner()

    private let modell: VNCoreMLModel
    private let arten: [Art]
    private let dimension: Int
    private let skala: Float
    private let einbettungen: [Float]

    var anzahlArten: Int { arten.count }

    private init?() {
        guard let mu = Bundle.main.url(forResource: "BioCLIPBild", withExtension: "mlmodelc"),
              let ju = Bundle.main.url(forResource: "arten", withExtension: "json"),
              let bu = Bundle.main.url(forResource: "arten_einbettungen", withExtension: "bin") else { return nil }
        do {
            let cfg = MLModelConfiguration()
            cfg.computeUnits = .all
            modell = try VNCoreMLModel(for: MLModel(contentsOf: mu, configuration: cfg))
            let meta = try JSONDecoder().decode(Meta.self, from: Data(contentsOf: ju))
            arten = meta.arten
            dimension = meta.dimension
            skala = Float(meta.logit_scale)
            let roh = try Data(contentsOf: bu)
            var halb = [UInt16](repeating: 0, count: roh.count / 2)
            _ = halb.withUnsafeMutableBytes { roh.copyBytes(to: $0) }
            einbettungen = halb.map { Float(Float16(bitPattern: $0)) }
            guard einbettungen.count == arten.count * dimension else { return nil }
        } catch {
            return nil
        }
    }

    /// Wahrscheinlichkeit je Art (gleiche Reihenfolge wie `arten`).
    private func wahrscheinlichkeiten(_ bild: UIImage) -> [Double]? {
        guard let cg = bild.cgImage else { return nil }
        let anfrage = VNCoreMLRequest(model: modell)
        anfrage.imageCropAndScaleOption = .centerCrop
        let handler = VNImageRequestHandler(cgImage: cg, orientation: CGImagePropertyOrientation(bild.imageOrientation), options: [:])
        do { try handler.perform([anfrage]) } catch { return nil }
        guard let beob = anfrage.results?.first as? VNCoreMLFeatureValueObservation,
              let feld = beob.featureValue.multiArrayValue,
              feld.count == dimension else { return nil }

        var v = (0..<dimension).map { Float(truncating: feld[$0]) }
        var laenge: Float = 0
        vDSP_svesq(v, 1, &laenge, vDSP_Length(dimension))
        laenge = sqrt(max(laenge, 1e-12))
        v = v.map { $0 / laenge }

        var werte = [Float](repeating: 0, count: arten.count)
        vDSP_mmul(einbettungen, 1, v, 1, &werte, 1, vDSP_Length(arten.count), 1, vDSP_Length(dimension))
        let logits = werte.map { Double($0 * skala) }
        let maxi = logits.max() ?? 0
        let exps = logits.map { exp($0 - maxi) }
        let summe = exps.reduce(0, +)
        return exps.map { $0 / summe }
    }

    func erkenne(_ bild: UIImage) -> [Vorschlag] {
        guard let p = wahrscheinlichkeiten(bild) else { return [] }
        let deutscheGruppen = Taxonomie.deutscheNamen

        func taxon(_ a: Art, bis rang: Rang) -> Taxon {
            var t = Taxon(wissenschaftlich: a.art, deutsch: a.deutsch ?? a.art, rang: rang, reich: a.reich, stamm: a.stamm)
            if rang.tiefe >= Rang.klasse.tiefe { t.klasse = a.klasse }
            if rang.tiefe >= Rang.ordnung.tiefe { t.ordnung = a.ordnung }
            if rang.tiefe >= Rang.familie.tiefe { t.familie = a.familie }
            if rang.tiefe >= Rang.gattung.tiefe { t.gattung = a.gattung }
            switch rang {
            case .art: break
            case .gattung: t.wissenschaftlich = a.gattung
            case .familie: t.wissenschaftlich = a.familie
            case .ordnung, .unterordnung: t.wissenschaftlich = a.ordnung
            case .klasse: t.wissenschaftlich = a.klasse
            case .stamm: t.wissenschaftlich = a.stamm
            case .reich: t.wissenschaftlich = a.reich
            }
            if rang != .art { t.deutsch = deutscheGruppen[t.wissenschaftlich] ?? t.wissenschaftlich }
            return t
        }

        let stufen: [(Rang, (Art) -> String)] = [
            (.art, { $0.art }), (.gattung, { $0.gattung }), (.familie, { $0.familie }),
            (.ordnung, { $0.ordnung }), (.klasse, { $0.klasse }),
        ]
        var vorschlaege: [Vorschlag] = []
        for (rang, name) in stufen {
            var summen: [String: (Double, Int)] = [:]
            for (i, a) in arten.enumerated() {
                let n = name(a)
                let alt = summen[n] ?? (0, i)
                summen[n] = (alt.0 + p[i], p[i] > p[alt.1] ? i : alt.1)
            }
            let sortiert = summen.sorted { $0.value.0 > $1.value.0 }
            let anzahl = rang == .art ? 3 : 1
            for (_, wert) in sortiert.prefix(anzahl) where wert.0 >= 0.05 || rang == .klasse {
                vorschlaege.append(Vorschlag(taxon: taxon(arten[wert.1], bis: rang),
                                             sicherheit: wert.0,
                                             quelle: "BioCLIP",
                                             haustier: false))
            }
        }
        return vorschlaege
    }
}
