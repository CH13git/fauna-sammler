import SwiftUI

/// Führt Frage für Frage durch einen Bestimmungsschlüssel. Am Ende (oder bei „Hier aufhören“)
/// zeigt sie passende Arten aus BioCLIP innerhalb der gefundenen Gruppe zur Auswahl.
struct SchluesselView: View {
    let start: String
    let bild: UIImage?
    /// Ergebnis: bestimmtes Taxon und der Weg durch den Schlüssel (für identificationRemarks).
    let fertig: (Taxon, String) -> Void

    @Environment(\.dismiss) private var schliessen
    @State private var weg: [String] = []
    @State private var antworten: [String] = []
    @State private var ergebnis: Taxon?
    @State private var kandidaten: [Vorschlag] = []
    @State private var suchtKandidaten = false

    private var aktuell: SchluesselKnoten? {
        Schluessel.knoten[weg.last ?? start]
    }

    var body: some View {
        NavigationStack {
            List {
                if let ergebnis {
                    ergebnisBereich(ergebnis)
                } else if let k = aktuell {
                    frageBereich(k)
                }
                if !antworten.isEmpty {
                    Section("Deine Antworten") {
                        ForEach(Array(antworten.enumerated()), id: \.offset) { nr, text in
                            Text("\(nr + 1). \(text)").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Bestimmen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { schliessen() }
                }
                ToolbarItem(placement: .navigation) {
                    if !antworten.isEmpty {
                        Button {
                            zurueck()
                        } label: {
                            Label("Zurück", systemImage: "chevron.backward")
                        }
                    }
                }
            }
        }
    }

    // MARK: Bereiche

    @ViewBuilder
    private func frageBereich(_ k: SchluesselKnoten) -> some View {
        Section {
            if let bild {
                Image(uiImage: bild)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 180)
                    .frame(maxWidth: .infinity)
            }
            Text(k.frage).font(.title3.bold())
        }
        Section("Antwort wählen") {
            ForEach(k.antworten) { a in
                Button {
                    waehle(a)
                } label: {
                    HStack {
                        Text(a.text).foregroundStyle(.primary).multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                }
            }
        }
        if let stand = k.stand {
            Section {
                Button("Hier aufhören: \(stand.deutsch)") { beende(mit: stand) }
            } footer: {
                Text("Wenn du dir unsicher bist, nimm lieber die gröbere Stufe. Falsche Daten sind schlimmer als ungenaue.")
            }
        }
    }

    @ViewBuilder
    private func ergebnisBereich(_ t: Taxon) -> some View {
        Section("Ergebnis") {
            VStack(alignment: .leading, spacing: 4) {
                Text(t.deutsch).font(.title2.bold())
                Text("\(t.wissenschaftlich) · \(t.rang.deutsch)").italic().foregroundStyle(.secondary)
            }
            Button {
                fertig(t, antworten.joined(separator: " → "))
                schliessen()
            } label: {
                Label("So übernehmen", systemImage: "checkmark.circle.fill")
            }
        }
        if t.rang != .art {
            Section {
                if suchtKandidaten {
                    HStack { ProgressView(); Text("Suche passende Arten …") }
                } else if kandidaten.isEmpty {
                    Text("Keine passenden Arten in der Liste gefunden.").foregroundStyle(.secondary)
                } else {
                    ForEach(kandidaten) { v in
                        Button {
                            fertig(v.taxon, (antworten + ["Art aus BioCLIP-Liste: \(v.taxon.wissenschaftlich)"]).joined(separator: " → "))
                            schliessen()
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(v.taxon.deutsch).foregroundStyle(.primary)
                                    Text(v.taxon.wissenschaftlich).font(.caption).italic().foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(Int((v.sicherheit * 100).rounded())) %").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } header: {
                Text("Welche Art ist es? (nur wenn du sicher bist)")
            } footer: {
                Text("BioCLIP sortiert die Arten dieser Gruppe nach Ähnlichkeit mit deinem Foto. Vergleiche Merkmale, bevor du eine Art wählst.")
            }
        }
    }

    // MARK: Ablauf

    private func waehle(_ a: SchluesselAntwort) {
        antworten.append(a.text)
        switch a.ziel {
        case .frage(let id):
            weg.append(id)
        case .ergebnis(let t):
            weg.append("ergebnis")
            beende(mit: t)
        }
    }

    private func zurueck() {
        if ergebnis != nil {
            ergebnis = nil
            kandidaten = []
        }
        if !weg.isEmpty { weg.removeLast() }
        if !antworten.isEmpty { antworten.removeLast() }
    }

    private func beende(mit t: Taxon) {
        if weg.last != "ergebnis" {
            antworten.append("Hier aufgehört")
            weg.append("ergebnis")
        }
        ergebnis = t
        kandidaten = []
        guard t.rang != .art, let bild, let bio = BioCLIPErkenner.geteilt else { return }
        suchtKandidaten = true
        Task {
            let liste: [Vorschlag] = await withCheckedContinuation { f in
                DispatchQueue.global(qos: .userInitiated).async {
                    f.resume(returning: bio.kandidaten(bild, in: t))
                }
            }
            kandidaten = liste
            suchtKandidaten = false
        }
    }
}
