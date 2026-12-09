import SwiftUI
import SwiftData

/// Der Naturkalender: was gerade draußen passiert, was als Nächstes kommt und wie viele Tage
/// es noch sind. Jedes Ereignis gibt es wirklich, mit Zeitfenster, Tipp und Belohnung.
struct NaturkalenderView: View {
    @Query private var sichtungen: [Sichtung]

    var body: some View {
        let laufend = Naturereignis.laufende()
        let kommend = Naturereignis.kommende()

        List {
            Section {
                if laufend.isEmpty {
                    Text("Gerade läuft kein Ereignis. Das nächste steht unten mit Countdown.")
                        .foregroundStyle(.secondary)
                }
                ForEach(laufend) { e in
                    NavigationLink { detail(e) } label: { zeile(e, laufend: true) }
                }
            } header: {
                Text("Jetzt draußen")
            } footer: {
                Text("Wer in einem laufenden Fenster eine passende Art findet, bekommt die Belohnung, einmal pro Jahr.")
            }

            Section("Als Nächstes") {
                ForEach(kommend.prefix(4)) { e in
                    NavigationLink { detail(e) } label: { zeile(e, laufend: false) }
                }
            }

            Section("Später im Jahr") {
                ForEach(kommend.dropFirst(4)) { e in
                    NavigationLink { detail(e) } label: { zeile(e, laufend: false) }
                }
            }
        }
        .navigationTitle("Naturkalender")
    }

    private func zeile(_ e: Naturereignis, laufend: Bool) -> some View {
        let fertig = laufend && e.erledigt(sichtungen)
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: fertig ? "checkmark.seal.fill" : e.symbol)
                .font(.title3)
                .frame(width: 30)
                .foregroundStyle(fertig ? .green : e.farbe)
            VStack(alignment: .leading, spacing: 2) {
                Text(e.name).font(.headline)
                Text(zeitraum(e)).font(.caption).foregroundStyle(.secondary)
                if laufend {
                    if fertig {
                        Text("Erledigt, Belohnung ist da").font(.caption2).foregroundStyle(.green)
                    } else {
                        Text("Läuft noch \(tageRest(e)) Tage · \(e.ep) EP, \(e.wildmark) WM")
                            .font(.caption2).foregroundStyle(e.farbe)
                    }
                } else {
                    Text("In \(e.tageBis()) Tagen").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func zeitraum(_ e: Naturereignis) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "d. MMMM"
        let fenster = e.fenster()
        let ende = Calendar.current.date(byAdding: .day, value: -1, to: fenster.ende) ?? fenster.ende
        return "\(f.string(from: fenster.start)) bis \(f.string(from: ende))"
    }

    private func tageRest(_ e: Naturereignis) -> Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: e.fenster().ende).day ?? 0)
    }

    private func detail(_ e: Naturereignis) -> some View {
        List {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: e.symbol).font(.largeTitle).foregroundStyle(e.farbe).frame(width: 44)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(zeitraum(e)).font(.caption).foregroundStyle(.secondary)
                        Text(e.text).font(.callout)
                    }
                }
            }
            Section("So machst du es") {
                Text(e.tipp).font(.callout)
            }
            Section {
                if e.laeuft() {
                    let treffer = e.treffer(sichtungen)
                    Label(treffer > 0
                          ? "Erledigt: \(treffer) passende Funde in diesem Fenster"
                          : "Noch kein passender Fund in diesem Fenster",
                          systemImage: treffer > 0 ? "checkmark.circle.fill" : "circle.dotted")
                        .foregroundStyle(treffer > 0 ? .green : .secondary)
                } else {
                    Label("Beginnt in \(e.tageBis()) Tagen", systemImage: "clock")
                        .foregroundStyle(.secondary)
                }
                LabeledContent("Belohnung", value: "\(e.ep) EP · \(e.wildmark) WildMark")
            }
            if !e.eintraege().isEmpty {
                Section("Arten, die hier zählen") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(e.eintraege()) { eintrag in
                                VStack(spacing: 4) {
                                    TierBild(taxon: eintrag.taxon, groesse: 70)
                                    Text(eintrag.name).font(.caption2).lineLimit(2)
                                        .multilineTextAlignment(.center).frame(width: 78)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            } else {
                Section {
                    Text("Hier zählt jede Art, die du im Fenster findest.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(e.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Kleiner Streifen für das Lager: was gerade läuft oder als Nächstes kommt.
struct NaturkalenderStreifen: View {
    let sichtungen: [Sichtung]
    let tippen: () -> Void

    var body: some View {
        let laufend = Naturereignis.laufende().first { !$0.erledigt(sichtungen) }
            ?? Naturereignis.laufende().first
        let naechstes = Naturereignis.kommende().first
        Button {
            Klang.tippen()
            tippen()
        } label: {
            HStack(spacing: 10) {
                if let e = laufend {
                    Image(systemName: e.symbol).foregroundStyle(e.farbe).frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Jetzt draußen: \(e.name)").font(.subheadline.weight(.semibold))
                        Text(e.erledigt(sichtungen) ? "Erledigt. Schau dir die nächsten Ereignisse an." : e.tipp)
                            .font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                    }
                } else if let e = naechstes {
                    Image(systemName: "calendar").foregroundStyle(e.farbe).frame(width: 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("In \(e.tageBis()) Tagen: \(e.name)").font(.subheadline.weight(.semibold))
                        Text(e.text).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground).opacity(0.9)))
        }
        .buttonStyle(.plain)
    }
}
