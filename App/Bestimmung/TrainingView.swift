import SwiftUI
import SwiftData

/// Verwechslungs-Training: Die App zeigt ein echtes Bestimmungsmerkmal und zwei ähnliche Arten.
/// Man tippt die Art an, zu der das Merkmal gehört. Wer ein Paar zum ersten Mal richtig hat,
/// bekommt EP und WildMark. Danach gibt es nur noch Übung, damit man nichts farmen kann.
struct TrainingView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var spielerAlle: [Spieler]

    @State private var fragen: [Verwechslung.Frage] = []
    @State private var index = 0
    @State private var antwortA: Bool?
    @State private var richtige = 0
    @State private var neuGemeistert: [Verwechslung] = []
    @State private var verdient = (ep: 0, wm: 0)
    @State private var fertig = false

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }
    private var paare: [Verwechslung] { Verwechslung.spielbar() }

    var body: some View {
        VStack(spacing: 0) {
            if fertig {
                ergebnis
            } else if let frage = fragen.indices.contains(index) ? fragen[index] : nil {
                spiel(frage)
            } else {
                leer
            }
        }
        .background(hintergrund)
        .navigationTitle("Training")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if fragen.isEmpty { starte() } }
    }

    private var hintergrund: some View {
        LinearGradient(colors: [Color(red: 0.16, green: 0.42, blue: 0.56).opacity(0.25),
                                Color(.systemGroupedBackground)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }

    private var leer: some View {
        VStack(spacing: 10) {
            Image(systemName: "questionmark.diamond").font(.largeTitle).foregroundStyle(.secondary)
            Text("Für das Training fehlen noch Artdaten. Starte die App mit Internet, dann lädt das Lexikon.")
                .font(.footnote).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).padding()
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: Spiel

    private func spiel(_ frage: Verwechslung.Frage) -> some View {
        VStack(spacing: 14) {
            kopf

            Text("Zu welchem Tier gehört dieses Merkmal?")
                .font(.footnote).foregroundStyle(.secondary)

            Text(frage.merkmal)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18).padding(.vertical, 14)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemGroupedBackground)))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.accentColor.opacity(0.25)))
                .padding(.horizontal, 16)

            if let paar = frage.paar.eintraege() {
                HStack(spacing: 12) {
                    wahl(paar.a, istA: true, frage: frage)
                    wahl(paar.b, istA: false, frage: frage)
                }
                .padding(.horizontal, 14)
            }

            if let gewaehltA = antwortA {
                rueckmeldung(frage: frage, gewaehltA: gewaehltA)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 10)
    }

    private var kopf: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Frage \(min(index + 1, fragen.count)) von \(fragen.count)")
                Spacer()
                Text("\(richtige) richtig")
            }
            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            ProgressView(value: Double(index), total: Double(max(fragen.count, 1)))
                .tint(Color(red: 0.20, green: 0.56, blue: 0.70))
        }
        .padding(.horizontal, 16)
    }

    private func wahl(_ e: ArtEintrag, istA: Bool, frage: Verwechslung.Frage) -> some View {
        let gezeigt = antwortA != nil
        let istRichtig = frage.richtigIstA == istA
        let gewaehlt = antwortA == istA
        return Button {
            antworte(istA: istA, frage: frage)
        } label: {
            VStack(spacing: 6) {
                TierBild(taxon: e.taxon, groesse: 120)
                Text(e.name)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                Text(e.art).font(.caption2).italic().foregroundStyle(.secondary).lineLimit(1)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground)))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(
                gezeigt ? (istRichtig ? Color.green : (gewaehlt ? Color.red : Color.clear))
                        : Color.primary.opacity(0.1),
                lineWidth: gezeigt && (istRichtig || gewaehlt) ? 3 : 1))
            .scaleEffect(gezeigt && gewaehlt ? 1.03 : 1)
        }
        .buttonStyle(.plain)
        .disabled(gezeigt)
    }

    private func rueckmeldung(frage: Verwechslung.Frage, gewaehltA: Bool) -> some View {
        let richtig = frage.richtigIstA == gewaehltA
        return VStack(spacing: 10) {
            Label(richtig ? "Richtig" : "Daneben", systemImage: richtig ? "checkmark.seal.fill" : "xmark.circle.fill")
                .font(.headline)
                .foregroundStyle(richtig ? .green : .red)
            Text(frage.paar.tipp)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Button(index + 1 < fragen.count ? "Weiter" : "Runde beenden") { weiter() }
                .buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 6)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: Ergebnis

    private var ergebnis: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: richtige == fragen.count ? "rosette" : "book.closed.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(richtige == fragen.count ? .orange : Color.accentColor)
                Text("\(richtige) von \(fragen.count) richtig").font(.title2.bold())

                if verdient.ep > 0 {
                    HStack(spacing: 14) {
                        Label("\(verdient.ep) EP", systemImage: "star.fill")
                        HStack(spacing: 4) {
                            WildMarkZeichen(groesse: 16)
                            Text("\(verdient.wm)")
                        }
                    }
                    .font(.headline)
                }

                if !neuGemeistert.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Neu gemeistert").font(.subheadline.bold())
                        ForEach(neuGemeistert) { p in
                            if let e = p.eintraege() {
                                Text("\(e.a.name) und \(e.b.name)")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
                    .padding(.horizontal, 16)
                }

                Text("\(spieler.gelernt.count) von \(paare.count) Verwechslungspaaren gemeistert")
                    .font(.caption).foregroundStyle(.secondary)

                Button("Noch eine Runde") { starte() }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)

                Text("Jedes Paar bringt nur beim ersten Mal EP und WildMark. Üben kannst du so oft du willst.")
                    .font(.caption2).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).padding(.horizontal, 24)
            }
            .padding(.vertical, 20)
        }
    }

    // MARK: Ablauf

    private func starte() {
        fragen = Verwechslung.runde(gelernt: spieler.gelernt)
        index = 0
        antwortA = nil
        richtige = 0
        neuGemeistert = []
        verdient = (0, 0)
        fertig = false
    }

    private func antworte(istA: Bool, frage: Verwechslung.Frage) {
        guard antwortA == nil else { return }
        let richtig = frage.richtigIstA == istA
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { antwortA = istA }
        Klang.spiele(richtig ? .treffer : .niederlage)
        guard richtig else { return }
        richtige += 1
        let sp = spieler
        guard !sp.gelernt.contains(frage.paar.id) else { return }
        sp.gelernt.append(frage.paar.id)
        neuGemeistert.append(frage.paar)
        let ep = 25
        let wm = 3
        verdient.ep += ep
        verdient.wm += wm
        sp.marken += wm
        kontext.insert(Bonus(kennung: "training-\(frage.paar.id)",
                             grund: "Verwechslung gemeistert: \(frage.paar.gruppe)", ep: ep))
    }

    private func weiter() {
        Klang.tippen()
        if index + 1 < fragen.count {
            withAnimation(.easeInOut(duration: 0.2)) {
                index += 1
                antwortA = nil
            }
        } else {
            index = fragen.count
            beenden()
        }
    }

    private func beenden() {
        let sp = spieler
        sp.trainingRunden += 1
        sp.trainingBeste = max(sp.trainingBeste, richtige)
        // Stufen für viele gemeisterte Paare, jede nur einmal.
        let vorhanden = Set(((try? kontext.fetch(FetchDescriptor<Bonus>())) ?? []).map(\.kennung))
        for (schwelle, ep) in [(5, 100), (15, 250), (30, 500)] where sp.gelernt.count >= schwelle {
            let kennung = "training-stufe-\(schwelle)"
            guard !vorhanden.contains(kennung) else { continue }
            let text = "\(schwelle) Verwechslungspaare sicher"
            kontext.insert(Bonus(kennung: kennung, grund: text, ep: ep))
            sp.marken += Belohnungen.wildmark(fuer: ep)
            sp.merke(text)
            verdient.ep += ep
            verdient.wm += Belohnungen.wildmark(fuer: ep)
        }
        try? kontext.save()
        if verdient.ep > 0 { Klang.spiele(.neueArt) }
        withAnimation(.easeInOut(duration: 0.25)) { fertig = true }
    }
}
