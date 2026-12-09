import Foundation
import SwiftData

/// Vergibt Belohnungen, die sich aus dem gesamten Album ergeben: Zielstufen, Saison-Aufgaben,
/// Saison-Abzeichen. Jede Belohnung hängt an einer eindeutigen Kennung in `Bonus`, deshalb kann
/// sie nur einmal kommen. Wird nach jeder gespeicherten Sichtung aufgerufen.
enum Belohnungen {
    struct Vergabe: Identifiable {
        let id = UUID()
        let text: String
        let ep: Int
        let symbol: String
        var wildmark: Int = 0
    }

    /// WildMark zu einer EP-Belohnung: etwa ein Zwanzigstel, aufgerundet.
    static func wildmark(fuer ep: Int) -> Int { max(1, Int((Double(ep) / 20).rounded(.up))) }

    @discardableResult
    static func pruefe(kontext: ModelContext, sichtungen: [Sichtung], spieler: Spieler?) -> [Vergabe] {
        let vorhanden = Set(((try? kontext.fetch(FetchDescriptor<Bonus>())) ?? []).map(\.kennung))
        var neu: [Vergabe] = []
        let jahr = Calendar.current.component(.year, from: Date())

        for ziel in Ziel.alle {
            let stufe = ziel.stand(sichtungen).stufe
            guard stufe > 0 else { continue }
            for s in 1...stufe {
                let kennung = Ziel.bonusKennung(ziel, stufe: s)
                guard !vorhanden.contains(kennung) else { continue }
                let ep = ziel.ep[min(s - 1, ziel.ep.count - 1)]
                let text = "\(ziel.art.name): \(ziel.name), \(ziel.stufen[s - 1]) \(ziel.einheit)"
                let wm = wildmark(fuer: ep)
                kontext.insert(Bonus(kennung: kennung, grund: text, ep: ep))
                neu.append(Vergabe(text: text, ep: ep, symbol: ziel.symbol, wildmark: wm))
                spieler?.marken += wm
                spieler?.merke(text)
            }
        }

        for saison in Saison.alle where saison.laeuft() {
            var alleFertig = true
            for a in saison.aufgaben {
                let stand = Saison.stand(a, sichtungen: sichtungen, saison: saison)
                guard stand >= a.ziel else { alleFertig = false; continue }
                let kennung = "saison-\(saison.id)-\(a.id)-\(jahr)"
                guard !vorhanden.contains(kennung) else { continue }
                let text = "\(saison.name): \(a.titel)"
                let wm = wildmark(fuer: a.ep)
                kontext.insert(Bonus(kennung: kennung, grund: text, ep: a.ep))
                neu.append(Vergabe(text: text, ep: a.ep, symbol: saison.symbol, wildmark: wm))
                spieler?.marken += wm
            }
            let abzeichen = "saison-abzeichen-\(saison.id)-\(jahr)"
            if alleFertig, !vorhanden.contains(abzeichen) {
                let text = "Abzeichen „\(saison.abzeichen)“ (\(saison.name) \(jahr))"
                kontext.insert(Bonus(kennung: abzeichen, grund: text, ep: 300))
                neu.append(Vergabe(text: text, ep: 300, symbol: "rosette", wildmark: 30))
                spieler?.marken += 30
                spieler?.merke(text)
            }
        }

        for exp in Expedition.alle {
            for a in exp.abschnitte where exp.fertig(a, sichtungen: sichtungen) {
                let kennung = Expedition.bonusKennung(exp, abschnitt: a.id)
                guard !vorhanden.contains(kennung) else { continue }
                let text = "\(exp.name): \(a.titel)"
                kontext.insert(Bonus(kennung: kennung, grund: text, ep: a.ep))
                neu.append(Vergabe(text: text, ep: a.ep, symbol: exp.symbol, wildmark: a.wildmark))
                spieler?.marken += a.wildmark
            }
            let fertigKennung = Expedition.abschlussKennung(exp)
            if exp.erledigt(sichtungen) == exp.abschnitte.count, !vorhanden.contains(fertigKennung) {
                let text = "Expedition abgeschlossen: \(exp.name)"
                kontext.insert(Bonus(kennung: fertigKennung, grund: text, ep: exp.abschlussEP))
                neu.append(Vergabe(text: text, ep: exp.abschlussEP, symbol: "flag.checkered",
                                   wildmark: exp.abschlussWM))
                spieler?.marken += exp.abschlussWM
                spieler?.merke(text)
            }
        }

        // Nahrungsnetz: die erste Kette aus zwei und aus drei Ebenen.
        let eigeneArten = Set(sichtungen.filter { !$0.istHaustierOderZoo }.map(\.scientificName))
        let eigene = eigeneArten.compactMap { ArtenKatalog.geteilt.eintrag(fuer: $0) }
        let laenge = Nahrungsnetz.laengsteKette(eigene)
        if laenge >= 2 {
            for l in 2...max(2, laenge) where l <= 3 {
                let kennung = Nahrungsnetz.bonusKennung(laenge: l)
                guard !vorhanden.contains(kennung) else { continue }
                let ep = Nahrungsnetz.bonusEP(laenge: l)
                let text = "Nahrungskette über \(l) Ebenen geschlossen"
                kontext.insert(Bonus(kennung: kennung, grund: text, ep: ep))
                neu.append(Vergabe(text: text, ep: ep, symbol: "point.3.connected.trianglepath.dotted",
                                   wildmark: wildmark(fuer: ep)))
                spieler?.marken += wildmark(fuer: ep)
                spieler?.merke(text)
            }
        }

        // Naturkalender: ein Ereignis im laufenden Fenster erledigt, einmal pro Jahr.
        for ereignis in Naturereignis.alle where ereignis.laeuft() && ereignis.erledigt(sichtungen) {
            let kennung = Naturereignis.bonusKennung(ereignis, jahr: jahr)
            guard !vorhanden.contains(kennung) else { continue }
            let text = "Naturkalender: \(ereignis.name)"
            kontext.insert(Bonus(kennung: kennung, grund: text, ep: ereignis.ep))
            neu.append(Vergabe(text: text, ep: ereignis.ep, symbol: ereignis.symbol,
                               wildmark: ereignis.wildmark))
            spieler?.marken += ereignis.wildmark
            spieler?.merke(text)
        }

        // Volle Sammelserien: Glanzkarte, EP und WildMark, jede Serie einmal.
        var anzahlen: [String: Int] = [:]
        for s in sichtungen where !s.istHaustierOderZoo { anzahlen[s.scientificName, default: 0] += 1 }
        for serie in Serie.alle where serie.voll(anzahlen) {
            let kennung = Serie.bonusKennung(serie)
            guard !vorhanden.contains(kennung) else { continue }
            let text = "Serie vollständig: \(serie.name)"
            kontext.insert(Bonus(kennung: kennung, grund: text, ep: serie.ep))
            neu.append(Vergabe(text: text, ep: serie.ep, symbol: "sparkles", wildmark: serie.wildmark))
            spieler?.marken += serie.wildmark
            spieler?.merke("Glanzkarte verdient: \(serie.name)")
            if let sp = spieler, !sp.glanzkarten.contains(serie.id) { sp.glanzkarten.append(serie.id) }
        }

        if !neu.isEmpty { try? kontext.save() }
        return neu
    }

    /// Alle verdienten Saison-Abzeichen (Name der Saison und Jahr), für das Profil.
    static func saisonAbzeichen(_ boni: [Bonus]) -> [(name: String, jahr: Int)] {
        boni.compactMap { b in
            let teile = b.kennung.split(separator: "-")
            guard b.kennung.hasPrefix("saison-abzeichen-"), teile.count >= 4,
                  let jahr = Int(teile[teile.count - 1]),
                  let saison = Saison.alle.first(where: { $0.id == teile[2...(teile.count - 2)].joined(separator: "-") })
            else { return nil }
            return (saison.abzeichen, jahr)
        }
        .sorted { $0.jahr > $1.jahr }
    }
}
