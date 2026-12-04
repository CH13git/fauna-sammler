import SwiftUI
import SwiftData

/// Das Sammelheft: Seiten voller Kartenplätze. Was man hat, ist bunt, der Rest ein Schatten.
/// Links die Seiten nach Tiergruppe, rechts die Themenseiten.
struct SammelheftView: View {
    @Query private var sichtungen: [Sichtung]
    @Query private var spielerAlle: [Spieler]

    @State private var modus: Heftmodus = .gruppen
    @State private var seite = Tiergruppe.voegel.id
    @State private var thema = Sammelthema.alle[0].id
    @State private var nurFehlende = false
    @State private var suche = ""
    @State private var steckbrief: ArtEintrag?

    enum Heftmodus: String, CaseIterable, Identifiable {
        case gruppen, themen, meine, begegnungen
        var id: String { rawValue }
        var name: String {
            switch self {
            case .gruppen: return "Tiergruppen"
            case .themen: return "Themen"
            case .meine: return "Meine Funde"
            case .begegnungen: return "Begegnungen"
            }
        }
    }

    private var katalog: [ArtEintrag] { ArtenKatalog.geteilt.eintraege }

    /// Karten, die man im Kampf gewonnen hat (siehe `Spieler.begegnungen`).
    private var begegnungen: [String] { spielerAlle.first?.begegnungen ?? [] }

    /// Wie oft jede Art gefunden wurde (Haus- und Zootiere zählen nicht).
    private var anzahlen: [String: Int] {
        var d: [String: Int] = [:]
        for s in sichtungen where !s.istHaustierOderZoo {
            d[s.scientificName, default: 0] += 1
        }
        return d
    }

    private var fotos: [String: String] {
        var d: [String: String] = [:]
        for s in sichtungen.sorted(by: { $0.eventDate > $1.eventDate }) where s.associatedMedia != nil {
            if d[s.scientificName] == nil { d[s.scientificName] = s.associatedMedia }
        }
        return d
    }

    /// Letzte Sichtung je Art, für die Reihenfolge im eigenen Ordner.
    private var letzte: [String: Date] {
        var d: [String: Date] = [:]
        for s in sichtungen where !s.istHaustierOderZoo {
            if let alt = d[s.scientificName] { d[s.scientificName] = max(alt, s.eventDate) }
            else { d[s.scientificName] = s.eventDate }
        }
        return d
    }

    /// Eigene Funde, die im Lexikon keinen Eintrag haben: grob bestimmte Tiere und selbst
    /// eingetippte Namen. Sie bekommen eine eigene Karte, damit im Ordner nichts fehlt.
    private var eigeneOhneEintrag: [Sichtung] {
        let katalogNamen = Set(katalog.map(\.art))
        var gesehen = Set<String>()
        var liste: [Sichtung] = []
        for s in sichtungen.sorted(by: { $0.eventDate > $1.eventDate })
        where !s.istHaustierOderZoo && !katalogNamen.contains(s.scientificName) {
            if gesehen.insert(s.scientificName).inserted { liste.append(s) }
        }
        return liste
    }

    private var aktuelleListe: [ArtEintrag] {
        let basis: [ArtEintrag]
        switch modus {
        case .themen:
            let t = Sammelthema.alle.first { $0.id == thema } ?? Sammelthema.alle[0]
            basis = katalog.filter(t.passt)
        case .gruppen:
            let g = Tiergruppe.nach(seite)
            basis = katalog.filter { Tiergruppe.fuer($0).id == g.id }
        case .meine:
            let zahlen = anzahlen
            let wann = letzte
            basis = katalog.filter { (zahlen[$0.art] ?? 0) > 0 }
                .sorted { (wann[$0.art] ?? .distantPast) > (wann[$1.art] ?? .distantPast) }
        case .begegnungen:
            let liste = begegnungen
            basis = katalog.filter { liste.contains($0.art) }
        }
        let suchbegriff = suche.trimmingCharacters(in: .whitespaces).lowercased()
        let zahlen = anzahlen
        return basis.filter { e in
            if nurFehlende && modus == .gruppen || nurFehlende && modus == .themen,
               (zahlen[e.art] ?? 0) > 0 { return false }
            guard !suchbegriff.isEmpty else { return true }
            return e.name.lowercased().contains(suchbegriff) || e.art.lowercased().contains(suchbegriff)
        }
    }

    var body: some View {
        NavigationStack {
            let zahlen = anzahlen
            let bilder = fotos
            let liste = aktuelleListe
            let gefunden = liste.filter { (zahlen[$0.art] ?? 0) > 0 }.count

            ScrollView {
                VStack(spacing: 14) {
                    umschalter
                    seitenReiter
                    kopf(gefunden: gefunden, gesamt: liste.count)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 14) {
                        ForEach(liste) { e in
                            // Begegnungskarten sind aufgedeckt, auch ohne eigenen Fund.
                            let anz = modus == .begegnungen ? max(1, zahlen[e.art] ?? 0) : (zahlen[e.art] ?? 0)
                            Sammelkarte(eintrag: e, anzahl: anz,
                                        breite: 150, eigenesFoto: bilder[e.art]) {
                                steckbrief = e
                            }
                        }
                        if modus == .meine {
                            ForEach(eigeneOhneEintrag) { s in
                                EigeneKarte(sichtung: s, anzahl: zahlen[s.scientificName] ?? 1, breite: 150)
                            }
                        }
                    }
                    .padding(.horizontal, 12)

                    if liste.isEmpty && !(modus == .meine && !eigeneOhneEintrag.isEmpty) {
                        Text(modus == .meine
                             ? "Noch keine eigenen Funde. Fotografiere dein erstes Tier."
                             : (modus == .begegnungen
                                ? "Noch keine Begegnungskarten. Gewinne einen Kampf gegen wilde Tiere."
                                : "Auf dieser Seite ist gerade nichts zu sehen."))
                            .foregroundStyle(.secondary).padding()
                    }
                }
                .padding(.vertical, 8)
            }
            .background(hintergrund)
            .navigationTitle("Sammelheft")
            .searchable(text: $suche, prompt: "Art suchen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Klang.tippen()
                        nurFehlende.toggle()
                    } label: {
                        Label("Nur fehlende", systemImage: nurFehlende ? "square.dashed.inset.filled" : "square.dashed")
                    }
                }
            }
            .navigationDestination(item: $steckbrief) { e in
                ArtDetailView(eintrag: e)
            }
            .onAppear { Kartenbilder.vorbereiten(Array(aktuelleListe.prefix(24))) }
        }
    }

    // MARK: Bausteine

    private var farbe: Color {
        switch modus {
        case .themen: return Sammelthema.alle.first { $0.id == thema }?.farbe ?? .green
        case .gruppen: return Tiergruppe.nach(seite).farbe
        case .meine: return Color(red: 0.36, green: 0.72, blue: 0.46)
        case .begegnungen: return Color(red: 0.85, green: 0.47, blue: 0.22)
        }
    }

    private var hintergrund: some View {
        LinearGradient(colors: [farbe.opacity(0.22), Color(.systemGroupedBackground)],
                       startPoint: .top, endPoint: .center)
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.35), value: farbe)
    }

    private var umschalter: some View {
        Picker("", selection: $modus) {
            ForEach(Heftmodus.allCases) { m in Text(m.name).tag(m) }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 12)
        .onChange(of: modus) { _, _ in Klang.tippen() }
    }

    private var seitenReiter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if modus == .meine || modus == .begegnungen {
                    EmptyView()
                } else if modus == .themen {
                    ForEach(Sammelthema.alle) { t in
                        reiter(name: t.name, symbol: t.symbol, farbe: t.farbe, aktiv: t.id == thema) {
                            thema = t.id
                        }
                    }
                } else {
                    ForEach(Tiergruppe.alle) { g in
                        reiter(name: g.name, symbol: g.symbol, farbe: g.farbe, aktiv: g.id == seite) {
                            seite = g.id
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
        }
    }

    private func reiter(name: String, symbol: String, farbe: Color, aktiv: Bool,
                        tippen: @escaping () -> Void) -> some View {
        Button {
            Klang.tippen()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tippen() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                Text(name).font(.subheadline.weight(aktiv ? .bold : .regular))
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Capsule().fill(aktiv ? farbe : Color(.secondarySystemGroupedBackground)))
            .foregroundStyle(aktiv ? Color.white : Color.primary)
            .overlay(Capsule().strokeBorder(farbe.opacity(aktiv ? 0 : 0.5), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var seitenName: String {
        switch modus {
        case .themen: return Sammelthema.alle.first { $0.id == thema }?.name ?? ""
        case .gruppen: return Tiergruppe.nach(seite).name
        case .meine: return "Meine Funde"
        case .begegnungen: return "Begegnungen"
        }
    }

    private func kopf(gefunden: Int, gesamt: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(seitenName).font(.title2.bold())
                Spacer()
                Text(modus == .meine ? "\(gesamt + eigeneOhneEintrag.count) Karten"
                     : (modus == .begegnungen ? "\(gesamt) Karten" : "\(gefunden) von \(gesamt)"))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if modus == .gruppen || modus == .themen {
                ProgressView(value: Double(gefunden), total: Double(max(gesamt, 1)))
                    .tint(farbe)
            }
            if modus == .themen, let t = Sammelthema.alle.first(where: { $0.id == thema }) {
                Text(t.erklaerung).font(.caption).foregroundStyle(.secondary)
            }
            if modus == .meine {
                Text("Alle Arten, die du selbst gefunden hast, neueste Karten zuerst.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if modus == .begegnungen {
                Text("Arten, die du nur im Kampf getroffen hast. Sie zählen nicht als eigene Funde: fotografiere sie, dann kommen sie auch in dein Heft.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
    }
}
