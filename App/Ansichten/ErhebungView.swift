import SwiftUI
import SwiftData
import CoreLocation

/// Erhebungen: eine Methode wählen, Uhr läuft, alles eintragen, am Ende gibt es eine
/// Zusammenfassung. Die Funde einer Erhebung gehören im Export zusammen.
struct ErhebungView: View {
    @Environment(\.modelContext) private var kontext
    @EnvironmentObject private var standort: Standort
    @Query private var sichtungen: [Sichtung]
    @Query private var laeufe: [Erhebungslauf]
    @Query private var spielerAlle: [Spieler]

    @State private var neueSichtung = false
    @State private var ergebnis: Ergebnis?

    struct Ergebnis: Identifiable {
        let id = UUID()
        let art: Erhebungsart
        let arten: Int
        let tiere: Int
        let ep: Int
        let wm: Int
        let dauer: Int
    }

    private var laufend: Erhebungslauf? { Erhebungslauf.laufend(laeufe) }

    var body: some View {
        List {
            if let lauf = laufend, let art = lauf.art {
                laufendeErhebung(lauf, art: art)
            } else {
                Section {
                    Text("Eine Erhebung ist eine echte Methode aus dem Monitoring: feste Zeit, festes Vorgehen, alles wird notiert. So wird aus einzelnen Fotos ein Datensatz, den man mit dem nächsten Jahr vergleichen kann.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                ForEach(Erhebungsart.alle) { art in
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Image(systemName: art.symbol).font(.title3)
                                    .foregroundStyle(art.farbe).frame(width: 28)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(art.name).font(.headline)
                                    Text("\(art.minuten) Minuten").font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            Text(art.text).font(.footnote).foregroundStyle(.secondary)
                            ForEach(Array(art.anleitung.enumerated()), id: \.offset) { i, schritt in
                                HStack(alignment: .top, spacing: 6) {
                                    Text("\(i + 1).").font(.caption2.monospacedDigit()).foregroundStyle(art.farbe)
                                    Text(schritt).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Button {
                                starte(art)
                            } label: {
                                Label("Erhebung starten", systemImage: "play.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(art.farbe)
                        }
                    }
                }
            }
        }
        .navigationTitle("Erhebungen")
        .sheet(isPresented: $neueSichtung) { NeueSichtungView() }
        .sheet(item: $ergebnis) { e in
            zusammenfassung(e)
        }
    }

    // MARK: Laufender Durchgang

    private func laufendeErhebung(_ lauf: Erhebungslauf, art: Erhebungsart) -> some View {
        let funde = lauf.funde(sichtungen)
        let arten = Set(funde.map(\.scientificName)).count
        let tiere = funde.reduce(0) { $0 + $1.individualCount }
        return Group {
            Section {
                VStack(spacing: 10) {
                    Label(art.name, systemImage: art.symbol).font(.headline).foregroundStyle(art.farbe)
                    TimelineView(.periodic(from: .now, by: 1)) { zeit in
                        let rest = lauf.restSekunden(zeit.date)
                        VStack(spacing: 4) {
                            Text(rest >= 0 ? uhr(rest) : "Zeit um")
                                .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(rest >= 0 ? .primary : Color.orange)
                            ProgressView(value: Double(max(0, min(art.minuten * 60, art.minuten * 60 - rest))),
                                         total: Double(art.minuten * 60))
                                .tint(art.farbe)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            } footer: {
                Text("Die Uhr läuft weiter, auch wenn du die App schließt. Beenden kannst du jederzeit.")
            }

            Section {
                Button {
                    Klang.tippen()
                    neueSichtung = true
                } label: {
                    Label("Fund eintragen", systemImage: "camera.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    beende(lauf, art: art)
                } label: {
                    Label("Erhebung beenden", systemImage: "stop.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            Section {
                LabeledContent("Arten", value: "\(arten)")
                LabeledContent("Tiere", value: "\(tiere)")
                if funde.isEmpty {
                    Text("Noch nichts eingetragen. Auch eine Erhebung ohne Fund ist ein Ergebnis.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                ForEach(funde) { s in
                    HStack {
                        Text(s.vernacularName.isEmpty ? s.scientificName : s.vernacularName)
                        Spacer()
                        Text("\(s.individualCount)×").foregroundStyle(.secondary)
                    }
                    .font(.footnote)
                }
            } header: {
                Text("Bisher aufgenommen")
            }
        }
    }

    private func zusammenfassung(_ e: Ergebnis) -> some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 44)).foregroundStyle(.green)
                        Text("\(e.art.name) abgeschlossen").font(.headline)
                        Text("\(e.dauer) Minuten · \(e.arten) Arten · \(e.tiere) Tiere")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                Section {
                    HStack {
                        Label("\(e.ep) EP", systemImage: "star.fill")
                        Spacer()
                        WildMarkBetrag(betrag: e.wm, groesse: 16, farbe: .primary)
                    }
                } footer: {
                    Text("Die Funde dieser Erhebung gehören jetzt zusammen und tragen die Methode „\(e.art.protokoll)“. Für eine Datenbank ist das viel wertvoller als einzelne Fotos.")
                }
            }
            .navigationTitle("Fertig")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Danke") { ergebnis = nil }.bold()
                }
            }
        }
    }

    private func uhr(_ sekunden: Int) -> String {
        String(format: "%d:%02d", sekunden / 60, sekunden % 60)
    }

    // MARK: Ablauf

    private func starte(_ art: Erhebungsart) {
        let kachel = standort.letzterOrt.map { Kachel($0.coordinate).kennung }
        kontext.insert(Erhebungslauf(artID: art.id, kachel: kachel))
        try? kontext.save()
        Klang.spiele(.treffer)
    }

    private func beende(_ lauf: Erhebungslauf, art: Erhebungsart) {
        let funde = lauf.funde(sichtungen)
        let arten = Set(funde.map(\.scientificName)).count
        let tiere = funde.reduce(0) { $0 + $1.individualCount }
        let dauer = max(1, Int(Date().timeIntervalSince(lauf.start) / 60))
        let lohn = Erhebungslauf.belohnung(art: art, arten: arten)
        lauf.ende = Date()
        let sp = spielerAlle.first ?? Spieler.laden(kontext)
        kontext.insert(Bonus(kennung: "erhebung-\(lauf.kennung)",
                             grund: "\(art.name): \(arten) Arten", ep: lohn.ep))
        sp.marken += lohn.wm
        if arten >= 5 { sp.merke("\(art.name) mit \(arten) Arten") }
        try? kontext.save()
        Klang.spiele(.neueArt)
        ergebnis = Ergebnis(art: art, arten: arten, tiere: tiere, ep: lohn.ep, wm: lohn.wm, dauer: dauer)
    }
}
