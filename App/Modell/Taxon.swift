import Foundation

/// Rangstufen der Systematik. `rawValue` ist der Darwin-Core-Wert für `taxonRank`.
enum Rang: String, CaseIterable, Identifiable, Codable {
    case reich = "kingdom"
    case stamm = "phylum"
    case klasse = "class"
    case ordnung = "order"
    case unterordnung = "suborder"
    case familie = "family"
    case gattung = "genus"
    case art = "species"

    var id: String { rawValue }

    var deutsch: String {
        switch self {
        case .reich: return "Reich"
        case .stamm: return "Stamm"
        case .klasse: return "Klasse"
        case .ordnung: return "Ordnung"
        case .unterordnung: return "Unterordnung"
        case .familie: return "Familie"
        case .gattung: return "Gattung"
        case .art: return "Art"
        }
    }

    /// 0 = sehr grob, 7 = Art.
    var tiefe: Int {
        switch self {
        case .reich: return 0
        case .stamm: return 1
        case .klasse: return 2
        case .ordnung: return 3
        case .unterordnung: return 4
        case .familie: return 5
        case .gattung: return 6
        case .art: return 7
        }
    }
}

/// Ein Bestimmungsergebnis mit ganzer Systematik.
struct Taxon: Hashable {
    var wissenschaftlich: String
    var deutsch: String
    var rang: Rang
    var reich: String = "Animalia"
    var stamm: String? = nil
    var klasse: String? = nil
    var ordnung: String? = nil
    var familie: String? = nil
    var gattung: String? = nil

    /// Systematik als kurze Zeile, z. B. "Chordata › Aves › Strigiformes".
    var pfad: String {
        [stamm, klasse, ordnung, familie, gattung].compactMap { $0 }.joined(separator: " › ")
    }
}
