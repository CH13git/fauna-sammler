import Foundation

/// Verwechslungspaare: zwei Arten, die man im Feld wirklich leicht vertauscht, dazu die
/// Merkmale, an denen man sie auseinanderhält. Grundlage des Trainings. Alle Merkmale sind
/// echte Bestimmungsmerkmale, nichts Ausgedachtes.
struct Verwechslung: Identifiable {
    let id: String
    let gruppe: String
    let artA: String
    let artB: String
    /// Merkmale, die eindeutig für A sprechen.
    let merkmaleA: [String]
    /// Merkmale, die eindeutig für B sprechen.
    let merkmaleB: [String]
    /// Was man sich merken soll, in einem Satz.
    let tipp: String

    static let alle: [Verwechslung] = [
        // MARK: Vögel
        Verwechslung(id: "rotschwaenze", gruppe: "Vögel",
                     artA: "Phoenicurus ochruros", artB: "Phoenicurus phoenicurus",
                     merkmaleA: ["Durchgehend rußgrau bis schwarz, auch der Bauch",
                                 "Sitzt auf Dächern, Mauern und Baustellen",
                                 "Singt mit einem knirschenden Geräusch im Lied"],
                     merkmaleB: ["Männchen mit weißer Stirn und orangeroter Brust",
                                 "Braucht alte Bäume mit Höhlen, Streuobst und Gärten",
                                 "Schwarze Kehle grenzt scharf an die rote Brust"],
                     tipp: "Weiße Stirn heißt Garten. Der Hausrotschwanz ist durchgehend rußgrau."),
        Verwechslung(id: "sperlinge", gruppe: "Vögel",
                     artA: "Passer domesticus", artB: "Passer montanus",
                     merkmaleA: ["Männchen mit grauem Scheitel", "Weibchen schlicht graubraun ohne Muster am Kopf"],
                     merkmaleB: ["Kastanienbrauner Scheitel", "Schwarzer Fleck mitten auf der weißen Wange",
                                 "Männchen und Weibchen sehen gleich aus"],
                     tipp: "Brauner Hut und Wangenfleck heißt Feldsperling."),
        Verwechslung(id: "kraehen", gruppe: "Vögel",
                     artA: "Corvus corone", artB: "Corvus frugilegus",
                     merkmaleA: ["Schnabelbasis schwarz befiedert", "Meist einzeln oder als Paar unterwegs"],
                     merkmaleB: ["Hellgraue, nackte Haut an der Schnabelbasis bei Altvögeln",
                                 "Brütet in lauten Kolonien", "Scheitel wirkt hoch und spitz"],
                     tipp: "Nackte helle Schnabelbasis heißt Saatkrähe."),
        Verwechslung(id: "meisen-grau", gruppe: "Vögel",
                     artA: "Poecile palustris", artB: "Poecile montanus",
                     merkmaleA: ["Glänzend schwarze Kappe", "Ruf ein scharfes, helles „pitschüh“"],
                     merkmaleB: ["Matt schwarze Kappe", "Helles Feld auf dem Flügel",
                                 "Ruf ein raues, gezogenes „dää dää dää“"],
                     tipp: "Glanz auf dem Kopf heißt Sumpfmeise, mattes Schwarz mit hellem Flügelfeld heißt Weidenmeise."),
        Verwechslung(id: "laubsaenger", gruppe: "Vögel",
                     artA: "Phylloscopus collybita", artB: "Phylloscopus trochilus",
                     merkmaleA: ["Dunkle, fast schwarze Beine", "Gesang ein monotones „zilp zalp zilp zalp“"],
                     merkmaleB: ["Hell fleischfarbene Beine", "Gesang eine weiche, abfallende Tonleiter",
                                 "Längere Flügel, hellerer Überaugenstreif"],
                     tipp: "Dunkle Beine heißt Zilpzalp. Am sichersten geht es über den Gesang."),
        Verwechslung(id: "segler-schwalbe", gruppe: "Vögel",
                     artA: "Apus apus", artB: "Hirundo rustica",
                     merkmaleA: ["Sichelförmige Flügel, ganz dunkel ohne hellen Bauch",
                                 "Schrille Schreie hoch über den Dächern", "Landet nie auf Leitungen"],
                     merkmaleB: ["Tief gegabelter Schwanz mit langen Spießen", "Rote Kehle und heller Bauch",
                                 "Sitzt gern auf Leitungen und Zäunen"],
                     tipp: "Ganz dunkel und sichelförmig heißt Mauersegler. Der ist nicht einmal mit Schwalben verwandt."),
        Verwechslung(id: "bussard-milan", gruppe: "Vögel",
                     artA: "Buteo buteo", artB: "Milvus milvus",
                     merkmaleA: ["Kurzer, gerundeter Schwanz", "Sitzt oft auf Zaunpfählen am Feldrand"],
                     merkmaleB: ["Tief gegabelter, rostroter Schwanz", "Lange, schmale Flügel, dauernd am Drehen"],
                     tipp: "Gegabelter Schwanz heißt Milan."),
        Verwechslung(id: "falke-sperber", gruppe: "Vögel",
                     artA: "Falco tinnunculus", artB: "Accipiter nisus",
                     merkmaleA: ["Lange, spitze Flügel", "Rüttelt auf der Stelle über der Wiese"],
                     merkmaleB: ["Kurze, gerundete Flügel und langer Schwanz",
                                 "Jagt in schnellem Flug hinter Hecken hervor"],
                     tipp: "Wer rüttelt, ist ein Turmfalke. Der Sperber überrascht aus der Deckung."),
        Verwechslung(id: "wasserhuehner", gruppe: "Vögel",
                     artA: "Gallinula chloropus", artB: "Fulica atra",
                     merkmaleA: ["Roter Schnabel mit gelber Spitze", "Weiße Striche an der Flanke, weißer Unterschwanz"],
                     merkmaleB: ["Weißer Schnabel und weiße Stirnblesse", "Taucht häufig und ist schiefergrau"],
                     tipp: "Weiße Blesse heißt Blässhuhn."),
        Verwechslung(id: "star-amsel", gruppe: "Vögel",
                     artA: "Sturnus vulgaris", artB: "Turdus merula",
                     merkmaleA: ["Kurzer Schwanz, spitzer Schnabel, helle Punkte im Gefieder",
                                 "Läuft hastig über den Rasen und bildet große Schwärme"],
                     merkmaleB: ["Langer Schwanz, Männchen tiefschwarz mit gelbem Ring ums Auge",
                                 "Hüpft und zieht Würmer aus dem Boden"],
                     tipp: "Kurzer Schwanz und Punkte heißt Star."),
        Verwechslung(id: "spechte", gruppe: "Vögel",
                     artA: "Dendrocopos major", artB: "Dryobates minor",
                     merkmaleA: ["Etwa amselgroß", "Große weiße Schulterflecken", "Roter Unterbauch"],
                     merkmaleB: ["Nur spatzengroß", "Kein Rot am Bauch", "Rücken quer gebändert statt mit Schulterflecken"],
                     tipp: "Rot unterm Bauch heißt Buntspecht. Der Kleinspecht ist wirklich winzig."),
        Verwechslung(id: "baumlaeufer-kleiber", gruppe: "Vögel",
                     artA: "Sitta europaea", artB: "Certhia brachydactyla",
                     merkmaleA: ["Blaugrauer Rücken, rostfarbene Unterseite", "Läuft auch kopfüber den Stamm hinab"],
                     merkmaleB: ["Rindenfarben gesprenkelt, weiße Unterseite", "Klettert immer nur spiralig nach oben"],
                     tipp: "Nur der Kleiber läuft kopfüber nach unten."),

        // MARK: Insekten
        Verwechslung(id: "hummeln", gruppe: "Insekten",
                     artA: "Bombus terrestris", artB: "Bombus lapidarius",
                     merkmaleA: ["Zwei gelbe Binden und weißes Hinterende"],
                     merkmaleB: ["Ganz schwarz mit leuchtend orangerotem Hinterende"],
                     tipp: "Weißes Hinterende heißt Erdhummel, rotes heißt Steinhummel."),
        Verwechslung(id: "biene-wespe", gruppe: "Insekten",
                     artA: "Apis mellifera", artB: "Vespula vulgaris",
                     merkmaleA: ["Bräunlich und deutlich behaart", "Pollenhöschen an den Hinterbeinen"],
                     merkmaleB: ["Glänzend gelb und schwarz, fast kahl", "Sehr schmale Wespentaille"],
                     tipp: "Behaart und bräunlich heißt Biene."),
        Verwechslung(id: "hornisse-wespe", gruppe: "Insekten",
                     artA: "Vespa crabro", artB: "Vespula vulgaris",
                     merkmaleA: ["Deutlich größer als alle anderen", "Vorderkörper rotbraun", "Tiefes, brummendes Fliegen"],
                     merkmaleB: ["Etwa daumennagelgroß", "Kommt an Kuchen und Limonade"],
                     tipp: "Rotbraun und groß heißt Hornisse. Sie ist friedlich und streng geschützt."),
        Verwechslung(id: "schwebfliege", gruppe: "Insekten",
                     artA: "Episyrphus balteatus", artB: "Vespula vulgaris",
                     merkmaleA: ["Nur zwei Flügel", "Riesige Augen, kann in der Luft stehen", "Hat keinen Stachel"],
                     merkmaleB: ["Vier Flügel", "Läuft nervös über den Tisch", "Kann stechen"],
                     tipp: "Wer in der Luft stehen bleibt und zwei Flügel hat, ist eine Schwebfliege."),
        Verwechslung(id: "marienkaefer", gruppe: "Insekten",
                     artA: "Coccinella septempunctata", artB: "Harmonia axyridis",
                     merkmaleA: ["Immer sieben Punkte", "Halsschild mit zwei weißen Ecken"],
                     merkmaleB: ["Punktzahl schwankt von null bis neunzehn", "Schwarzes M-Zeichen auf dem weißen Halsschild"],
                     tipp: "M auf dem Halsschild heißt eingewanderter Asiatischer Marienkäfer."),
        Verwechslung(id: "weisslinge", gruppe: "Insekten",
                     artA: "Pieris rapae", artB: "Pieris brassicae",
                     merkmaleA: ["Flügelspitze nur grau angedeutet", "Spannweite etwa vier Zentimeter"],
                     merkmaleB: ["Breite, tiefschwarze Flügelspitze", "Spannweite bis sechs Zentimeter"],
                     tipp: "Viel Schwarz an der Spitze heißt Großer Kohlweißling."),
        Verwechslung(id: "vanessa", gruppe: "Insekten",
                     artA: "Vanessa atalanta", artB: "Vanessa cardui",
                     merkmaleA: ["Schwarze Flügel mit leuchtend roter Binde und weißen Flecken"],
                     merkmaleB: ["Orangebraun mit schwarzem Muster, wirkt insgesamt sandfarben"],
                     tipp: "Rote Binde auf Schwarz heißt Admiral."),
        Verwechslung(id: "grosslibellen", gruppe: "Insekten",
                     artA: "Anax imperator", artB: "Aeshna cyanea",
                     merkmaleA: ["Hinterleib himmelblau mit durchgehender schwarzer Mittellinie", "Brust einfarbig grün"],
                     merkmaleB: ["Hinterleib blau und grün gefleckt wie ein Mosaik", "Zwei breite grüne Streifen auf der Brust"],
                     tipp: "Durchgehende Linie heißt Königslibelle, Flecken heißen Mosaikjungfer."),
        Verwechslung(id: "mai-juni", gruppe: "Insekten",
                     artA: "Melolontha melolontha", artB: "Amphimallon solstitiale",
                     merkmaleA: ["Gezackte weiße Dreiecke an der Seite des Hinterleibs", "Große fächerförmige Fühler"],
                     merkmaleB: ["Kleiner und hell behaart", "Fliegt erst Ende Juni abends in Schwärmen"],
                     tipp: "Weiße Zacken an der Seite heißt Maikäfer."),
        Verwechslung(id: "hirsch-nashorn", gruppe: "Insekten",
                     artA: "Lucanus cervus", artB: "Oryctes nasicornis",
                     merkmaleA: ["Männchen mit großen Oberkiefern wie ein Geweih"],
                     merkmaleB: ["Männchen mit einem gebogenen Horn auf dem Kopf", "Glänzend rotbraun und walzenförmig"],
                     tipp: "Geweih am Maul heißt Hirschkäfer, Horn auf dem Kopf heißt Nashornkäfer."),
        Verwechslung(id: "heupferd-grille", gruppe: "Insekten",
                     artA: "Tettigonia viridissima", artB: "Gryllus campestris",
                     merkmaleA: ["Grasgrün mit langen fadenförmigen Fühlern", "Weibchen mit säbelförmigem Legebohrer"],
                     merkmaleB: ["Glänzend schwarz mit großem flachem Kopf", "Zirpt tagsüber vor seiner Erdhöhle"],
                     tipp: "Grün mit Säbel heißt Heupferd, schwarz am Loch heißt Feldgrille."),

        // MARK: Amphibien
        Verwechslung(id: "froesche", gruppe: "Amphibien",
                     artA: "Rana temporaria", artB: "Pelophylax lessonae",
                     merkmaleA: ["Brauner Schläfenfleck hinter dem Auge", "Stumpfe Schnauze",
                                 "Lebt im Sommer an Land, weit weg vom Wasser"],
                     merkmaleB: ["Grasgrün mit hellem Rückenstreifen", "Sitzt am Wasserrand und springt hinein",
                                 "Männchen quaken mit Schallblasen an den Mundwinkeln"],
                     tipp: "Dunkler Schläfenfleck heißt Grasfrosch. Grün am Wasser heißt Teichfrosch."),
        Verwechslung(id: "kroeten", gruppe: "Amphibien",
                     artA: "Bufo bufo", artB: "Bufotes viridis",
                     merkmaleA: ["Warzig braun mit kupferfarbenen Augen", "Läuft statt zu hüpfen"],
                     merkmaleB: ["Hell mit scharf abgegrenzten grünen Flecken", "Ruf wie ein lang zirpender Vogel"],
                     tipp: "Grüne Flecken heißt Wechselkröte."),
        Verwechslung(id: "molche", gruppe: "Amphibien",
                     artA: "Ichthyosaura alpestris", artB: "Lissotriton vulgaris",
                     merkmaleA: ["Bauch leuchtend orange und ohne jeden Fleck", "Flanken blau getönt"],
                     merkmaleB: ["Bauch gelblich mit dunklen Punkten", "Kehle gepunktet"],
                     tipp: "Ungefleckter oranger Bauch heißt Bergmolch."),

        // MARK: Säugetiere
        Verwechslung(id: "hase-kaninchen", gruppe: "Säugetiere",
                     artA: "Lepus europaeus", artB: "Oryctolagus cuniculus",
                     merkmaleA: ["Lange Ohren mit schwarzer Spitze", "Lebt einzeln über der Erde in einer Mulde"],
                     merkmaleB: ["Kürzere Ohren ohne schwarze Spitze", "Lebt in Kolonien im Erdbau"],
                     tipp: "Schwarze Ohrenspitzen heißt Feldhase."),
        Verwechslung(id: "reh-hirsch", gruppe: "Säugetiere",
                     artA: "Capreolus capreolus", artB: "Cervus elaphus",
                     merkmaleA: ["Etwa so groß wie ein großer Hund", "Bock mit kurzem Geweih mit höchstens drei Enden"],
                     merkmaleB: ["So groß wie ein kleines Pferd", "Hirsch mit mächtigem verzweigtem Geweih, röhrt im September"],
                     tipp: "Ein Reh ist kein Hirschkind, es bleibt klein."),
        Verwechslung(id: "marder", gruppe: "Säugetiere",
                     artA: "Martes foina", artB: "Martes martes",
                     merkmaleA: ["Weißer Kehlfleck, der sich gegabelt bis auf die Vorderbeine zieht", "Lebt gern an Häusern"],
                     merkmaleB: ["Gelblich oranger Kehlfleck in einem Stück", "Lebt im Wald und klettert viel"],
                     tipp: "Weiß und gegabelt heißt Steinmarder, gelb und rund heißt Baummarder."),
        Verwechslung(id: "eichhorn-schlaefer", gruppe: "Säugetiere",
                     artA: "Sciurus vulgaris", artB: "Glis glis",
                     merkmaleA: ["Rot bis schwarzbraun mit Pinselohren", "Am Tag unterwegs"],
                     merkmaleB: ["Grau mit großen dunklen Augen", "Nur nachts unterwegs, schläft sieben Monate"],
                     tipp: "Pinselohren und tagaktiv heißt Eichhörnchen."),
        Verwechslung(id: "maeuse", gruppe: "Säugetiere",
                     artA: "Mus musculus", artB: "Apodemus sylvaticus",
                     merkmaleA: ["Graubraun, Bauch nur wenig heller", "Kleine Augen und Ohren, lebt an Häusern"],
                     merkmaleB: ["Oberseite rotbraun, Bauch scharf abgegrenzt weiß", "Sehr große Augen und Ohren, springt weit"],
                     tipp: "Große Augen und weißer Bauch heißt Waldmaus."),

        // MARK: Schnecken und Spinnen
        Verwechslung(id: "schnecken", gruppe: "Weichtiere",
                     artA: "Helix pomatia", artB: "Cepaea hortensis",
                     merkmaleA: ["Großes, einfarbig hellbraunes Gehäuse, fast so groß wie ein Tischtennisball"],
                     merkmaleB: ["Kleines Gehäuse mit dunklen Bändern, oft gelb", "Weißer Mundrand am Gehäuse"],
                     tipp: "Bänder heißt Bänderschnecke, groß und einfarbig heißt Weinbergschnecke."),
        Verwechslung(id: "spinnen", gruppe: "Spinnentiere",
                     artA: "Araneus diadematus", artB: "Argiope bruennichi",
                     merkmaleA: ["Weißes Kreuz aus Flecken auf dem Rücken"],
                     merkmaleB: ["Gelb und schwarz gestreift wie eine Wespe", "Zickzack-Band mitten im Netz"],
                     tipp: "Zickzack im Netz heißt Wespenspinne."),

        // MARK: Reptilien (erscheinen, sobald das Lexikon sie kennt)
        Verwechslung(id: "eidechsen", gruppe: "Reptilien",
                     artA: "Lacerta agilis", artB: "Zootoca vivipara",
                     merkmaleA: ["Männchen zur Paarungszeit grell grün an den Flanken", "Kräftig gebaut mit großem Kopf"],
                     merkmaleB: ["Kleiner und bräunlich mit dunklem Rückenstreifen", "Bringt lebende Junge zur Welt"],
                     tipp: "Grüne Flanken heißt Zauneidechse."),
        Verwechslung(id: "blindschleiche", gruppe: "Reptilien",
                     artA: "Anguis fragilis", artB: "Natrix natrix",
                     merkmaleA: ["Beinlose Echse mit beweglichen Augenlidern", "Glatt und glänzend, Ende stumpf"],
                     merkmaleB: ["Schlange mit großen Bauchschuppen und gespaltener Zunge", "Zwei helle Mondflecken im Nacken"],
                     tipp: "Blinzeln kann nur die Blindschleiche, sie ist eine Echse ohne Beine."),
        Verwechslung(id: "nattern", gruppe: "Reptilien",
                     artA: "Natrix natrix", artB: "Coronella austriaca",
                     merkmaleA: ["Zwei helle, mondförmige Flecken im Nacken", "Schwimmt gern und frisst Frösche"],
                     merkmaleB: ["Dunkle Flecken in zwei Reihen auf dem Rücken", "Dunkler Streifen über das Auge"],
                     tipp: "Gelbe Mondflecken im Nacken heißt Ringelnatter."),
    ]

    /// Nur Paare, zu denen das Lexikon beide Arten kennt, sonst gäbe es keine Karten dazu.
    static func spielbar() -> [Verwechslung] {
        let katalog = ArtenKatalog.geteilt
        return alle.filter {
            katalog.eintrag(fuer: $0.artA) != nil && katalog.eintrag(fuer: $0.artB) != nil
        }
    }

    func eintraege() -> (a: ArtEintrag, b: ArtEintrag)? {
        let katalog = ArtenKatalog.geteilt
        guard let a = katalog.eintrag(fuer: artA), let b = katalog.eintrag(fuer: artB) else { return nil }
        return (a, b)
    }

    /// Eine Frage: ein Merkmal und die Art, zu der es gehört.
    struct Frage: Identifiable {
        let id = UUID()
        let paar: Verwechslung
        let merkmal: String
        let richtigIstA: Bool
    }

    /// Zieht eine Frage aus diesem Paar.
    func frage() -> Frage {
        let nehmeA = Bool.random() ? !merkmaleA.isEmpty : merkmaleB.isEmpty
        if nehmeA, let m = merkmaleA.randomElement() {
            return Frage(paar: self, merkmal: m, richtigIstA: true)
        }
        if let m = merkmaleB.randomElement() {
            return Frage(paar: self, merkmal: m, richtigIstA: false)
        }
        return Frage(paar: self, merkmal: tipp, richtigIstA: true)
    }

    /// Eine Trainingsrunde: erst Paare, die man noch nicht gemeistert hat.
    static func runde(laenge: Int = 6, gelernt: [String]) -> [Frage] {
        let paare = spielbar()
        guard !paare.isEmpty else { return [] }
        let offen = paare.filter { !gelernt.contains($0.id) }.shuffled()
        let rest = paare.filter { gelernt.contains($0.id) }.shuffled()
        return (offen + rest).prefix(laenge).map { $0.frage() }
    }
}
