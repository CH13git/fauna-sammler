import SwiftUI
import SwiftData

/// Kampf-Zentrale: Team wählen, wilde Tiere oder Figuren herausfordern.
struct KampfView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]
    @Query private var spielerAlle: [Spieler]

    @State private var team: Set<String> = []
    @State private var arena: Arena = .wiese
    @State private var laufend: LaufenderKampf?

    struct LaufenderKampf: Identifiable {
        let id = UUID()
        let kampf: Kampf
        let figur: Gegnerfigur?
    }

    private var level: Int {
        Spielregeln.level(fuer: sichtungen.reduce(0) { $0 + $1.erfahrungspunkte } + boni.reduce(0) { $0 + $1.ep })
    }
    private var teamGroesse: Int { min(6, 1 + level / 3) }

    /// Eigene Tiere. Es kämpfen **alle** gesehenen Tiere mit, auch grob bestimmte: wer nur bis
    /// zur Familie gekommen ist, hat ein etwas schwächeres Tier, weil weniger über es bekannt ist.
    private var sammlung: [(taxon: Taxon, stufe: Int, sterne: Int)] {
        let wild = sichtungen.filter { !$0.istHaustierOderZoo }
        let gruppen = Dictionary(grouping: wild, by: \.scientificName)
        return gruppen.values.compactMap { liste in
            guard let s = liste.first else { return nil }
            let t = Taxon(wissenschaftlich: s.scientificName, deutsch: s.vernacularName, rang: s.rang, reich: s.reich,
                          stamm: s.stamm, klasse: s.klasse, ordnung: s.ordnung, familie: s.familie, gattung: s.gattung)
            let sterne = ArtenKatalog.geteilt.eintrag(fuer: s.scientificName)?.sterne ?? 1
            // Grob bestimmte Tiere starten eine Stufe niedriger, mindestens aber auf Stufe 1.
            let abschlag = s.rang == .art ? 0 : (s.rang == .gattung ? 0 : 1)
            return (t, max(1, min(5, liste.count) - abschlag), sterne)
        }.sorted { $0.taxon.deutsch < $1.taxon.deutsch }
    }

    private var gewaehlteKaempfer: [Kaempfer] {
        sammlung.filter { team.contains($0.taxon.wissenschaftlich) }
            .map { Kaempfer(taxon: $0.taxon, stufe: $0.stufe, sterne: $0.sterne) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Dein Level", value: "\(level)")
                    LabeledContent("Tiere im Team", value: "\(team.count) von höchstens \(teamGroesse)")
                    Label(Kampf.istNacht() ? "Gerade ist Nacht: Nachtaktive Tiere sind stärker." : "Gerade ist Tag.",
                          systemImage: Kampf.istNacht() ? "moon.stars.fill" : "sun.max.fill")
                        .font(.footnote)
                }

                Section {
                    if sammlung.isEmpty {
                        Text("Noch keine Tiere gesammelt. Erst fotografieren, dann kämpfen!")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(sammlung, id: \.taxon.wissenschaftlich) { eintrag in
                        let w = Kampfwerte.fuer(eintrag.taxon, stufe: eintrag.stufe, sterne: eintrag.sterne)
                        let drin = team.contains(eintrag.taxon.wissenschaftlich)
                        Button {
                            if drin { team.remove(eintrag.taxon.wissenschaftlich) }
                            else if team.count < teamGroesse { team.insert(eintrag.taxon.wissenschaftlich) }
                        } label: {
                            HStack {
                                Image(systemName: drin ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(drin ? Color.green : Color.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(eintrag.taxon.deutsch) · \(eintrag.taxon.rang.deutsch) · Stufe \(eintrag.stufe)")
                                        .foregroundStyle(.primary)
                                    WerteZeile(werte: w)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Dein Team")
                } footer: {
                    Text("Mehr Plätze im Team gibt es alle 3 Level. Jede weitere Sichtung einer Art macht sie stärker (bis Stufe 5). Grob bestimmte Tiere kämpfen mit, aber eine Stufe schwächer.")
                }

                Section("Wilde Tiere") {
                    Picker("Arena", selection: $arena) {
                        ForEach(Arena.allCases) { a in Label(a.rawValue, systemImage: a.symbol).tag(a) }
                    }
                    Button {
                        starteWild()
                    } label: {
                        Label("Wilde Tiere herausfordern", systemImage: "pawprint.fill")
                    }
                    .disabled(team.isEmpty)
                }

                Section("Herausforderer") {
                    ForEach(Gegnerfigur.alle) { f in
                        let frei = level >= f.abLevel
                        let besiegt = boni.contains { $0.kennung == "npc-\(f.id)" }
                        Button {
                            starte(f)
                        } label: {
                            HStack {
                                Image(systemName: frei ? f.symbol : "lock.fill").frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.name).foregroundStyle(frei ? .primary : .secondary)
                                    Text(frei ? "\(f.beschreibung) Arena: \(f.arena.rawValue), \(f.team.count) Tiere"
                                              : "Ab Level \(f.abLevel)")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if besiegt {
                                    Image(systemName: "rosette").foregroundStyle(.orange)
                                } else {
                                    Text("\(f.belohnung) EP · \(Belohnungen.wildmark(fuer: f.belohnung)) WM")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .disabled(!frei || team.isEmpty)
                    }
                }
            }
            .navigationTitle("Kämpfe")
            .fullScreenCover(item: $laufend) { l in
                ArenaView(kampf: l.kampf) { gewonnen in
                    belohnen(gewonnen: gewonnen, figur: l.figur, gegner: l.kampf.gegner.count)
                    laufend = nil
                }
            }
        }
    }

    private func starteWild() {
        let anzahl = min(3, 1 + level / 4)
        let stufe = min(5, 1 + level / 5)
        let pool = ArtenKatalog.geteilt.eintraege.filter { $0.hatSaison() }
        let quelle = pool.isEmpty ? ArtenKatalog.geteilt.eintraege : pool
        var gegner: [Kaempfer] = (0..<anzahl).compactMap { _ in
            quelle.randomElement().map { Kaempfer(taxon: $0.taxon, stufe: stufe, sterne: $0.sterne) }
        }
        if gegner.isEmpty, let f = Gegnerfigur.alle.first {
            gegner = f.team.map { Kaempfer(taxon: $0, stufe: 1) }
        }
        laufend = LaufenderKampf(kampf: Kampf(spieler: gewaehlteKaempfer, gegner: gegner, arena: arena), figur: nil)
    }

    private func starte(_ f: Gegnerfigur) {
        let gegner = f.team.map { Kaempfer(taxon: $0, stufe: f.stufe) }
        laufend = LaufenderKampf(kampf: Kampf(spieler: gewaehlteKaempfer, gegner: gegner, arena: f.arena), figur: f)
    }

    private func belohnen(gewonnen: Bool, figur: Gegnerfigur?, gegner: Int) {
        guard gewonnen else { return }
        let ep: Int
        if let figur, !boni.contains(where: { $0.kennung == "npc-\(figur.id)" }) {
            ep = figur.belohnung
            kontext.insert(Bonus(kennung: "npc-\(figur.id)", grund: "\(figur.name) besiegt", ep: ep))
        } else {
            ep = figur == nil ? 30 * gegner : 20
            kontext.insert(Bonus(kennung: "kampf-\(UUID().uuidString)", grund: "Kampf gewonnen", ep: ep))
        }
        (spielerAlle.first ?? Spieler.laden(kontext)).marken += Belohnungen.wildmark(fuer: ep)
        try? kontext.save()
    }
}

struct WerteZeile: View {
    let werte: Kampfwerte

    var body: some View {
        HStack(spacing: 8) {
            Label("\(Int(werte.kraft))", systemImage: "bolt.fill")
            Label("\(Int(werte.tempo))", systemImage: "hare.fill")
            Label("\(Int(werte.abwehr))", systemImage: "shield.fill")
            Label("\(Int(werte.leben))", systemImage: "heart.fill")
            Image(systemName: werte.lebensraum.symbol)
            if werte.nachtaktiv { Image(systemName: "moon.fill") }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .labelStyle(KompaktLabel())
    }
}

struct KompaktLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 2) { configuration.icon; configuration.title }
    }
}

/// Der Kampf selbst: beide Tiere, Lebensbalken, Aktionen, Verlauf.
struct ArenaView: View {
    @ObservedObject var kampf: Kampf
    let fertig: (Bool) -> Void
    @State private var wechselOffen = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack {
                    Label(kampf.arena.rawValue, systemImage: kampf.arena.symbol)
                    Spacer()
                    Image(systemName: kampf.nacht ? "moon.stars.fill" : "sun.max.fill")
                }
                .font(.subheadline)
                .padding(.horizontal)

                kaempferKarte(kampf.gegner[kampf.aktivGegner], gegner: true)
                Image(systemName: "bolt.horizontal.fill").font(.title).foregroundStyle(.orange)
                kaempferKarte(kampf.spieler[kampf.aktivSpieler], gegner: false)

                ScrollViewReader { leser in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(Array(kampf.protokoll.enumerated()), id: \.offset) { i, z in
                                Text(z).font(.caption).id(i)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .onChange(of: kampf.protokoll.count) { _, n in
                        withAnimation { leser.scrollTo(n - 1, anchor: .bottom) }
                    }
                }
                .frame(maxHeight: .infinity)

                if let ende = kampf.ende {
                    Button(ende ? "Gewonnen! Belohnung holen" : "Zurück") { fertig(ende) }
                        .buttonStyle(.borderedProminent)
                        .tint(ende ? .green : .gray)
                        .padding(.bottom)
                } else {
                    aktionen
                }
            }
            .navigationTitle("Kampf")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: kampf.ende) { _, neu in
                guard let neu else { return }
                Klang.spiele(neu ? .sieg : .niederlage)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Aufgeben") { fertig(false) }
                }
            }
            .confirmationDialog("Welches Tier?", isPresented: $wechselOffen) {
                ForEach(Array(kampf.spieler.enumerated()), id: \.element.id) { i, k in
                    if !k.besiegt && i != kampf.aktivSpieler {
                        Button(k.name) { Klang.tippen(); kampf.runde(.wechsel(i)) }
                    }
                }
            }
        }
    }

    private var aktionen: some View {
        let ich = kampf.spieler[kampf.aktivSpieler]
        return VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    Klang.spiele(.schlag)
                    kampf.runde(.angriff)
                } label: {
                    Label("Angriff", systemImage: "bolt.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                if let s = ich.werte.spezial {
                    Button {
                        Klang.spiele(.schlag)
                        kampf.runde(.spezial)
                    } label: {
                        Label(s.rawValue, systemImage: "sparkles").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(ich.spezialBenutzt)
                }
            }
            if kampf.spieler.filter({ !$0.besiegt }).count > 1 {
                Button("Tier wechseln") { wechselOffen = true }
            }
            if let s = ich.werte.spezial {
                Text("\(s.rawValue): \(s.beschreibung)").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
        .padding(.bottom)
    }

    private func kaempferKarte(_ k: Kaempfer, gegner: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: KlassenSymbol.symbol(k.taxon.klasse ?? ""))
                Text(k.name).font(.headline)
                Text("St. \(k.stufe)").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(gegner ? "Gegner" : "Du").font(.caption.bold()).foregroundStyle(gegner ? Color.red : Color.green)
            }
            ProgressView(value: max(0, k.leben), total: k.werte.leben)
                .tint(k.leben / k.werte.leben > 0.3 ? Color.green : Color.red)
            WerteZeile(werte: k.werte)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.secondary.opacity(0.1)))
        .padding(.horizontal)
    }
}
