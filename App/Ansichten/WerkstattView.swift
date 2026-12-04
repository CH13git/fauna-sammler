import SwiftUI
import SwiftData

/// Die Werkstatt: hier gibt man WildMark aus. WildMark gibt es nur für genaue Arbeit,
/// nie für Geld. Alles hier ist Ausstattung oder Aussehen, nichts macht Tiere im Kampf stärker.
struct WerkstattView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var spielerAlle: [Spieler]

    @State private var gekauftGerade: WerkstattWare?

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }

    var body: some View {
        let sp = spieler
        List {
            Section {
                HStack(spacing: 14) {
                    WildMarkZeichen(groesse: 40)
                    VStack(alignment: .leading) {
                        Text("\(sp.marken) WildMark").font(.title3.bold())
                        Text("Insgesamt ausgegeben: \(sp.ausgegebeneMarken)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.vertical, 4)
            } footer: {
                Text("WildMark gibt es für Qualität: \(Marken.fuerArt) WM für eine Bestimmung bis zur Art, \(Marken.fuerSchluessel) WM für einen durchgespielten Fragenschlüssel, \(Marken.fuerPruefung) WM für eine geprüfte Sichtung, \(Marken.fuerKette) WM für eine vollständige Entwicklungskette, bis zu 3 WM für ein gutes Belegfoto. Dazu Aufgaben, Saisons, Ziele und Kämpfe. Haus- und Zootiere bringen keine.")
            }

            ForEach(WerkstattWare.Art.allCases, id: \.rawValue) { art in
                Section(art.name) {
                    ForEach(WerkstattWare.alle(art)) { ware in
                        zeile(ware, sp)
                    }
                    if art == .albumrahmen || art == .kartenstil {
                        Button {
                            if art == .albumrahmen { sp.albumrahmen = "schlicht" } else { sp.kartenstil = "spiel" }
                            try? kontext.save()
                            Klang.tippen()
                        } label: {
                            Label(art == .albumrahmen ? "Schlicht (Standard)" : "Spielkarte (Standard)",
                                  systemImage: "circle.slash")
                                .font(.footnote)
                        }
                    }
                }
            }
        }
        .navigationTitle("Werkstatt")
        .alert("Gekauft", isPresented: Binding(get: { gekauftGerade != nil }, set: { if !$0 { gekauftGerade = nil } })) {
            Button("Schön") { gekauftGerade = nil }
        } message: {
            Text(gekauftGerade.map { "\($0.name) ist jetzt freigeschaltet.\n\($0.beschreibung)" } ?? "")
        }
    }

    @ViewBuilder
    private func zeile(_ ware: WerkstattWare, _ sp: Spieler) -> some View {
        let hat = sp.hat(ware.id)
        let aktiv = (ware.art == .albumrahmen && sp.albumrahmen == ware.id)
            || (ware.art == .kartenstil && sp.kartenstil == ware.id)
        HStack(spacing: 12) {
            Image(systemName: ware.symbol)
                .frame(width: 30)
                .foregroundStyle(hat ? Color.teal : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(ware.name)
                Text(ware.beschreibung).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if hat {
                if ware.art == .albumrahmen || ware.art == .kartenstil {
                    Button(aktiv ? "Aktiv" : "Benutzen") {
                        if ware.art == .albumrahmen { sp.albumrahmen = ware.id } else { sp.kartenstil = ware.id }
                        try? kontext.save()
                        Klang.spiele(.treffer)
                    }
                    .buttonStyle(.bordered)
                    .disabled(aktiv)
                } else {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                }
            } else {
                Button {
                    kaufe(ware, sp)
                } label: {
                    HStack(spacing: 3) {
                        WildMarkZeichen(groesse: 14)
                        Text("\(ware.preis)").font(.subheadline.bold().monospacedDigit())
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(sp.marken < ware.preis)
            }
        }
    }

    private func kaufe(_ ware: WerkstattWare, _ sp: Spieler) {
        guard sp.marken >= ware.preis, !sp.hat(ware.id) else { return }
        sp.marken -= ware.preis
        sp.ausgegebeneMarken += ware.preis
        sp.gekauft.append(ware.id)
        if ware.art == .albumrahmen { sp.albumrahmen = ware.id }
        if ware.art == .kartenstil { sp.kartenstil = ware.id }
        sp.merke("Werkstatt: \(ware.name)")
        try? kontext.save()
        Klang.spiele(.neueArt)
        gekauftGerade = ware
    }
}

/// Die gefundenen Fundstücke als kleine Vitrine. Wie oft etwas kommt, steht nirgends.
struct FundstueckeView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var spielerAlle: [Spieler]

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }

    var body: some View {
        let vorhanden = spieler.fundstuecke
        let zahl = Dictionary(grouping: vorhanden, by: { $0 }).mapValues(\.count)
        List {
            Section {
                Text("\(Set(vorhanden).count) von \(Fundstueck.alle.count) verschiedenen Stücken")
                    .font(.headline)
            } footer: {
                Text("Fundstücke sind reine Deko. Sie kosten nichts und machen im Kampf nichts stärker.")
            }
            Section {
                ForEach(Fundstueck.alle) { f in
                    let n = zahl[f.id] ?? 0
                    HStack(spacing: 12) {
                        Image(systemName: n > 0 ? f.symbol : "questionmark")
                            .frame(width: 30)
                            .foregroundStyle(n > 0 ? Color.brown : .secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(n > 0 ? f.name : "Noch nicht gefunden")
                                .foregroundStyle(n > 0 ? .primary : .secondary)
                            if n > 0 {
                                Text(f.text).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if n > 1 { Text("\(n)×").font(.caption).foregroundStyle(.secondary) }
                    }
                }
            }
        }
        .navigationTitle("Fundstücke")
    }
}
