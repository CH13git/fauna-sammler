import SwiftUI
import SwiftData

struct ProfilView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]
    @Query private var spielerAlle: [Spieler]

    @State private var einstiegOffen = false

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }

    private var gesamtEP: Int {
        sichtungen.reduce(0) { $0 + $1.erfahrungspunkte } + boni.reduce(0) { $0 + $1.ep }
    }
    private var wild: [Sichtung] { sichtungen.filter { !$0.istHaustierOderZoo } }
    private var arten: Int { Set(wild.filter { $0.rang == .art }.map(\.scientificName)).count }
    private var eintraege: Int { Set(wild.map(\.scientificName)).count }

    private var nachKlasse: [(String, Int)] {
        let gruppen = Dictionary(grouping: wild) { $0.klasse ?? "ohne Klasse" }
        return gruppen.map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
    }

    var body: some View {
        let sp = spieler
        let level = Spielregeln.level(fuer: gesamtEP)
        let von = Spielregeln.benoetigteEP(level: level)
        let bis = Spielregeln.benoetigteEP(level: level + 1)

        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Level \(level)").font(.largeTitle.bold())
                        Spacer()
                        Text("\(gesamtEP) EP").font(.title3).foregroundStyle(.secondary)
                    }
                    if let titel = getragenerTitel(sp) {
                        Text(titel).font(.subheadline).foregroundStyle(.teal)
                    }
                    ProgressView(value: Double(gesamtEP - von), total: Double(max(bis - von, 1)))
                        .tint(.green)
                    Text("Noch \(bis - gesamtEP) EP bis Level \(level + 1)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            // Ehrlicher Fortschritt: was als Nächstes kommt, steht offen da.
            Section {
                if let n = Freischaltung.naechste(level: level) {
                    HStack(spacing: 12) {
                        Image(systemName: n.symbol).frame(width: 26).foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(n.name)
                            Text("Ab Level \(n.level), noch \(max(Spielregeln.benoetigteEP(level: n.level) - gesamtEP, 0)) EP")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("Alles freigeschaltet.").foregroundStyle(.secondary)
                }
                DisclosureGroup("Alle Freischaltungen") {
                    ForEach(Freischaltung.alle) { f in
                        HStack {
                            Image(systemName: f.level <= level ? "checkmark.circle.fill" : f.symbol)
                                .frame(width: 24)
                                .foregroundStyle(f.level <= level ? Color.green : .secondary)
                            Text(f.name).font(.footnote)
                                .foregroundStyle(f.level <= level ? .primary : .secondary)
                            Spacer()
                            Text("Lv \(f.level)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Als Nächstes")
            } footer: {
                Text("Freischaltungen hängen nur am Level. Nichts davon lässt sich kaufen oder beschleunigen.")
            }

            Section("Sammeln und Ausgeben") {
                NavigationLink {
                    ExpeditionenView()
                } label: {
                    Label("Expeditionen", systemImage: "map")
                }
                NavigationLink {
                    TrainingView()
                } label: {
                    HStack {
                        Label("Verwechslungs-Training", systemImage: "questionmark.diamond")
                        Spacer()
                        Text("\(sp.gelernt.count) von \(Verwechslung.spielbar().count)")
                            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }

                NavigationLink {
                    ZieleView()
                } label: {
                    Label("Ziele: Tiefe, Breite, Treue", systemImage: "target")
                }
                NavigationLink {
                    RevierAusbauView()
                } label: {
                    Label("Revier ausbauen", systemImage: "hammer")
                }
                NavigationLink {
                    AvatarView()
                } label: {
                    Label("Mein Forscher", systemImage: "person.crop.square")
                }
                NavigationLink {
                    SaisonView()
                } label: {
                    Label("Natur-Saisons", systemImage: "calendar.badge.clock")
                }
                NavigationLink {
                    WerkstattView()
                } label: {
                    HStack {
                        Label("Werkstatt", systemImage: "hammer")
                        Spacer()
                        WildMarkBetrag(betrag: sp.marken, groesse: 15, farbe: .secondary)
                    }
                }
                NavigationLink {
                    FundstueckeView()
                } label: {
                    HStack {
                        Label("Fundstücke", systemImage: "shippingbox")
                        Spacer()
                        Text("\(Set(sp.fundstuecke).count) / \(Fundstueck.alle.count)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                NavigationLink {
                    ErinnerungenView()
                } label: {
                    Label("Meine Erinnerungen", systemImage: "bell")
                }
            }

            Section("Album") {
                LabeledContent("Sichtungen", value: String(sichtungen.count))
                LabeledContent("Verschiedene Tiere", value: String(eintraege))
                LabeledContent("Davon bis zur Art bestimmt", value: String(arten))
            }

            Section("Abzeichen") {
                ForEach(Spielregeln.abzeichen(sichtungen)) { z in
                    HStack {
                        Image(systemName: z.symbol)
                            .frame(width: 28)
                            .foregroundStyle(z.stufe == 2 ? Color.yellow : (z.stufe == 1 ? Color.orange : Color.secondary))
                        VStack(alignment: .leading) {
                            Text(z.name).foregroundStyle(z.stufe > 0 ? .primary : .secondary)
                            Text(z.stufe == 2 ? "Gold" : (z.stufe == 1 ? "Bronze, Gold ab 20" : "ab 5 verschiedenen"))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(z.anzahl)").foregroundStyle(.secondary)
                    }
                }
                ForEach(Array(Belohnungen.saisonAbzeichen(boni).enumerated()), id: \.offset) { _, a in
                    HStack {
                        Image(systemName: "rosette").frame(width: 28).foregroundStyle(.orange)
                        Text("\(a.name) \(a.jahr)")
                    }
                }
            }

            if !sp.meilensteinListe.isEmpty {
                Section {
                    ForEach(Array(sp.meilensteinListe.prefix(30).enumerated()), id: \.offset) { _, m in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.text).font(.footnote)
                            Text(m.datum.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Was bisher passiert ist")
                } footer: {
                    Text("Die letzten 30 Meilensteine, neueste oben.")
                }
            }

            if !nachKlasse.isEmpty {
                Section("Nach Tiergruppe") {
                    ForEach(nachKlasse, id: \.0) { eintrag in
                        LabeledContent(eintrag.0, value: String(eintrag.1))
                    }
                }
            }

            Section("Einstellungen") {
                Toggle("Töne", isOn: Binding(get: { sp.toeneAn }, set: {
                    sp.toeneAn = $0
                    Klang.uebernehme(sp)
                    try? kontext.save()
                }))
                Toggle("Vibration", isOn: Binding(get: { sp.haptikAn }, set: {
                    sp.haptikAn = $0
                    Klang.uebernehme(sp)
                    try? kontext.save()
                    Klang.tippen()
                }))
                Button("Einstieg nochmal ansehen") { einstiegOffen = true }
            }

            Section {
                DisclosureGroup("So gibt es EP") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Art 50 · Gattung 35 · Familie 20 · Ordnung 10 · gröber 5")
                        Text("Neue Art im Album: +100")
                        Text("Mit Fragenschlüssel bestimmt: +50 %")
                        Text("Seltenheit: ★★ ×1,25 · ★★★ ×1,5 · ★★★★ ×2 · ★★★★★ ×3")
                        Text("Neue Entwicklungsstufe: +50 · ganze Kette: +200")
                        Text("Expertenprüfung: +20 · Wochenaufgaben: 60 bis 150")
                        Text("Ziele und Saison-Aufgaben: 100 bis 1500")
                        Text("Importierte Fotos: halbe EP. Haus- und Zootiere: keine EP.")
                    }
                    .font(.footnote)
                }
                DisclosureGroup("So gibt es WildMark") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Bis zur Art bestimmt: \(Marken.fuerArt) WM, bis zur Gattung: \(Marken.fuerGattung) WM")
                        Text("Fragenschlüssel durchgespielt: \(Marken.fuerSchluessel) WM")
                        Text("Sichtung von Experten geprüft: \(Marken.fuerPruefung) WM")
                        Text("Vollständige Entwicklungskette: \(Marken.fuerKette) WM")
                        Text("Belegfoto mit drei Sternen: 3 WM, mit zwei Sternen: 1 WM")
                        Text("Wochenaufgaben, Saisons, Ziele und Kämpfe geben WildMark dazu.")
                        Text("WildMark gibt es nur für genaue Arbeit. Mit echtem Geld hat sie nichts zu tun, kaufen kann man sie nicht.")
                    }
                    .font(.footnote)
                }
            }
        }
        .navigationTitle("Profil")
        .sheet(isPresented: $einstiegOffen) {
            EinstiegView { _ in einstiegOffen = false }
        }
    }

    private func getragenerTitel(_ sp: Spieler) -> String? {
        WerkstattWare.alle(.titel).last { sp.hat($0.id) }?.name
    }
}
