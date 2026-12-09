import Foundation
import SwiftUI
import CoreLocation

/// Zustand eines Reviers: wie lebendig ist dieser Ort? Die Zahl entsteht aus dem, was man dort
/// gefunden hat, und aus dem, was man dort gebaut hat. Sie ist ehrlich gerechnet und wird im
/// Spiel erklärt, damit man weiß, was der nächste Schritt bringt. Ein gutes Revier schickt
/// stärkere wilde Gegner in den Kampf und zahlt dort mehr.
struct Revierzustand {
    /// Verschiedene Arten im Revier.
    let arten: Int
    /// Verschiedene Tiergruppen: Vielfalt zählt mehr als viele Arten derselben Gruppe.
    let gruppen: Int
    /// Monate, in denen dort etwas gefunden wurde.
    let monate: Int
    /// Gebaute Hilfsmittel (siehe `Ausbau`).
    let bauten: Int

    /// 0 bis 100.
    var punkte: Int {
        let a = min(arten, 20) * 2          // bis 40
        let g = min(gruppen, 5) * 5         // bis 25
        let m = min(monate, 6) * 2          // bis 12
        let b = min(bauten, 8) * 3          // bis 24
        return min(100, a + g + m + b)
    }

    /// 0 karg, 1 belebt, 2 reich, 3 Hotspot.
    var stufe: Int {
        switch punkte {
        case ..<25: return 0
        case ..<50: return 1
        case ..<75: return 2
        default: return 3
        }
    }

    var name: String { ["Karg", "Belebt", "Reich", "Hotspot"][stufe] }
    var symbol: String { ["circle.dotted", "leaf", "leaf.fill", "sparkles"][stufe] }
    var farbe: Color {
        [Color.secondary,
         Color(red: 0.62, green: 0.70, blue: 0.36),
         Color(red: 0.34, green: 0.66, blue: 0.38),
         Color(red: 0.95, green: 0.68, blue: 0.20)][stufe]
    }

    /// Wie viele Stufen die wilden Gegner in diesem Revier draufbekommen.
    var gegnerStufen: Int { stufe }

    /// Der nächste Schritt, der hier am meisten bringt. Immer konkret und machbar.
    var rat: String {
        if gruppen < 3 {
            return "Suche eine andere Tiergruppe. Ein umgedrehter Stein bringt Asseln und Käfer, eine Lampe am Tuch bringt Nachtfalter."
        }
        if bauten == 0 {
            return "Noch kein Ausbau hier. Ein Totholzhaufen kostet 25 WildMark und wirkt schon im ersten Jahr."
        }
        if monate < 3 {
            return "Komm in einem anderen Monat wieder. Dasselbe Revier zeigt im Mai andere Tiere als im Oktober."
        }
        if arten < 20 {
            return "Noch \(20 - arten) Arten bis zum Maximum der Artenwertung. Schau in Ecken, die du noch nie abgesucht hast."
        }
        if bauten < 8 {
            return "Baue weiter aus: jedes Hilfsmittel hebt den Zustand und hilft wirklich den Tieren."
        }
        return "Dieses Revier ist am Anschlag. Such dir ein zweites und mach es genauso stark."
    }

    /// Zustand einer Kachel aus den eigenen Daten.
    static func fuer(kachel: String, sichtungen: [Sichtung], bauten: [Revierbau]) -> Revierzustand {
        var arten = Set<String>()
        var gruppen = Set<String>()
        var monate = Set<Int>()
        for s in sichtungen where !s.istHaustierOderZoo {
            guard let b = s.decimalLatitude, let l = s.decimalLongitude else { continue }
            guard Kachel(CLLocationCoordinate2D(latitude: b, longitude: l)).kennung == kachel else { continue }
            arten.insert(s.scientificName)
            gruppen.insert(Tiergruppe.fuer(s).id)
            monate.insert(Calendar.current.component(.month, from: s.eventDate))
        }
        return Revierzustand(arten: arten.count, gruppen: gruppen.count, monate: monate.count,
                             bauten: bauten.filter { $0.kachel == kachel }.count)
    }

    /// Zustand des Reviers, in dem man gerade steht.
    static func hier(_ ort: CLLocation?, sichtungen: [Sichtung], bauten: [Revierbau]) -> Revierzustand? {
        guard let ort else { return nil }
        return fuer(kachel: Kachel(ort.coordinate).kennung, sichtungen: sichtungen, bauten: bauten)
    }
}

/// Balken mit Zustand, Punkten und dem nächsten Schritt.
struct RevierzustandZeile: View {
    let zustand: Revierzustand
    var zeigeRat = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: zustand.symbol).foregroundStyle(zustand.farbe)
                Text("Zustand: \(zustand.name)").font(.subheadline.bold())
                Spacer()
                Text("\(zustand.punkte) von 100")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            ProgressView(value: Double(zustand.punkte), total: 100).tint(zustand.farbe)
            Text("\(zustand.arten) Arten · \(zustand.gruppen) Gruppen · \(zustand.monate) Monate · \(zustand.bauten) Ausbauten")
                .font(.caption2).foregroundStyle(.secondary)
            if zustand.gegnerStufen > 0 {
                Text("Wilde Gegner hier sind \(zustand.gegnerStufen) Stufen stärker und zahlen mehr.")
                    .font(.caption2).foregroundStyle(zustand.farbe)
            }
            if zeigeRat {
                Text(zustand.rat).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
