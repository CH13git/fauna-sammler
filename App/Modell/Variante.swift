import Foundation
import SwiftUI

/// Varianten einer Art: Männchen, Weibchen, Jungtier, Raupe, Puppe. Jede Variante ist eine
/// eigene Karte im Sammelheft, aber dieselbe Art. So lernt man, dass ein Tier im Leben und im
/// Jahr sehr verschieden aussieht. Welche Stadien es gibt, sagen die GBIF-Daten der Art;
/// Männchen und Weibchen nur bei Arten, die man wirklich unterscheiden kann.
struct Variante: Identifiable, Hashable {
    /// Kennung innerhalb der Art, zum Beispiel "m", "w" oder "stadium-larva".
    let id: String
    let name: String
    let symbol: String

    static let maennchen = Variante(id: "m", name: "Männchen", symbol: "mars")
    static let weibchen = Variante(id: "w", name: "Weibchen", symbol: "venus")

    static func stadium(_ st: Lebensstadium, ordnung: String?, klasse: String?) -> Variante {
        Variante(id: "stadium-\(st.rawValue)", name: st.name(ordnung: ordnung, klasse: klasse), symbol: st.symbol)
    }

    /// Arten, bei denen Männchen und Weibchen im Feld deutlich verschieden aussehen.
    /// Nur solche bekommen Geschlechtskarten, sonst wäre es geraten.
    static let zweigestaltig: Set<String> = [
        "Anas platyrhynchos", "Turdus merula", "Phoenicurus ochruros", "Phoenicurus phoenicurus",
        "Passer domesticus", "Fringilla coelebs", "Chloris chloris", "Carduelis carduelis",
        "Pyrrhula pyrrhula", "Dendrocopos major", "Phasianus colchicus", "Fulica atra",
        "Lucanus cervus", "Oryctes nasicornis", "Aglais io", "Gonepteryx rhamni",
        "Pieris rapae", "Pieris brassicae", "Argiope bruennichi", "Araneus diadematus",
        "Tettigonia viridissima", "Anax imperator", "Aeshna cyanea", "Capreolus capreolus",
        "Cervus elaphus", "Dama dama", "Sus scrofa", "Lacerta agilis",
    ]

    /// Alle Varianten, die es bei dieser Art zu sammeln gibt. Immer dabei: das erwachsene Tier.
    static func fuer(_ e: ArtEintrag) -> [Variante] {
        var liste: [Variante] = []
        let kette = Lebensstadium.kette(e)
        for st in kette where st != .erwachsen {
            liste.append(stadium(st, ordnung: e.ordnung, klasse: e.klasse))
        }
        if zweigestaltig.contains(e.art) {
            liste.append(maennchen)
            liste.append(weibchen)
        } else {
            liste.append(stadium(.erwachsen, ordnung: e.ordnung, klasse: e.klasse))
        }
        return liste
    }

    /// Welche Varianten dieser Art man schon im Heft hat.
    static func gesammelt(_ sichtungen: [Sichtung], art: String) -> Set<String> {
        var d = Set<String>()
        for s in sichtungen where s.scientificName == art && !s.istHaustierOderZoo {
            if let st = s.lifeStage { d.insert("stadium-\(st)") }
            switch s.sex {
            case "male": d.insert("m")
            case "female": d.insert("w")
            default: break
            }
        }
        return d
    }

    /// Wie viele Varianten man bei dieser Art hat, von wie vielen möglichen.
    static func stand(_ e: ArtEintrag, sichtungen: [Sichtung]) -> (hat: Int, gesamt: Int) {
        let moeglich = fuer(e)
        let hat = gesammelt(sichtungen, art: e.art)
        return (moeglich.filter { hat.contains($0.id) }.count, moeglich.count)
    }

    /// Arten, bei denen es überhaupt etwas zu holen gibt: mindestens zwei Varianten.
    static func lohnend(_ e: ArtEintrag) -> Bool { fuer(e).count >= 2 }
}

/// Eine einzelne Variantenkarte im Sammelheft: Comic-Bild der Art, Band mit dem Namen der
/// Variante. Was man noch nicht hat, bleibt blass.
struct VariantenKarte: View {
    let eintrag: ArtEintrag
    let variante: Variante
    let hat: Bool
    var breite: CGFloat = 112

    private var gruppe: Tiergruppe { Tiergruppe.fuer(eintrag) }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: [gruppe.farbe.opacity(hat ? 0.65 : 0.18), gruppe.dunkel.opacity(hat ? 0.9 : 0.25)],
                               startPoint: .top, endPoint: .bottom)
                TierBild(taxon: eintrag.taxon, groesse: breite * 0.78)
                    .saturation(hat ? 1 : 0)
                    .opacity(hat ? 1 : 0.35)
                if !hat {
                    Image(systemName: "questionmark")
                        .font(.system(size: breite * 0.22, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .frame(height: breite * 0.92)

            VStack(spacing: 1) {
                HStack(spacing: 3) {
                    Image(systemName: variante.symbol).font(.system(size: breite * 0.085))
                    Text(variante.name).font(.system(size: breite * 0.095, weight: .semibold)).lineLimit(1)
                }
                Text(eintrag.name)
                    .font(.system(size: breite * 0.082))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .frame(width: breite)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .strokeBorder(hat ? gruppe.farbe : Color.primary.opacity(0.12), lineWidth: hat ? 2 : 1))
    }
}
