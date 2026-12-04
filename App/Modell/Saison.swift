import Foundation

/// Natur-Saisons statt erfundener Events: echte Zeitfenster im Jahr, in denen in Deutschland
/// bestimmte Tiere unterwegs sind. Kein Countdown, kein Druck. Wer eine Saison verpasst,
/// bekommt sie im nächsten Jahr wieder.
struct Saison: Identifiable {
    struct Aufgabe: Identifiable {
        let id: String
        let titel: String
        let ziel: Int
        let ep: Int
        let passt: (Sichtung) -> Bool
        /// true = verschiedene Arten zählen, false = einzelne Sichtungen zählen
        let nachArten: Bool
    }

    let id: String
    let name: String
    let erklaerung: String
    let symbol: String
    /// Monate, in denen die Saison läuft (1 = Januar).
    let monate: [Int]
    let abzeichen: String
    let aufgaben: [Aufgabe]

    func laeuft(_ datum: Date = Date()) -> Bool {
        monate.contains(Calendar.current.component(.month, from: datum))
    }

    /// Nächster Monatsname, in dem die Saison beginnt (für die Vorschau).
    func naechsterStart(_ datum: Date = Date()) -> String {
        let cal = Calendar.current
        let jetzt = cal.component(.month, from: datum)
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        let namen = f.standaloneMonthSymbols ?? []
        guard namen.count == 12, let erster = monate.sorted().first else { return "" }
        let kommend = monate.sorted().first { $0 > jetzt } ?? erster
        return namen[kommend - 1]
    }

    var zeitraum: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        let namen = f.shortStandaloneMonthSymbols ?? []
        guard namen.count == 12, let a = monate.first, let b = monate.last else { return "" }
        return a == b ? namen[a - 1] : "\(namen[a - 1])–\(namen[b - 1])"
    }

    // MARK: Die Saisons

    private static func arten(_ s: [Sichtung], _ passt: (Sichtung) -> Bool) -> Int {
        Set(s.filter { $0.rang == .art && passt($0) }.map(\.scientificName)).count
    }

    static let alle: [Saison] = [
        Saison(id: "amphibien", name: "Amphibienwanderung",
               erklaerung: "Sobald es nachts über 5 °C wird und es regnet, wandern Frösche, Kröten und Molche zu ihren Laichgewässern. Oft über Straßen. Wer jetzt abends unterwegs ist, sieht viele Arten auf einmal.",
               symbol: "drop.fill", monate: [2, 3, 4], abzeichen: "Krötenretter",
               aufgaben: [
                Aufgabe(id: "amphibien-arten", titel: "3 Amphibienarten finden", ziel: 3, ep: 250,
                        passt: { $0.klasse == "Amphibia" }, nachArten: true),
                Aufgabe(id: "amphibien-laich", titel: "Laich oder Kaulquappen fotografieren", ziel: 1, ep: 150,
                        passt: { ["egg", "larva"].contains($0.lifeStage ?? "") && $0.klasse == "Amphibia" }, nachArten: false),
               ]),
        Saison(id: "fruehblueher", name: "Erste Insekten",
               erklaerung: "Mit den ersten warmen Tagen tauchen überwinterte Schmetterlinge, Hummelköniginnen und Wildbienen auf. Die Hummeln, die du jetzt siehst, sind fast alle Königinnen auf Nestsuche.",
               symbol: "sun.max.fill", monate: [3, 4, 5], abzeichen: "Frühlingsbote",
               aufgaben: [
                Aufgabe(id: "fruehling-hummel", titel: "2 Hautflügler finden (Bienen, Hummeln, Wespen)", ziel: 2, ep: 200,
                        passt: { $0.ordnung == "Hymenoptera" }, nachArten: true),
                Aufgabe(id: "fruehling-falter", titel: "2 Schmetterlingsarten finden", ziel: 2, ep: 200,
                        passt: { $0.ordnung == "Lepidoptera" }, nachArten: true),
               ]),
        Saison(id: "brutzeit", name: "Brutzeit",
               erklaerung: "Vögel singen jetzt am meisten, weil sie Reviere abgrenzen. Bitte Abstand halten und keine Nester aufsuchen. Jungvögel am Boden sind meist nicht verlassen.",
               symbol: "bird.fill", monate: [4, 5, 6], abzeichen: "Vogelkundler",
               aufgaben: [
                Aufgabe(id: "brut-arten", titel: "6 Vogelarten finden", ziel: 6, ep: 300,
                        passt: { $0.klasse == "Aves" }, nachArten: true),
                Aufgabe(id: "brut-jung", titel: "Einen Jungvogel fotografieren (aus der Ferne)", ziel: 1, ep: 150,
                        passt: { $0.lifeStage == "juvenile" && $0.klasse == "Aves" }, nachArten: false),
               ]),
        Saison(id: "hochsommer", name: "Schmetterlingssommer",
               erklaerung: "Die Hauptzeit für Falter, Libellen und Heuschrecken. An einem warmen Tag auf einer blühenden Wiese findest du mehr Arten als sonst im ganzen Monat.",
               symbol: "leaf.fill", monate: [6, 7, 8], abzeichen: "Wiesenforscher",
               aufgaben: [
                Aufgabe(id: "sommer-falter", titel: "5 Schmetterlingsarten finden", ziel: 5, ep: 300,
                        passt: { $0.ordnung == "Lepidoptera" }, nachArten: true),
                Aufgabe(id: "sommer-libelle", titel: "2 Libellenarten finden", ziel: 2, ep: 200,
                        passt: { $0.ordnung == "Odonata" }, nachArten: true),
                Aufgabe(id: "sommer-heuschrecke", titel: "2 Heuschreckenarten finden", ziel: 2, ep: 200,
                        passt: { $0.ordnung == "Orthoptera" }, nachArten: true),
               ]),
        Saison(id: "nachtfalter", name: "Nachtschicht",
               erklaerung: "In den warmen Nächten fliegen Nachtfalter, und Fledermäuse jagen über Wiesen und Teichen. Eine Lampe an einer weißen Wand reicht, um Falter anzulocken.",
               symbol: "moon.stars.fill", monate: [6, 7, 8], abzeichen: "Nachtschwärmer",
               aufgaben: [
                Aufgabe(id: "nacht-falter", titel: "3 Nachtfalterarten finden", ziel: 3, ep: 300,
                        passt: { ["Noctuidae", "Geometridae", "Sphingidae", "Erebidae"].contains($0.familie ?? "") }, nachArten: true),
                Aufgabe(id: "nacht-fledermaus", titel: "Eine Fledermaus sichten", ziel: 1, ep: 250,
                        passt: { $0.ordnung == "Chiroptera" }, nachArten: false),
               ]),
        Saison(id: "pilzzeit", name: "Hirschbrunft und Vogelzug",
               erklaerung: "Im Herbst röhren die Hirsche, Kraniche und Gänse ziehen in großen Trupps, und viele Insekten suchen ein Winterquartier. Oft im Haus.",
               symbol: "wind", monate: [9, 10, 11], abzeichen: "Herbstbeobachter",
               aufgaben: [
                Aufgabe(id: "herbst-zug", titel: "3 Vogelarten im Zug oder auf Rast finden", ziel: 3, ep: 250,
                        passt: { $0.klasse == "Aves" }, nachArten: true),
                Aufgabe(id: "herbst-saeuger", titel: "Ein Säugetier sichten", ziel: 1, ep: 200,
                        passt: { $0.klasse == "Mammalia" }, nachArten: false),
               ]),
        Saison(id: "winter", name: "Wintergäste",
               erklaerung: "Jetzt sind Vögel am leichtesten zu beobachten: keine Blätter, wenig Nahrung, viele an Futterstellen. Dazu kommen Wintergäste aus dem Norden wie Seidenschwanz oder Bergfink.",
               symbol: "snowflake", monate: [12, 1, 2], abzeichen: "Winterzähler",
               aufgaben: [
                Aufgabe(id: "winter-voegel", titel: "8 Vogelarten finden", ziel: 8, ep: 350,
                        passt: { $0.klasse == "Aves" }, nachArten: true),
                Aufgabe(id: "winter-spuren", titel: "Ein Säugetier oder seine Spuren finden", ziel: 1, ep: 200,
                        passt: { $0.klasse == "Mammalia" }, nachArten: false),
               ]),
    ]

    static var laufende: [Saison] { alle.filter { $0.laeuft() } }
    static var kommende: [Saison] { alle.filter { !$0.laeuft() } }

    /// Stand einer Aufgabe. Es zählen nur Sichtungen aus dem laufenden Saisonzeitraum.
    static func stand(_ a: Aufgabe, sichtungen: [Sichtung], saison: Saison) -> Int {
        let cal = Calendar.current
        let jetzt = Date()
        let jahr = cal.component(.year, from: jetzt)
        let passend = sichtungen.filter { s in
            guard !s.istHaustierOderZoo, a.passt(s) else { return false }
            let m = cal.component(.month, from: s.eventDate)
            guard saison.monate.contains(m) else { return false }
            // Dezember bis Februar gehört zur gleichen Saison: Vorjahr-Dezember zählt mit.
            let j = cal.component(.year, from: s.eventDate)
            if saison.monate.contains(12) && saison.monate.contains(1) {
                return j == jahr || (j == jahr - 1 && m == 12) || (j == jahr + 1 && m <= 2)
            }
            return j == jahr
        }
        return a.nachArten ? arten(passend) { _ in true } : passend.count
    }
}
