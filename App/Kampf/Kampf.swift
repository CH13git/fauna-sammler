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
    enum Aktion { case angriff, spezial, wechsel(Int) }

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

    private func faktor(_ a: Kaempfer, gegen b: Kaempfer) -> (Double, [String]) {
        var f = 1.0
        var gruende: [String] = []
        if a.werte.lebensraum == arena.lebensraum { f *= 1.25; gruende.append("Heimvorteil") }
        if a.werte.lebensraum.schlaegt == b.werte.lebensraum { f *= 1.25; gruende.append("\(a.werte.lebensraum.rawValue) schlägt \(b.werte.lebensraum.rawValue)") }
        if nacht && a.werte.nachtaktiv { f *= 1.25; gruende.append("nachtaktiv") }
        if !nacht && a.werte.nachtaktiv { f *= 0.9 }
        return (f, gruende)
    }

    /// Ein Angriff von a auf b. Gibt neue Werte zurück.
    private func angreifen(_ a: inout Kaempfer, _ b: inout Kaempfer, spezial: Bool) {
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
        let ausweichChance = sicher ? 0 : max(0, min(0.25, (b.werte.tempo - a.werte.tempo) / 200))
        if Double.random(in: 0..<1) < ausweichChance {
            protokoll.append("\(b.name) weicht aus.")
            return
        }
        var schaden = max(3, a.werte.kraft * f - b.werte.abwehr * 0.4) * Double.random(in: 0.85...1.0)
        if b.panzerAktiv { schaden /= 2; b.panzerAktiv = false }
        b.leben -= schaden
        var zeile = "\(a.name) trifft \(b.name): \(Int(schaden.rounded())) Schaden"
        if !gruende.isEmpty { zeile += " (" + gruende.joined(separator: ", ") + ")" }
        protokoll.append(zeile)
        if b.werte.spezial == .gift {
            a.leben -= 5
            protokoll.append("\(a.name) verliert 5 Lebenspunkte durch Gift.")
        }
        if b.besiegt { protokoll.append("\(b.name) flieht aus dem Kampf.") }
    }

    func runde(_ aktion: Aktion) {
        guard ende == nil else { return }
        if case .wechsel(let i) = aktion {
            guard spieler.indices.contains(i), !spieler[i].besiegt else { return }
            aktivSpieler = i
            protokoll.append("Du schickst \(spieler[i].name) in den Kampf.")
            gegnerZug()
            pruefeEnde()
            return
        }
        let spezial: Bool = { if case .spezial = aktion { return true } else { return false } }()
        let spielerZuerst = spieler[aktivSpieler].werte.tempo >= gegner[aktivGegner].werte.tempo
        if spielerZuerst {
            spielerZug(spezial)
            if !gegner[aktivGegner].besiegt && !spieler[aktivSpieler].besiegt { gegnerZug() }
        } else {
            gegnerZug()
            if !spieler[aktivSpieler].besiegt && !gegner[aktivGegner].besiegt { spielerZug(spezial) }
        }
        pruefeEnde()
    }

    private func spielerZug(_ spezial: Bool) {
        var a = spieler[aktivSpieler]
        var b = gegner[aktivGegner]
        angreifen(&a, &b, spezial: spezial)
        spieler[aktivSpieler] = a
        gegner[aktivGegner] = b
    }

    private func gegnerZug() {
        var a = gegner[aktivGegner]
        var b = spieler[aktivSpieler]
        let spezial = a.werte.spezial != nil && !a.spezialBenutzt && Double.random(in: 0..<1) < 0.35
        angreifen(&a, &b, spezial: spezial)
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
                protokoll.append("Verloren. Sammle mehr Tiere und versuch es nochmal!")
            }
        }
    }
}
