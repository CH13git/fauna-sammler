import SwiftUI
import SwiftData

/// Das Sammelheft: Seiten voller Kartenplätze. Was man hat, ist bunt, der Rest ein Schatten.
/// Links die Seiten nach Tiergruppe, rechts die Themenseiten.
struct SammelheftView: View {
    @Query private var sichtungen: [Sichtung]

    @State private var nachThema = false
    @State private var seite = Tiergruppe.voegel.id
    @State private var thema = Sammelthema.alle[0].id
    @State private var nurFehlende = false
    @State private var suche = ""
    @State private var steckbrief: ArtEintrag?

    private var katalog: [ArtEintrag] { ArtenKatalog.geteilt.eintraege }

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

    private var aktuelleListe: [ArtEintrag] {
        let basis: [ArtEintrag]
        if nachThema {
            let t = Sammelthema.alle.first { $0.id == thema } ?? Sammelthema.alle[0]
            basis = katalog.filter(t.passt)
        } else {
            let g = Tiergruppe.nach(seite)
            basis = katalog.filter { Tiergruppe.fuer($0).id == g.id }
        }
        let suchbegriff = suche.trimmingCharacters(in: .whitespaces).lowercased()
        let zahlen = anzahlen
        return basis.filter { e in
            if nurFehlende && (zahlen[e.art] ?? 0) > 0 { return false }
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
                            Sammelkarte(eintrag: e, anzahl: zahlen[e.art] ?? 0,
                                        breite: 150, eigenesFoto: bilder[e.art]) {
                                steckbrief = e
                            }
                        }
                    }
                    .padding(.horizontal, 12)

                    if liste.isEmpty {
                        Text("Auf dieser Seite ist gerade nichts zu sehen.")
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
        nachThema ? (Sammelthema.alle.first { $0.id == thema }?.farbe ?? .green) : Tiergruppe.nach(seite).farbe
    }

    private var hintergrund: some View {
        LinearGradient(colors: [farbe.opacity(0.22), Color(.systemGroupedBackground)],
                       startPoint: .top, endPoint: .center)
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.35), value: farbe)
    }

    private var umschalter: some View {
        Picker("", selection: $nachThema) {
            Text("Tiergruppen").tag(false)
            Text("Themen").tag(true)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 12)
        .onChange(of: nachThema) { _, _ in Klang.tippen() }
    }

    private var seitenReiter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if nachThema {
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

    private func kopf(gefunden: Int, gesamt: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(nachThema
                     ? (Sammelthema.alle.first { $0.id == thema }?.name ?? "")
                     : Tiergruppe.nach(seite).name)
                    .font(.title2.bold())
                Spacer()
                Text("\(gefunden) von \(gesamt)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(gefunden), total: Double(max(gesamt, 1)))
                .tint(farbe)
            if nachThema, let t = Sammelthema.alle.first(where: { $0.id == thema }) {
                Text(t.erklaerung).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
    }
}
