import SwiftUI
import SwiftData

/// Expeditionen: Missionsketten mit Text. Immer nur der nächste Abschnitt ist offen, der Rest
/// steht grau darunter, damit man weiß, wohin es geht.
struct ExpeditionenView: View {
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]

    private var level: Int {
        Spielregeln.level(fuer: sichtungen.reduce(0) { $0 + $1.erfahrungspunkte } + boni.reduce(0) { $0 + $1.ep })
    }

    var body: some View {
        List {
            ForEach(Expedition.alle) { exp in
                if level >= exp.abLevel {
                    Section {
                        NavigationLink {
                            ExpeditionDetailView(expedition: exp)
                        } label: {
                            zeile(exp)
                        }
                    }
                } else {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.fill").frame(width: 28).foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exp.name).foregroundStyle(.secondary)
                                Text("Ab Level \(exp.abLevel)").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Expeditionen")
    }

    private func zeile(_ exp: Expedition) -> some View {
        let fertig = exp.erledigt(sichtungen)
        let komplett = fertig == exp.abschnitte.count
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: komplett ? "flag.checkered" : exp.symbol)
                    .font(.title3)
                    .frame(width: 30)
                    .foregroundStyle(komplett ? .orange : .green)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exp.name).font(.headline)
                    Text(exp.ort).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(fertig)/\(exp.abschnitte.count)")
                    .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
            }
            ProgressView(value: Double(fertig), total: Double(exp.abschnitte.count))
                .tint(komplett ? .orange : .green)
            if let i = exp.offenerAbschnitt(sichtungen) {
                Text("Als Nächstes: \(exp.abschnitte[i].titel)")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Abgeschlossen").font(.caption).foregroundStyle(.orange)
            }
        }
    }
}

struct ExpeditionDetailView: View {
    let expedition: Expedition
    @Query private var sichtungen: [Sichtung]

    var body: some View {
        List {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: expedition.symbol)
                        .font(.largeTitle).foregroundStyle(.green).frame(width: 44)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(expedition.ort).font(.caption).foregroundStyle(.secondary)
                        Text(expedition.einleitung).font(.callout)
                    }
                }
            }

            let offen = expedition.offenerAbschnitt(sichtungen)
            ForEach(Array(expedition.abschnitte.enumerated()), id: \.element.id) { i, a in
                let stand = min(expedition.stand(a, sichtungen: sichtungen), a.ziel)
                let fertig = stand >= a.ziel
                let sichtbar = fertig || offen == nil || i <= (offen ?? 0)
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: fertig ? "checkmark.circle.fill"
                                  : (i == offen ? "circle.dotted" : "lock.fill"))
                                .foregroundStyle(fertig ? .green : .secondary)
                            Text(sichtbar ? a.titel : "Noch verborgen")
                                .font(.headline)
                                .foregroundStyle(sichtbar ? .primary : .secondary)
                        }
                        if sichtbar {
                            Text(a.text).font(.footnote).foregroundStyle(.secondary)
                            ProgressView(value: Double(stand), total: Double(a.ziel))
                                .tint(fertig ? .green : .accentColor)
                            HStack {
                                Text("\(stand) / \(a.ziel)\(a.nachArten ? " Arten" : "")")
                                Spacer()
                                Text("\(a.ep) EP · \(a.wildmark) WM")
                            }
                            .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Abschnitt \(i + 1)")
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Am Ende der Expedition", systemImage: "flag.checkered")
                        .font(.headline)
                    Text(expedition.abschluss).font(.footnote)
                    Text("\(expedition.abschlussEP) EP · \(expedition.abschlussWM) WM")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(expedition.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
