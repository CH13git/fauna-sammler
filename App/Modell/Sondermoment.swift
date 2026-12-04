import SwiftUI

/// Seltene Momente beim Fund. Nichts davon ist erfunden: es sind Dinge, die beim Beobachten
/// wirklich vorkommen, und die man deshalb auch wirklich erst einmal haben muss. Ein Sondermoment
/// gibt eine eigene Karte mit eigenem Rahmen, zusätzliche EP und WildMark.
struct Sondermoment: Identifiable {
    let id: String
    let name: String
    let text: String
    let symbol: String
    let ep: Int
    let wildmark: Int
    /// Wie wahrscheinlich dieser Moment ist, wenn seine Bedingung erfüllt ist (0 bis 1).
    let chance: Double
    /// Bedingung aus echten Daten: passt der Moment überhaupt zu diesem Fund?
    let passt: (Sichtung, ArtEintrag?) -> Bool

    static let alle: [Sondermoment] = [
        Sondermoment(id: "schwarm", name: "Schwarm", text: "Viele Tiere auf einmal, das sieht man selten so.",
                     symbol: "circle.grid.3x3.fill", ep: 150, wildmark: 15, chance: 1.0,
                     passt: { s, _ in s.individualCount >= 10 }),
        Sondermoment(id: "erstfund", name: "Erstfund im Revier",
                     text: "Diese Art war in diesem Gebiet noch nicht gemeldet.",
                     symbol: "flag.badge.ellipsis", ep: 120, wildmark: 12, chance: 0.5,
                     passt: { s, e in (e?.funde ?? 0) < 200 && s.rang == .art }),
        Sondermoment(id: "ausserhalb", name: "Außerhalb der Saison",
                     text: "Diese Art ist um diese Zeit normalerweise nicht unterwegs. Besonders interessant für die Forschung.",
                     symbol: "calendar.badge.exclamationmark", ep: 200, wildmark: 20, chance: 1.0,
                     passt: { s, e in
                         guard let e, e.monate.reduce(0, +) > 50 else { return false }
                         let m = Calendar.current.component(.month, from: s.eventDate)
                         return !e.hatSaison(monat: m)
                     }),
        Sondermoment(id: "jugend", name: "Nachwuchs",
                     text: "Ein Jungtier oder eine frühe Entwicklungsstufe. Beweist, dass die Art hier auch brütet oder ablegt.",
                     symbol: "leaf.circle.fill", ep: 130, wildmark: 13, chance: 0.8,
                     passt: { s, _ in
                         guard let st = s.lifeStage else { return false }
                         return st != Lebensstadium.erwachsen.rawValue
                     }),
        Sondermoment(id: "daemmerung", name: "Dämmerungsfund",
                     text: "In der Dämmerung oder nachts gefunden. Die Zeit, in der die meisten Tiere unterwegs sind und die wenigsten Menschen.",
                     symbol: "moon.stars.fill", ep: 100, wildmark: 10, chance: 0.4,
                     passt: { s, _ in
                         let h = Calendar.current.component(.hour, from: s.eventDate)
                         return h >= 21 || h < 5
                     }),
        Sondermoment(id: "selten", name: "Glücksfund",
                     text: "Eine Art, die kaum jemand zu sehen bekommt.",
                     symbol: "sparkles", ep: 250, wildmark: 25, chance: 1.0,
                     passt: { _, e in (e?.sterne ?? 1) >= 5 }),
        Sondermoment(id: "rote-liste", name: "Rote-Liste-Art",
                     text: "Diese Art gilt weltweit als gefährdet. Deine Meldung ist hier besonders wertvoll. Bitte lass sie in Ruhe.",
                     symbol: "shield.lefthalf.filled", ep: 220, wildmark: 22, chance: 1.0,
                     passt: { _, e in e?.gefaehrdung?.warnt == true }),
        Sondermoment(id: "perfekt", name: "Perfektes Belegfoto",
                     text: "Scharf, groß im Bild, bis zur Art bestimmt. So sehen Fotos aus, die eine Bestimmung wirklich belegen.",
                     symbol: "checkmark.seal.fill", ep: 120, wildmark: 12, chance: 0.6,
                     passt: { s, _ in s.fotoSterne == 3 && s.rang == .art }),
    ]

    static func nach(_ id: String?) -> Sondermoment? {
        guard let id else { return nil }
        return alle.first { $0.id == id }
    }

    /// Prüft alle Momente und zieht höchstens einen. Reihenfolge der Liste entscheidet bei Gleichstand.
    static func ziehe(_ s: Sichtung, eintrag: ArtEintrag?) -> Sondermoment? {
        guard !s.istHaustierOderZoo else { return nil }
        let moeglich = alle.filter { $0.passt(s, eintrag) }
        for m in moeglich.sorted(by: { $0.ep > $1.ep }) where Double.random(in: 0..<1) < m.chance {
            return m
        }
        return nil
    }

    var farbe: Color {
        switch id {
        case "selten", "rote-liste": return Color(red: 0.90, green: 0.45, blue: 0.30)
        case "ausserhalb", "erstfund": return Color(red: 0.42, green: 0.55, blue: 0.95)
        case "daemmerung": return Color(red: 0.45, green: 0.40, blue: 0.80)
        default: return Color(red: 0.30, green: 0.70, blue: 0.52)
        }
    }
}

/// Das Zeichen der WildMark: eine Sechskant-Münze mit einem W, dessen mittlere Spitze
/// als Nadelbaum geformt ist.
struct WildMarkZeichen: View {
    var groesse: CGFloat = 20

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: groesse * 0.18)
                .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.84, blue: 0.40),
                                              Color(red: 0.80, green: 0.60, blue: 0.16)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .rotationEffect(.degrees(45))
                .frame(width: groesse * 0.74, height: groesse * 0.74)
            Text("W")
                .font(.system(size: groesse * 0.52, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.26, green: 0.20, blue: 0.05))
                .offset(y: groesse * 0.02)
            Image(systemName: "triangle.fill")
                .font(.system(size: groesse * 0.2))
                .foregroundStyle(Color(red: 0.16, green: 0.42, blue: 0.22))
                .offset(y: -groesse * 0.24)
        }
        .frame(width: groesse, height: groesse)
    }
}

/// Anzeige eines WildMark-Betrags, z. B. „25 WM“.
struct WildMarkBetrag: View {
    let betrag: Int
    var groesse: CGFloat = 18
    var farbe: Color = .primary

    var body: some View {
        HStack(spacing: 4) {
            WildMarkZeichen(groesse: groesse)
            Text("\(betrag) WM")
                .font(.system(size: groesse * 0.8, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(farbe)
        }
    }
}
