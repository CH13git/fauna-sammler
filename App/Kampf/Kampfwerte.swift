import Foundation

/// Lebensräume. Kreislauf wie im Konzept: Luft schlägt Boden, Boden schlägt Wasser, Wasser schlägt Luft.
enum Lebensraum: String, CaseIterable, Identifiable {
    case luft = "Luft", boden = "Boden", wasser = "Wasser", wald = "Wald", wiese = "Wiese", siedlung = "Siedlung"
    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .luft: return "wind"
        case .boden: return "mountain.2.fill"
        case .wasser: return "drop.fill"
        case .wald: return "tree.fill"
        case .wiese: return "leaf.fill"
        case .siedlung: return "house.fill"
        }
    }

    /// Stark gegen …
    var schlaegt: Lebensraum? {
        switch self {
        case .luft: return .boden
        case .boden: return .wasser
        case .wasser: return .luft
        default: return nil
        }
    }
}

/// Arenen: verstärken Tiere des passenden Lebensraums.
enum Arena: String, CaseIterable, Identifiable {
    case teich = "Teich", wald = "Wald", wiese = "Wiese", siedlung = "Garten & Siedlung", himmel = "Offener Himmel"
    var id: String { rawValue }

    var lebensraum: Lebensraum {
        switch self {
        case .teich: return .wasser
        case .wald: return .wald
        case .wiese: return .wiese
        case .siedlung: return .siedlung
        case .himmel: return .luft
        }
    }

    var symbol: String { lebensraum.symbol }
}

enum Spezial: String {
    case echoortung = "Echoortung"      // trifft immer
    case stich = "Stich"                // doppelter Schaden, einmal
    case gift = "Gift & Warnfarbe"      // Angreifer verliert bei jedem Treffer 5 Lebenspunkte
    case panzer = "Panzer"              // halbiert den nächsten Schaden
    case netz = "Netz"                  // Gegner wird langsamer
    case sturzflug = "Sturzflug"        // starker Angriff, 1,8-fach
    case flucht = "Blitzflucht"         // weicht der nächsten Attacke sicher aus

    var beschreibung: String {
        switch self {
        case .echoortung: return "Findet den Gegner auch im Dunkeln: der Angriff trifft sicher."
        case .stich: return "Ein Stich mit doppelter Wirkung."
        case .gift: return "Wer dieses Tier angreift, verliert jedes Mal 5 Lebenspunkte."
        case .panzer: return "Halbiert den nächsten Schaden."
        case .netz: return "Fängt den Gegner im Netz: sein Tempo sinkt um 30 %."
        case .sturzflug: return "Angriff aus der Höhe mit 1,8-facher Kraft."
        case .flucht: return "Weicht der nächsten Attacke sicher aus."
        }
    }
}

/// Rolle in der Nahrungskette. Daraus ergeben sich Stärken und Schwächen: ein Räuber ist gegen
/// Pflanzenfresser stark, ein Insektenfresser gegen Insekten. Große Pflanzenfresser wehren sich
/// gegen Räuber (Tritte, Geweih, Masse), damit Räuber nicht einfach alles schlagen.
enum Nahrung: String, CaseIterable, Identifiable {
    case raubtier = "Räuber"
    case insektenfresser = "Insektenfresser"
    case pflanzenfresser = "Pflanzenfresser"
    case insekt = "Insekt"
    case allesfresser = "Allesfresser"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .raubtier: return "hare.fill"
        case .insektenfresser: return "bird.fill"
        case .pflanzenfresser: return "leaf.fill"
        case .insekt: return "ant.fill"
        case .allesfresser: return "circle.grid.2x2.fill"
        }
    }

    /// Wirkung eines Angriffs dieser Rolle gegen eine andere.
    func gegen(_ b: Nahrung) -> Double {
        switch (self, b) {
        case (.raubtier, .pflanzenfresser): return 1.5
        case (.raubtier, .insektenfresser): return 1.3
        case (.raubtier, .insekt): return 1.2
        case (.insektenfresser, .insekt): return 1.6
        case (.insektenfresser, .raubtier): return 0.7
        case (.insekt, .insektenfresser): return 0.6
        case (.insekt, .raubtier): return 0.7
        case (.pflanzenfresser, .raubtier): return 1.2
        case (.pflanzenfresser, .insekt): return 0.8
        case (.allesfresser, .insekt): return 1.1
        default: return 1.0
        }
    }

    func text(gegen b: Nahrung) -> String? {
        let f = gegen(b)
        if f >= 1.5 { return "sehr wirksam" }
        if f > 1.0 { return "wirksam" }
        if f < 0.8 { return "kaum wirksam" }
        if f < 1.0 { return "wenig wirksam" }
        return nil
    }

    /// Rolle aus echten systematischen Angaben.
    static func fuer(_ t: Taxon) -> Nahrung {
        switch t.familie {
        case "Coccinellidae", "Carabidae", "Dytiscidae": return .insektenfresser
        case "Apidae", "Formicidae": return .insekt
        case "Cervidae", "Leporidae", "Anatidae", "Suidae": return t.familie == "Suidae" ? .allesfresser : .pflanzenfresser
        case "Erinaceidae", "Ardeidae", "Vespidae": return .insektenfresser
        case "Canidae", "Mustelidae", "Felidae", "Strigidae", "Accipitridae": return .raubtier
        default: break
        }
        switch t.ordnung {
        case "Accipitriformes", "Falconiformes", "Strigiformes", "Carnivora": return .raubtier
        case "Chiroptera", "Passeriformes", "Piciformes", "Eulipotyphla", "Anura", "Caudata",
             "Araneae", "Opiliones", "Odonata": return .insektenfresser
        case "Artiodactyla", "Lagomorpha", "Orthoptera", "Hemiptera", "Lepidoptera": return .pflanzenfresser
        case "Coleoptera", "Hymenoptera", "Diptera": return .insekt
        case "Rodentia", "Columbiformes", "Anseriformes": return .pflanzenfresser
        default: break
        }
        switch t.klasse {
        case "Aves": return .insektenfresser
        case "Mammalia": return .allesfresser
        case "Amphibia", "Reptilia", "Arachnida": return .insektenfresser
        case "Insecta": return .insekt
        case "Gastropoda": return .pflanzenfresser
        default: return .allesfresser
        }
    }
}

/// Kampfwerte, abgeleitet aus echten Merkmalen der Tiergruppe (Größe, Fortbewegung, Schutz, Aktivitätszeit).
/// Werte 1–100. Jede Art weicht leicht vom Gruppenwert ab, damit sich Arten unterscheiden.
struct Kampfwerte {
    var kraft: Double
    var tempo: Double
    var abwehr: Double
    var leben: Double
    var lebensraum: Lebensraum
    var nachtaktiv: Bool
    var spezial: Spezial?
    var nahrung: Nahrung = .allesfresser

    private static func basis(_ t: Taxon) -> Kampfwerte {
        func w(_ k: Double, _ te: Double, _ a: Double, _ l: Double, _ r: Lebensraum, nacht: Bool = false, _ s: Spezial? = nil) -> Kampfwerte {
            Kampfwerte(kraft: k, tempo: te, abwehr: a, leben: l, lebensraum: r, nachtaktiv: nacht, spezial: s)
        }
        // Erst besondere Familien und Gattungen
        switch t.familie {
        case "Coccinellidae": return w(25, 35, 70, 35, .wiese, .gift)
        case "Corvidae": return w(45, 65, 35, 55, .siedlung)
        case "Lucanidae": return w(60, 25, 80, 50, .wald, .panzer)
        case "Carabidae": return w(45, 55, 65, 40, .boden)
        case "Salamandridae": return w(20, 25, 60, 45, .wasser, nacht: true, .gift)
        case "Bufonidae": return w(25, 30, 60, 50, .boden, nacht: true, .gift)
        case "Erinaceidae": return w(30, 25, 85, 55, .siedlung, nacht: true, .panzer)
        case "Suidae": return w(80, 50, 60, 100, .wald)
        case "Cervidae": return w(70, 70, 45, 95, .wald)
        case "Mustelidae": return w(60, 70, 35, 60, .boden, nacht: true)
        case "Canidae": return w(70, 70, 40, 80, .wald, nacht: true)
        case "Leporidae": return w(30, 85, 20, 45, .wiese, .flucht)
        case "Anatidae": return w(45, 55, 40, 70, .wasser)
        case "Ardeidae": return w(60, 50, 35, 65, .wasser)
        case "Apidae", "Vespidae": return w(45, 75, 40, 30, .wiese, .stich)
        case "Formicidae": return w(35, 50, 45, 25, .boden, .gift)
        case "Sphingidae", "Noctuidae", "Geometridae", "Erebidae": return w(15, 60, 25, 30, .luft, nacht: true, .flucht)
        default: break
        }
        switch t.ordnung {
        case "Accipitriformes", "Falconiformes": return w(70, 90, 35, 60, .luft, .sturzflug)
        case "Strigiformes": return w(60, 70, 35, 60, .luft, nacht: true, .sturzflug)
        case "Passeriformes": return w(25, 75, 20, 35, .luft, .flucht)
        case "Columbiformes": return w(30, 70, 25, 45, .siedlung)
        case "Piciformes": return w(45, 60, 35, 50, .wald)
        case "Chiroptera": return w(25, 85, 20, 35, .luft, nacht: true, .echoortung)
        case "Rodentia": return w(25, 60, 20, 40, .boden, nacht: true, .flucht)
        case "Carnivora": return w(70, 65, 40, 80, .wald, nacht: true)
        case "Artiodactyla": return w(70, 60, 45, 95, .wald)
        case "Eulipotyphla": return w(25, 40, 40, 35, .boden, nacht: true)
        case "Anura": return w(25, 45, 45, 45, .wasser, nacht: true)
        case "Caudata": return w(20, 25, 55, 45, .wasser, nacht: true, .gift)
        case "Coleoptera": return w(40, 30, 75, 40, .boden, .panzer)
        case "Lepidoptera": return w(15, 60, 25, 30, .luft, .flucht)
        case "Hymenoptera": return w(45, 75, 40, 30, .luft, .stich)
        case "Diptera": return w(15, 85, 15, 25, .luft, .flucht)
        case "Odonata": return w(55, 95, 25, 35, .luft, .sturzflug)
        case "Orthoptera": return w(30, 70, 30, 35, .wiese, .flucht)
        case "Hemiptera": return w(25, 40, 55, 35, .wiese, .gift)
        case "Araneae": return w(45, 55, 30, 35, .boden, nacht: true, .netz)
        case "Opiliones": return w(20, 40, 20, 30, .boden, nacht: true, .flucht)
        case "Isopoda": return w(15, 20, 70, 35, .boden, nacht: true, .panzer)
        default: break
        }
        switch t.klasse {
        case "Aves": return w(40, 70, 30, 50, .luft)
        case "Mammalia": return w(50, 55, 35, 65, .wald)
        case "Amphibia": return w(25, 40, 50, 45, .wasser, nacht: true)
        case "Reptilia": return w(35, 50, 55, 55, .boden)
        case "Actinopterygii": return w(40, 60, 35, 55, .wasser)
        case "Insecta": return w(25, 50, 35, 30, .wiese)
        case "Arachnida": return w(35, 45, 30, 30, .boden, nacht: true)
        case "Gastropoda": return w(10, 5, 70, 50, .boden, nacht: true, .gift)
        default: return w(30, 40, 30, 40, .boden)
        }
    }

    /// Werte einer Art. `stufe` = Kartenstufe 1–5 aus wiederholten Sichtungen (+10 % je Stufe).
    static func fuer(_ t: Taxon, stufe: Int = 1, sterne: Int = 1) -> Kampfwerte {
        var w = basis(t)
        w.nahrung = Nahrung.fuer(t)
        // Leichte, feste Abweichung je Art (aus dem Namen berechnet, damit sie immer gleich ist)
        var h: UInt64 = 1469598103934665603
        for b in t.wissenschaftlich.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        func streu(_ v: Double, _ n: UInt64) -> Double {
            let f = 0.9 + Double((h >> n) % 21) / 100   // 0,90 … 1,10
            return min(100, max(1, v * f))
        }
        w.kraft = streu(w.kraft, 3)
        w.tempo = streu(w.tempo, 11)
        w.abwehr = streu(w.abwehr, 19)
        w.leben = streu(w.leben, 27)
        let bonus = 1 + 0.10 * Double(max(0, min(stufe, 5) - 1)) + 0.03 * Double(max(0, sterne - 1))
        w.kraft *= bonus
        w.abwehr *= bonus
        w.leben *= bonus
        return w
    }
}
