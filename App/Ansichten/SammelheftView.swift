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
        case gruppen, themen, serien, varianten, netz, meine, begegnungen
        var id: String { rawValue }
        var name: String {
            switch self {
            case .gruppen: return "Tiergruppen"
            case .themen: return "Themen"
            case .serien: return "Serien"
            case .varianten: return "Varianten"
            case .netz: return "Nahrungsnetz"
            case .meine: return "Meine Funde"
            case .begegnungen: return "Begegnungen"
            }
        }
        var symbol: String {
            switch self {
            case .gruppen: return "square.grid.2x2.fill"
            case .themen: return "books.vertical.fill"
            case .serien: return "sparkles"
            case .varianten: return "arrow.triangle.branch"
            case .netz: return "point.3.connected.trianglepath.dotted"
            case .meine: return "folder.fill"
            case .begegnungen: return "bolt.shield.fill"
            }
        }
    }

    private var katalog: [ArtEintrag] { ArtenKatalog.geteilt.eintraege }

    /// Alle eigenen Funde als Lexikoneinträge, für das Nahrungsnetz.
    private var eigeneEintraege: [ArtEintrag] {
        let katalog = ArtenKatalog.geteilt
        return Set(sichtungen.filter { !$0.istHaustierOderZoo }.map(\.scientificName))
            .compactMap { katalog.eintrag(fuer: $0) }
    }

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
        case .serien, .varianten, .netz:
            basis = []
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
                    if modus == .serien {
                        serienSeite(zahlen)
                    } else if modus == .varianten {
                        variantenSeite(zahlen)
                    } else if modus == .netz {
                        NetzSeite(eigene: eigeneEintraege)
                    } else {
                        kartenSeite(zahlen: zahlen, bilder: bilder, liste: liste, gefunden: gefunden)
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
        case .serien: return Color(red: 0.88, green: 0.68, blue: 0.20)
        case .varianten: return Color(red: 0.26, green: 0.66, blue: 0.56)
        case .netz: return Color(red: 0.72, green: 0.40, blue: 0.34)
        }
    }

    private var hintergrund: some View {
        LinearGradient(colors: [farbe.opacity(0.22), Color(.systemGroupedBackground)],
                       startPoint: .top, endPoint: .center)
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.35), value: farbe)
    }

    private var umschalter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Heftmodus.allCases) { m in
                    reiter(name: m.name, symbol: m.symbol, farbe: farbeFuer(m), aktiv: m == modus) {
                        modus = m
                    }
                }
            }
            .padding(.horizontal, 12)
        }
    }

    private func farbeFuer(_ m: Heftmodus) -> Color {
        switch m {
        case .gruppen: return Color(red: 0.30, green: 0.58, blue: 0.80)
        case .themen: return Color(red: 0.62, green: 0.44, blue: 0.80)
        case .serien: return Color(red: 0.88, green: 0.68, blue: 0.20)
        case .varianten: return Color(red: 0.26, green: 0.66, blue: 0.56)
        case .netz: return Color(red: 0.72, green: 0.40, blue: 0.34)
        case .meine: return Color(red: 0.36, green: 0.72, blue: 0.46)
        case .begegnungen: return Color(red: 0.85, green: 0.47, blue: 0.22)
        }
    }

    private var seitenReiter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if modus != .gruppen && modus != .themen {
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
        case .serien: return "Serien"
        case .varianten: return "Varianten"
        case .netz: return "Nahrungsnetz"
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

    // MARK: Kartenseite

    /// Die normalen Heftseiten: Reiter, Fortschritt und das Raster der Sammelkarten.
    private func kartenSeite(zahlen: [String: Int], bilder: [String: String],
                             liste: [ArtEintrag], gefunden: Int) -> some View {
        VStack(spacing: 14) {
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
    }

    // MARK: Serienseite

    private func serienSeite(_ zahlen: [String: Int]) -> some View {
        let bilder = fotos
        return VStack(spacing: 16) {
            Text("Eine Serie sind Arten, die wirklich zusammen an einem Ort leben. Wer eine Serie voll hat, bekommt ihre Glanzkarte.")
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).padding(.horizontal, 20)

            ForEach(Serie.alle) { serie in
                let stand = serie.stand(zahlen)
                let voll = stand == serie.arten.count
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: voll ? "sparkles" : serie.symbol)
                            .foregroundStyle(voll ? Color(red: 0.85, green: 0.62, blue: 0.16) : serie.farbe)
                        Text(serie.name).font(.headline)
                        Spacer()
                        Text("\(stand) von \(serie.arten.count)")
                            .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    Text(serie.erklaerung).font(.caption).foregroundStyle(.secondary)
                    ProgressView(value: Double(stand), total: Double(serie.arten.count))
                        .tint(voll ? Color(red: 0.85, green: 0.62, blue: 0.16) : serie.farbe)
                    if voll {
                        Label("\(serie.ep) EP und \(serie.wildmark) WildMark verdient", systemImage: "checkmark.seal.fill")
                            .font(.caption).foregroundStyle(.green)
                    } else {
                        Text("Belohnung: \(serie.ep) EP, \(serie.wildmark) WildMark und die Glanzkarte")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            if voll { Glanzkarte(serie: serie, breite: 124) }
                            ForEach(serie.eintraege()) { e in
                                Sammelkarte(eintrag: e, anzahl: zahlen[e.art] ?? 0,
                                            breite: 124, eigenesFoto: bilder[e.art]) {
                                    steckbrief = e
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                .padding(.horizontal, 12)
            }
        }
    }

    // MARK: Variantenseite

    /// Arten, bei denen es Varianten zu holen gibt: erst die eigenen Funde, dann Arten, bei denen
    /// Männchen und Weibchen verschieden aussehen.
    private var variantenArten: [ArtEintrag] {
        let katalog = ArtenKatalog.geteilt
        let zahlen = anzahlen
        let meine = Set(zahlen.keys)
        let eigene = meine.compactMap { katalog.eintrag(fuer: $0) }
            .filter(Variante.lohnend)
            .sorted { $0.name < $1.name }
        let offen = Variante.zweigestaltig.filter { !meine.contains($0) }
            .compactMap { katalog.eintrag(fuer: $0) }
            .sorted { $0.name < $1.name }
        return eigene + offen
    }

    private func variantenSeite(_ zahlen: [String: Int]) -> some View {
        let arten = variantenArten
        return VStack(spacing: 16) {
            Text("Dasselbe Tier sieht verschieden aus: Männchen und Weibchen, Jungtier, Raupe, Puppe. Jede Gestalt ist eine eigene Karte.")
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).padding(.horizontal, 20)

            if arten.isEmpty {
                Text("Noch keine Funde mit Varianten. Fotografiere ein Tier und sage in der Eingabe, ob es ein Männchen, ein Weibchen oder ein Jungtier war.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).padding()
            }

            ForEach(arten) { e in
                let moeglich = Variante.fuer(e)
                let hat = Variante.gesammelt(sichtungen, art: e.art)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(e.name).font(.headline)
                        Spacer()
                        Text("\(moeglich.filter { hat.contains($0.id) }.count) von \(moeglich.count)")
                            .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(moeglich) { v in
                                VariantenKarte(eintrag: e, variante: v, hat: hat.contains(v.id), breite: 112)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                .padding(.horizontal, 12)
            }
        }
    }
}
