import SwiftUI

/// Tiergruppen für das Sammelheft: jede Gruppe hat eine eigene Farbe, ein Symbol und eine Seite.
/// Die Zuordnung kommt aus Klasse und Ordnung, also aus echten systematischen Daten.
struct Tiergruppe: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    /// Farbwerte, damit die Gruppe in hell und dunkel gleich gut aussieht.
    let farbwert: (rot: Double, gruen: Double, blau: Double)

    var farbe: Color { Color(red: farbwert.rot, green: farbwert.gruen, blue: farbwert.blau) }

    /// Etwas dunklere Variante für Ränder und Schrift.
    var dunkel: Color {
        Color(red: farbwert.rot * 0.55, green: farbwert.gruen * 0.55, blue: farbwert.blau * 0.55)
    }

    static func == (a: Tiergruppe, b: Tiergruppe) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }

    // MARK: Die Gruppen, in der Reihenfolge des Sammelhefts

    static let voegel = Tiergruppe(id: "voegel", name: "Vögel", symbol: "bird.fill",
                                   farbwert: (0.33, 0.62, 0.95))
    static let saeuger = Tiergruppe(id: "saeuger", name: "Säugetiere", symbol: "hare.fill",
                                    farbwert: (0.80, 0.56, 0.28))
    static let amphibien = Tiergruppe(id: "amphibien", name: "Amphibien", symbol: "drop.fill",
                                      farbwert: (0.20, 0.72, 0.68))
    static let reptilien = Tiergruppe(id: "reptilien", name: "Reptilien", symbol: "lizard.fill",
                                      farbwert: (0.45, 0.62, 0.28))
    static let fische = Tiergruppe(id: "fische", name: "Fische", symbol: "fish.fill",
                                   farbwert: (0.28, 0.48, 0.72))
    static let falter = Tiergruppe(id: "falter", name: "Schmetterlinge", symbol: "butterfly.fill",
                                   farbwert: (0.78, 0.36, 0.76))
    static let kaefer = Tiergruppe(id: "kaefer", name: "Käfer", symbol: "ladybug.fill",
                                   farbwert: (0.85, 0.32, 0.28))
    static let hautfluegler = Tiergruppe(id: "hautfluegler", name: "Bienen und Wespen", symbol: "ant.fill",
                                         farbwert: (0.95, 0.72, 0.20))
    static let libellen = Tiergruppe(id: "libellen", name: "Libellen", symbol: "wind",
                                     farbwert: (0.26, 0.80, 0.86))
    static let heuschrecken = Tiergruppe(id: "heuschrecken", name: "Heuschrecken", symbol: "leaf.fill",
                                         farbwert: (0.62, 0.82, 0.26))
    static let wanzen = Tiergruppe(id: "wanzen", name: "Wanzen und Zikaden", symbol: "shield.fill",
                                   farbwert: (0.72, 0.48, 0.34))
    static let zweifluegler = Tiergruppe(id: "zweifluegler", name: "Fliegen und Mücken", symbol: "circle.hexagongrid.fill",
                                         farbwert: (0.52, 0.60, 0.52))
    static let insektenSonst = Tiergruppe(id: "insekten", name: "Andere Insekten", symbol: "ant",
                                          farbwert: (0.36, 0.70, 0.44))
    static let spinnen = Tiergruppe(id: "spinnen", name: "Spinnentiere", symbol: "circle.hexagongrid",
                                    farbwert: (0.58, 0.44, 0.84))
    static let weichtiere = Tiergruppe(id: "weichtiere", name: "Schnecken und Muscheln", symbol: "tornado",
                                       farbwert: (0.88, 0.58, 0.66))
    static let krebse = Tiergruppe(id: "krebse", name: "Krebstiere", symbol: "shell.fill",
                                   farbwert: (0.92, 0.46, 0.36))
    static let sonstige = Tiergruppe(id: "sonstige", name: "Übrige Tiere", symbol: "pawprint.fill",
                                     farbwert: (0.55, 0.52, 0.48))

    static let alle: [Tiergruppe] = [
        voegel, saeuger, amphibien, reptilien, fische,
        falter, kaefer, hautfluegler, libellen, heuschrecken, wanzen, zweifluegler, insektenSonst,
        spinnen, weichtiere, krebse, sonstige,
    ]

    /// Gruppe aus Klasse und Ordnung. Das sind echte systematische Angaben, keine Erfindung.
    static func fuer(klasse: String?, ordnung: String?) -> Tiergruppe {
        switch ordnung {
        case "Lepidoptera": return falter
        case "Coleoptera": return kaefer
        case "Hymenoptera": return hautfluegler
        case "Odonata": return libellen
        case "Orthoptera": return heuschrecken
        case "Diptera": return zweifluegler
        case "Hemiptera": return wanzen
        default: break
        }
        switch klasse {
        case "Aves": return voegel
        case "Mammalia": return saeuger
        case "Amphibia": return amphibien
        case "Reptilia", "Squamata", "Testudines", "Lepidosauria": return reptilien
        case "Actinopterygii", "Actinopteri", "Chondrichthyes", "Petromyzonti", "Teleostei": return fische
        case "Insecta", "Collembola", "Diplura", "Protura": return insektenSonst
        case "Arachnida": return spinnen
        case "Gastropoda", "Bivalvia", "Cephalopoda": return weichtiere
        case "Malacostraca", "Branchiopoda", "Maxillopoda", "Ostracoda", "Hexanauplia": return krebse
        default: return sonstige
        }
    }

    static func fuer(_ e: ArtEintrag) -> Tiergruppe { fuer(klasse: e.klasse, ordnung: e.ordnung) }
    static func fuer(_ s: Sichtung) -> Tiergruppe { fuer(klasse: s.klasse, ordnung: s.ordnung) }
    static func fuer(_ t: Taxon) -> Tiergruppe { fuer(klasse: t.klasse, ordnung: t.ordnung) }

    static func nach(_ id: String) -> Tiergruppe { alle.first { $0.id == id } ?? sonstige }
}

/// Themenseiten des Sammelhefts, wie die Seiten in einem Klebealbum. Die Zuordnung ist eine
/// bewusste Vereinfachung: sie soll beim Suchen helfen, nicht die Ökologie ersetzen.
struct Sammelthema: Identifiable {
    let id: String
    let name: String
    let erklaerung: String
    let symbol: String
    let farbe: Color
    let passt: (ArtEintrag) -> Bool

    static let alle: [Sammelthema] = [
        Sammelthema(id: "garten", name: "Garten und Hauswand",
                    erklaerung: "Was direkt bei dir lebt: Hausrotschwanz, Mauerbiene, Kellerassel.",
                    symbol: "house.fill", farbe: Color(red: 0.90, green: 0.66, blue: 0.30),
                    passt: { e in
                        ["Passeridae", "Hirundinidae", "Apidae", "Megachilidae", "Vespidae",
                         "Forficulidae", "Porcellionidae", "Pholcidae", "Agelenidae"].contains(e.familie)
                    }),
        Sammelthema(id: "wald", name: "Wald und Totholz",
                    erklaerung: "Unter Rinde, in Baumhöhlen und auf dem Waldboden.",
                    symbol: "tree.fill", farbe: Color(red: 0.26, green: 0.58, blue: 0.34),
                    passt: { e in
                        ["Picidae", "Paridae", "Certhiidae", "Sittidae", "Cervidae", "Sciuridae",
                         "Lucanidae", "Cerambycidae", "Formicidae", "Salamandridae"].contains(e.familie)
                    }),
        Sammelthema(id: "teich", name: "Teich und Bach",
                    erklaerung: "Am und im Wasser: Libellen, Frösche, Molche, Wasserkäfer.",
                    symbol: "drop.fill", farbe: Color(red: 0.22, green: 0.70, blue: 0.80),
                    passt: { e in
                        e.klasse == "Amphibia" || e.ordnung == "Odonata"
                            || ["Dytiscidae", "Gyrinidae", "Gerridae", "Notonectidae", "Anatidae", "Ardeidae"].contains(e.familie)
                    }),
        Sammelthema(id: "wiese", name: "Blühende Wiese",
                    erklaerung: "Der Hochsommer auf einer Wiese: Falter, Hummeln, Heuschrecken.",
                    symbol: "sun.max.fill", farbe: Color(red: 0.95, green: 0.78, blue: 0.26),
                    passt: { e in
                        e.ordnung == "Orthoptera"
                            || ["Pieridae", "Nymphalidae", "Lycaenidae", "Apidae", "Syrphidae", "Cetoniidae"].contains(e.familie)
                    }),
        Sammelthema(id: "nacht", name: "Nachtschicht",
                    erklaerung: "Was erst nach Sonnenuntergang unterwegs ist.",
                    symbol: "moon.stars.fill", farbe: Color(red: 0.36, green: 0.34, blue: 0.72),
                    passt: { e in
                        e.ordnung == "Chiroptera" || e.ordnung == "Strigiformes"
                            || ["Noctuidae", "Geometridae", "Sphingidae", "Erebidae", "Saturniidae", "Erinaceidae"].contains(e.familie)
                    }),
        Sammelthema(id: "winter", name: "Wintergäste",
                    erklaerung: "Arten, die man vor allem von November bis Februar sieht.",
                    symbol: "snowflake", farbe: Color(red: 0.46, green: 0.68, blue: 0.92),
                    passt: { e in
                        guard let maxi = e.monate.max(), maxi > 0 else { return false }
                        let winter = [11, 0, 1].map { e.monate[$0] }.reduce(0, +)
                        let rest = e.monate.reduce(0, +) - winter
                        return winter > 0 && winter >= rest
                    }),
        Sammelthema(id: "selten", name: "Seltene Funde",
                    erklaerung: "Alles mit vier oder fünf Sternen. Wer eine davon findet, hat Glück gehabt.",
                    symbol: "sparkles", farbe: Color(red: 0.84, green: 0.44, blue: 0.80),
                    passt: { $0.sterne >= 4 }),
        Sammelthema(id: "bedroht", name: "Rote Liste",
                    erklaerung: "Arten, deren Bestand weltweit als gefährdet gilt. Bitte besonders vorsichtig.",
                    symbol: "exclamationmark.triangle.fill", farbe: Color(red: 0.88, green: 0.36, blue: 0.30),
                    passt: { $0.gefaehrdung?.warnt == true }),
    ]
}
