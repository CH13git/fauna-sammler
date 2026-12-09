import Foundation
import SwiftUI

/// Der Naturkalender: Ereignisse, die wirklich draußen stattfinden, mit Zeitfenster und
/// Countdown. Wer in einem laufenden Fenster eine passende Art findet, bekommt EP und WildMark,
/// einmal pro Jahr. Dadurch gibt es einen Grund, im Februar zum Tümpel und im Oktober zum
/// Waldrand zu gehen.
struct Naturereignis: Identifiable {
    let id: String
    let name: String
    /// Was passiert, in einem Satz.
    let text: String
    /// Was man konkret tun kann.
    let tipp: String
    let symbol: String
    let farbe: Color
    /// Beginn und Ende als (Monat, Tag).
    let von: (monat: Int, tag: Int)
    let bis: (monat: Int, tag: Int)
    /// Arten, die in diesem Fenster zählen. Leer heißt: jede Art zählt.
    let arten: [String]
    let ep: Int
    let wildmark: Int

    static let alle: [Naturereignis] = [
        Naturereignis(id: "wintervoegel", name: "Stunde der Wintervögel",
                      text: "Jedes Jahr Anfang Januar zählt ganz Deutschland eine Stunde lang die Vögel am Futterhaus. Die Aktion läuft seit 2011 und zeigt, welche Arten im Winter zunehmen und welche verschwinden.",
                      tipp: "Setz dich eine Stunde ans Fenster und notiere von jeder Art die höchste Zahl, die du gleichzeitig siehst. Genau so macht es die echte Zählung.",
                      symbol: "snowflake", farbe: Color(red: 0.42, green: 0.66, blue: 0.84),
                      von: (1, 5), bis: (1, 12),
                      arten: ["Parus major", "Cyanistes caeruleus", "Passer domesticus", "Erithacus rubecula",
                              "Turdus merula", "Chloris chloris", "Pyrrhula pyrrhula", "Sitta europaea",
                              "Dendrocopos major", "Carduelis carduelis"],
                      ep: 250, wildmark: 25),
        Naturereignis(id: "kroetenwanderung", name: "Krötenwanderung",
                      text: "In den ersten milden, feuchten Nächten ab etwa fünf Grad wandern Kröten, Frösche und Molche zu ihrem Laichgewässer. Sie laufen immer zum Teich, in dem sie selbst geschlüpft sind, und queren dabei Straßen.",
                      tipp: "Geh an einem Regenabend mit Taschenlampe und Warnweste an eine Straße nahe einem Teich. Vorsicht, und Tiere nur mit feuchten Händen tragen.",
                      symbol: "drop.fill", farbe: Color(red: 0.36, green: 0.58, blue: 0.56),
                      von: (2, 20), bis: (4, 10),
                      arten: ["Bufo bufo", "Rana temporaria", "Lissotriton vulgaris", "Ichthyosaura alpestris",
                              "Bufotes viridis", "Rana dalmatina", "Triturus cristatus"],
                      ep: 300, wildmark: 30),
        Naturereignis(id: "erstehummel", name: "Die erste Hummel",
                      text: "Hummelköniginnen überwintern allein im Boden und fliegen als Erste wieder los, oft schon bei zwei Grad. Jede einzelne gründet danach ein ganzes Volk.",
                      tipp: "Such an einem sonnigen Märztag Weidenkätzchen oder Krokusse ab. Eine Hummel am Boden ist oft nur erschöpft: ein Tropfen Zuckerwasser hilft.",
                      symbol: "camera.macro", farbe: Color(red: 0.92, green: 0.70, blue: 0.22),
                      von: (3, 1), bis: (4, 15),
                      arten: ["Bombus terrestris", "Bombus lapidarius", "Bombus pascuorum", "Bombus hortorum"],
                      ep: 200, wildmark: 20),
        Naturereignis(id: "froschkonzert", name: "Froschkonzert",
                      text: "Im Frühjahr rufen die Männchen um die Wette. Jede Art hat ihren eigenen Ruf, vom knurrenden Grasfrosch bis zum lachenden Teichfrosch.",
                      tipp: "Geh abends an einen Teich und bleib fünf Minuten still stehen. Erst dann fangen sie wieder an.",
                      symbol: "speaker.wave.3.fill", farbe: Color(red: 0.30, green: 0.62, blue: 0.42),
                      von: (3, 20), bis: (5, 20),
                      arten: ["Rana temporaria", "Pelophylax lessonae", "Pelophylax ridibundus", "Hyla arborea",
                              "Bombina variegata", "Alytes obstetricans"],
                      ep: 220, wildmark: 22),
        Naturereignis(id: "vogelgesang", name: "Morgenkonzert im Mai",
                      text: "Eine Stunde vor Sonnenaufgang singen im Mai fast alle Vögel gleichzeitig. Die Reihenfolge ist jedes Jahr dieselbe: Amsel und Rotkehlchen fangen an, der Buchfink kommt spät.",
                      tipp: "Steh einmal um halb fünf auf und setz dich an den Waldrand. Das vergisst man nicht wieder.",
                      symbol: "music.note", farbe: Color(red: 0.86, green: 0.58, blue: 0.30),
                      von: (5, 1), bis: (5, 31),
                      arten: ["Turdus merula", "Erithacus rubecula", "Fringilla coelebs", "Sylvia atricapilla",
                              "Troglodytes troglodytes", "Phylloscopus collybita", "Turdus philomelos"],
                      ep: 240, wildmark: 24),
        Naturereignis(id: "gartenvoegel", name: "Stunde der Gartenvögel",
                      text: "Die zweite große Zählaktion des Jahres, immer am Wochenende um den Muttertag. Sie zeigt, wie es den Brutvögeln in Gärten und Städten geht.",
                      tipp: "Eine Stunde, ein Standort, von jeder Art die höchste gleichzeitige Zahl. Die Mauersegler über dem Dach nicht vergessen.",
                      symbol: "bird.fill", farbe: Color(red: 0.46, green: 0.70, blue: 0.42),
                      von: (5, 8), bis: (5, 12),
                      arten: [], ep: 250, wildmark: 25),
        Naturereignis(id: "gluehwuermchen", name: "Glühwürmchen",
                      text: "Um die Sommersonnenwende leuchten die Weibchen des Kleinen Leuchtkäfers im Gras, damit die fliegenden Männchen sie finden. Das Licht entsteht ohne Wärme.",
                      tipp: "Warte, bis es wirklich dunkel ist, und such an einem warmen Abend feuchte Wiesenränder und Hecken ab. Taschenlampe ausschalten.",
                      symbol: "sparkle", farbe: Color(red: 0.72, green: 0.78, blue: 0.30),
                      von: (6, 15), bis: (7, 15),
                      arten: ["Lampyris noctiluca", "Lamprohiza splendidula"],
                      ep: 280, wildmark: 28),
        Naturereignis(id: "fledermausnacht", name: "Europäische Fledermausnacht",
                      text: "Am letzten Augustwochenende wird europaweit über Fledermäuse aufgeklärt. Gleichzeitig sind die Jungtiere flügge und fliegen abends in Massen.",
                      tipp: "Stell dich bei Sonnenuntergang an eine Straßenlaterne oder an einen Teich und schau nach oben. Zwergfledermäuse jagen dort mehrere Runden.",
                      symbol: "moon.stars.fill", farbe: Color(red: 0.38, green: 0.34, blue: 0.62),
                      von: (8, 22), bis: (8, 31),
                      arten: ["Pipistrellus pipistrellus", "Nyctalus noctula", "Eptesicus serotinus",
                              "Myotis daubentonii", "Pipistrellus nathusii"],
                      ep: 280, wildmark: 28),
        Naturereignis(id: "schwalbenabflug", name: "Abflug der Schwalben",
                      text: "Im September sammeln sich Rauch- und Mehlschwalben auf Leitungen und ziehen dann nach Afrika. Mauersegler sind längst weg, die fliegen schon Ende Juli.",
                      tipp: "Zähle die Schwalben auf einer Leitung. An manchen Tagen sitzen dort über hundert, am Tag danach keine mehr.",
                      symbol: "wind", farbe: Color(red: 0.48, green: 0.62, blue: 0.78),
                      von: (9, 1), bis: (9, 30),
                      arten: ["Hirundo rustica", "Delichon urbicum", "Apus apus"],
                      ep: 220, wildmark: 22),
        Naturereignis(id: "hirschbrunft", name: "Hirschbrunft",
                      text: "Im Herbst röhren die Rothirsche, um Rivalen einzuschüchtern. Man hört es kilometerweit, besonders in der Dämmerung.",
                      tipp: "Geh in der Dämmerung an einen Waldrand mit Wiese und bleib still und windabwärts. Nicht näher gehen, Brunft ist Stress für die Tiere.",
                      symbol: "speaker.wave.2.fill", farbe: Color(red: 0.70, green: 0.44, blue: 0.24),
                      von: (9, 10), bis: (10, 15),
                      arten: ["Cervus elaphus", "Dama dama", "Capreolus capreolus"],
                      ep: 320, wildmark: 32),
        Naturereignis(id: "kranichzug", name: "Kranichzug",
                      text: "Im Oktober und November ziehen Hunderttausende Kraniche in Keilformation über Deutschland. Man hört sie oft, bevor man sie sieht.",
                      tipp: "Achte an klaren Tagen mit Wind aus Nordost auf Trompetenrufe am Himmel und schau dann nach oben.",
                      symbol: "arrow.down.right.circle.fill", farbe: Color(red: 0.56, green: 0.58, blue: 0.64),
                      von: (10, 1), bis: (11, 20),
                      arten: ["Grus grus", "Anser anser", "Anser fabalis", "Branta leucopsis"],
                      ep: 300, wildmark: 30),
        Naturereignis(id: "winterschlaf", name: "Der Igel geht schlafen",
                      text: "Im November rollt sich der Igel in einem Laubhaufen ein und senkt seine Körpertemperatur auf wenige Grad. Wer jetzt noch wach ist, hat zu wenig Gewicht.",
                      tipp: "Lass im Garten einen Laubhaufen liegen. Einen Igel unter 500 Gramm im November meldest du besser einer Auffangstation.",
                      symbol: "circle.hexagongrid.fill", farbe: Color(red: 0.62, green: 0.50, blue: 0.38),
                      von: (11, 1), bis: (11, 30),
                      arten: ["Erinaceus europaeus"],
                      ep: 200, wildmark: 20),
        Naturereignis(id: "winterfuetterung", name: "Am Futterhaus",
                      text: "Im Winter kommen Vögel verlässlich an eine Futterstelle. Wer gut hinsieht, erkennt die Rangordnung: Kohlmeise vor Blaumeise, Sperling vor Grünfink.",
                      tipp: "Stell eine saubere Futtersäule auf, immer am gleichen Platz, und beobachte sie zehn Minuten am Tag.",
                      symbol: "house.fill", farbe: Color(red: 0.44, green: 0.56, blue: 0.72),
                      von: (12, 1), bis: (12, 31),
                      arten: ["Parus major", "Cyanistes caeruleus", "Passer domesticus", "Chloris chloris",
                              "Erithacus rubecula", "Sitta europaea", "Pyrrhula pyrrhula"],
                      ep: 200, wildmark: 20),
    ]

    // MARK: Zeitfenster

    private static func tag(_ monat: Int, _ t: Int, jahr: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: jahr, month: monat, day: t)) ?? Date()
    }

    /// Beginn und Ende im angegebenen Jahr.
    func fenster(jahr: Int = Calendar.current.component(.year, from: Date())) -> (start: Date, ende: Date) {
        let start = Naturereignis.tag(von.monat, von.tag, jahr: jahr)
        var ende = Naturereignis.tag(bis.monat, bis.tag, jahr: jahr)
        if ende < start { ende = Naturereignis.tag(bis.monat, bis.tag, jahr: jahr + 1) }
        return (start, Calendar.current.date(byAdding: .day, value: 1, to: ende) ?? ende)
    }

    func laeuft(_ jetzt: Date = Date()) -> Bool {
        let f = fenster()
        return jetzt >= f.start && jetzt < f.ende
    }

    /// Tage bis zum Beginn. Negativ heißt: läuft schon oder ist vorbei.
    func tageBis(_ jetzt: Date = Date()) -> Int {
        var start = fenster().start
        if start < jetzt {
            start = fenster(jahr: Calendar.current.component(.year, from: jetzt) + 1).start
        }
        return Calendar.current.dateComponents([.day], from: jetzt, to: start).day ?? 0
    }

    /// Hat man im laufenden Fenster schon eine passende Art gefunden?
    func erledigt(_ sichtungen: [Sichtung], jetzt: Date = Date()) -> Bool {
        treffer(sichtungen, jetzt: jetzt) > 0
    }

    /// Passende Funde im laufenden Fenster.
    func treffer(_ sichtungen: [Sichtung], jetzt: Date = Date()) -> Int {
        let f = fenster()
        return sichtungen.filter { s in
            guard !s.istHaustierOderZoo, s.eventDate >= f.start, s.eventDate < f.ende else { return false }
            return arten.isEmpty || arten.contains(s.scientificName)
        }.count
    }

    /// Die Arten des Ereignisses als Lexikoneinträge.
    func eintraege() -> [ArtEintrag] {
        let katalog = ArtenKatalog.geteilt
        return arten.compactMap { katalog.eintrag(fuer: $0) }
    }

    static func bonusKennung(_ e: Naturereignis, jahr: Int) -> String { "kalender-\(e.id)-\(jahr)" }

    /// Was gerade läuft, nach Ende sortiert.
    static func laufende(_ jetzt: Date = Date()) -> [Naturereignis] {
        alle.filter { $0.laeuft(jetzt) }.sorted { $0.fenster().ende < $1.fenster().ende }
    }

    /// Was als Nächstes kommt, nach Countdown sortiert.
    static func kommende(_ jetzt: Date = Date()) -> [Naturereignis] {
        alle.filter { !$0.laeuft(jetzt) }.sorted { $0.tageBis(jetzt) < $1.tageBis(jetzt) }
    }
}
