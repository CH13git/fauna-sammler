import SwiftUI
import SwiftData

struct ProfilView: View {
    @Query private var sichtungen: [Sichtung]
    @Query private var boni: [Bonus]

    private var gesamtEP: Int {
        sichtungen.reduce(0) { $0 + $1.erfahrungspunkte } + boni.reduce(0) { $0 + $1.ep }
    }
    private var wild: [Sichtung] { sichtungen.filter { !$0.istHaustierOderZoo } }
    private var arten: Int { Set(wild.filter { $0.rang == .art }.map(\.scientificName)).count }
    private var eintraege: Int { Set(wild.map(\.scientificName)).count }

    private var nachKlasse: [(String, Int)] {
        let gruppen = Dictionary(grouping: wild) { $0.klasse ?? "ohne Klasse" }
        return gruppen.map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
    }

    var body: some View {
        let level = Spielregeln.level(fuer: gesamtEP)
        let von = Spielregeln.benoetigteEP(level: level)
        let bis = Spielregeln.benoetigteEP(level: level + 1)

        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Level \(level)").font(.largeTitle.bold())
                            Spacer()
                            Text("\(gesamtEP) EP").font(.title3).foregroundStyle(.secondary)
                        }
                        ProgressView(value: Double(gesamtEP - von), total: Double(max(bis - von, 1)))
                            .tint(.green)
                        Text("Noch \(bis - gesamtEP) EP bis Level \(level + 1)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Album") {
                    LabeledContent("Sichtungen", value: String(sichtungen.count))
                    LabeledContent("Verschiedene Tiere", value: String(eintraege))
                    LabeledContent("Davon bis zur Art bestimmt", value: String(arten))
                }

                Section("Abzeichen") {
                    ForEach(Spielregeln.abzeichen(sichtungen)) { z in
                        HStack {
                            Image(systemName: z.symbol)
                                .frame(width: 28)
                                .foregroundStyle(z.stufe == 2 ? Color.yellow : (z.stufe == 1 ? Color.orange : Color.secondary))
                            VStack(alignment: .leading) {
                                Text(z.name).foregroundStyle(z.stufe > 0 ? .primary : .secondary)
                                Text(z.stufe == 2 ? "Gold" : (z.stufe == 1 ? "Bronze, Gold ab 20" : "ab 5 verschiedenen"))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(z.anzahl)").foregroundStyle(.secondary)
                        }
                    }
                }

                if !nachKlasse.isEmpty {
                    Section("Nach Tiergruppe") {
                        ForEach(nachKlasse, id: \.0) { eintrag in
                            LabeledContent(eintrag.0, value: String(eintrag.1))
                        }
                    }
                }

                Section("So gibt es EP") {
                    Text("Art 50 · Gattung 35 · Familie 20 · Ordnung 10 · gröber 5")
                    Text("Neue Art im Album: +100")
                    Text("Mit Fragenschlüssel bestimmt: +50 %")
                    Text("Seltenheit: ★★ ×1,25 · ★★★ ×1,5 · ★★★★ ×2 · ★★★★★ ×3")
                    Text("Neue Entwicklungsstufe: +50 · ganze Kette: +200")
                    Text("Expertenprüfung: +20 · Wochenaufgaben: 60 bis 150")
                    Text("Importierte Fotos: halbe EP. Haus- und Zootiere: keine EP.")
                }
                .font(.footnote)
            }
            .navigationTitle("Profil")
        }
    }
}
