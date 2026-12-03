import SwiftUI
import SwiftData

/// Steckbrief einer Art: Seltenheit, Gefährdung, Saison, Entwicklungskette, eigene Sichtungen.
struct ArtDetailView: View {
    let eintrag: ArtEintrag
    @Query private var alle: [Sichtung]

    private var eigene: [Sichtung] {
        alle.filter { $0.scientificName == eintrag.art }.sorted { $0.eventDate > $1.eventDate }
    }

    var body: some View {
        let meine = eigene
        let stufen = Set(meine.map { $0.lifeStage ?? Lebensstadium.erwachsen.rawValue })
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(eintrag.nummer).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    Text(meine.isEmpty ? eintrag.name : eintrag.name).font(.title.bold())
                    Text(eintrag.art).italic().foregroundStyle(.secondary)
                    HStack {
                        Text(String(repeating: "★", count: eintrag.sterne) + String(repeating: "☆", count: 5 - eintrag.sterne))
                            .foregroundStyle(.orange)
                        Text(seltenheitText).font(.caption).foregroundStyle(.secondary)
                    }
                    if meine.isEmpty {
                        Label("Noch nicht gefunden", systemImage: "eye.slash").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Label("\(meine.count)× gesehen", systemImage: "checkmark.circle.fill")
                            .font(.caption).foregroundStyle(.green)
                    }
                }
                if let g = eintrag.gefaehrdung {
                    Label("\(g.text) (weltweite Rote Liste der IUCN)",
                          systemImage: g.warnt ? "exclamationmark.triangle.fill" : "checkmark.shield")
                        .foregroundStyle(g.warnt ? Color.red : Color.secondary)
                }
            }

            if let b = eintrag.bild, let url = URL(string: b.url) {
                Section {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let bild): bild.resizable().scaledToFit()
                        case .failure: Label("Bild nicht ladbar", systemImage: "wifi.slash").foregroundStyle(.secondary)
                        default: ProgressView().frame(maxWidth: .infinity, minHeight: 120)
                        }
                    }
                    .listRowInsets(EdgeInsets())
                } footer: {
                    if let q = URL(string: b.quelle) {
                        Link("Beispielfoto: \(b.urheber.isEmpty ? "unbekannt" : b.urheber), \(b.lizenz), über GBIF", destination: q)
                            .font(.caption2)
                    }
                }
            }

            Section("Saison in Deutschland") {
                SaisonBalken(monate: eintrag.monate)
                    .frame(height: 70)
                LabeledContent("Hauptsaison", value: eintrag.saisonText)
                if eintrag.hatSaison() {
                    Label("Jetzt ist Saison!", systemImage: "sun.max.fill").foregroundStyle(.orange)
                }
            }

            Section("Entwicklungen") {
                let kette = Lebensstadium.kette(eintrag)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(kette.enumerated()), id: \.element) { i, st in
                            if i > 0 { Image(systemName: "arrow.right").foregroundStyle(.secondary) }
                            let hat = stufen.contains(st.rawValue)
                            VStack(spacing: 4) {
                                Image(systemName: st.symbol)
                                    .font(.title2)
                                    .frame(width: 52, height: 52)
                                    .background(Circle().fill(hat ? Color.green.opacity(0.25) : Color.secondary.opacity(0.12)))
                                    .foregroundStyle(hat ? Color.green : Color.secondary)
                                Text(st.name(ordnung: eintrag.ordnung, klasse: eintrag.klasse))
                                    .font(.caption2)
                                    .foregroundStyle(hat ? .primary : .secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                if kette.count >= 2 {
                    Text("Sammle alle \(kette.count) Stufen für +\(Spielregeln.ketteBonus) EP.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }

            Section("Systematik") {
                LabeledContent("Klasse", value: Taxonomie.deutscheNamen[eintrag.klasse].map { "\($0) (\(eintrag.klasse))" } ?? eintrag.klasse)
                LabeledContent("Ordnung", value: Taxonomie.deutscheNamen[eintrag.ordnung].map { "\($0) (\(eintrag.ordnung))" } ?? eintrag.ordnung)
                LabeledContent("Familie", value: Taxonomie.deutscheNamen[eintrag.familie].map { "\($0) (\(eintrag.familie))" } ?? eintrag.familie)
                LabeledContent("Gattung", value: eintrag.gattung)
                LabeledContent("Funde in Deutschland (GBIF)", value: eintrag.funde.formatted())
            }

            if !meine.isEmpty {
                Section("Deine Sichtungen") {
                    ForEach(meine) { s in
                        NavigationLink {
                            SichtungDetailView(sichtung: s)
                        } label: {
                            SichtungZeile(sichtung: s)
                        }
                    }
                }
            }
        }
        .navigationTitle(eintrag.nummer)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var seltenheitText: String {
        switch eintrag.sterne {
        case 1: return "sehr häufig"
        case 2: return "häufig"
        case 3: return "mäßig häufig"
        case 4: return "selten"
        default: return "sehr selten"
        }
    }
}

struct SaisonBalken: View {
    let monate: [Int]
    private let kuerzel = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]

    var body: some View {
        let maxi = max(monate.max() ?? 0, 1)
        let jetzt = Calendar.current.component(.month, from: Date()) - 1
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(0..<12, id: \.self) { m in
                VStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(m == jetzt ? Color.orange : Color.green.opacity(0.7))
                        .frame(height: max(2, 50 * CGFloat(monate.indices.contains(m) ? monate[m] : 0) / CGFloat(maxi)))
                    Text(kuerzel[m]).font(.system(size: 9)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .bottom)
            }
        }
    }
}
