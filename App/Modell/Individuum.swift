import Foundation
import SwiftUI
import SwiftData

/// Einzeltiere: Bei manchen Arten erkennt man wirklich dasselbe Tier wieder, am Fleckenmuster,
/// am Geweih oder an einer Narbe. Wer ein Tier benennt und wiederfindet, bekommt einen
/// Stammgast-Bonus. Im Export steht es als `organismID`, so arbeitet die Forschung auch.
@Model
final class Individuum {
    @Attribute(.unique) var kennung: String
    var art: String
    var deutsch: String
    var name: String
    /// Woran man es erkennt.
    var merkmal: String
    var kachel: String?
    var erste: Date
    var letzte: Date
    var treffer: Int

    init(art: String, deutsch: String, name: String, merkmal: String, kachel: String?) {
        self.kennung = "organism:" + UUID().uuidString
        self.art = art
        self.deutsch = deutsch
        self.name = name
        self.merkmal = merkmal
        self.kachel = kachel
        self.erste = Date()
        self.letzte = Date()
        self.treffer = 1
    }

    /// EP für ein Wiedersehen: wächst mit jedem Treffen, bis 60.
    var stammgastEP: Int { min(60, 15 + 5 * treffer) }
}

/// Welche Arten sich im Feld wirklich einzeln unterscheiden lassen, und woran.
/// Keine Mücken und keine Ameisen: nur Arten, bei denen das ehrlich funktioniert.
enum Einzeltier {
    static let arten: [String: String] = [
        "Salamandra salamandra": "Das gelbe Fleckenmuster ist bei jedem Feuersalamander einzigartig und bleibt ein Leben lang gleich. Ein Foto von oben reicht zum Wiedererkennen.",
        "Triturus cristatus": "Das schwarze Punktmuster auf dem orangen Bauch ist bei jedem Kammmolch anders. So werden sie auch in der Forschung unterschieden.",
        "Cervus elaphus": "Das Geweih hat jedes Jahr eine eigene Form, dazu kommen Narben und Körpergröße.",
        "Capreolus capreolus": "Böcke am Gehörn, Rehe an Gesichtszeichnung und Statur. In einem kleinen Revier kennt man sie nach wenigen Wochen.",
        "Vulpes vulpes": "Fellzeichnung, Schwanzspitze und Gang. Stadtfüchse haben oft eine erkennbare Narbe oder ein fehlendes Ohrstück.",
        "Sciurus vulgaris": "Fellfarbe von rot bis fast schwarz, Ohrpinsel und Schwanzform.",
        "Erinaceus europaeus": "Größe, Stachelmuster und kahle Stellen. Oft auch der Weg, den es nimmt.",
        "Turdus merula": "Viele Amseln haben einzelne weiße Federn. Bei Männchen hilft auch die Farbe von Schnabel und Augenring.",
        "Pica pica": "Weiße Flügelzeichnung und Schwanzlänge sind unterschiedlich, dazu kommt das Revier.",
        "Corvus corone": "Gefiederlücken, Schnabelform und Narben. Krähen erkennen übrigens auch dich wieder.",
        "Ardea cinerea": "Federschopf, Schnabelfarbe und der Stammplatz am Gewässer.",
        "Cygnus olor": "Größe des schwarzen Höckers, Halshaltung und, wenn vorhanden, der Beinring.",
        "Ciconia ciconia": "Beinringe, Schnabelfarbe und das Nest, zu dem ein Storch gehört.",
        "Meles meles": "Gesichtsstreifen, Größe und die Burg, aus der ein Dachs kommt.",
        "Lutra lutra": "Kehlzeichnung und Narben, am besten über eine Wildkamera am Ufer.",
        "Castor fiber": "Größe, Schwanzform und das Revier mit seinem Bau.",
    ]

    static func moeglich(_ art: String) -> Bool { arten[art] != nil }
    static func hinweis(_ art: String) -> String? { arten[art] }

    /// Bekannte Einzeltiere dieser Art, die neuesten zuerst.
    static func bekannte(_ alle: [Individuum], art: String) -> [Individuum] {
        alle.filter { $0.art == art }.sorted { $0.letzte > $1.letzte }
    }
}

/// Liste der Einzeltiere mit ihrer Geschichte.
struct IndividuenView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var individuen: [Individuum]
    @Query private var sichtungen: [Sichtung]

    var body: some View {
        List {
            Section {
                Text("Bei diesen Arten erkennt man dasselbe Tier wieder. Wer ein Einzeltier benennt und wiederfindet, bekommt einen Stammgast-Bonus, der mit jedem Wiedersehen wächst.")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            if individuen.isEmpty {
                Section {
                    Text("Noch kein Einzeltier angelegt. Fotografiere eine passende Art, dann kannst du sie in der Eingabe benennen.")
                        .foregroundStyle(.secondary)
                }
                Section("Arten, bei denen es geht") {
                    ForEach(Einzeltier.arten.keys.sorted(), id: \.self) { art in
                        let e = ArtenKatalog.geteilt.eintrag(fuer: art)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e?.name ?? art).font(.subheadline.weight(.semibold))
                            Text(Einzeltier.hinweis(art) ?? "").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }

            ForEach(individuen.sorted { $0.letzte > $1.letzte }) { tier in
                Section {
                    HStack(alignment: .top, spacing: 12) {
                        if let e = ArtenKatalog.geteilt.eintrag(fuer: tier.art) {
                            TierBild(taxon: e.taxon, groesse: 60)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(tier.name).font(.headline)
                            Text(tier.deutsch).font(.caption).foregroundStyle(.secondary)
                            if !tier.merkmal.isEmpty {
                                Text("Erkennungsmerkmal: \(tier.merkmal)")
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                            Text("\(tier.treffer)× gesehen, zuerst am \(datum(tier.erste)), zuletzt am \(datum(tier.letzte))")
                                .font(.caption2).foregroundStyle(.secondary)
                            if tier.treffer >= 3 {
                                Label("Stammgast", systemImage: "star.fill")
                                    .font(.caption2).foregroundStyle(.orange)
                            }
                        }
                    }
                    let eigene = sichtungen.filter { $0.organismID == tier.kennung }
                        .sorted { $0.eventDate > $1.eventDate }
                    if eigene.count > 1 {
                        DisclosureGroup("Alle Treffen") {
                            ForEach(eigene) { s in
                                HStack {
                                    Text(datum(s.eventDate))
                                    Spacer()
                                    Text("\(s.erfahrungspunkte) EP").foregroundStyle(.secondary)
                                }
                                .font(.caption)
                            }
                        }
                        .font(.caption)
                    }
                }
            }
        }
        .navigationTitle("Meine Einzeltiere")
    }

    private func datum(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "d. MMM yyyy"
        return f.string(from: d)
    }
}
