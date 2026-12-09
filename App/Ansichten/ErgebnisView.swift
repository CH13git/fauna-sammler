import SwiftUI
import SwiftData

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
    var sondermoment: Sondermoment?
    var fotoSterne: Int?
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

/// Richtiger Rundenabschluss statt kurzer Meldung: zeigt Art, EP-Aufschlüsselung, WildMark,
/// Fundstück, erreichte Ziele und einen Levelaufstieg.
struct ErgebnisView: View {
    let abschluss: Abschluss
    let fertig: () -> Void

    @Query private var spielerAlle: [Spieler]
    /// Der Spruch des Begleiters bleibt für diesen Bildschirm gleich.
    @State private var begleiterSpruch: String?

    @State private var stufe = 0
    @State private var gezeigteEP = 0
    @State private var huepft = false

    /// Die Karten, die nach der EP-Aufschlüsselung eine nach der anderen erscheinen.
    private enum Teil: Identifiable {
        case moment(Sondermoment)
        case marken(Int, String?)
        case fund(Fundstueck)
        case belohnung(Belohnungen.Vergabe)
        case level

        var id: String {
            switch self {
            case .moment(let m): return "moment-\(m.id)"
            case .marken: return "marken"
            case .fund(let f): return "fund-\(f.id)"
            case .belohnung(let b): return "belohnung-\(b.id)"
            case .level: return "level"
            }
        }
    }

    private var teile: [Teil] {
        var t: [Teil] = []
        if let m = abschluss.sondermoment { t.append(.moment(m)) }
        if abschluss.marken > 0 { t.append(.marken(abschluss.marken, abschluss.markenGrund)) }
        if let f = abschluss.fundstueck { t.append(.fund(f)) }
        t += abschluss.belohnungen.map { Teil.belohnung($0) }
        if abschluss.levelAufstieg { t.append(.level) }
        return t
    }

    /// Stufe 1 = EP-Kopf, danach eine Stufe je Grund, danach eine je Teil.
    private var erstesTeil: Int { 2 + abschluss.gruende.count }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    kopf
                    if let b = Begleiter.nach(spielerAlle.first?.begleiter ?? ""), let spruch = begleiterSpruch {
                        BegleiterBlase(begleiter: b, text: spruch, groesse: 62)
                    }
                    if stufe >= 1 { epKarte }
                    ForEach(Array(teile.enumerated()), id: \.element.id) { i, teil in
                        if stufe >= erstesTeil + i {
                            teilKarte(teil)
                                .transition(.move(edge: .trailing).combined(with: .opacity))
                        }
                    }
                }
                .padding()
                .animation(.spring(response: 0.45, dampingFraction: 0.7), value: stufe)
            }
            .background(Color(.systemGroupedBackground))
            .onAppear {
                if begleiterSpruch == nil,
                   let b = Begleiter.nach(spielerAlle.first?.begleiter ?? "") {
                    begleiterSpruch = b.spruch(.fund)
                }
            }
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

    @ViewBuilder
    private func teilKarte(_ teil: Teil) -> some View {
        switch teil {
        case .moment(let m): momentKarte(m)
        case .marken(let n, let grund): markenKarte(n, grund)
        case .fund(let f): fundKarte(f)
        case .belohnung(let b): belohnungsKarte(b)
        case .level: levelKarte
        }
    }

    private func momentKarte(_ m: Sondermoment) -> some View {
        karte {
            HStack(spacing: 14) {
                Image(systemName: m.symbol)
                    .font(.title)
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(m.farbe))
                VStack(alignment: .leading, spacing: 2) {
                    Text(m.name).font(.headline)
                    Text(m.text).font(.caption).foregroundStyle(.secondary)
                    Text("+\(m.ep) EP · +\(m.wildmark) WM")
                        .font(.caption.bold()).foregroundStyle(.green)
                }
                Spacer()
            }
        }
    }

    private func markenKarte(_ n: Int, _ grund: String?) -> some View {
        karte {
            HStack {
                WildMarkZeichen(groesse: 30)
                VStack(alignment: .leading) {
                    Text("\(n) WildMark").font(.headline)
                    if let grund {
                        Text("Für \(grund).").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
        }
    }

    private func belohnungsKarte(_ b: Belohnungen.Vergabe) -> some View {
        karte {
            HStack {
                Image(systemName: b.symbol).foregroundStyle(.orange)
                Text(b.text).font(.subheadline)
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text("+\(b.ep) EP").font(.subheadline.bold()).foregroundStyle(.green)
                    if b.wildmark > 0 {
                        Text("+\(b.wildmark) WM").font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
        }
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
        try? await Task.sleep(for: .milliseconds(350))
        stufe = 1
        await zaehle()
        for i in 0..<abschluss.gruende.count {
            try? await Task.sleep(for: .milliseconds(240))
            stufe = 2 + i
            Klang.tippen()
        }
        let liste = teile
        for (i, teil) in liste.enumerated() {
            try? await Task.sleep(for: .milliseconds(320))
            stufe = erstesTeil + i
            switch teil {
            case .moment: Klang.spiele(.neueArt)
            case .fund: Klang.spiele(.fundstueck)
            case .level: Klang.spiele(.levelAuf)
            case .marken, .belohnung: Klang.spiele(.treffer)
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
