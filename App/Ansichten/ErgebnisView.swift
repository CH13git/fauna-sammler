import SwiftUI

/// Alles, was eine gespeicherte Sichtung eingebracht hat. Wird vom Ergebnis-Bildschirm
/// Zeile für Zeile aufgedeckt.
struct Abschluss: Identifiable {
    let id = UUID()
    let name: String
    let wissenschaftlich: String
    let rang: Rang
    let foto: String?
    let neueArt: Bool
    let ep: Int
    let gruende: [String]
    var marken: Int = 0
    var markenGrund: String?
    var fundstueck: Fundstueck?
    var belohnungen: [Belohnungen.Vergabe] = []
    /// Lexikon-Eintrag der Art, damit die neue Sammelkarte gezeigt werden kann.
    var artKey: Int?
    var artAnzahl: Int = 0
    var levelVorher: Int = 1
    var levelNachher: Int = 1
    var epGesamt: Int = 0

    var levelAufstieg: Bool { levelNachher > levelVorher }

    /// EP aus den zusätzlichen Belohnungen (Ziele, Saison) oben drauf.
    var epAlles: Int { ep + belohnungen.reduce(0) { $0 + $1.ep } }
}

/// Richtiger Rundenabschluss statt kurzer Meldung: zeigt Art, EP-Aufschlüsselung, Marken,
/// Fundstück, erreichte Ziele und einen Levelaufstieg.
struct ErgebnisView: View {
    let abschluss: Abschluss
    let fertig: () -> Void

    @State private var stufe = 0
    @State private var gezeigteEP = 0
    @State private var huepft = false

    private var schritte: Int { 2 + abschluss.gruende.count + (abschluss.marken > 0 ? 1 : 0)
        + (abschluss.fundstueck != nil ? 1 : 0) + abschluss.belohnungen.count + (abschluss.levelAufstieg ? 1 : 0) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    kopf
                    if stufe >= 1 { epKarte }
                    if abschluss.marken > 0, stufe >= 2 + abschluss.gruende.count { markenKarte }
                    if let f = abschluss.fundstueck, stufe >= 2 + abschluss.gruende.count + (abschluss.marken > 0 ? 1 : 0) {
                        fundKarte(f)
                    }
                    belohnungsKarten
                    if abschluss.levelAufstieg, stufe >= schritte - 1 { levelKarte }
                }
                .padding()
                .animation(.spring(response: 0.45, dampingFraction: 0.7), value: stufe)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Gespeichert")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { fertig() }.bold()
                }
            }
            .task { await aufdecken() }
        }
        .interactiveDismissDisabled()
    }

    // MARK: Bausteine

    private var kopf: some View {
        VStack(spacing: 10) {
            if let key = abschluss.artKey, let e = ArtenKatalog.geteilt.eintrag(key: key) {
                Sammelkarte(eintrag: e, anzahl: max(abschluss.artAnzahl, 1), breite: 170,
                            eigenesFoto: abschluss.foto)
                    .scaleEffect(huepft ? 1 : 0.5)
                    .rotationEffect(.degrees(huepft ? 0 : -12))
            } else if let f = abschluss.foto, let bild = FotoAblage.lade(f) {
                Image(uiImage: bild)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 160, height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(radius: 6, y: 3)
                    .scaleEffect(huepft ? 1 : 0.6)
                    .rotationEffect(.degrees(huepft ? 0 : -6))
            }
            if abschluss.neueArt {
                Text("Neu im Album!")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Capsule().fill(Color.green))
                    .scaleEffect(huepft ? 1 : 0.4)
            }
            Text(abschluss.name).font(.title2.bold()).multilineTextAlignment(.center)
            Text("\(abschluss.wissenschaftlich) · \(abschluss.rang.deutsch)")
                .font(.caption).italic().foregroundStyle(.secondary)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { huepft = true }
        }
    }

    private var epKarte: some View {
        karte {
            HStack(alignment: .firstTextBaseline) {
                Text("Erfahrungspunkte").font(.headline)
                Spacer()
                Text("+\(gezeigteEP)")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.green)
                    .contentTransition(.numericText())
            }
            ForEach(Array(abschluss.gruende.enumerated()), id: \.offset) { i, grund in
                if stufe >= 2 + i {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "plus.circle.fill").font(.caption).foregroundStyle(.green.opacity(0.7))
                        Text(grund).font(.footnote)
                    }
                    .transition(.move(edge: .leading).combined(with: .opacity))
                }
            }
        }
    }

    private var markenKarte: some View {
        karte {
            HStack {
                Image(systemName: "hexagon.fill").foregroundStyle(.teal)
                VStack(alignment: .leading) {
                    Text("\(abschluss.marken) Forschungsmarken").font(.headline)
                    if let g = abschluss.markenGrund {
                        Text("Für \(g).").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    private func fundKarte(_ f: Fundstueck) -> some View {
        karte {
            HStack(spacing: 14) {
                Image(systemName: f.symbol)
                    .font(.title)
                    .foregroundStyle(.brown)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.brown.opacity(0.15)))
                VStack(alignment: .leading) {
                    Text("Nebenbei gefunden: \(f.name)").font(.headline)
                    Text(f.text).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    @ViewBuilder
    private var belohnungsKarten: some View {
        let versatz = 2 + abschluss.gruende.count + (abschluss.marken > 0 ? 1 : 0) + (abschluss.fundstueck != nil ? 1 : 0)
        ForEach(Array(abschluss.belohnungen.enumerated()), id: \.element.id) { i, b in
            if stufe >= versatz + i {
                karte {
                    HStack {
                        Image(systemName: b.symbol).foregroundStyle(.orange)
                        Text(b.text).font(.subheadline)
                        Spacer()
                        Text("+\(b.ep) EP").font(.subheadline.bold()).foregroundStyle(.green)
                    }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
    }

    private var levelKarte: some View {
        karte {
            VStack(spacing: 6) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.largeTitle).foregroundStyle(.yellow)
                Text("Level \(abschluss.levelNachher)!").font(.title2.bold())
                if let f = Freischaltung.alle.first(where: { $0.level == abschluss.levelNachher }) {
                    Label(f.name, systemImage: f.symbol).font(.footnote)
                }
                if let n = Freischaltung.naechste(level: abschluss.levelNachher) {
                    Text("Als Nächstes ab Level \(n.level): \(n.name)")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .transition(.scale.combined(with: .opacity))
    }

    private func karte<Inhalt: View>(@ViewBuilder _ inhalt: () -> Inhalt) -> some View {
        VStack(alignment: .leading, spacing: 8, content: inhalt)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
    }

    // MARK: Ablauf

    @MainActor
    private func aufdecken() async {
        for s in 1...max(schritte, 1) {
            try? await Task.sleep(for: .milliseconds(s == 1 ? 350 : 260))
            stufe = s
            if s == 1 {
                await zaehle()
            } else if s == 2 + abschluss.gruende.count, abschluss.marken > 0 {
                Klang.spiele(.treffer)
            } else if abschluss.fundstueck != nil,
                      s == 2 + abschluss.gruende.count + (abschluss.marken > 0 ? 1 : 0) {
                Klang.spiele(.fundstueck)
            } else if s == schritte - 1, abschluss.levelAufstieg {
                Klang.spiele(.levelAuf)
            } else {
                Klang.tippen()
            }
        }
    }

    @MainActor
    private func zaehle() async {
        let ziel = abschluss.epAlles
        guard ziel > 0 else { return }
        let schritte = min(ziel, 18)
        for i in 1...schritte {
            withAnimation(.easeOut(duration: 0.12)) {
                gezeigteEP = ziel * i / schritte
            }
            try? await Task.sleep(for: .milliseconds(55))
        }
        Klang.spiele(abschluss.neueArt ? .neueArt : .treffer)
    }
}
