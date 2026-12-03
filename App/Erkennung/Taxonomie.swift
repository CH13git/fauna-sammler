import Foundation

/// Übersetzt Bezeichnungen der Apple-Bildklassifikation in Taxa mit Systematik.
/// Bezeichnungen, die hier fehlen, werden ignoriert (in der App aber roh angezeigt).
enum Taxonomie {
    struct Eintrag {
        let taxon: Taxon
        let haustier: Bool
    }

    private static let chordata = "Chordata"
    private static let arthropoda = "Arthropoda"

    private static func t(_ wiss: String, _ de: String, _ rang: Rang,
                          stamm: String? = nil, klasse: String? = nil, ordnung: String? = nil,
                          familie: String? = nil, gattung: String? = nil, haustier: Bool = false) -> Eintrag {
        Eintrag(taxon: Taxon(wissenschaftlich: wiss, deutsch: de, rang: rang,
                             stamm: stamm, klasse: klasse, ordnung: ordnung, familie: familie, gattung: gattung),
                haustier: haustier)
    }

    /// Deutsche Namen für höhere Gruppen (wissenschaftlich → deutsch), aus der Tabelle unten
    /// plus einigen häufigen Gruppen, die Apple Vision nicht kennt.
    static let deutscheNamen: [String: String] = {
        var d: [String: String] = [:]
        for e in visionLabels.values where !e.haustier { d[e.taxon.wissenschaftlich] = e.taxon.deutsch }
        let weitere: [String: String] = [
            "Chordata": "Chordatiere", "Arthropoda": "Gliederfüßer", "Mollusca": "Weichtiere",
            "Annelida": "Ringelwürmer", "Malacostraca": "Höhere Krebse", "Chilopoda": "Hundertfüßer",
            "Diplopoda": "Doppelfüßer", "Hemiptera": "Schnabelkerfe", "Neuroptera": "Netzflügler",
            "Mantodea": "Fangschrecken", "Dermaptera": "Ohrwürmer", "Blattodea": "Schaben und Termiten",
            "Ephemeroptera": "Eintagsfliegen", "Trichoptera": "Köcherfliegen", "Plecoptera": "Steinfliegen",
            "Mecoptera": "Schnabelfliegen", "Opiliones": "Weberknechte", "Isopoda": "Asseln",
            "Carabidae": "Laufkäfer", "Cerambycidae": "Bockkäfer", "Curculionidae": "Rüsselkäfer",
            "Chrysomelidae": "Blattkäfer", "Scarabaeidae": "Blatthornkäfer", "Lucanidae": "Schröter",
            "Nymphalidae": "Edelfalter", "Pieridae": "Weißlinge", "Lycaenidae": "Bläulinge",
            "Papilionidae": "Ritterfalter", "Noctuidae": "Eulenfalter", "Geometridae": "Spanner",
            "Sphingidae": "Schwärmer", "Erebidae": "Eulenfalter (Erebidae)", "Apidae": "Echte Bienen",
            "Vespidae": "Faltenwespen", "Syrphidae": "Schwebfliegen", "Libellulidae": "Segellibellen",
            "Coenagrionidae": "Schlanklibellen", "Aeshnidae": "Edellibellen", "Acrididae": "Feldheuschrecken",
            "Tettigoniidae": "Laubheuschrecken", "Araneidae": "Echte Radnetzspinnen", "Lycosidae": "Wolfspinnen",
            "Salticidae": "Springspinnen", "Thomisidae": "Krabbenspinnen", "Pentatomidae": "Baumwanzen",
            "Helicidae": "Schnirkelschnecken", "Arionidae": "Wegschnecken", "Limacidae": "Schnegel",
            "Passeriformes": "Sperlingsvögel", "Anseriformes": "Gänsevögel", "Charadriiformes": "Regenpfeiferartige",
            "Accipitriformes": "Greifvögel", "Falconiformes": "Falkenartige", "Piciformes": "Spechtvögel",
            "Columbiformes": "Taubenvögel", "Galliformes": "Hühnervögel", "Pelecaniformes": "Pelikanartige",
            "Gruiformes": "Kranichvögel", "Podicipediformes": "Lappentaucherartige", "Suliformes": "Ruderfüßer",
            "Paridae": "Meisen", "Turdidae": "Drosseln", "Muscicapidae": "Fliegenschnäpper", "Fringillidae": "Finken",
            "Corvidae": "Rabenvögel", "Sylviidae": "Grasmücken", "Motacillidae": "Stelzen und Pieper",
            "Hirundinidae": "Schwalben", "Sturnidae": "Stare", "Passeridae": "Sperlinge", "Emberizidae": "Ammern",
            "Rallidae": "Rallen", "Falconidae": "Falken", "Strigidae": "Eigentliche Eulen",
            "Carnivora": "Raubtiere", "Artiodactyla": "Paarhufer", "Eulipotyphla": "Insektenfresser",
            "Lagomorpha": "Hasenartige", "Mustelidae": "Marder", "Muridae": "Langschwanzmäuse",
            "Cricetidae": "Wühler", "Soricidae": "Spitzmäuse", "Talpidae": "Maulwürfe",
            "Vespertilionidae": "Glattnasen", "Bovidae": "Hornträger", "Suidae": "Echte Schweine",
            "Ranidae": "Echte Frösche", "Salamandridae": "Echte Salamander", "Lacertidae": "Echte Eidechsen",
            "Anguidae": "Schleichen", "Colubridae": "Nattern", "Viperidae": "Vipern",
            "Cyprinidae": "Karpfenfische", "Salmonidae": "Lachsfische", "Percidae": "Echte Barsche",
        ]
        d.merge(weitere) { alt, _ in alt }
        return d
    }()

    static let visionLabels: [String: Eintrag] = {
        var d: [String: Eintrag] = [:]
        // Große Gruppen
        d["animal"] = t("Animalia", "Tier", .reich)
        d["mammal"] = t("Mammalia", "Säugetier", .klasse, stamm: chordata, klasse: "Mammalia")
        d["bird"] = t("Aves", "Vogel", .klasse, stamm: chordata, klasse: "Aves")
        d["reptile"] = t("Reptilia", "Reptil", .klasse, stamm: chordata, klasse: "Reptilia")
        d["amphibian"] = t("Amphibia", "Amphibie", .klasse, stamm: chordata, klasse: "Amphibia")
        d["fish"] = t("Actinopterygii", "Strahlenflosser (Fisch)", .klasse, stamm: chordata, klasse: "Actinopterygii")
        d["insect"] = t("Insecta", "Insekt", .klasse, stamm: arthropoda, klasse: "Insecta")
        d["arachnid"] = t("Arachnida", "Spinnentier", .klasse, stamm: arthropoda, klasse: "Arachnida")
        d["mollusk"] = t("Mollusca", "Weichtier", .stamm, stamm: "Mollusca")
        d["snail"] = t("Gastropoda", "Schnecke", .klasse, stamm: "Mollusca", klasse: "Gastropoda")

        // Gliederfüßer
        d["spider"] = t("Araneae", "Webspinne", .ordnung, stamm: arthropoda, klasse: "Arachnida", ordnung: "Araneae")
        d["butterfly"] = t("Lepidoptera", "Schmetterling", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Lepidoptera")
        d["moth"] = t("Lepidoptera", "Schmetterling", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Lepidoptera")
        d["beetle"] = t("Coleoptera", "Käfer", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Coleoptera")
        d["ladybug"] = t("Coccinellidae", "Marienkäfer", .familie, stamm: arthropoda, klasse: "Insecta", ordnung: "Coleoptera", familie: "Coccinellidae")
        d["bee"] = t("Hymenoptera", "Hautflügler (Biene)", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Hymenoptera")
        d["wasp"] = t("Hymenoptera", "Hautflügler (Wespe)", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Hymenoptera")
        d["ant"] = t("Formicidae", "Ameise", .familie, stamm: arthropoda, klasse: "Insecta", ordnung: "Hymenoptera", familie: "Formicidae")
        d["dragonfly"] = t("Odonata", "Libelle", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Odonata")
        d["grasshopper"] = t("Orthoptera", "Heuschrecke", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Orthoptera")
        d["fly"] = t("Diptera", "Zweiflügler (Fliege)", .ordnung, stamm: arthropoda, klasse: "Insecta", ordnung: "Diptera")

        // Amphibien und Reptilien
        d["frog"] = t("Anura", "Froschlurch", .ordnung, stamm: chordata, klasse: "Amphibia", ordnung: "Anura")
        d["toad"] = t("Bufonidae", "Kröte", .familie, stamm: chordata, klasse: "Amphibia", ordnung: "Anura", familie: "Bufonidae")
        d["salamander"] = t("Caudata", "Schwanzlurch", .ordnung, stamm: chordata, klasse: "Amphibia", ordnung: "Caudata")
        d["snake"] = t("Serpentes", "Schlange", .unterordnung, stamm: chordata, klasse: "Reptilia", ordnung: "Squamata")
        d["lizard"] = t("Squamata", "Schuppenkriechtier (Echse)", .ordnung, stamm: chordata, klasse: "Reptilia", ordnung: "Squamata")
        d["turtle"] = t("Testudines", "Schildkröte", .ordnung, stamm: chordata, klasse: "Reptilia", ordnung: "Testudines")

        // Säugetiere (wild)
        d["deer"] = t("Cervidae", "Hirsch", .familie, stamm: chordata, klasse: "Mammalia", ordnung: "Artiodactyla", familie: "Cervidae")
        d["boar"] = t("Sus scrofa", "Wildschwein", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Artiodactyla", familie: "Suidae", gattung: "Sus")
        d["squirrel"] = t("Sciuridae", "Hörnchen", .familie, stamm: chordata, klasse: "Mammalia", ordnung: "Rodentia", familie: "Sciuridae")
        d["rodent"] = t("Rodentia", "Nagetier", .ordnung, stamm: chordata, klasse: "Mammalia", ordnung: "Rodentia")
        d["mouse"] = t("Rodentia", "Nagetier", .ordnung, stamm: chordata, klasse: "Mammalia", ordnung: "Rodentia")
        d["rabbit"] = t("Leporidae", "Hasen und Kaninchen", .familie, stamm: chordata, klasse: "Mammalia", ordnung: "Lagomorpha", familie: "Leporidae")
        d["fox"] = t("Vulpes", "Fuchs", .gattung, stamm: chordata, klasse: "Mammalia", ordnung: "Carnivora", familie: "Canidae", gattung: "Vulpes")
        d["hedgehog"] = t("Erinaceus", "Igel", .gattung, stamm: chordata, klasse: "Mammalia", ordnung: "Eulipotyphla", familie: "Erinaceidae", gattung: "Erinaceus")
        d["bat"] = t("Chiroptera", "Fledermaus", .ordnung, stamm: chordata, klasse: "Mammalia", ordnung: "Chiroptera")
        d["canine"] = t("Canidae", "Hundeartige", .familie, stamm: chordata, klasse: "Mammalia", ordnung: "Carnivora", familie: "Canidae")
        d["feline"] = t("Felidae", "Katzen", .familie, stamm: chordata, klasse: "Mammalia", ordnung: "Carnivora", familie: "Felidae")

        // Vögel
        d["owl"] = t("Strigiformes", "Eule", .ordnung, stamm: chordata, klasse: "Aves", ordnung: "Strigiformes")
        d["duck"] = t("Anatidae", "Entenvögel", .familie, stamm: chordata, klasse: "Aves", ordnung: "Anseriformes", familie: "Anatidae")
        d["goose"] = t("Anatidae", "Entenvögel", .familie, stamm: chordata, klasse: "Aves", ordnung: "Anseriformes", familie: "Anatidae")
        d["swan"] = t("Cygnus", "Schwan", .gattung, stamm: chordata, klasse: "Aves", ordnung: "Anseriformes", familie: "Anatidae", gattung: "Cygnus")
        d["raptor"] = t("Accipitridae", "Habichtartige (Greifvogel)", .familie, stamm: chordata, klasse: "Aves", ordnung: "Accipitriformes", familie: "Accipitridae")
        d["eagle"] = t("Accipitridae", "Habichtartige (Greifvogel)", .familie, stamm: chordata, klasse: "Aves", ordnung: "Accipitriformes", familie: "Accipitridae")
        d["hawk"] = t("Accipitridae", "Habichtartige (Greifvogel)", .familie, stamm: chordata, klasse: "Aves", ordnung: "Accipitriformes", familie: "Accipitridae")
        d["crow"] = t("Corvus", "Rabe oder Krähe", .gattung, stamm: chordata, klasse: "Aves", ordnung: "Passeriformes", familie: "Corvidae", gattung: "Corvus")
        d["pigeon"] = t("Columbidae", "Tauben", .familie, stamm: chordata, klasse: "Aves", ordnung: "Columbiformes", familie: "Columbidae")
        d["woodpecker"] = t("Picidae", "Spechte", .familie, stamm: chordata, klasse: "Aves", ordnung: "Piciformes", familie: "Picidae")
        d["heron"] = t("Ardeidae", "Reiher", .familie, stamm: chordata, klasse: "Aves", ordnung: "Pelecaniformes", familie: "Ardeidae")
        d["seagull"] = t("Laridae", "Möwen", .familie, stamm: chordata, klasse: "Aves", ordnung: "Charadriiformes", familie: "Laridae")
        d["songbird"] = t("Passeriformes", "Sperlingsvogel", .ordnung, stamm: chordata, klasse: "Aves", ordnung: "Passeriformes")

        // Haus- und Nutztiere (zählen nicht fürs Album)
        d["dog"] = t("Canis familiaris", "Haushund", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Carnivora", familie: "Canidae", gattung: "Canis", haustier: true)
        d["cat"] = t("Felis catus", "Hauskatze", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Carnivora", familie: "Felidae", gattung: "Felis", haustier: true)
        d["horse"] = t("Equus caballus", "Hauspferd", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Perissodactyla", familie: "Equidae", gattung: "Equus", haustier: true)
        d["cow"] = t("Bos taurus", "Hausrind", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Artiodactyla", familie: "Bovidae", gattung: "Bos", haustier: true)
        d["cattle"] = d["cow"]
        d["sheep"] = t("Ovis aries", "Hausschaf", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Artiodactyla", familie: "Bovidae", gattung: "Ovis", haustier: true)
        d["goat"] = t("Capra hircus", "Hausziege", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Artiodactyla", familie: "Bovidae", gattung: "Capra", haustier: true)
        d["pig"] = t("Sus domesticus", "Hausschwein", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Artiodactyla", familie: "Suidae", gattung: "Sus", haustier: true)
        d["chicken"] = t("Gallus gallus", "Haushuhn", .art, stamm: chordata, klasse: "Aves", ordnung: "Galliformes", familie: "Phasianidae", gattung: "Gallus", haustier: true)
        d["guinea_pig"] = t("Cavia porcellus", "Meerschweinchen", .art, stamm: chordata, klasse: "Mammalia", ordnung: "Rodentia", familie: "Caviidae", gattung: "Cavia", haustier: true)
        return d
    }()
}
