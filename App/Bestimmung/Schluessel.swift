import Foundation

/// Bestimmungsschlüssel im Stil klassischer Bestimmungsbücher: eine Frage, mehrere Antworten,
/// jede führt zur nächsten Frage oder zu einem Ergebnis. Eigene, vereinfachte Schlüssel für häufige
/// heimische Gruppen (keine Übernahme aus Büchern).
struct SchluesselKnoten {
    let id: String
    let frage: String
    /// Was an diesem Punkt schon feststeht (für „Hier aufhören“).
    let stand: Taxon?
    let antworten: [SchluesselAntwort]
}

struct SchluesselAntwort: Identifiable {
    let id = UUID()
    let text: String
    let ziel: SchluesselZiel
}

enum SchluesselZiel {
    case frage(String)
    case ergebnis(Taxon)
}

enum Schluessel {
    // MARK: Systematik-Bausteine

    private static func g(_ wiss: String, _ de: String, _ rang: Rang,
                          stamm: String = "Arthropoda", klasse: String? = "Insecta", ordnung: String? = nil,
                          familie: String? = nil, gattung: String? = nil) -> Taxon {
        Taxon(wissenschaftlich: wiss, deutsch: de, rang: rang, stamm: stamm, klasse: klasse,
              ordnung: ordnung, familie: familie, gattung: gattung)
    }

    private static func ordnung(_ wiss: String, _ de: String) -> Taxon {
        g(wiss, de, .ordnung, ordnung: wiss)
    }

    private static func kaefer(_ fam: String, _ de: String) -> Taxon {
        g(fam, de, .familie, ordnung: "Coleoptera", familie: fam)
    }

    private static func falter(_ fam: String, _ de: String) -> Taxon {
        g(fam, de, .familie, ordnung: "Lepidoptera", familie: fam)
    }

    private static func amphib(_ wiss: String, _ de: String, _ rang: Rang, ordnung: String,
                               familie: String? = nil, gattung: String? = nil) -> Taxon {
        g(wiss, de, rang, stamm: "Chordata", klasse: "Amphibia", ordnung: ordnung, familie: familie, gattung: gattung)
    }

    private static let insekten = g("Insecta", "Insekt", .klasse)
    private static let kaeferOrdnung = ordnung("Coleoptera", "Käfer")
    private static let falterOrdnung = ordnung("Lepidoptera", "Schmetterling")

    // MARK: Schlüssel

    static let knoten: [String: SchluesselKnoten] = {
        var k: [String: SchluesselKnoten] = [:]
        func neu(_ id: String, _ frage: String, stand: Taxon?, _ a: [(String, SchluesselZiel)]) {
            k[id] = SchluesselKnoten(id: id, frage: frage, stand: stand,
                                     antworten: a.map { SchluesselAntwort(text: $0.0, ziel: $0.1) })
        }

        // Gliederfüßer
        neu("gliederfuesser", "Wie viele Beine hat das Tier?", stand: g("Arthropoda", "Gliederfüßer", .stamm, klasse: nil), [
            ("6 Beine", .frage("insekt-fluegel")),
            ("8 Beine", .frage("spinnentiere")),
            ("14 Beine, Körper flach und grau, Rücken aus Platten", .ergebnis(g("Isopoda", "Asseln", .ordnung, klasse: "Malacostraca", ordnung: "Isopoda"))),
            ("Sehr viele Beine (mehr als 20)", .frage("tausendfuesser")),
        ])
        neu("spinnentiere", "Wie ist der Körper gebaut?", stand: g("Arachnida", "Spinnentier", .klasse, klasse: "Arachnida"), [
            ("Zwei Teile mit dünner Taille dazwischen, spinnt Fäden", .ergebnis(g("Araneae", "Webspinnen", .ordnung, klasse: "Arachnida", ordnung: "Araneae"))),
            ("Ein rundlicher Körper aus einem Stück, Beine extrem lang und dünn", .ergebnis(g("Opiliones", "Weberknechte", .ordnung, klasse: "Arachnida", ordnung: "Opiliones"))),
            ("Winzig (meist unter 3 mm), ein rundlicher Körper ohne Taille", .ergebnis(g("Acari", "Milben und Zecken", .ordnung, klasse: "Arachnida", ordnung: "Acari"))),
        ])
        neu("tausendfuesser", "Wie viele Beinpaare sitzen an einem Körperring?", stand: nil, [
            ("Ein Beinpaar pro Ring, Körper flach, läuft schnell", .ergebnis(g("Chilopoda", "Hundertfüßer", .klasse, klasse: "Chilopoda"))),
            ("Zwei Beinpaare pro Ring, Körper rund, bewegt sich langsam", .ergebnis(g("Diplopoda", "Doppelfüßer", .klasse, klasse: "Diplopoda"))),
        ])

        // Insekten-Ordnungen
        neu("insekt-fluegel", "Wie viele Flügel sind zu sehen?", stand: insekten, [
            ("Keine Flügel", .frage("insekt-ohne-fluegel")),
            ("Nur ein Paar häutige Flügel (dahinter höchstens winzige Stummel)", .ergebnis(ordnung("Diptera", "Zweiflügler (Fliegen, Mücken)"))),
            ("Zwei Paar Flügel, oder harte Deckflügel auf dem Rücken", .frage("insekt-vorderfluegel")),
        ])
        neu("insekt-vorderfluegel", "Wie sehen die vorderen Flügel aus?", stand: insekten, [
            ("Hart, ohne sichtbare Adern, treffen sich in einer geraden Naht auf dem Rücken", .frage("kaefer")),
            ("Kurz und hart, Hinterleib endet mit einer Zange", .ergebnis(ordnung("Dermaptera", "Ohrwürmer"))),
            ("Am Grund hart, an der Spitze häutig, liegen flach und überkreuzt", .ergebnis(g("Heteroptera", "Wanzen", .unterordnung, ordnung: "Hemiptera"))),
            ("Mit farbigem Staub (Schuppen) bedeckt", .frage("schmetterlinge")),
            ("Schmal und ledrig, Hinterbeine sind kräftige Sprungbeine", .ergebnis(ordnung("Orthoptera", "Heuschrecken"))),
            ("Häutig und durchsichtig", .frage("insekt-haeutig")),
        ])
        neu("insekt-haeutig", "Was passt am besten?", stand: insekten, [
            ("Langer, schlanker Körper, riesige Augen, Flügel netzartig geadert", .ergebnis(ordnung("Odonata", "Libellen"))),
            ("Deutliche „Wespentaille“ zwischen Brust und Hinterleib, Hinterflügel kleiner", .ergebnis(ordnung("Hymenoptera", "Hautflügler (Bienen, Wespen, Hummeln)"))),
            ("Am Hinterleib 2 bis 3 lange Schwanzfäden", .ergebnis(ordnung("Ephemeroptera", "Eintagsfliegen"))),
            ("Flügel dachförmig, fein behaart, wirkt wie eine kleine Motte", .ergebnis(ordnung("Trichoptera", "Köcherfliegen"))),
            ("Flügel dachförmig, sehr fein netzartig geadert, oft grün, goldene Augen", .ergebnis(ordnung("Neuroptera", "Netzflügler (Florfliegen)"))),
            ("Kleines Tier mit Saugrüssel, Flügel dachförmig (z. B. Zikade, Blattlaus)", .ergebnis(ordnung("Hemiptera", "Schnabelkerfe"))),
        ])
        neu("insekt-ohne-fluegel", "Was passt am besten?", stand: insekten, [
            ("„Wespentaille“, geknickte Fühler, oft viele Tiere zusammen", .ergebnis(g("Formicidae", "Ameisen", .familie, ordnung: "Hymenoptera", familie: "Formicidae"))),
            ("Weich, birnenförmig, sitzt in Gruppen an Pflanzen", .ergebnis(g("Aphididae", "Blattläuse", .familie, ordnung: "Hemiptera", familie: "Aphididae"))),
            ("Hinterleib endet mit einer Zange", .ergebnis(ordnung("Dermaptera", "Ohrwürmer"))),
            ("Seitlich flachgedrückt, winzig, springt weit", .ergebnis(ordnung("Siphonaptera", "Flöhe"))),
            ("Hinterbeine sind kräftige Sprungbeine (Larve einer Heuschrecke)", .ergebnis(ordnung("Orthoptera", "Heuschrecken"))),
        ])

        // Käfer
        neu("kaefer", "Wie lang sind die Deckflügel?", stand: kaeferOrdnung, [
            ("Sehr kurz, der Hinterleib liegt größtenteils frei", .ergebnis(kaefer("Staphylinidae", "Kurzflügler"))),
            ("Halbkugeliger Körper, rot oder gelb mit schwarzen Punkten (oder umgekehrt)", .ergebnis(kaefer("Coccinellidae", "Marienkäfer"))),
            ("Normal lang, bedecken den Hinterleib", .frage("kaefer-kopf")),
        ])
        neu("kaefer-kopf", "Fällt am Kopf oder an den Fühlern etwas auf?", stand: kaeferOrdnung, [
            ("Kopf zu einem Rüssel verlängert, Fühler geknickt", .ergebnis(kaefer("Curculionidae", "Rüsselkäfer"))),
            ("Fühler sehr lang, mindestens so lang wie der Körper", .ergebnis(kaefer("Cerambycidae", "Bockkäfer"))),
            ("Fühler enden in einem Fächer aus Blättchen", .frage("kaefer-blatthorn")),
            ("Nichts davon", .frage("kaefer-koerper")),
        ])
        neu("kaefer-blatthorn", "Was passt am besten?", stand: kaeferOrdnung, [
            ("Große Oberkiefer wie ein Geweih (Männchen)", .ergebnis(kaefer("Lucanidae", "Schröter (Hirschkäfer)"))),
            ("Schwarz oder blau glänzend, gewölbt, oft an Dung oder Pilzen", .ergebnis(kaefer("Geotrupidae", "Mistkäfer"))),
            ("Andere (z. B. Maikäfer, Rosenkäfer, Junikäfer)", .ergebnis(kaefer("Scarabaeidae", "Blatthornkäfer"))),
        ])
        neu("kaefer-koerper", "Was passt am besten?", stand: kaeferOrdnung, [
            ("Lange Beine, läuft schnell am Boden, oft dunkel oder metallisch, Fühler fadenförmig", .ergebnis(kaefer("Carabidae", "Laufkäfer"))),
            ("Klein bis mittel, rundlich-oval, oft metallisch, sitzt auf Blättern", .ergebnis(kaefer("Chrysomelidae", "Blattkäfer"))),
            ("Schmal und länglich, schnellt sich aus der Rückenlage mit einem Knipsen hoch", .ergebnis(kaefer("Elateridae", "Schnellkäfer"))),
            ("Deckflügel weich und biegsam, oft rot-schwarz, auf Blüten", .ergebnis(kaefer("Cantharidae", "Weichkäfer"))),
            ("Schwimmt im Wasser, Hinterbeine wie Ruder", .ergebnis(kaefer("Dytiscidae", "Schwimmkäfer"))),
        ])

        // Schmetterlinge
        neu("schmetterlinge", "Wie sehen die Fühler aus?", stand: falterOrdnung, [
            ("Am Ende keulenförmig verdickt (meist tagsüber aktiv)", .frage("tagfalter")),
            ("Fadenförmig, gesägt oder gefiedert", .frage("nachtfalter")),
        ])
        neu("tagfalter", "Was passt am besten?", stand: falterOrdnung, [
            ("Weiß oder gelb, nur wenig Zeichnung", .ergebnis(falter("Pieridae", "Weißlinge"))),
            ("Klein, Oberseite blau, braun oder kupferrot, Unterseite mit vielen Punkten", .ergebnis(falter("Lycaenidae", "Bläulinge"))),
            ("Sehr groß, gelb-schwarz, Hinterflügel mit Schwänzchen", .ergebnis(falter("Papilionidae", "Ritterfalter"))),
            ("Klein und pelzig, Fühlerkeule mit Häkchen, Flügel halb geöffnet", .ergebnis(falter("Hesperiidae", "Dickkopffalter"))),
            ("Kräftig, oft bunt (orange, braun, schwarz, Augenflecken), läuft nur auf 4 Beinen", .ergebnis(falter("Nymphalidae", "Edelfalter"))),
        ])
        neu("nachtfalter", "Was passt am besten?", stand: falterOrdnung, [
            ("Dicker, spindelförmiger Körper, schmale Flügel, schwirrt vor Blüten", .ergebnis(falter("Sphingidae", "Schwärmer"))),
            ("Zarte Flügel liegen in Ruhe flach ausgebreitet, schlanker Körper", .ergebnis(falter("Geometridae", "Spanner"))),
            ("Pelziger Körper, sehr bunt (z. B. rot-schwarz), oft behaarte Raupen", .ergebnis(falter("Erebidae", "Bärenspinner und Verwandte"))),
            ("Kräftiger Körper, Flügel dachförmig, meist grau oder braun", .ergebnis(falter("Noctuidae", "Eulenfalter"))),
        ])

        // Amphibien
        neu("amphibien", "Hat das Tier einen Schwanz?", stand: g("Amphibia", "Amphibie", .klasse, stamm: "Chordata", klasse: "Amphibia"), [
            ("Ja", .frage("schwanzlurche")),
            ("Nein", .frage("froschlurche")),
        ])
        neu("schwanzlurche", "Was passt am besten?", stand: amphib("Caudata", "Schwanzlurch", .ordnung, ordnung: "Caudata"), [
            ("Schwarz mit leuchtend gelben Flecken, plump, an Land", .ergebnis(amphib("Salamandra salamandra", "Feuersalamander", .art, ordnung: "Caudata", familie: "Salamandridae", gattung: "Salamandra"))),
            ("Schlanker, oft im Wasser, Bauch orange oder gefleckt", .ergebnis(amphib("Salamandridae", "Molche und Salamander", .familie, ordnung: "Caudata", familie: "Salamandridae"))),
        ])
        neu("froschlurche", "Was passt am besten?", stand: amphib("Anura", "Froschlurch", .ordnung, ordnung: "Anura"), [
            ("Haut warzig und trocken, kriecht eher, waagerechte Pupille", .ergebnis(amphib("Bufonidae", "Kröten", .familie, ordnung: "Anura", familie: "Bufonidae"))),
            ("Haut glatt, lange Hinterbeine, springt weit", .ergebnis(amphib("Ranidae", "Echte Frösche", .familie, ordnung: "Anura", familie: "Ranidae"))),
            ("Klein und leuchtend grün, Haftscheiben an den Fingern, klettert", .ergebnis(amphib("Hyla arborea", "Europäischer Laubfrosch", .art, ordnung: "Anura", familie: "Hylidae", gattung: "Hyla"))),
            ("Bauch grell gelb oder orange mit schwarzen Flecken, herzförmige Pupille", .ergebnis(amphib("Bombina", "Unken", .gattung, ordnung: "Anura", familie: "Bombinatoridae", gattung: "Bombina"))),
            ("Senkrechte Pupille, gräbt sich ein", .ergebnis(amphib("Pelobates fuscus", "Knoblauchkröte", .art, ordnung: "Anura", familie: "Pelobatidae", gattung: "Pelobates"))),
        ])
        return k
    }()

    /// Wo der Schlüssel für ein grob bestimmtes Tier anfängt (nil = kein passender Schlüssel).
    static func start(fuer t: Taxon) -> String? {
        let tiefe = t.rang.tiefe
        if t.ordnung == "Coleoptera" && tiefe <= Rang.ordnung.tiefe { return "kaefer" }
        if t.ordnung == "Lepidoptera" && tiefe <= Rang.ordnung.tiefe { return "schmetterlinge" }
        if t.ordnung == "Anura" && tiefe <= Rang.ordnung.tiefe { return "froschlurche" }
        if t.ordnung == "Caudata" && tiefe <= Rang.ordnung.tiefe { return "schwanzlurche" }
        if t.klasse == "Amphibia" && tiefe <= Rang.klasse.tiefe { return "amphibien" }
        if t.klasse == "Insecta" && tiefe <= Rang.klasse.tiefe { return "insekt-fluegel" }
        if t.klasse == "Arachnida" && tiefe <= Rang.klasse.tiefe { return "spinnentiere" }
        if t.stamm == "Arthropoda" && tiefe <= Rang.stamm.tiefe { return "gliederfuesser" }
        return nil
    }
}
