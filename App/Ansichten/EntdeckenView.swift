import SwiftUI
import SwiftData
import CoreLocation

/// Wochenaufgaben und „Was lebt hier?“.
struct EntdeckenView: View {
    @Environment(\.modelContext) private var kontext
    @EnvironmentObject private var standort: Standort
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]
    @Query private var spielerAlle: [Spieler]

    @State private var treffer: [GBIFUmgebung.Treffer] = []
    @State private var laedt = false
    @State private var fehler: String?
    @State private var nurFehlende = true
    @State private var nurSaison = false

    private var dieseWoche: [Sichtung] {
        let start = Wochenaufgaben.wochenbeginn()
        return sichtungen.filter { $0.eventDate >= start && !$0.istHaustierOderZoo }
    }

    var body: some View {
        NavigationStack {
            List {
                saisonBereich
                aufgabenBereich
                zieleBereich
                umgebungBereich
            }
            .navigationTitle("Entdecken")
        }
    }

    // MARK: Saisons und Ziele

    private var saisonBereich: some View {
        let laufend = Saison.laufende
        return Section {
            ForEach(laufend) { s in
                let fertig = s.aufgaben.filter { Saison.stand($0, sichtungen: sichtungen, saison: s) >= $0.ziel }.count
                NavigationLink {
                    SaisonDetailView(saison: s)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: s.symbol).frame(width: 28).foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(s.name)
                            ProgressView(value: Double(fertig), total: Double(max(s.aufgaben.count, 1))).tint(.green)
                            Text("\(fertig) von \(s.aufgaben.count) Aufgaben · bis \(s.zeitraum)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            NavigationLink {
                SaisonView()
            } label: {
                Label(laufend.isEmpty ? "Alle Saisons im Jahr ansehen" : "Alle Saisons", systemImage: "calendar")
                    .font(.footnote)
            }
        } header: {
            Text(laufend.isEmpty ? "Saisons" : "Saison läuft")
        } footer: {
            Text("Saisons sind echte Zeitfenster im Jahr, keine Aktionen mit Countdown. Wer eine verpasst, bekommt sie nächstes Jahr wieder.")
        }
    }

    private var zieleBereich: some View {
        Section {
            ForEach(Ziel.Art.allCases) { art in
                let ziele = Ziel.alle(art)
                let geschafft = ziele.reduce(0) { $0 + $1.stand(sichtungen).stufe }
                let moeglich = ziele.reduce(0) { $0 + $1.stufen.count }
                NavigationLink {
                    ZieleView()
                } label: {
                    HStack {
                        Image(systemName: art.symbol).frame(width: 28).foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(art.name)
                            Text(art.erklaerung).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(geschafft)/\(moeglich)").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Langfristige Ziele")
        } footer: {
            Text("Drei Spielweisen, keine Pflicht: du musst nicht alle verfolgen.")
        }
    }

    // MARK: Wochenaufgaben

    private var aufgabenBereich: some View {
        let woche = dieseWoche
        let abgeholt = Set(boni.map(\.kennung))
        let (_, nr) = Wochenaufgaben.wochenkennung()
        return Section {
            ForEach(Wochenaufgaben.aktuelle()) { a in
                let stand = min(a.zaehle(woche), a.ziel)
                let fertig = stand >= a.ziel
                HStack(spacing: 12) {
                    Image(systemName: a.symbol)
                        .frame(width: 30)
                        .foregroundStyle(fertig ? Color.green : Color.accentColor)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(a.titel)
                        ProgressView(value: Double(stand), total: Double(a.ziel)).tint(fertig ? Color.green : Color.accentColor)
                        Text("\(stand) / \(a.ziel) · \(a.ep) EP · \(Belohnungen.wildmark(fuer: a.ep)) WM")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if abgeholt.contains(a.id) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    } else if fertig {
                        Button("Abholen") {
                            kontext.insert(Bonus(kennung: a.id, grund: "Wochenaufgabe: \(a.titel)", ep: a.ep))
                            (spielerAlle.first ?? Spieler.laden(kontext)).marken += Belohnungen.wildmark(fuer: a.ep)
                            try? kontext.save()
                            Klang.spiele(.neueArt)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
        } header: {
            Text("Aufgaben der Woche \(nr)")
        } footer: {
            Text("Zählen nur Sichtungen ab Montag dieser Woche. Jeden Montag gibt es neue Aufgaben.")
        }
    }

    // MARK: Was lebt hier?

    private var umgebungBereich: some View {
        let gefunden = Set(sichtungen.filter { $0.rang == .art }.map(\.scientificName))
        let liste = treffer.filter { t in
            (!nurFehlende || !gefunden.contains(t.eintrag.art)) && (!nurSaison || t.eintrag.hatSaison())
        }
        return Section {
            Button {
                Task { await laden() }
            } label: {
                Label(treffer.isEmpty ? "Arten im Umkreis von 5 km suchen" : "Neu laden",
                      systemImage: "location.magnifyingglass")
            }
            .disabled(laedt)
            if laedt { HStack { ProgressView(); Text("Frage GBIF …") } }
            if let fehler { Text(fehler).foregroundStyle(.red).font(.footnote) }
            if !treffer.isEmpty {
                Toggle("Nur Arten, die mir fehlen", isOn: $nurFehlende)
                Toggle("Nur Arten mit Saison", isOn: $nurSaison)
                Text("\(liste.count) Arten").font(.caption).foregroundStyle(.secondary)
                ForEach(liste.prefix(200)) { t in
                    NavigationLink {
                        ArtDetailView(eintrag: t.eintrag)
                    } label: {
                        HStack {
                            LexikonZeile(eintrag: t.eintrag, gefunden: gefunden.contains(t.eintrag.art))
                            Spacer()
                            Text("\(t.funde)×").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } header: {
            Text("Was lebt hier?")
        } footer: {
            Text("Meldungen seit 2000 aus GBIF im Umkreis von 5 km, nach Häufigkeit sortiert. Braucht Internet.")
        }
    }

    private func laden() async {
        guard let ort = standort.letzterOrt else {
            fehler = "Noch kein Standort. Bitte Standort erlauben und kurz warten."
            return
        }
        laedt = true
        fehler = nil
        do {
            treffer = try await GBIFUmgebung.artenInDerNaehe(ort)
        } catch {
            fehler = "GBIF nicht erreichbar: \(error.localizedDescription)"
        }
        laedt = false
    }
}
