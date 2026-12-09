import SwiftUI
import SwiftData

/// Das Lager: die Startseite. Keine Liste, sondern ein Platz im Freien mit dem Kamera-Knopf
/// in der Mitte. Oben dein Stand, unten die Wege zu allem anderen.
struct LagerView: View {
    @Environment(\.modelContext) private var kontext
    @EnvironmentObject private var standort: Standort
    @Query(sort: \Sichtung.eventDate, order: .reverse) private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]
    @Query private var spielerAlle: [Spieler]
    @Query private var laeufe: [Erhebungslauf]

    @State private var neueSichtung = false
    @State private var pulsiert = false
    @State private var ziel: Reiseziel?

    private enum Reiseziel: String, Identifiable {
        case sichtungen, profil, saisons, ziele, werkstatt, expeditionen, revier, avatar, training, begleiter,
             kalender, erhebung, einzeltiere
        var id: String { rawValue }
    }

    private var gesamtEP: Int {
        sichtungen.reduce(0) { $0 + $1.erfahrungspunkte } + boni.reduce(0) { $0 + $1.ep }
    }
    private var wild: [Sichtung] { sichtungen.filter { !$0.istHaustierOderZoo } }
    private var arten: Int { Set(wild.filter { $0.rang == .art }.map(\.scientificName)).count }
    private var istNacht: Bool {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 7 || h >= 20
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    kopfzeile
                    begleiterZeile
                    NaturkalenderStreifen(sichtungen: sichtungen) { ziel = .kalender }
                        .padding(.horizontal, 18)
                    erhebungStreifen
                    kameraKnopf
                    saisonStreifen
                    zuletztGefunden
                    wege
                }
                .padding(.bottom, 24)
            }
            .background(himmel)
            .navigationTitle("Lager")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $neueSichtung) { NeueSichtungView() }
            .navigationDestination(item: $ziel) { z in
                switch z {
                case .sichtungen: SichtungenListeView()
                case .profil: ProfilView()
                case .saisons: SaisonView()
                case .ziele: ZieleView()
                case .werkstatt: WerkstattView()
                case .expeditionen: ExpeditionenView()
                case .revier: RevierAusbauView()
                case .avatar: AvatarView()
                case .training: TrainingView()
                case .begleiter: BegleiterView()
                case .kalender: NaturkalenderView()
                case .erhebung: ErhebungView()
                case .einzeltiere: IndividuenView()
                }
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                    pulsiert = true
                }
            }
        }
    }

    // MARK: Hintergrund

    private var himmel: some View {
        LinearGradient(colors: istNacht
                       ? [Color(red: 0.08, green: 0.11, blue: 0.22), Color(red: 0.04, green: 0.06, blue: 0.10)]
                       : [Color(red: 0.42, green: 0.72, blue: 0.95), Color(red: 0.84, green: 0.93, blue: 0.80)],
                       startPoint: .top, endPoint: .bottom)
            .overlay(alignment: .bottom) {
                // Angedeuteter Waldrand am unteren Rand.
                Huegel()
                    .fill(istNacht ? Color(red: 0.05, green: 0.14, blue: 0.10) : Color(red: 0.22, green: 0.52, blue: 0.30))
                    .frame(height: 140)
                    .opacity(0.55)
                    .ignoresSafeArea()
            }
            .ignoresSafeArea()
    }

    // MARK: Kopfzeile

    private var kopfzeile: some View {
        let level = Spielregeln.level(fuer: gesamtEP)
        let von = Spielregeln.benoetigteEP(level: level)
        let bis = Spielregeln.benoetigteEP(level: level + 1)
        let anteil = Double(gesamtEP - von) / Double(max(bis - von, 1))
        return HStack(spacing: 14) {
            Button {
                Klang.tippen()
                ziel = .profil
            } label: {
                ZStack {
                    AvatarAnsicht(spieler: spielerAlle.first, groesse: 52)
                    Circle()
                        .trim(from: 0, to: max(anteil, 0.02))
                        .stroke(Color.green, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.6), value: anteil)
                        .frame(width: 60, height: 60)
                }
                .frame(width: 62, height: 62)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text("Level \(level)").font(.title3.bold()).foregroundStyle(.white)
                Text("\(arten) Arten · \(gesamtEP) EP")
                    .font(.caption).foregroundStyle(.white.opacity(0.85))
            }
            Spacer()
            Button {
                Klang.tippen()
                ziel = .werkstatt
            } label: {
                HStack(spacing: 4) {
                    WildMarkZeichen(groesse: 18)
                    Text("\(spielerAlle.first?.marken ?? 0)").font(.subheadline.bold().monospacedDigit())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 7)
                .background(Capsule().fill(.white.opacity(0.18)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
    }

    // MARK: Kamera

    private var kameraKnopf: some View {
        VStack(spacing: 10) {
            Button {
                Klang.spiele(.tippen)
                neueSichtung = true
            } label: {
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.18))
                        .frame(width: pulsiert ? 190 : 160, height: pulsiert ? 190 : 160)
                    Circle()
                        .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.80, blue: 0.22),
                                                      Color(red: 0.93, green: 0.55, blue: 0.14)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 136, height: 136)
                        .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
                    VStack(spacing: 4) {
                        Image(systemName: "camera.fill").font(.system(size: 44))
                        Text("Tier finden").font(.caption.bold())
                    }
                    .foregroundStyle(.black.opacity(0.78))
                }
            }
            .buttonStyle(.plain)

            if let ort = standort.letzterOrt {
                if let hier = Revier.staende(sichtungen)[Kachel(ort.coordinate)] {
                    Text("Dein Revier: \(hier.titel), \(hier.arten) Arten")
                        .font(.caption).foregroundStyle(.white.opacity(0.9))
                } else {
                    Text("Unerforschtes Gebiet. Die erste Sichtung erobert es.")
                        .font(.caption).foregroundStyle(.white.opacity(0.9))
                }
            } else {
                Text(standort.erlaubt ? "Suche Standort …" : "Standort nicht erlaubt")
                    .font(.caption).foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(.top, 6)
    }

    // MARK: Saison

    @ViewBuilder
    private var saisonStreifen: some View {
        let laufend = Saison.laufende
        if !laufend.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(laufend) { s in
                        let fertig = s.aufgaben.filter { Saison.stand($0, sichtungen: sichtungen, saison: s) >= $0.ziel }.count
                        Button {
                            Klang.tippen()
                            ziel = .saisons
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 6) {
                                    Image(systemName: s.symbol)
                                    Text(s.name).font(.subheadline.bold())
                                }
                                ProgressView(value: Double(fertig), total: Double(max(s.aufgaben.count, 1)))
                                    .tint(.white)
                                Text("\(fertig)/\(s.aufgaben.count) Aufgaben · \(s.zeitraum)")
                                    .font(.caption2)
                            }
                            .foregroundStyle(.white)
                            .padding(12)
                            .frame(width: 210, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.18)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
            }
        }
    }

    // MARK: Zuletzt gefunden

    @ViewBuilder
    private var zuletztGefunden: some View {
        let letzte = Array(wild.prefix(8))
        if !letzte.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Zuletzt gefunden").font(.headline).foregroundStyle(.white)
                    Spacer()
                    Button("Alle") {
                        Klang.tippen()
                        ziel = .sichtungen
                    }
                    .font(.subheadline).foregroundStyle(.white.opacity(0.9))
                }
                .padding(.horizontal, 18)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(letzte) { s in
                            VStack(spacing: 4) {
                                FotoKachel(datei: s.associatedMedia, groesse: 78)
                                Text(s.vernacularName)
                                    .font(.caption2)
                                    .lineLimit(1)
                                    .frame(width: 80)
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                }
            }
        }
    }

    // MARK: Begleiter

    /// Der Begleiter sitzt oben im Lager und sagt etwas, passend zu Tag oder Nacht.
    @ViewBuilder private var begleiterZeile: some View {
        if let b = Begleiter.nach(spielerAlle.first?.begleiter ?? "") {
            Button {
                Klang.tippen()
                ziel = .begleiter
            } label: {
                BegleiterBlase(begleiter: b, text: b.spruch(istNacht ? .nacht : .lager))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
        }
    }

    /// Läuft eine Erhebung, zeigt das Lager die Restzeit, damit man sie nicht vergisst.
    @ViewBuilder private var erhebungStreifen: some View {
        if let lauf = Erhebungslauf.laufend(laeufe), let art = lauf.art {
            Button {
                Klang.tippen()
                ziel = .erhebung
            } label: {
                TimelineView(.periodic(from: .now, by: 1)) { zeit in
                    let rest = lauf.restSekunden(zeit.date)
                    HStack(spacing: 10) {
                        Image(systemName: "stopwatch.fill").foregroundStyle(art.farbe).frame(width: 24)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(art.name) läuft").font(.subheadline.weight(.semibold))
                            Text(rest >= 0
                                 ? "Noch \(rest / 60):\(String(format: "%02d", max(0, rest % 60))) Minuten"
                                 : "Zeit ist um, Erhebung noch offen")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(art.farbe.opacity(0.18)))
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
        }
    }

    // MARK: Wege

    private var wege: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                weg("Erhebungen", "stopwatch.fill", Color(red: 0.26, green: 0.62, blue: 0.70)) { ziel = .erhebung }
                weg("Naturkalender", "calendar.badge.clock", Color(red: 0.84, green: 0.56, blue: 0.26)) { ziel = .kalender }
            }
            HStack(spacing: 10) {
                weg("Expeditionen", "map.fill", Color(red: 0.24, green: 0.60, blue: 0.42)) { ziel = .expeditionen }
                weg("Revier ausbauen", "hammer.fill", Color(red: 0.72, green: 0.48, blue: 0.26)) { ziel = .revier }
            }
            HStack(spacing: 10) {
                weg("Training", "questionmark.diamond.fill", Color(red: 0.20, green: 0.56, blue: 0.70)) { ziel = .training }
                weg("Mein Begleiter", "pawprint.circle.fill", Color(red: 0.76, green: 0.42, blue: 0.30)) { ziel = .begleiter }
            }
            HStack(spacing: 10) {
                weg("Einzeltiere", "pawprint.fill", Color(red: 0.52, green: 0.44, blue: 0.70)) { ziel = .einzeltiere }
                weg("Saisons", "calendar", Color(red: 0.36, green: 0.68, blue: 0.52)) { ziel = .saisons }
            }
            HStack(spacing: 10) {
                weg("Ziele", "target", Color(red: 0.90, green: 0.52, blue: 0.26)) { ziel = .ziele }
                weg("Werkstatt", "wrench.and.screwdriver.fill", Color(red: 0.30, green: 0.70, blue: 0.60)) { ziel = .werkstatt }
            }
            HStack(spacing: 10) {
                weg("Mein Forscher", "person.crop.square.fill", Color(red: 0.42, green: 0.56, blue: 0.86)) { ziel = .avatar }
                weg("Meine Sichtungen", "list.bullet.rectangle", Color(red: 0.44, green: 0.46, blue: 0.80)) { ziel = .sichtungen }
            }
            HStack(spacing: 10) {
                weg("Profil", "person.crop.circle", Color(red: 0.62, green: 0.40, blue: 0.78)) { ziel = .profil }
            }
        }
        .padding(.horizontal, 18)
    }

    private func weg(_ name: String, _ symbol: String, _ farbe: Color,
                     _ tippen: @escaping () -> Void) -> some View {
        Button {
            Klang.tippen()
            tippen()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                Text(name).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
            }
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 14).fill(farbe.opacity(0.85)))
        }
        .buttonStyle(.plain)
    }
}

/// Angedeuteter Hügel am unteren Bildrand.
struct Huegel: Shape {
    func path(in rahmen: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: rahmen.height))
        p.addLine(to: CGPoint(x: 0, y: rahmen.height * 0.55))
        p.addCurve(to: CGPoint(x: rahmen.width * 0.5, y: rahmen.height * 0.35),
                   control1: CGPoint(x: rahmen.width * 0.18, y: rahmen.height * 0.1),
                   control2: CGPoint(x: rahmen.width * 0.32, y: rahmen.height * 0.5))
        p.addCurve(to: CGPoint(x: rahmen.width, y: rahmen.height * 0.5),
                   control1: CGPoint(x: rahmen.width * 0.7, y: rahmen.height * 0.15),
                   control2: CGPoint(x: rahmen.width * 0.86, y: rahmen.height * 0.45))
        p.addLine(to: CGPoint(x: rahmen.width, y: rahmen.height))
        p.closeSubpath()
        return p
    }
}
