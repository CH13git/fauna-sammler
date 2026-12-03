import Foundation

/// Lebensstadien (Darwin Core `lifeStage`). Wie Entwicklungen: jede Stufe einer Art ist eine eigene Karte.
enum Lebensstadium: String, CaseIterable, Identifiable {
    case ei = "egg"
    case larve = "larva"
    case nymphe = "nymph"
    case puppe = "pupa"
    case jungtier = "juvenile"
    case erwachsen = "adult"

    var id: String { rawValue }

    /// Reihenfolge in der Entwicklungskette.
    var reihenfolge: Int {
        switch self {
        case .ei: return 0
        case .larve: return 1
        case .nymphe: return 1
        case .puppe: return 2
        case .jungtier: return 3
        case .erwachsen: return 4
        }
    }

    /// Deutscher Name, passend zur Tiergruppe (Raupe bei Schmetterlingen, Kaulquappe bei Fröschen).
    func name(ordnung: String?, klasse: String?) -> String {
        switch self {
        case .ei: return klasse == "Amphibia" ? "Laich" : "Ei"
        case .larve:
            if ordnung == "Lepidoptera" { return "Raupe" }
            if ordnung == "Anura" { return "Kaulquappe" }
            if ordnung == "Diptera" { return "Made" }
            return "Larve"
        case .nymphe: return "Nymphe"
        case .puppe: return ordnung == "Lepidoptera" ? "Puppe (Kokon)" : "Puppe"
        case .jungtier: return klasse == "Aves" ? "Küken / Jungvogel" : "Jungtier"
        case .erwachsen:
            if ordnung == "Lepidoptera" { return "Falter" }
            if klasse == "Insecta" { return "Fertiges Insekt" }
            return "Erwachsen"
        }
    }

    var symbol: String {
        switch self {
        case .ei: return "circle.dotted"
        case .larve: return "scribble"
        case .nymphe: return "scribble.variable"
        case .puppe: return "capsule.portrait"
        case .jungtier: return "leaf"
        case .erwachsen: return "star.fill"
        }
    }

    /// Ordnet GBIF-Werte (z. B. "Larva", "Imago", "Adult") einem Stadium zu.
    init?(gbif: String) {
        switch gbif.lowercased() {
        case "egg", "eggs": self = .ei
        case "larva", "larvae", "caterpillar", "tadpole": self = .larve
        case "nymph": self = .nymphe
        case "pupa", "pupae", "cocoon": self = .puppe
        case "juvenile", "young", "subadult", "immature": self = .jungtier
        case "adult", "imago", "adults": self = .erwachsen
        default: return nil
        }
    }

    /// Die Entwicklungskette einer Art: alle Stadien, die bei GBIF für Deutschland gemeldet sind,
    /// immer mit „Erwachsen“.
    static func kette(_ e: ArtEintrag) -> [Lebensstadium] {
        var s = Set(e.stadien.keys.compactMap { Lebensstadium(gbif: $0) })
        s.insert(.erwachsen)
        return s.sorted { $0.reihenfolge < $1.reihenfolge }
    }
}
