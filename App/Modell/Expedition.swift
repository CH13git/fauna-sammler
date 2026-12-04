import Foundation

/// Expeditionen: kleine Missionsketten mit Text statt einer Aufgabenliste. Jede Expedition hat
/// mehrere Abschnitte, die der Reihe nach freigeschaltet werden. Die Bedingungen rechnen sich
/// aus den eigenen Sichtungen, es gibt also nichts, was im Hintergrund mitläuft.
struct Expedition: Identifiable {
    struct Abschnitt: Identifiable {
        let id: String
        let titel: String
        /// Kurzer Text, der erzählt, worum es geht und was man wissen sollte.
        let text: String
        let ziel: Int
        let ep: Int
        /// Zählt verschiedene Arten statt einzelner Sichtungen.
        let nachArten: Bool
        let passt: (Sichtung) -> Bool

        var wildmark: Int { Belohnungen.wildmark(fuer: ep) }
    }

    let id: String
    let name: String
    let ort: String
    let einleitung: String
    let symbol: String
    /// Ab diesem Level sichtbar, damit am Anfang nicht alles auf einmal dasteht.
    let abLevel: Int
    let abschnitte: [Abschnitt]
    /// Belohnung am Ende der ganzen Kette.
    let abschluss: String
    let abschlussEP: Int

    var abschlussWM: Int { Belohnungen.wildmark(fuer: abschlussEP) }

    // MARK: Stand

    /// Stand eines Abschnitts. Die Expedition „Ein Jahr an einem Ort“ rechnet über Monate und
    /// Reviere, nicht über einzelne Sichtungen, darum hier die Ausnahme.
    func stand(_ a: Abschnitt, sichtungen: [Sichtung]) -> Int {
        if id == "jahreslauf" {
            switch a.id {
            case "1": return Ziel.treueMonate(sichtungen).monate
            case "2": return Revier.staende(sichtungen).values.map(\.arten).max() ?? 0
            case "3": return Ziel.alle.first { $0.id == "treue-wiederkehr" }?.wert(sichtungen) ?? 0
            default: break
            }
        }
        let passend = sichtungen.filter { !$0.istHaustierOderZoo && a.passt($0) }
        return a.nachArten
            ? Set(passend.filter { $0.rang == .art }.map(\.scientificName)).count
            : passend.count
    }

    func fertig(_ a: Abschnitt, sichtungen: [Sichtung]) -> Bool {
        stand(a, sichtungen: sichtungen) >= a.ziel
    }

    /// Index des ersten noch offenen Abschnitts, oder nil wenn alles fertig ist.
    func offenerAbschnitt(_ sichtungen: [Sichtung]) -> Int? {
        abschnitte.firstIndex { !fertig($0, sichtungen: sichtungen) }
    }

    func erledigt(_ sichtungen: [Sichtung]) -> Int {
        abschnitte.filter { fertig($0, sichtungen: sichtungen) }.count
    }

    static func bonusKennung(_ e: Expedition, abschnitt: String) -> String { "exp-\(e.id)-\(abschnitt)" }
    static func abschlussKennung(_ e: Expedition) -> String { "exp-\(e.id)-abschluss" }

    // MARK: Die Expeditionen

    static let alle: [Expedition] = [
        Expedition(id: "hauswand", name: "Die Hauswand",
                   ort: "Vor der eigenen Tür",
                   einleitung: "Man muss nicht weit laufen. An einer sonnigen Hauswand, in einer Mauerritze und unter einem Blumentopf leben mehr Tiere, als die meisten Leute vermuten. Die erste Expedition geht ein paar Meter weit.",
                   symbol: "house.fill", abLevel: 1,
                   abschnitte: [
                    Abschnitt(id: "1", titel: "Irgendein Tier finden",
                              text: "Fang mit dem an, was da ist. Eine Fliege zählt genauso wie ein Falke.",
                              ziel: 1, ep: 50, nachArten: false, passt: { _ in true }),
                    Abschnitt(id: "2", titel: "Drei verschiedene Arten",
                              text: "Jetzt genauer: drei Tiere, die du bis zur Art bestimmt hast. Wenn das Foto nicht reicht, nimm den Fragenschlüssel.",
                              ziel: 3, ep: 150, nachArten: true, passt: { _ in true }),
                    Abschnitt(id: "3", titel: "Ein Insekt und eine Spinne",
                              text: "Spinnen sind keine Insekten: sechs Beine gegen acht, und Spinnen haben keine Fühler. Finde von beiden eins.",
                              ziel: 2, ep: 150, nachArten: true,
                              passt: { $0.klasse == "Insecta" || $0.klasse == "Arachnida" }),
                   ],
                   abschluss: "Du hast vor der eigenen Tür angefangen. Das ist genau die Ecke, die in Datenbanken am meisten fehlt, weil alle in Naturschutzgebiete fahren.",
                   abschlussEP: 300),

        Expedition(id: "teich", name: "Der Teich am Ortsrand",
                   ort: "Stehendes Wasser",
                   einleitung: "Ein Teich ist der dichteste Lebensraum, den du zu Fuß erreichst. Über dem Wasser jagen Libellen, am Rand sitzen Frösche, im Schlamm leben Larven. Bitte nichts herausfischen und am Ufer bleiben.",
                   symbol: "drop.fill", abLevel: 3,
                   abschnitte: [
                    Abschnitt(id: "1", titel: "Zwei Libellenarten",
                              text: "Großlibellen halten die Flügel im Sitzen ausgebreitet, Kleinlibellen klappen sie zusammen. Finde zwei Arten.",
                              ziel: 2, ep: 200, nachArten: true, passt: { $0.ordnung == "Odonata" }),
                    Abschnitt(id: "2", titel: "Ein Amphib",
                              text: "Frosch, Kröte oder Molch. Nicht anfassen: die Haut ist durchlässig und empfindlich.",
                              ziel: 1, ep: 150, nachArten: false, passt: { $0.klasse == "Amphibia" }),
                    Abschnitt(id: "3", titel: "Ein Wasservogel",
                              text: "Enten, Reiher, Teichhuhn oder Blässhuhn. Abstand halten, besonders bei Küken.",
                              ziel: 1, ep: 150, nachArten: false, passt: { $0.klasse == "Aves" }),
                    Abschnitt(id: "4", titel: "Eine Larve oder Laich",
                              text: "Kaulquappen, Libellenlarven oder Froschlaich zeigen, dass die Tiere hier nicht nur vorbeikommen, sondern sich fortpflanzen. Das ist für Daten wertvoll.",
                              ziel: 1, ep: 250, nachArten: false,
                              passt: { ["egg", "larva", "nymph"].contains($0.lifeStage ?? "") }),
                   ],
                   abschluss: "Ein Teich, viermal belegt: Räuber, Amphib, Vogel und Nachwuchs. Das ist schon eine kleine Bestandsaufnahme.",
                   abschlussEP: 500),

        Expedition(id: "waldrand", name: "Der Waldrand",
                   ort: "Zwischen Wiese und Wald",
                   einleitung: "Die Grenze zwischen zwei Lebensräumen ist immer die artenreichste Stelle. Am Waldrand trifft die Sonne der Wiese auf die Deckung der Bäume, und beides zieht andere Tiere an.",
                   symbol: "tree.fill", abLevel: 5,
                   abschnitte: [
                    Abschnitt(id: "1", titel: "Vier Vogelarten",
                              text: "Am Waldrand sitzen Vögel gern hoch und singen. Vier Arten, ruhig über mehrere Tage.",
                              ziel: 4, ep: 250, nachArten: true, passt: { $0.klasse == "Aves" }),
                    Abschnitt(id: "2", titel: "Zwei Käferarten",
                              text: "An Totholz und auf Blüten. Viele Käfer sitzen still und lassen sich gut fotografieren.",
                              ziel: 2, ep: 200, nachArten: true, passt: { $0.ordnung == "Coleoptera" }),
                    Abschnitt(id: "3", titel: "Drei Schmetterlingsarten",
                              text: "Falter brauchen Sonne und Blüten. Am besten mittags bei Windstille.",
                              ziel: 3, ep: 250, nachArten: true, passt: { $0.ordnung == "Lepidoptera" }),
                    Abschnitt(id: "4", titel: "Ein Säugetier oder seine Spuren",
                              text: "Reh, Hase, Eichhörnchen, oder Trittsiegel und Fraßspuren. Säugetiere sieht man am ehesten in der Dämmerung.",
                              ziel: 1, ep: 300, nachArten: false, passt: { $0.klasse == "Mammalia" }),
                   ],
                   abschluss: "Vier Tiergruppen an einer Kante im Gelände. Wer das zweimal im Jahr wiederholt, hat eine Reihe, mit der man wirklich etwas anfangen kann.",
                   abschlussEP: 700),

        Expedition(id: "nachtschicht", name: "Nachtschicht",
                   ort: "Nach Sonnenuntergang",
                   einleitung: "Die meisten Tiere sind nachts unterwegs, und kaum jemand meldet sie. Eine weiße Wand mit einer Lampe reicht für Nachtfalter. Nimm jemanden mit und sag zu Hause, wo du bist.",
                   symbol: "moon.stars.fill", abLevel: 7,
                   abschnitte: [
                    Abschnitt(id: "1", titel: "Zwei Nachtfalterarten",
                              text: "Eulenfalter und Spanner kommen ans Licht. Die Lampe nach einer Stunde ausmachen, damit die Tiere weiterfliegen.",
                              ziel: 2, ep: 250, nachArten: true,
                              passt: { ["Noctuidae", "Geometridae", "Sphingidae", "Erebidae"].contains($0.familie ?? "") }),
                    Abschnitt(id: "2", titel: "Eine Fledermaus",
                              text: "Über Wiesen und Teichen jagen sie in der Dämmerung. Kein Blitz, das stört sie.",
                              ziel: 1, ep: 300, nachArten: false, passt: { $0.ordnung == "Chiroptera" }),
                    Abschnitt(id: "3", titel: "Drei Funde nach 21 Uhr",
                              text: "Egal welche Tiere. Es geht um die Uhrzeit: nachts fehlen die Meldungen fast überall.",
                              ziel: 3, ep: 250, nachArten: false,
                              passt: { s in
                                  let h = Calendar.current.component(.hour, from: s.eventDate)
                                  return h >= 21 || h < 5
                              }),
                   ],
                   abschluss: "Nachtschicht geschafft. Du hast Stunden abgedeckt, in denen fast niemand Daten sammelt.",
                   abschlussEP: 600),

        Expedition(id: "jahreslauf", name: "Ein Jahr an einem Ort",
                   ort: "Dein eigenes Revier",
                   einleitung: "Die wertvollste Sache, die du für die Forschung tun kannst, ist unspektakulär: immer wieder an dieselbe Stelle gehen. Erst dann sieht man, was sich verändert. Diese Expedition läuft über Monate.",
                   symbol: "calendar.badge.clock", abLevel: 4,
                   abschnitte: [
                    Abschnitt(id: "1", titel: "Zwei Monate in Folge am gleichen Ort",
                              text: "Such dir eine Stelle, die du oft erreichst. Zwei Monate hintereinander mindestens eine Sichtung dort.",
                              ziel: 2, ep: 200, nachArten: false, passt: { _ in true }),
                    Abschnitt(id: "2", titel: "Zehn Arten an diesem Ort",
                              text: "Jetzt in die Breite: zehn verschiedene Arten an derselben Stelle.",
                              ziel: 10, ep: 350, nachArten: true, passt: { _ in true }),
                    Abschnitt(id: "3", titel: "Eine Art zu zwei Jahreszeiten",
                              text: "Dasselbe Tier im Frühjahr und im Sommer, oder Sommer und Herbst. So sieht man Phänologie, also wann Arten auftreten.",
                              ziel: 1, ep: 400, nachArten: false, passt: { _ in true }),
                   ],
                   abschluss: "Eine Reihe über die Zeit an einem Ort. Genau so entstehen die Daten, mit denen man Veränderungen nachweist.",
                   abschlussEP: 800),
    ]
}
