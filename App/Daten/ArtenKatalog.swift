import Foundation

/// Alle Arten des Lexikons (aus arten.json von BioCLIP) mit Zusatzdaten von GBIF (artdaten.json).
/// Nummeriert in systematischer Reihenfolge wie ein Sammelalbum.
struct ArtEintrag: Identifiable, Hashable {
    struct Bild: Decodable, Hashable {
        let url: String
        let urheber: String
        let lizenz: String
        let quelle: String
    }

    let nr: Int
    let key: Int
    let art: String
    let deutsch: String?
    let reich: String
    let stamm: String
    let klasse: String
    let ordnung: String
    let familie: String
    let gattung: String
    let funde: Int
    let monate: [Int]
    let stadien: [String: Int]
    let iucn: String?
    let sterne: Int
    let bild: Bild?

    var id: Int { key }
    var name: String { deutsch ?? art }
    var nummer: String { String(format: "#%04d", nr) }

    var taxon: Taxon {
        Taxon(wissenschaftlich: art, deutsch: name, rang: .art, reich: reich, stamm: stamm, klasse: klasse,
              ordnung: ordnung, familie: familie, gattung: gattung)
    }

    /// Hat die Art gerade Saison? (aktueller Monat hat mindestens 40 % der Funde des besten Monats)
    func hatSaison(monat: Int = Calendar.current.component(.month, from: Date())) -> Bool {
        guard let maxi = monate.max(), maxi > 0, (1...12).contains(monat) else { return false }
        return Double(monate[monat - 1]) >= 0.4 * Double(maxi)
    }

    /// Monate mit Saison als Text, z. B. "April bis Juni".
    var saisonText: String {
        guard let maxi = monate.max(), maxi > 0 else { return "unbekannt" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        let namen = f.standaloneMonthSymbols ?? []
        guard namen.count == 12 else { return "unbekannt" }
        let aktiv = (0..<12).filter { Double(monate[$0]) >= 0.4 * Double(maxi) }
        guard let erster = aktiv.first, let letzter = aktiv.last else { return "unbekannt" }
        if aktiv.count == 12 { return "ganzjährig" }
        return erster == letzter ? namen[erster] : "\(namen[erster]) bis \(namen[letzter])"
    }

    var gefaehrdung: Gefaehrdung? { iucn.flatMap(Gefaehrdung.init(rawValue:)) }
}

enum Gefaehrdung: String {
    case lc = "LC", nt = "NT", vu = "VU", en = "EN", cr = "CR", ew = "EW", ex = "EX", dd = "DD"

    var text: String {
        switch self {
        case .lc: return "Nicht gefährdet"
        case .nt: return "Gefährdung droht"
        case .vu: return "Gefährdet"
        case .en: return "Stark gefährdet"
        case .cr: return "Vom Aussterben bedroht"
        case .ew: return "In der Natur ausgestorben"
        case .ex: return "Ausgestorben"
        case .dd: return "Daten unzureichend"
        }
    }

    var warnt: Bool { [.vu, .en, .cr, .ew, .ex].contains(self) }
}

final class ArtenKatalog {
    static let geteilt = ArtenKatalog()

    let eintraege: [ArtEintrag]
    private let nachName: [String: ArtEintrag]

    private struct ArtRoh: Decodable {
        let key: Int
        let art: String
        let kingdom, phylum, `class`, order, family, genus: String
        let deutsch: String?
        let funde_de: Int?
    }

    private struct Meta: Decodable { let arten: [ArtRoh] }

    private struct Zusatz: Decodable {
        let monate: [Int]?
        let stadien: [String: Int]?
        let iucn: String?
        let sterne: Int?
        let bild: ArtEintrag.Bild?
    }

    private init() {
        var roh: [ArtRoh] = []
        if let u = Bundle.main.url(forResource: "arten", withExtension: "json"),
           let d = try? Data(contentsOf: u),
           let m = try? JSONDecoder().decode(Meta.self, from: d) {
            roh = m.arten
        }
        var zusatz: [String: Zusatz] = [:]
        if let u = Bundle.main.url(forResource: "artdaten", withExtension: "json"),
           let d = try? Data(contentsOf: u),
           let z = try? JSONDecoder().decode([String: Zusatz].self, from: d) {
            zusatz = z
        }
        let sortiert = roh.sorted {
            ($0.phylum, $0.`class`, $0.order, $0.family, $0.art) < ($1.phylum, $1.`class`, $1.order, $1.family, $1.art)
        }
        eintraege = sortiert.enumerated().map { i, a in
            let z = zusatz[String(a.key)]
            return ArtEintrag(nr: i + 1, key: a.key, art: a.art, deutsch: a.deutsch,
                              reich: a.kingdom, stamm: a.phylum, klasse: a.`class`, ordnung: a.order,
                              familie: a.family, gattung: a.genus, funde: a.funde_de ?? 0,
                              monate: z?.monate ?? Array(repeating: 0, count: 12),
                              stadien: z?.stadien ?? [:], iucn: z?.iucn,
                              sterne: z?.sterne ?? 1, bild: z?.bild)
        }
        var n: [String: ArtEintrag] = [:]
        for e in eintraege { n[e.art] = e }
        nachName = n
    }

    func eintrag(fuer wissenschaftlicherName: String) -> ArtEintrag? {
        nachName[wissenschaftlicherName]
    }

    func eintrag(key: Int) -> ArtEintrag? {
        eintraege.first { $0.key == key }
    }
}
