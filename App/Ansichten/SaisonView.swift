import SwiftUI
import SwiftData

/// Natur-Saisons: echte Zeitfenster im Jahr. Kein Countdown und kein Druck. Wer eine Saison
/// verpasst, bekommt sie im nächsten Jahr wieder.
struct SaisonView: View {
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]

    var body: some View {
        List {
            let laufend = Saison.laufende
            Section {
                if laufend.isEmpty {
                    Text("Gerade läuft keine Saison.").foregroundStyle(.secondary)
                }
                ForEach(laufend) { s in
                    NavigationLink { SaisonDetailView(saison: s) } label: { zeile(s, laeuft: true) }
                }
            } header: {
                Text("Läuft jetzt")
            } footer: {
                Text("Es zählen nur Sichtungen aus dem Zeitraum der Saison. Haus- und Zootiere zählen nie.")
            }

            Section("Kommt noch") {
                ForEach(Saison.kommende) { s in
                    NavigationLink { SaisonDetailView(saison: s) } label: { zeile(s, laeuft: false) }
                }
            }

            let abzeichen = Belohnungen.saisonAbzeichen(boni)
            if !abzeichen.isEmpty {
                Section("Verdiente Saison-Abzeichen") {
                    ForEach(Array(abzeichen.enumerated()), id: \.offset) { _, a in
                        Label("\(a.name) \(a.jahr)", systemImage: "rosette")
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
        .navigationTitle("Saisons")
    }

    private func zeile(_ s: Saison, laeuft: Bool) -> some View {
        let fertig = s.aufgaben.filter { Saison.stand($0, sichtungen: sichtungen, saison: s) >= $0.ziel }.count
        return HStack(spacing: 12) {
            Image(systemName: s.symbol)
                .frame(width: 30)
                .foregroundStyle(laeuft ? Color.green : .secondary)
            VStack(alignment: .leading, spacing: 3) {
                Text(s.name)
                if laeuft {
                    ProgressView(value: Double(fertig), total: Double(max(s.aufgaben.count, 1))).tint(.green)
                    Text("\(fertig) von \(s.aufgaben.count) Aufgaben · \(s.zeitraum)")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Ab \(s.naechsterStart()) · \(s.zeitraum)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct SaisonDetailView: View {
    let saison: Saison
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: saison.symbol).font(.largeTitle).foregroundStyle(.green)
                    VStack(alignment: .leading) {
                        Text(saison.laeuft() ? "Läuft jetzt (\(saison.zeitraum))" : "Ab \(saison.naechsterStart())")
                            .font(.headline)
                        Text("Abzeichen: \(saison.abzeichen)").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text(saison.erklaerung).font(.callout)
            }

            Section("Aufgaben") {
                ForEach(saison.aufgaben) { a in
                    let stand = min(Saison.stand(a, sichtungen: sichtungen, saison: saison), a.ziel)
                    let fertig = stand >= a.ziel
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(a.titel)
                            Spacer()
                            if fertig { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                        }
                        ProgressView(value: Double(stand), total: Double(a.ziel)).tint(fertig ? .green : .accentColor)
                        Text("\(stand) / \(a.ziel) · \(a.ep) EP\(a.nachArten ? " · verschiedene Arten" : "")")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }

            if alleFertig {
                Section {
                    Label("Abzeichen „\(saison.abzeichen)“ verdient", systemImage: "rosette")
                        .foregroundStyle(.orange)
                }
            }
        }
        .navigationTitle(saison.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var alleFertig: Bool {
        let jahr = Calendar.current.component(.year, from: Date())
        return boni.contains { $0.kennung == "saison-abzeichen-\(saison.id)-\(jahr)" }
    }
}

/// Die drei Spielweisen: Tiefe, Breite und Treue. Niemand muss alle drei verfolgen.
struct ZieleView: View {
    @Query private var sichtungen: [Sichtung]

    var body: some View {
        List {
            ForEach(Ziel.Art.allCases) { art in
                Section {
                    ForEach(Ziel.alle(art)) { z in
                        let stand = z.stand(sichtungen)
                        let naechste = z.stufen.first { stand.wert < $0 }
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: z.symbol).frame(width: 24).foregroundStyle(.secondary)
                                Text(z.name)
                                Spacer()
                                Text(sterne(stand.stufe, von: z.stufen.count))
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                            ProgressView(value: Double(stand.wert),
                                         total: Double(naechste ?? z.stufen.last ?? 1))
                                .tint(naechste == nil ? .orange : .accentColor)
                            if let n = naechste {
                                Text("\(stand.wert) / \(n) \(z.einheit) · dann \(z.ep[min(stand.stufe, z.ep.count - 1)]) EP")
                                    .font(.caption).foregroundStyle(.secondary)
                            } else {
                                Text("Alle Stufen geschafft: \(stand.wert) \(z.einheit)")
                                    .font(.caption).foregroundStyle(.orange)
                            }
                        }
                    }
                } header: {
                    Label(art.name, systemImage: art.symbol)
                } footer: {
                    Text(art.erklaerung)
                }
            }

            if let treue = treueOrt {
                Section("Dein treuester Ort") {
                    Text(treue).font(.footnote)
                }
            }
        }
        .navigationTitle("Ziele")
    }

    private func sterne(_ stufe: Int, von: Int) -> String {
        String(repeating: "★", count: stufe) + String(repeating: "☆", count: max(von - stufe, 0))
    }

    private var treueOrt: String? {
        let (monate, kachel) = Ziel.treueMonate(sichtungen)
        guard monate >= 2, kachel != nil else { return nil }
        return "Ein Revier hast du \(monate) Monate in Folge besucht. Genau diese Reihen über die Zeit sind für die Wissenschaft wertvoller als viele Einzelfunde."
    }
}
