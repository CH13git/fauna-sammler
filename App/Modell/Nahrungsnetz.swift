import Foundation
import SwiftUI

/// Das Nahrungsnetz: Wer frisst wen. Das Netz zeigt die Rollen im Ökosystem, nicht jede
/// einzelne Mahlzeit. Es füllt sich mit dem, was man selbst gefunden hat, und eine geschlossene
/// Kette vom Insekt bis zum Räuber gibt einen Bonus.
enum Nahrungsnetz {
    enum Ebene: Int, CaseIterable, Identifiable {
        case pflanze = 0, pflanzenfresser, insektenfresser, raeuber
        var id: Int { rawValue }

        var name: String {
            switch self {
            case .pflanze: return "Pflanzen"
            case .pflanzenfresser: return "Pflanzenfresser und Insekten"
            case .insektenfresser: return "Insektenfresser"
            case .raeuber: return "Räuber"
            }
        }

        var erklaerung: String {
            switch self {
            case .pflanze: return "Die Grundlage von allem. Pflanzen sammelt diese App nicht, aber ohne sie gibt es kein Netz."
            case .pflanzenfresser: return "Fressen Pflanzen: Raupen, Käfer, Schnecken, Rehe, Mäuse."
            case .insektenfresser: return "Leben von Insekten: Meisen, Fledermäuse, Igel, Frösche, Libellen."
            case .raeuber: return "Oben im Netz: Fuchs, Eule, Greifvogel, Marder."
            }
        }

        var farbe: Color {
            switch self {
            case .pflanze: return Color(red: 0.44, green: 0.64, blue: 0.32)
            case .pflanzenfresser: return Color(red: 0.86, green: 0.70, blue: 0.26)
            case .insektenfresser: return Color(red: 0.32, green: 0.60, blue: 0.74)
            case .raeuber: return Color(red: 0.76, green: 0.36, blue: 0.30)
            }
        }

        var symbol: String {
            switch self {
            case .pflanze: return "leaf.fill"
            case .pflanzenfresser: return "ant.fill"
            case .insektenfresser: return "bird.fill"
            case .raeuber: return "hare.fill"
            }
        }
    }

    /// Ebene einer Art, aus ihrer Rolle in der Nahrungskette.
    static func ebene(_ e: ArtEintrag) -> Ebene {
        switch Nahrung.fuer(e.taxon) {
        case .raubtier: return .raeuber
        case .insektenfresser: return .insektenfresser
        case .allesfresser: return .insektenfresser
        case .pflanzenfresser, .insekt: return .pflanzenfresser
        }
    }

    /// Frisst der eine den anderen? Nur zwischen benachbarten Ebenen, und ein Räuber nimmt
    /// auch kleinere Räuber. Das ist die Rollenlogik, keine Aussage über einen bestimmten Ort.
    static func frisst(_ jaeger: ArtEintrag, _ beute: ArtEintrag) -> Bool {
        guard jaeger.key != beute.key else { return false }
        let oben = ebene(jaeger)
        let unten = ebene(beute)
        switch oben {
        case .raeuber: return unten == .insektenfresser || unten == .pflanzenfresser
        case .insektenfresser: return unten == .pflanzenfresser
        default: return false
        }
    }

    /// Was von den eigenen Arten diese Art frisst.
    static func beute(_ art: ArtEintrag, eigene: [ArtEintrag]) -> [ArtEintrag] {
        eigene.filter { frisst(art, $0) }
    }

    /// Welche eigenen Arten diese Art fressen.
    static func jaeger(_ art: ArtEintrag, eigene: [ArtEintrag]) -> [ArtEintrag] {
        eigene.filter { frisst($0, art) }
    }

    /// Geschlossene Ketten aus eigenen Arten: Pflanzenfresser, Insektenfresser, Räuber.
    /// Höchstens ein paar Beispiele, damit die Anzeige lesbar bleibt.
    static func ketten(_ eigene: [ArtEintrag], hoechstens: Int = 6) -> [[ArtEintrag]] {
        let unten = eigene.filter { ebene($0) == .pflanzenfresser }
        let mitte = eigene.filter { ebene($0) == .insektenfresser }
        let oben = eigene.filter { ebene($0) == .raeuber }
        var gefunden: [[ArtEintrag]] = []
        for m in mitte {
            guard let u = unten.first(where: { frisst(m, $0) }) else { continue }
            if let o = oben.first(where: { frisst($0, m) }) {
                gefunden.append([u, m, o])
            } else {
                gefunden.append([u, m])
            }
            if gefunden.count >= hoechstens { break }
        }
        return gefunden.sorted { $0.count > $1.count }
    }

    /// Längste gefundene Kette.
    static func laengsteKette(_ eigene: [ArtEintrag]) -> Int {
        ketten(eigene, hoechstens: 30).map(\.count).max() ?? 0
    }

    static func bonusKennung(laenge: Int) -> String { "netz-kette-\(laenge)" }
    static func bonusEP(laenge: Int) -> Int { laenge == 3 ? 300 : 150 }
}

/// Das Netz als Ansicht: vier Ebenen, die eigenen Arten einsortiert. Tippt man eine Art an,
/// zeigt die App, was sie frisst und wer sie frisst.
struct NetzSeite: View {
    let eigene: [ArtEintrag]

    @State private var gewaehlt: ArtEintrag?

    var body: some View {
        VStack(spacing: 14) {
            Text("Dein Nahrungsnetz: alles, was du gefunden hast, nach seiner Rolle einsortiert. Tippe ein Tier an, dann siehst du, was es frisst und wer es frisst.")
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).padding(.horizontal, 20)

            if eigene.isEmpty {
                Text("Noch keine Funde im Netz. Jedes neue Tier hängt sich von selbst ein.")
                    .font(.footnote).foregroundStyle(.secondary).padding()
            }

            if let g = gewaehlt {
                auswahl(g)
            }

            ForEach(Nahrungsnetz.Ebene.allCases.reversed()) { ebene in
                ebenenZeile(ebene)
            }

            ketten
        }
    }

    private func ebenenZeile(_ ebene: Nahrungsnetz.Ebene) -> some View {
        let arten = eigene.filter { Nahrungsnetz.ebene($0) == ebene }
            .sorted { $0.name < $1.name }
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: ebene.symbol).foregroundStyle(ebene.farbe)
                Text(ebene.name).font(.subheadline.bold())
                Spacer()
                if ebene != .pflanze {
                    Text("\(arten.count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            Text(ebene.erklaerung).font(.caption2).foregroundStyle(.secondary)

            if ebene == .pflanze {
                HStack(spacing: 8) {
                    ForEach(["leaf.fill", "tree.fill", "camera.macro"], id: \.self) { sym in
                        Image(systemName: sym)
                            .font(.title3)
                            .foregroundStyle(ebene.farbe.opacity(0.7))
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(ebene.farbe.opacity(0.14)))
                    }
                    Text("Gras, Blüten, Blätter, Holz")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            } else if arten.isEmpty {
                Text("Hier fehlt noch alles.").font(.caption2).foregroundStyle(.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(arten) { e in
                            knoten(e, ebene: ebene)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
        .padding(.horizontal, 12)
    }

    private func knoten(_ e: ArtEintrag, ebene: Nahrungsnetz.Ebene) -> some View {
        let verbunden: Bool = {
            guard let g = gewaehlt else { return true }
            return g.key == e.key || Nahrungsnetz.frisst(g, e) || Nahrungsnetz.frisst(e, g)
        }()
        return Button {
            Klang.tippen()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                gewaehlt = gewaehlt?.key == e.key ? nil : e
            }
        } label: {
            VStack(spacing: 2) {
                TierBild(taxon: e.taxon, groesse: 56)
                    .background(Circle().fill(ebene.farbe.opacity(0.18)))
                    .overlay(Circle().strokeBorder(gewaehlt?.key == e.key ? ebene.farbe : .clear, lineWidth: 2))
                Text(e.name).font(.system(size: 9)).lineLimit(1).frame(width: 60)
            }
            .opacity(verbunden ? 1 : 0.25)
        }
        .buttonStyle(.plain)
    }

    private func auswahl(_ e: ArtEintrag) -> some View {
        let beute = Nahrungsnetz.beute(e, eigene: eigene)
        let jaeger = Nahrungsnetz.jaeger(e, eigene: eigene)
        return VStack(alignment: .leading, spacing: 4) {
            Text(e.name).font(.subheadline.bold())
            Text(beute.isEmpty
                 ? "Frisst nichts aus deiner Sammlung. Noch nicht."
                 : "Frisst aus deiner Sammlung: " + beute.prefix(6).map(\.name).joined(separator: ", "))
                .font(.caption)
            Text(jaeger.isEmpty
                 ? "Wird von keinem deiner Tiere gefressen."
                 : "Wird gefressen von: " + jaeger.prefix(6).map(\.name).joined(separator: ", "))
                .font(.caption)
            Text("Das Netz zeigt Rollen. Ob zwei Tiere sich wirklich begegnen, hängt vom Ort und der Jahreszeit ab.")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.accentColor.opacity(0.12)))
        .padding(.horizontal, 12)
    }

    private var ketten: some View {
        let gefunden = Nahrungsnetz.ketten(eigene)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Geschlossene Ketten").font(.subheadline.bold())
            if gefunden.isEmpty {
                Text("Noch keine Kette. Du brauchst ein Insekt oder einen Pflanzenfresser und etwas, das ihn frisst.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(Array(gefunden.enumerated()), id: \.offset) { _, kette in
                HStack(spacing: 4) {
                    ForEach(Array(kette.enumerated()), id: \.offset) { i, e in
                        if i > 0 {
                            Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                        }
                        Text(e.name).font(.caption)
                    }
                    Spacer()
                    if kette.count >= 3 {
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(.green).font(.caption)
                    }
                }
            }
            Text("Eine Kette aus drei Ebenen bringt 300 EP, eine aus zwei 150 EP, jeweils einmal.")
                .font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
        .padding(.horizontal, 12)
    }
}
