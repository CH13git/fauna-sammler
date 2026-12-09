import Foundation

/// Ein Tier im Kampf.
struct Kaempfer: Identifiable {
    let id = UUID()
    let taxon: Taxon
    var werte: Kampfwerte
    let stufe: Int
    var leben: Double
    var spezialBenutzt = false
    var panzerAktiv = false
    var ausweichen = false
    var getarnt = false
    /// Wie oft das Tier schon gedroht hat (die Wirkung nimmt ab).
    var gedroht = 0
    /// Nur für die Anzeige: letzte Veränderung der Lebenspunkte.
    var letzterSchaden: Double = 0

    init(taxon: Taxon, stufe: Int = 1, sterne: Int = 1) {
        self.taxon = taxon
        self.stufe = stufe
        werte = Kampfwerte.fuer(taxon, stufe: stufe, sterne: sterne)
        leben = werte.leben
    }

    var besiegt: Bool { leben <= 0 }
    var name: String { taxon.deutsch }
}

/// Gegner: Figuren mit festen Teams, freigeschaltet über das Level.
struct Gegnerfigur: Identifiable {
    let id: String
    let name: String
    let beschreibung: String
    let symbol: String
    let arena: Arena
    let abLevel: Int
    let team: [Taxon]
    let stufe: Int
    let belohnung: Int

    private static func s(_ wiss: String, _ de: String, k: String, o: String, f: String, st: String = "Chordata") -> Taxon {
        Taxon(wissenschaftlich: wiss, deutsch: de, rang: .art, stamm: st, klasse: k, ordnung: o, familie: f,
              gattung: String(wiss.split(separator: " ").first ?? ""))
    }

    /// Die Geschichte der Figur: Kapitel für Kapitel. Das erste steht vor dem ersten Kampf,
    /// jedes weitere schaltet ein Sieg frei. So wird aus einem Gegner eine Person.
    var kapitel: [String] {
        switch id {
        case "imkerin":
            return ["Ida hat vierzig Völker und kennt jede Blüte im Umkreis von drei Kilometern. Sie misstraut jedem, der Bienen und Wespen verwechselt.",
                    "Nach dem Kampf zeigt sie dir ihre Waage unter dem Stock: jedes Gramm pro Tag verrät, was gerade blüht.",
                    "Sie gibt dir eine Tüte Saatgut. „Wildblumen. Keine bunte Mischung aus dem Baumarkt, die ist für die Mülltonne.“"]
        case "teich":
            return ["Tom watet seit dreißig Jahren durch dasselbe Schilf. Er sagt, der Teich sei ein Tagebuch, man müsse nur lesen können.",
                    "Er zeigt dir, wie man kescht, ohne den Grund aufzuwühlen, und wie man Molche an der Kehle unterscheidet.",
                    "Er vertraut dir seine Zählkarte für die Krötenwanderung an. Die führt sonst niemand außer ihm."]
        case "kaefer":
            return ["Karla dreht jeden Stein um und legt ihn genau so zurück. Wer das nicht tut, bekommt Ärger mit ihr.",
                    "Sie erklärt dir den Unterschied zwischen Laufkäfer und Mistkäfer, bis du ihn im Schlaf aufsagen kannst.",
                    "Sie nimmt dich mit zu ihrem besten Totholzhaufen. Die Stelle verrät sie niemandem sonst."]
        case "nacht":
            return ["Nils geht seine Runde, seit die Straßenlaternen noch gelb waren. Er weiß, welche Lampe welche Falter anzieht.",
                    "Er leiht dir seinen Fledermausdetektor und zeigt, wie man Zwerg- und Breitflügelfledermaus am Knattern erkennt.",
                    "Er sagt, du siehst inzwischen mehr als die meisten am Tag. Von ihm ist das ein großes Lob."]
        case "foersterin":
            return ["Frieda hat den Wald von ihrer Mutter übernommen. Sie kennt jeden Hochsitz und jede Wildwechselspur.",
                    "Sie nimmt dich zur Dämmerung mit an den Waldrand und sagt zwei Stunden kein Wort. Dann kommt das Rudel.",
                    "Sie trägt dich in ihr Revierbuch ein. „Wer hier etwas zählt, gehört dazu.“"]
        default:
            return ["Paula hat vier Bestimmungsbücher geschrieben und das dickste nie veröffentlicht, weil es nie fertig wird.",
                    "Sie liest deine Fundliste wie ein Prüfer und findet zwei Verwechslungen. Beide hast du danach nie wieder gemacht.",
                    "Sie fragt, ob du deine Daten melden willst. Von ihr ist das die höchste Form von Respekt."]
        }
    }

    /// Jede Revanche macht die Figur stärker, höchstens um drei Stufen.
    func stufeNach(_ siege: Int) -> Int { stufe + min(siege, 3) }

    /// Der erste Sieg bringt die volle Belohnung, Revanchen weniger, aber nie nichts.
    func belohnungNach(_ siege: Int) -> Int {
        siege == 0 ? belohnung : max(40, belohnung / (siege + 2))
    }

    /// Was die Figur vor dem Kampf sagt, und wie sie auf Sieg oder Niederlage reagiert.
    var spruch: String {
        switch id {
        case "imkerin": return "Zeig mir, was du über Blütenbesucher weißt!"
        case "teich": return "Vorsicht, hier ist es rutschig. Und meine Tiere sind schneller als du denkst."
        case "kaefer": return "Sechs Beine, ein Panzer, keine Angst. Los geht's!"
        case "nacht": return "Im Dunkeln gelten andere Regeln, Kleiner."
        case "foersterin": return "Der Wald gehört allen. Aber heute gehört er mir."
        default: return "Ich habe 40 Jahre geforscht. Überzeug mich."
        }
    }
    /// Spruch, wenn die Figur gewinnt.
    var spruchSieg: String {
        switch id {
        case "imkerin": return "Üb noch ein bisschen. Und pflanz Wildblumen, das hilft uns beiden."
        case "teich": return "Nächstes Mal schaust du erst, wer da im Schilf sitzt."
        case "kaefer": return "Unterschätze niemals einen Käfer."
        case "nacht": return "Gute Nacht. Komm wieder, wenn du nachtaktive Tiere im Team hast."
        case "foersterin": return "Noch nicht. Aber du warst näher dran, als du denkst."
        default: return "Weiterforschen. Das ist die einzige Antwort, die ich kenne."
        }
    }
    /// Spruch, wenn die Figur verliert.
    var spruchNiederlage: String {
        switch id {
        case "imkerin": return "Stark! Du weißt mehr über Bienen als die halbe Nachbarschaft."
        case "teich": return "Alle Achtung. Du darfst jederzeit mit mir durchs Schilf waten."
        case "kaefer": return "Gewonnen. Hier, mein bester Stein zum Umdrehen gehört dir."
        case "nacht": return "Du siehst im Dunkeln. Das können nicht viele."
        case "foersterin": return "Der Wald kennt dich jetzt. Behandle ihn gut."
        default: return "Beeindruckend. Ich schreibe deinen Namen in mein Buch."
        }
    }

    static let alle: [Gegnerfigur] = [
        Gegnerfigur(id: "imkerin", name: "Imkerin Ida", beschreibung: "Kennt jede Blüte auf der Wiese.",
                    symbol: "camera.macro", arena: .wiese, abLevel: 1, team: [
                        s("Apis mellifera", "Westliche Honigbiene", k: "Insecta", o: "Hymenoptera", f: "Apidae", st: "Arthropoda"),
                        s("Bombus terrestris", "Dunkle Erdhummel", k: "Insecta", o: "Hymenoptera", f: "Apidae", st: "Arthropoda"),
                    ], stufe: 1, belohnung: 100),
        Gegnerfigur(id: "teich", name: "Teichforscher Tom", beschreibung: "Watet am liebsten mit Gummistiefeln durchs Schilf.",
                    symbol: "drop.fill", arena: .teich, abLevel: 3, team: [
                        s("Rana temporaria", "Grasfrosch", k: "Amphibia", o: "Anura", f: "Ranidae"),
                        s("Anas platyrhynchos", "Stockente", k: "Aves", o: "Anseriformes", f: "Anatidae"),
                        s("Ardea cinerea", "Graureiher", k: "Aves", o: "Pelecaniformes", f: "Ardeidae"),
                    ], stufe: 2, belohnung: 200),
        Gegnerfigur(id: "kaefer", name: "Käfersammlerin Karla", beschreibung: "Dreht jeden Stein im Wald um.",
                    symbol: "ladybug.fill", arena: .wald, abLevel: 5, team: [
                        s("Carabus auronitens", "Goldglanz-Laufkäfer", k: "Insecta", o: "Coleoptera", f: "Carabidae", st: "Arthropoda"),
                        s("Melolontha melolontha", "Feldmaikäfer", k: "Insecta", o: "Coleoptera", f: "Scarabaeidae", st: "Arthropoda"),
                        s("Lucanus cervus", "Hirschkäfer", k: "Insecta", o: "Coleoptera", f: "Lucanidae", st: "Arthropoda"),
                    ], stufe: 3, belohnung: 300),
        Gegnerfigur(id: "nacht", name: "Nachtwächter Nils", beschreibung: "Unterwegs, wenn alle anderen schlafen.",
                    symbol: "moon.stars.fill", arena: .siedlung, abLevel: 8, team: [
                        s("Erinaceus europaeus", "Braunbrustigel", k: "Mammalia", o: "Eulipotyphla", f: "Erinaceidae"),
                        s("Pipistrellus pipistrellus", "Zwergfledermaus", k: "Mammalia", o: "Chiroptera", f: "Vespertilionidae"),
                        s("Asio otus", "Waldohreule", k: "Aves", o: "Strigiformes", f: "Strigidae"),
                    ], stufe: 3, belohnung: 400),
        Gegnerfigur(id: "foersterin", name: "Försterin Frieda", beschreibung: "Hüterin des großen Waldes.",
                    symbol: "tree.fill", arena: .wald, abLevel: 12, team: [
                        s("Vulpes vulpes", "Rotfuchs", k: "Mammalia", o: "Carnivora", f: "Canidae"),
                        s("Sus scrofa", "Wildschwein", k: "Mammalia", o: "Artiodactyla", f: "Suidae"),
                        s("Strix aluco", "Waldkauz", k: "Aves", o: "Strigiformes", f: "Strigidae"),
                        s("Cervus elaphus", "Rothirsch", k: "Mammalia", o: "Artiodactyla", f: "Cervidae"),
                    ], stufe: 4, belohnung: 600),
        Gegnerfigur(id: "professorin", name: "Professorin Paula", beschreibung: "Hat das dickste Bestimmungsbuch der Welt.",
                    symbol: "graduationcap.fill", arena: .himmel, abLevel: 15, team: [
                        s("Bubo bubo", "Uhu", k: "Aves", o: "Strigiformes", f: "Strigidae"),
                        s("Meles meles", "Dachs", k: "Mammalia", o: "Carnivora", f: "Mustelidae"),
                        s("Buteo buteo", "Mäusebussard", k: "Aves", o: "Accipitriformes", f: "Accipitridae"),
                        s("Vespa crabro", "Hornisse", k: "Insecta", o: "Hymenoptera", f: "Vespidae", st: "Arthropoda"),
                        s("Anax imperator", "Große Königslibelle", k: "Insecta", o: "Odonata", f: "Aeshnidae", st: "Arthropoda"),
                    ], stufe: 5, belohnung: 1000),
    ]
}

/// Ablauf eines Kampfes, Runde für Runde.
@MainActor
final class Kampf: ObservableObject {
    /// Die vier Aktionen plus der Tierwechsel. `guete` ist das Ergebnis des Geschick-Balkens
    /// (0 bis 1) und verstärkt oder schwächt die Aktion.
    enum Aktion {
        case angriff(guete: Double)
        case faehigkeit(guete: Double)
        case tarnen
        case drohen
        case wechsel(Int)
    }

    @Published var spieler: [Kaempfer]
    @Published var gegner: [Kaempfer]
    @Published var aktivSpieler = 0
    @Published var aktivGegner = 0
    @Published var protokoll: [String] = []
    @Published var ende: Bool?    // true = gewonnen, false = verloren

    let arena: Arena
    let nacht: Bool

    init(spieler: [Kaempfer], gegner: [Kaempfer], arena: Arena, nacht: Bool = Kampf.istNacht()) {
        self.spieler = spieler
        self.gegner = gegner
        self.arena = arena
        self.nacht = nacht
        protokoll = ["Kampf in der Arena \(arena.rawValue)" + (nacht ? " bei Nacht: Nachtaktive Tiere sind stärker." : " am Tag.")]
    }

    /// Ungefähre Nacht in Deutschland nach Monat (Sonnenauf- und -untergang).
    nonisolated static func istNacht(_ datum: Date = Date()) -> Bool {
        let cal = Calendar.current
        let monat = cal.component(.month, from: datum)
        let stunde = cal.component(.hour, from: datum)
        let (auf, unter): (Int, Int) = {
            switch monat {
            case 12, 1: return (8, 16)
            case 2, 11: return (7, 17)
            case 3, 10: return (7, 18)
            case 4, 9: return (6, 20)
            default: return (5, 21)
            }
        }()
        return stunde < auf || stunde >= unter
    }

    func faktor(_ a: Kaempfer, gegen b: Kaempfer) -> (Double, [String]) {
        var f = 1.0
        var gruende: [String] = []
        if a.werte.lebensraum == arena.lebensraum { f *= 1.25; gruende.append("Heimvorteil") }
        if a.werte.lebensraum.schlaegt == b.werte.lebensraum { f *= 1.25; gruende.append("\(a.werte.lebensraum.rawValue) schlägt \(b.werte.lebensraum.rawValue)") }
        if nacht && a.werte.nachtaktiv { f *= 1.25; gruende.append("nachtaktiv") }
        if !nacht && a.werte.nachtaktiv { f *= 0.9 }
        let kette = a.werte.nahrung.gegen(b.werte.nahrung)
        if kette != 1.0 {
            f *= kette
            if let t = a.werte.nahrung.text(gegen: b.werte.nahrung) { gruende.append(t) }
        }
        return (f, gruende)
    }

    /// Vorschau für die Anzeige, ohne etwas zu verändern.
    var hinweis: String? {
        guard ende == nil, spieler.indices.contains(aktivSpieler), gegner.indices.contains(aktivGegner) else { return nil }
        let a = spieler[aktivSpieler].werte.nahrung
        let b = gegner[aktivGegner].werte.nahrung
        return a.text(gegen: b)
    }

    /// Ein Angriff von a auf b. Gibt neue Werte zurück.
    private func angreifen(_ a: inout Kaempfer, _ b: inout Kaempfer, spezial: Bool, guete: Double = 0.5) {
        var (f, gruende) = faktor(a, gegen: b)
        var sicher = false
        if spezial, let s = a.werte.spezial, !a.spezialBenutzt {
            a.spezialBenutzt = true
            protokoll.append("\(a.name) setzt \(s.rawValue) ein!")
            switch s {
            case .echoortung: sicher = true
            case .stich: f *= 2
            case .sturzflug: f *= 1.8
            case .panzer:
                a.panzerAktiv = true
                protokoll.append("\(a.name) zieht sich in den Panzer zurück.")
                return
            case .flucht:
                a.ausweichen = true
                protokoll.append("\(a.name) ist bereit auszuweichen.")
                return
            case .netz:
                b.werte.tempo *= 0.7
                protokoll.append("\(b.name) hängt im Netz fest und wird langsamer.")
            case .gift:
                protokoll.append("\(a.name) zeigt seine Warnfarben.")
            }
        }
        if b.ausweichen && !sicher {
            b.ausweichen = false
            protokoll.append("\(b.name) weicht blitzschnell aus!")
            return
        }
        if b.getarnt && !sicher {
            b.getarnt = false
            protokoll.append("\(a.name) findet \(b.name) nicht: getarnt.")
            return
        }
        let ausweichChance = sicher ? 0 : max(0, min(0.25, (b.werte.tempo - a.werte.tempo) / 200))
        if Double.random(in: 0..<1) < ausweichChance {
            protokoll.append("\(b.name) weicht aus.")
            return
        }
        // Geschick: 0 = schlecht getimt (×0,7), 1 = genau im grünen Bereich (×1,3).
        let geschick = 0.7 + 0.6 * min(max(guete, 0), 1)
        var schaden = max(3, a.werte.kraft * f * geschick - b.werte.abwehr * 0.4) * Double.random(in: 0.9...1.0)
        if b.panzerAktiv { schaden /= 2; b.panzerAktiv = false }
        b.leben -= schaden
        b.letzterSchaden = schaden
        if guete > 0.8 { gruende.append("genau getroffen") }
        var zeile = "\(a.name) trifft \(b.name): \(Int(schaden.rounded())) Schaden"
        if !gruende.isEmpty { zeile += " (" + gruende.joined(separator: ", ") + ")" }
        protokoll.append(zeile)
        if b.werte.spezial == .gift {
            a.leben -= 5
            protokoll.append("\(a.name) verliert 5 Lebenspunkte durch Gift.")
        }
        if b.besiegt { protokoll.append("\(b.name) ist k. o. und zieht sich zurück.") }
    }

    func runde(_ aktion: Aktion) {
        guard ende == nil else { return }
        switch aktion {
        case .wechsel(let i):
            guard spieler.indices.contains(i), !spieler[i].besiegt else { return }
            aktivSpieler = i
            protokoll.append("Du schickst \(spieler[i].name) in den Kampf.")
            gegnerZug()
            pruefeEnde()
            return
        case .tarnen:
            spieler[aktivSpieler].getarnt = true
            protokoll.append("\(spieler[aktivSpieler].name) verharrt und wird unsichtbar.")
            gegnerZug()
            pruefeEnde()
            return
        case .drohen:
            var g = gegner[aktivGegner]
            let runter = max(0.6, 1 - 0.2 / Double(spieler[aktivSpieler].gedroht + 1))
            g.werte.kraft *= runter
            gegner[aktivGegner] = g
            spieler[aktivSpieler].gedroht += 1
            protokoll.append("\(spieler[aktivSpieler].name) macht sich groß und droht. \(g.name) greift vorsichtiger an.")
            gegnerZug()
            pruefeEnde()
            return
        case .angriff(let guete), .faehigkeit(let guete):
            let spezial: Bool = { if case .faehigkeit = aktion { return true } else { return false } }()
            let spielerZuerst = spieler[aktivSpieler].werte.tempo >= gegner[aktivGegner].werte.tempo
            if spielerZuerst {
                spielerZug(spezial, guete: guete)
                if !gegner[aktivGegner].besiegt && !spieler[aktivSpieler].besiegt { gegnerZug() }
            } else {
                gegnerZug()
                if !spieler[aktivSpieler].besiegt && !gegner[aktivGegner].besiegt {
                    spielerZug(spezial, guete: guete)
                }
            }
            pruefeEnde()
        }
    }

    private func spielerZug(_ spezial: Bool, guete: Double) {
        var a = spieler[aktivSpieler]
        var b = gegner[aktivGegner]
        angreifen(&a, &b, spezial: spezial, guete: guete)
        spieler[aktivSpieler] = a
        gegner[aktivGegner] = b
    }

    private func gegnerZug() {
        var a = gegner[aktivGegner]
        var b = spieler[aktivSpieler]
        let spezial = a.werte.spezial != nil && !a.spezialBenutzt && Double.random(in: 0..<1) < 0.35
        angreifen(&a, &b, spezial: spezial, guete: Double.random(in: 0.3...0.75))
        gegner[aktivGegner] = a
        spieler[aktivSpieler] = b
    }

    private func pruefeEnde() {
        if gegner[aktivGegner].besiegt {
            if let n = gegner.firstIndex(where: { !$0.besiegt }) {
                aktivGegner = n
                protokoll.append("Der Gegner schickt \(gegner[n].name).")
            } else {
                ende = true
                protokoll.append("Gewonnen!")
                return
            }
        }
        if spieler[aktivSpieler].besiegt {
            if let n = spieler.firstIndex(where: { !$0.besiegt }) {
                aktivSpieler = n
                protokoll.append("\(spieler[n].name) übernimmt.")
            } else {
                ende = false
                protokoll.append("Alle deine Tiere sind k. o. Sammle mehr Tiere und versuch es nochmal!")
            }
        }
    }
}
