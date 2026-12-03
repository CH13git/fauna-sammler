import SwiftUI
import SwiftData

/// Artenlexikon wie ein Sammelalbum: alle Arten nummeriert, gefundene farbig, fehlende als Schatten.
struct LexikonView: View {
    @Query private var sichtungen: [Sichtung]
    @State private var filter: Filter = .alle
    @State private var suche = ""
    @State private var gruppe = "Alle"

    enum Filter: String, CaseIterable, Identifiable {
        case alle = "Alle", gefunden = "Gefunden", fehlend = "Fehlen", saison = "Saison jetzt"
        var id: String { rawValue }
    }

    private let katalog = ArtenKatalog.geteilt

    private var gefunden: Set<String> {
        Set(sichtungen.filter { !$0.istHaustierOderZoo && $0.rang == .art }.map(\.scientificName))
    }

    private var gruppen: [String] {
        let namen = Set(katalog.eintraege.map { Taxonomie.deutscheNamen[$0.klasse] ?? $0.klasse })
        return ["Alle"] + namen.sorted()
    }

    private var liste: [ArtEintrag] {
        let g = gefunden
        let s = suche.trimmingCharacters(in: .whitespaces).lowercased()
        return katalog.eintraege.filter { e in
            switch filter {
            case .alle: break
            case .gefunden: if !g.contains(e.art) { return false }
            case .fehlend: if g.contains(e.art) { return false }
            case .saison: if !e.hatSaison() { return false }
            }
            if gruppe != "Alle" && (Taxonomie.deutscheNamen[e.klasse] ?? e.klasse) != gruppe { return false }
            if !s.isEmpty && !e.name.lowercased().contains(s) && !e.art.lowercased().contains(s)
                && !e.nummer.contains(s) { return false }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            let g = gefunden
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(g.count) von \(katalog.eintraege.count) Arten gefunden")
                            .font(.headline)
                        ProgressView(value: Double(g.count), total: Double(max(katalog.eintraege.count, 1)))
                            .tint(.green)
                    }
                    Picker("Anzeigen", selection: $filter) {
                        ForEach(Filter.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Tiergruppe", selection: $gruppe) {
                        ForEach(gruppen, id: \.self) { Text($0).tag($0) }
                    }
                }
                Section {
                    ForEach(liste) { e in
                        NavigationLink {
                            ArtDetailView(eintrag: e)
                        } label: {
                            LexikonZeile(eintrag: e, gefunden: g.contains(e.art))
                        }
                    }
                }
            }
            .searchable(text: $suche, prompt: "Name oder Nummer")
            .navigationTitle("Lexikon")
            .overlay {
                if katalog.eintraege.isEmpty {
                    ContentUnavailableView("Lexikon fehlt", systemImage: "book.closed",
                                           description: Text("Diese Version wurde ohne Artenliste gebaut."))
                }
            }
        }
    }
}

struct LexikonZeile: View {
    let eintrag: ArtEintrag
    let gefunden: Bool

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(gefunden ? Color.green.opacity(0.2) : Color.secondary.opacity(0.12))
                Image(systemName: KlassenSymbol.symbol(eintrag.klasse))
                    .foregroundStyle(gefunden ? Color.green : Color.secondary.opacity(0.5))
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(eintrag.nummer).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    Text(String(repeating: "★", count: eintrag.sterne))
                        .font(.caption2).foregroundStyle(.orange)
                    if let g = eintrag.gefaehrdung, g.warnt {
                        Image(systemName: "exclamationmark.triangle.fill").font(.caption2).foregroundStyle(.red)
                    }
                    if eintrag.hatSaison() {
                        Image(systemName: "sun.max.fill").font(.caption2).foregroundStyle(.yellow)
                    }
                }
                Text(eintrag.name)
                    .font(.body.weight(gefunden ? .semibold : .regular))
                    .foregroundStyle(gefunden ? .primary : .secondary)
                Text(eintrag.art).font(.caption).italic().foregroundStyle(.secondary)
            }
        }
    }
}

enum KlassenSymbol {
    static func symbol(_ klasse: String) -> String {
        switch klasse {
        case "Aves": return "bird.fill"
        case "Insecta": return "ant.fill"
        case "Mammalia": return "pawprint.fill"
        case "Arachnida": return "circle.hexagongrid.fill"
        case "Amphibia", "Reptilia": return "lizard.fill"
        case "Actinopterygii": return "fish.fill"
        case "Gastropoda", "Bivalvia": return "tortoise.fill"
        default: return "questionmark.circle"
        }
    }
}
