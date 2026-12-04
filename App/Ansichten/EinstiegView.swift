import SwiftUI

/// Der Einstieg beim ersten Start: drei Karten, dann direkt die erste Sichtung.
/// Danach kommt er nie wieder von selbst (im Profil kann man ihn neu ansehen).
struct EinstiegView: View {
    let fertig: (_ ersteSichtung: Bool) -> Void

    @State private var seite = 0

    private struct Karte {
        let symbol: String
        let titel: String
        let text: String
        let farbe: Color
    }

    private let karten: [Karte] = [
        Karte(symbol: "camera.viewfinder",
              titel: "Fotografieren und bestimmen",
              text: "Du fotografierst ein Tier, die App schlägt vor, was es ist. Wenn das Foto nicht reicht, kommst du mit ein paar Fragen zu Merkmalen weiter, so wie in einem Bestimmungsbuch.",
              farbe: .green),
        Karte(symbol: "scope",
              titel: "Genau zählt mehr als viel",
              text: "Die meisten Punkte gibt es nicht fürs Sammeln, sondern fürs genaue Bestimmen: bis zur Art, mit Fragenschlüssel, geprüft. Denselben Ort über Monate zu beobachten zählt besonders.",
              farbe: .teal),
        Karte(symbol: "leaf.fill",
              titel: "Echte Natur, echte Daten",
              text: "Deine Sichtungen werden mit Ort, Zeit und Artnamen so gespeichert, dass sie später in wissenschaftliche Datenbanken passen. Alles bleibt auf deinem Gerät, bis du selbst exportierst. Bitte halte Abstand und störe keine Tiere.",
              farbe: .brown),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $seite) {
                ForEach(Array(karten.enumerated()), id: \.offset) { i, k in
                    karteAnsicht(k).tag(i)
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            VStack(spacing: 12) {
                if seite < karten.count - 1 {
                    Button {
                        Klang.tippen()
                        withAnimation { seite += 1 }
                    } label: {
                        Text("Weiter").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Überspringen") { fertig(false) }
                        .font(.footnote)
                } else {
                    Button {
                        Klang.spiele(.treffer)
                        fertig(true)
                    } label: {
                        Label("Erstes Tier fotografieren", systemImage: "camera")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Später, erst umsehen") { fertig(false) }
                        .font(.footnote)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .interactiveDismissDisabled()
    }

    private func karteAnsicht(_ k: Karte) -> some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: k.symbol)
                .font(.system(size: 76))
                .foregroundStyle(k.farbe)
                .symbolEffect(.bounce, options: .nonRepeating)
            Text(k.titel)
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Text(k.text)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 28)
            Spacer()
            Spacer()
        }
    }
}
