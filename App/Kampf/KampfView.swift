import SwiftUI
import SwiftData

/// Kampf-Zentrale: Team wählen, wilde Tiere oder Figuren herausfordern.
struct KampfView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]
    @Query private var spielerAlle: [Spieler]
    @Query private var bauten: [Revierbau]
    @EnvironmentObject private var standort: Standort

    @State private var team: Set<String> = []
    @State private var arena: Arena = .wiese
    @State private var laufend: LaufenderKampf?
    /// Arten, die GBIF in der Umgebung gemeldet hat. Daraus kommen die wilden Gegner.
    @State private var umgebung: [ArtEintrag] = []
    @State private var umgebungGeladen = false
    @State private var neueBegegnung: ArtEintrag?
    @State private var figurBlatt: Gegnerfigur?

    struct LaufenderKampf: Identifiable {
        let id = UUID()
        let kampf: Kampf
        let figur: Gegnerfigur?
        /// Ein Revierkampf gegen den Rivalen: stärker und besser bezahlt.
        var revier = false
    }

    /// Wie oft eine Figur schon verloren hat.
    private func siege(_ f: Gegnerfigur) -> Int {
        (spielerAlle.first?.siegeIDs ?? []).filter { $0 == f.id }.count
    }

    /// Dein Rivale ist die Figur, die am häufigsten gegen dich verloren hat und es nicht
    /// auf sich sitzen lässt. Ab zwei Niederlagen fordert sie dein Revier.
    private var rivale: Gegnerfigur? {
        let frei = Gegnerfigur.alle.filter { level >= $0.abLevel }
        return frei.map { ($0, siege($0)) }.filter { $0.1 >= 2 }.max { $0.1 < $1.1 }?.0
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

                Section {
                    Picker("Arena", selection: $arena) {
                        ForEach(Arena.allCases) { a in Label(a.rawValue, systemImage: a.symbol).tag(a) }
                    }
                    Button {
                        starteWild()
                    } label: {
                        Label("Wilde Tiere herausfordern", systemImage: "pawprint.fill")
                    }
                    .disabled(team.isEmpty)
                } header: {
                    Text("Wilde Tiere")
                    if let z = zustandHier {
                        RevierzustandZeile(zustand: z, zeigeRat: false)
                    }
                } footer: {
                    Text(umgebung.isEmpty
                         ? "Die Gegner kommen aus der Jahreszeit. Mit Internet und Standort treten echte Arten aus deiner Umgebung an."
                         : "Die Gegner sind \(umgebung.count) Arten, die in deiner Umgebung wirklich gemeldet wurden. Wer einen wilden Kampf gewinnt, bekommt manchmal eine Begegnungskarte.")
                }

                if let r = rivale {
                    Section {
                        Button {
                            starteRevier(r)
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "flame.fill").foregroundStyle(.orange).frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Revierkampf gegen \(r.name)").foregroundStyle(.primary)
                                    Text("\(siege(r))-mal verloren und immer noch nicht zufrieden. Diesmal geht es um dein Revier: Team eine Stufe stärker, Belohnung in WildMark.")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .disabled(team.isEmpty)
                    } header: {
                        Text("Dein Rivale")
                    } footer: {
                        Text("Verlieren kostet nichts. Dein Revier bleibt deins, der Rivale lästert nur.")
                    }
                }

                Section("Herausforderer") {
                    ForEach(Gegnerfigur.alle) { f in
                        let frei = level >= f.abLevel
                        let gewonnen = siege(f)
                        Button {
                            Klang.tippen()
                            figurBlatt = f
                        } label: {
                            HStack {
                                Image(systemName: frei ? f.symbol : "lock.fill").frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.name).foregroundStyle(frei ? .primary : .secondary)
                                    Text(frei ? "\(f.beschreibung) Arena: \(f.arena.rawValue), \(f.team.count) Tiere"
                                              : "Ab Level \(f.abLevel)")
                                        .font(.caption).foregroundStyle(.secondary)
                                    if frei, gewonnen > 0 {
                                        Text(gewonnen < f.kapitel.count
                                             ? "Kapitel \(min(gewonnen + 1, f.kapitel.count)) von \(f.kapitel.count) offen, Revanche auf Stufe \(f.stufeNach(gewonnen))"
                                             : "Geschichte vollständig, Revanche auf Stufe \(f.stufeNach(gewonnen))")
                                            .font(.caption2).foregroundStyle(.orange)
                                    }
                                }
                                Spacer()
                                if gewonnen > 0 {
                                    HStack(spacing: 2) {
                                        Image(systemName: "rosette").foregroundStyle(.orange)
                                        if gewonnen > 1 { Text("\(gewonnen)").font(.caption2).foregroundStyle(.orange) }
                                    }
                                } else {
                                    Text("\(f.belohnung) EP · \(Belohnungen.wildmark(fuer: f.belohnung)) WM")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .disabled(!frei)
                    }
                }
            }
            .navigationTitle("Kämpfe")
            .fullScreenCover(item: $laufend) { l in
                ArenaView(kampf: l.kampf, figur: l.figur) { gewonnen in
                    belohnen(gewonnen: gewonnen, figur: l.figur,
                             gegnerArten: l.kampf.gegner.map(\.taxon.wissenschaftlich),
                             revier: l.revier)
                    laufend = nil
                }
            }
            .sheet(item: $figurBlatt) { f in
                FigurBlatt(figur: f, siege: siege(f), bereit: !team.isEmpty) {
                    figurBlatt = nil
                    Task {
                        try? await Task.sleep(for: .milliseconds(350))
                        starte(f)
                    }
                }
            }
            .sheet(item: $neueBegegnung) { e in
                NavigationStack {
                    VStack(spacing: 16) {
                        Text("Begegnungskarte!").font(.title2.bold())
                        Text("Diese Art hast du im Kampf getroffen, nicht fotografiert. Sie liegt jetzt im Sammelheft unter „Begegnungen“.")
                            .font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).padding(.horizontal)
                        Sammelkarte(eintrag: e, anzahl: 1, breite: 200, eigenesFoto: nil)
                        Button("Schön!") { neueBegegnung = nil }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
                .presentationDetents([.medium, .large])
            }
            .task {
                guard !umgebungGeladen else { return }
                umgebungGeladen = true
                guard let ort = standort.letzterOrt else { return }
                if let treffer = try? await GBIFUmgebung.artenInDerNaehe(ort) {
                    umgebung = treffer.sorted { $0.funde > $1.funde }.prefix(120).map(\.eintrag)
                }
            }
        }
    }

    /// Zustand des Reviers, in dem man gerade steht.
    private var zustandHier: Revierzustand? {
        Revierzustand.hier(standort.letzterOrt, sichtungen: sichtungen, bauten: bauten)
    }

    private func starteWild() {
        let anzahl = min(3, 1 + level / 4)
        // Ein gut ausgebautes Revier zieht stärkere Tiere an.
        let stufe = min(5, 1 + level / 5 + (zustandHier?.gegnerStufen ?? 0))
        // Zuerst echte Arten aus der Umgebung, sonst was gerade Saison hat.
        let pool = umgebung.isEmpty ? ArtenKatalog.geteilt.eintraege.filter { $0.hatSaison() } : umgebung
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
        let stufe = f.stufeNach(siege(f))
        let gegner = f.team.map { Kaempfer(taxon: $0, stufe: stufe) }
        laufend = LaufenderKampf(kampf: Kampf(spieler: gewaehlteKaempfer, gegner: gegner, arena: f.arena), figur: f)
    }

    /// Revierkampf: der Rivale tritt mit seinem Team in deinem Revier an, eine Stufe stärker.
    private func starteRevier(_ f: Gegnerfigur) {
        let stufe = f.stufeNach(siege(f)) + 1
        let gegner = f.team.map { Kaempfer(taxon: $0, stufe: stufe) }
        laufend = LaufenderKampf(kampf: Kampf(spieler: gewaehlteKaempfer, gegner: gegner, arena: arena),
                                 figur: f, revier: true)
    }

    private func belohnen(gewonnen: Bool, figur: Gegnerfigur?, gegnerArten: [String], revier: Bool = false) {
        guard gewonnen else { return }
        let sp = spielerAlle.first ?? Spieler.laden(kontext)
        let ep: Int
        if let figur {
            let vorher = siege(figur)
            ep = revier ? max(60, figur.belohnungNach(vorher) * 2) : figur.belohnungNach(vorher)
            let grund = revier ? "Revierkampf gegen \(figur.name) gewonnen"
                               : (vorher == 0 ? "\(figur.name) besiegt" : "Revanche gegen \(figur.name) gewonnen")
            if vorher == 0, !boni.contains(where: { $0.kennung == "npc-\(figur.id)" }) {
                kontext.insert(Bonus(kennung: "npc-\(figur.id)", grund: grund, ep: ep))
                sp.merke(grund)
            } else {
                kontext.insert(Bonus(kennung: "kampf-\(UUID().uuidString)", grund: grund, ep: ep))
            }
            sp.siegeIDs.append(figur.id)
        } else {
            // Im besser ausgebauten Revier sind die Gegner stärker und zahlen mehr.
            let aufschlag = 1 + 0.25 * Double(zustandHier?.gegnerStufen ?? 0)
            ep = Int((Double(30 * gegnerArten.count) * aufschlag).rounded())
            kontext.insert(Bonus(kennung: "kampf-\(UUID().uuidString)", grund: "Kampf gewonnen", ep: ep))
        }
        sp.marken += Belohnungen.wildmark(fuer: ep)
        if figur == nil { begegnungskarte(gegnerArten, sp: sp) }
        try? kontext.save()
    }

    /// Nach einem gewonnenen wilden Kampf gibt es die Karte einer der Arten, gegen die man
    /// angetreten ist. Sie zählt nicht als eigener Fund, liegt aber im Sammelheft.
    private func begegnungskarte(_ arten: [String], sp: Spieler) {
        let katalog = ArtenKatalog.geteilt
        let gesehen = Set(sichtungen.map(\.scientificName))
        let offen = arten.filter { !sp.begegnungen.contains($0) && !gesehen.contains($0) }
        guard let art = offen.randomElement(), let e = katalog.eintrag(fuer: art) else { return }
        sp.begegnungen.append(art)
        sp.merke("Begegnungskarte: \(e.name)")
        neueBegegnung = e
        Klang.spiele(.neueArt)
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

/// Bild eines Tieres im Kampf: das Comic-Bild der Art aus dem Sammelheft, sonst das Gruppensymbol.
struct TierBild: View {
    let taxon: Taxon
    var groesse: CGFloat = 110

    @State private var bild: UIImage?

    private var eintrag: ArtEintrag? { ArtenKatalog.geteilt.eintrag(fuer: taxon.wissenschaftlich) }
    private var gruppe: Tiergruppe { Tiergruppe.fuer(taxon) }

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [gruppe.farbe.opacity(0.55), .clear],
                                     center: .center, startRadius: 0, endRadius: groesse * 0.55))
            if let bild {
                Image(uiImage: bild)
                    .resizable()
                    .scaledToFit()
                    .padding(groesse * 0.06)
            } else {
                Image(systemName: gruppe.symbol)
                    .font(.system(size: groesse * 0.42))
                    .foregroundStyle(gruppe.dunkel)
            }
        }
        .frame(width: groesse, height: groesse)
        .task {
            guard let e = eintrag else { return }
            if let b = Kartenbilder.vorhanden(e.key, .comic) {
                bild = b
            } else {
                let b = await Kartenbilder.bild(fuer: e, art: .comic)
                withAnimation(.easeIn(duration: 0.2)) { bild = b }
            }
        }
    }
}

/// Der Geschick-Balken: ein Zeiger läuft hin und her, in der Mitte ist der grüne Bereich.
/// Je näher am Mittelpunkt getippt wird, desto stärker die Aktion.
struct GeschickBalken: View {
    let start: Date
    let periode: Double

    static func lage(start: Date, periode: Double, jetzt: Date) -> Double {
        let t = jetzt.timeIntervalSince(start).truncatingRemainder(dividingBy: periode) / periode
        return t < 0.5 ? t * 2 : (1 - t) * 2
    }

    static func guete(start: Date, periode: Double, jetzt: Date) -> Double {
        1 - abs(lage(start: start, periode: periode, jetzt: jetzt) - 0.5) * 2
    }

    var body: some View {
        TimelineView(.animation) { zeit in
            GeometryReader { raum in
                let x = Self.lage(start: start, periode: periode, jetzt: zeit.date)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.25))
                    Capsule()
                        .fill(LinearGradient(colors: [.red, .yellow, .green, .yellow, .red],
                                             startPoint: .leading, endPoint: .trailing))
                        .opacity(0.8)
                    Capsule()
                        .fill(.white)
                        .frame(width: 5)
                        .offset(x: (raum.size.width - 5) * x)
                        .shadow(color: .black.opacity(0.4), radius: 2)
                }
            }
        }
        .frame(height: 26)
    }
}

/// Der Kampf selbst: eine Bühne mit Gegner, beiden Tieren, Lebensbalken und vier Aktionen.
struct ArenaView: View {
    @ObservedObject var kampf: Kampf
    let figur: Gegnerfigur?
    let fertig: (Bool) -> Void

    @Query private var spielerAlle: [Spieler]

    @State private var wechselOffen = false
    @State private var zielAktion: Zielaktion?
    @State private var balkenStart = Date()
    @State private var ruettelnGegner: CGFloat = 0
    @State private var ruettelnIch: CGFloat = 0
    @State private var sprungIch: CGFloat = 0
    @State private var sprungGegner: CGFloat = 0
    @State private var schadenZeigen: (wert: Int, beiGegner: Bool)?

    private enum Zielaktion: String, Identifiable {
        case angriff, faehigkeit
        var id: String { rawValue }
    }

    private var ich: Kaempfer { kampf.spieler[kampf.aktivSpieler] }
    private var er: Kaempfer { kampf.gegner[kampf.aktivGegner] }

    var body: some View {
        NavigationStack {
            ZStack {
                buehne
                VStack(spacing: 0) {
                    kopfzeile
                    gegnerSeite
                    mitte
                    eigeneSeite
                    if kampf.ende == nil {
                        if zielAktion != nil { geschick } else { aktionen }
                    } else {
                        abschluss
                    }
                }
            }
            .navigationTitle(figur?.name ?? "Wilde Begegnung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Aufgeben") { fertig(false) }
                }
            }
            .onChange(of: kampf.ende) { _, neu in
                guard let neu else { return }
                Klang.spiele(neu ? .sieg : .niederlage)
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

    // MARK: Bühne

    private var buehne: some View {
        let farben: [Color] = kampf.nacht
            ? [Color(red: 0.07, green: 0.10, blue: 0.20), Color(red: 0.03, green: 0.05, blue: 0.09)]
            : arenaFarben
        return LinearGradient(colors: farben, startPoint: .top, endPoint: .bottom)
            .overlay(alignment: .bottom) {
                Huegel()
                    .fill(kampf.nacht ? Color(red: 0.05, green: 0.12, blue: 0.09) : Color(red: 0.20, green: 0.48, blue: 0.28))
                    .frame(height: 180)
                    .opacity(0.5)
            }
            .ignoresSafeArea()
    }

    private var arenaFarben: [Color] {
        switch kampf.arena {
        case .teich: return [Color(red: 0.42, green: 0.76, blue: 0.86), Color(red: 0.76, green: 0.90, blue: 0.86)]
        case .wald: return [Color(red: 0.30, green: 0.56, blue: 0.40), Color(red: 0.74, green: 0.86, blue: 0.68)]
        case .wiese: return [Color(red: 0.56, green: 0.82, blue: 0.52), Color(red: 0.92, green: 0.94, blue: 0.70)]
        case .siedlung: return [Color(red: 0.74, green: 0.78, blue: 0.84), Color(red: 0.92, green: 0.88, blue: 0.80)]
        case .himmel: return [Color(red: 0.40, green: 0.68, blue: 0.95), Color(red: 0.84, green: 0.92, blue: 0.98)]
        }
    }

    private var kopfzeile: some View {
        HStack {
            Label(kampf.arena.rawValue, systemImage: kampf.arena.symbol)
            Spacer()
            Image(systemName: kampf.nacht ? "moon.stars.fill" : "sun.max.fill")
        }
        .font(.subheadline.bold())
        .foregroundStyle(kampf.nacht ? .white : .black.opacity(0.7))
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    // MARK: Gegner

    private var gegnerSeite: some View {
        HStack(alignment: .top, spacing: 10) {
            if let figur {
                VStack(spacing: 3) {
                    Image(systemName: figur.symbol)
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(Circle().fill(Color(red: 0.42, green: 0.36, blue: 0.62)))
                    Text(figur.name)
                        .font(.caption2.bold())
                        .frame(width: 70)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
            }
            lebensBalken(er, gegner: true)
            TierBild(taxon: er.taxon, groesse: 104)
                .offset(x: sprungGegner, y: 0)
                .rotationEffect(.degrees(ruettelnGegner))
                .overlay(alignment: .top) {
                    if let s = schadenZeigen, s.beiGegner {
                        Text("-\(s.wert)")
                            .font(.title3.bold())
                            .foregroundStyle(.red)
                            .offset(y: -18)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private var eigeneSeite: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TierBild(taxon: ich.taxon, groesse: 120)
                .offset(x: sprungIch, y: 0)
                .rotationEffect(.degrees(ruettelnIch))
                .overlay(alignment: .top) {
                    if let s = schadenZeigen, !s.beiGegner {
                        Text("-\(s.wert)")
                            .font(.title3.bold())
                            .foregroundStyle(.red)
                            .offset(y: -18)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            lebensBalken(ich, gegner: false)
        }
        .padding(.horizontal, 14)
    }

    private func lebensBalken(_ k: Kaempfer, gegner: Bool) -> some View {
        let anteil = max(0, k.leben) / max(k.werte.leben, 1)
        return VStack(alignment: gegner ? .leading : .trailing, spacing: 4) {
            Text(k.name).font(.subheadline.bold()).lineLimit(2)
            HStack(spacing: 5) {
                Image(systemName: k.werte.nahrung.symbol).font(.caption2)
                Text(k.werte.nahrung.rawValue).font(.caption2)
                Text("St. \(k.stufe)").font(.caption2)
            }
            .foregroundStyle(.secondary)
            ProgressView(value: anteil)
                .tint(anteil > 0.5 ? .green : (anteil > 0.2 ? .yellow : .red))
                .animation(.easeOut(duration: 0.4), value: anteil)
            Text("\(Int(max(0, k.leben).rounded())) / \(Int(k.werte.leben.rounded()))")
                .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
            if k.getarnt { Label("getarnt", systemImage: "eye.slash").font(.caption2) }
            if k.panzerAktiv { Label("geschützt", systemImage: "shield.fill").font(.caption2) }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: gegner ? .leading : .trailing)
        .background(RoundedRectangle(cornerRadius: 12).fill(.regularMaterial))
    }

    // MARK: Mitte

    private var mitte: some View {
        VStack(spacing: 6) {
            if let h = kampf.hinweis {
                Text(h.uppercased())
                    .font(.caption.bold())
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(Capsule().fill(h.contains("sehr") ? Color.green : (h.contains("kaum") ? Color.red : Color.orange)))
                    .foregroundStyle(.white)
            }
            ScrollViewReader { leser in
                ScrollView {
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(Array(kampf.protokoll.enumerated()), id: \.offset) { i, z in
                            Text(z).font(.caption).id(i)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(10)
                }
                .onChange(of: kampf.protokoll.count) { _, n in
                    withAnimation { leser.scrollTo(n - 1, anchor: .bottom) }
                }
            }
            .frame(maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 12).fill(.regularMaterial))
            .padding(.horizontal, 14)
        }
        .padding(.vertical, 6)
    }

    // MARK: Aktionen

    private var aktionen: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                aktionsKnopf("Angriff", "bolt.fill", .orange) {
                    zielAktion = .angriff
                    balkenStart = Date()
                }
                if let sp = ich.werte.spezial {
                    aktionsKnopf(sp.rawValue, "sparkles", .purple, aus: ich.spezialBenutzt) {
                        zielAktion = .faehigkeit
                        balkenStart = Date()
                    }
                }
            }
            HStack(spacing: 8) {
                aktionsKnopf("Tarnen", "eye.slash.fill", .teal) {
                    Klang.tippen()
                    kampf.runde(.tarnen)
                    nachZug()
                }
                aktionsKnopf("Drohen", "exclamationmark.triangle.fill", .red) {
                    Klang.tippen()
                    kampf.runde(.drohen)
                    nachZug()
                }
            }
            if kampf.spieler.filter({ !$0.besiegt }).count > 1 {
                Button("Tier wechseln") { wechselOffen = true }
                    .font(.footnote)
            }
            if let sp = ich.werte.spezial {
                Text("\(sp.rawValue): \(sp.beschreibung)")
                    .font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    private func aktionsKnopf(_ name: String, _ symbol: String, _ farbe: Color,
                              aus: Bool = false, _ tippen: @escaping () -> Void) -> some View {
        Button(action: tippen) {
            Label(name, systemImage: symbol)
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 12).fill(aus ? Color.gray.opacity(0.5) : farbe))
                .foregroundStyle(.white)
        }
        .disabled(aus)
    }

    private var geschick: some View {
        VStack(spacing: 8) {
            Text("Tippe, wenn der Zeiger in der Mitte ist!")
                .font(.subheadline.bold())
            GeschickBalken(start: balkenStart, periode: periode)
                .padding(.horizontal, 20)
            Button {
                ausloesen()
            } label: {
                Text("Jetzt!")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.orange))
                    .foregroundStyle(.white)
            }
            Button("Abbrechen") { zielAktion = nil }
                .font(.footnote)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    /// Schnellere Tiere lassen den Zeiger langsamer laufen: Tempo hilft auch beim Timing.
    private var periode: Double {
        max(0.7, 1.5 - ich.werte.tempo / 180)
    }

    private var abschluss: some View {
        VStack(spacing: 8) {
            if let gewonnen = kampf.ende {
                if let figur {
                    Text(gewonnen ? figur.spruchNiederlage : figur.spruchSieg)
                        .font(.footnote.italic())
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                if let b = Begleiter.nach(spielerAlle.first?.begleiter ?? "") {
                    BegleiterBlase(begleiter: b, text: b.spruch(gewonnen ? .sieg : .niederlage), groesse: 54)
                        .padding(.horizontal, 14)
                }
                Button(gewonnen ? "Gewonnen! Belohnung holen" : "Zurück") { fertig(gewonnen) }
                    .buttonStyle(.borderedProminent)
                    .tint(gewonnen ? .green : .gray)
            }
        }
        .padding(.bottom, 14)
    }

    // MARK: Ablauf

    private func ausloesen() {
        let guete = GeschickBalken.guete(start: balkenStart, periode: periode, jetzt: Date())
        let war = zielAktion
        zielAktion = nil
        let lebenGegnerVorher = er.leben
        let lebenIchVorher = ich.leben
        Klang.spiele(guete > 0.8 ? .sieg : .schlag)
        withAnimation(.easeOut(duration: 0.14)) { sprungIch = 26 }
        kampf.runde(war == .faehigkeit ? .faehigkeit(guete: guete) : .angriff(guete: guete))
        let schadenGegner = Int((lebenGegnerVorher - er.leben).rounded())
        let schadenIch = Int((lebenIchVorher - ich.leben).rounded())
        zeigeTreffer(gegner: schadenGegner, ich: schadenIch)
        nachZug()
    }

    private func nachZug() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            sprungIch = 0
            sprungGegner = 0
        }
    }

    private func zeigeTreffer(gegner: Int, ich: Int) {
        if gegner > 0 {
            withAnimation(.easeOut(duration: 0.12)) {
                schadenZeigen = (gegner, true)
                ruettelnGegner = 7
            }
            Task {
                try? await Task.sleep(for: .milliseconds(140))
                withAnimation(.spring(response: 0.25, dampingFraction: 0.35)) { ruettelnGegner = 0 }
                try? await Task.sleep(for: .milliseconds(700))
                withAnimation { if schadenZeigen?.beiGegner == true { schadenZeigen = nil } }
            }
        }
        if ich > 0 {
            Task {
                try? await Task.sleep(for: .milliseconds(gegner > 0 ? 450 : 0))
                withAnimation(.easeOut(duration: 0.12)) {
                    schadenZeigen = (ich, false)
                    ruettelnIch = -7
                    sprungGegner = -22
                }
                try? await Task.sleep(for: .milliseconds(140))
                withAnimation(.spring(response: 0.25, dampingFraction: 0.35)) {
                    ruettelnIch = 0
                    sprungGegner = 0
                }
                try? await Task.sleep(for: .milliseconds(700))
                withAnimation { if schadenZeigen?.beiGegner == false { schadenZeigen = nil } }
            }
        }
    }
}

/// Das Blatt einer Figur: wer sie ist, was man von ihr schon weiß und was es zu holen gibt.
/// Die Kapitel schaltet man mit Siegen frei, deshalb lohnt sich eine Revanche auch dann,
/// wenn man die Figur schon besiegt hat.
struct FigurBlatt: View {
    let figur: Gegnerfigur
    let siege: Int
    let bereit: Bool
    let antreten: () -> Void

    @Environment(\.dismiss) private var schliessen

    private var offeneKapitel: Int { min(siege + 1, figur.kapitel.count) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: figur.symbol)
                            .font(.system(size: 40))
                            .foregroundStyle(.green)
                            .frame(width: 60)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(figur.name).font(.title3.bold())
                            Text(figur.beschreibung).font(.caption).foregroundStyle(.secondary)
                            Label("\(figur.arena.rawValue), Stufe \(figur.stufeNach(siege))",
                                  systemImage: figur.arena.symbol)
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    Text("„\(figur.spruch)“").font(.footnote).italic()
                }

                Section("Die Geschichte") {
                    ForEach(Array(figur.kapitel.enumerated()), id: \.offset) { i, text in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: i < offeneKapitel ? "book.fill" : "lock.fill")
                                .foregroundStyle(i < offeneKapitel ? .green : .secondary)
                                .frame(width: 20)
                            if i < offeneKapitel {
                                Text(text).font(.footnote)
                            } else {
                                Text("Gewinne \(i) Mal, dann erzählt sie weiter.")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Ihr Team") {
                    ForEach(figur.team, id: \.wissenschaftlich) { t in
                        HStack(spacing: 10) {
                            TierBild(taxon: t, groesse: 44)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(t.deutsch)
                                Text(Kampfwerte.fuer(t, stufe: figur.stufeNach(siege)).nahrung.rawValue)
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section {
                    Button {
                        antreten()
                    } label: {
                        Label(siege == 0 ? "Antreten" : "Revanche", systemImage: "bolt.shield.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!bereit)
                } footer: {
                    Text(bereit
                         ? "Belohnung: \(figur.belohnungNach(siege)) EP und \(Belohnungen.wildmark(fuer: figur.belohnungNach(siege))) WildMark."
                         : "Wähle zuerst Tiere für dein Team.")
                }
            }
            .navigationTitle(siege == 0 ? "Herausforderer" : "Schon \(siege)× besiegt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zurück") { schliessen() }
                }
            }
        }
    }
}
