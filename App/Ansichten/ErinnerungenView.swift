import SwiftUI
import SwiftData

/// Eigene Erinnerungen. Die App schickt nichts von sich aus: hier legst du selbst fest,
/// wann dich das Telefon ans Sammeln erinnert.
struct ErinnerungenView: View {
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Erinnerung.zeitpunkt) private var erinnerungen: [Erinnerung]

    @State private var neuOffen = false
    @State private var abgelehnt = false

    var body: some View {
        List {
            if abgelehnt {
                Section {
                    Label("Mitteilungen sind für diese App ausgeschaltet. Einstellungen → Fauna-Sammler → Mitteilungen.",
                          systemImage: "bell.slash")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }

            Section {
                ForEach(erinnerungen) { e in
                    HStack(spacing: 12) {
                        Image(systemName: e.aktiv ? "bell.fill" : "bell.slash")
                            .frame(width: 26)
                            .foregroundStyle(e.aktiv ? Color.accentColor : .secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.titel)
                            Text(e.beschreibung).font(.caption).foregroundStyle(.secondary)
                            if !e.text.isEmpty {
                                Text(e.text).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Toggle("", isOn: Binding(get: { e.aktiv }, set: { an in
                            e.aktiv = an
                            try? kontext.save()
                            Klang.tippen()
                            planen(e)
                        }))
                        .labelsHidden()
                    }
                }
                .onDelete { pos in
                    for i in pos {
                        Mitteilungen.loesche(erinnerungen[i].kennung)
                        kontext.delete(erinnerungen[i])
                    }
                    try? kontext.save()
                }
                if erinnerungen.isEmpty {
                    Text("Noch keine Erinnerung. Ohne Erinnerung meldet sich die App nie.")
                        .foregroundStyle(.secondary).font(.footnote)
                }
            } header: {
                Text("Meine Erinnerungen")
            } footer: {
                Text("Nach links wischen zum Löschen. Alles bleibt auf dem Gerät.")
            }

            Section("Schnell anlegen") {
                ForEach(Erinnerung.vorlagen) { v in
                    Button {
                        anlegen(v)
                    } label: {
                        HStack {
                            Image(systemName: v.symbol).frame(width: 26)
                            VStack(alignment: .leading) {
                                Text(v.titel).foregroundStyle(.primary)
                                Text("\(v.wiederholung.name), \(String(format: "%02d:%02d", v.stunde, v.minute)) Uhr")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "plus.circle").foregroundStyle(Color.accentColor)
                        }
                    }
                }
            }
        }
        .navigationTitle("Erinnerungen")
        .toolbar {
            Button {
                neuOffen = true
            } label: {
                Label("Neu", systemImage: "plus")
            }
        }
        .sheet(isPresented: $neuOffen) {
            NeueErinnerungView { titel, text, zeit, art in
                let e = Erinnerung(titel: titel, text: text, zeitpunkt: zeit, wiederholung: art)
                kontext.insert(e)
                try? kontext.save()
                planen(e)
            }
        }
        .task { abgelehnt = await Mitteilungen.abgelehnt() }
    }

    private func anlegen(_ v: Erinnerung.Vorlage) {
        var teile = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        teile.hour = v.stunde
        teile.minute = v.minute
        let zeit = Calendar.current.date(from: teile) ?? Date()
        let e = Erinnerung(titel: v.titel, text: v.text, zeitpunkt: zeit, wiederholung: v.wiederholung)
        kontext.insert(e)
        try? kontext.save()
        Klang.spiele(.treffer)
        planen(e)
    }

    private func planen(_ e: Erinnerung) {
        let (k, t, x, z, a) = (e.kennung, e.titel, e.text, e.zeitpunkt, e.art)
        let an = e.aktiv
        Task {
            if an {
                await Mitteilungen.plane(kennung: k, titel: t, text: x, zeitpunkt: z, art: a)
                abgelehnt = await Mitteilungen.abgelehnt()
            } else {
                Mitteilungen.loesche(k)
            }
        }
    }
}

struct NeueErinnerungView: View {
    @Environment(\.dismiss) private var schliessen
    let speichern: (String, String, Date, Erinnerung.Wiederholung) -> Void

    @State private var titel = ""
    @State private var text = ""
    @State private var zeit = Date()
    @State private var art: Erinnerung.Wiederholung = .taeglich

    var body: some View {
        NavigationStack {
            Form {
                Section("Was soll dich erinnern?") {
                    TextField("Titel, z. B. Abendrunde", text: $titel)
                    TextField("Hinweis (freiwillig)", text: $text, axis: .vertical)
                }
                Section("Wann?") {
                    Picker("Wiederholung", selection: $art) {
                        ForEach(Erinnerung.Wiederholung.allCases) { w in Text(w.name).tag(w) }
                    }
                    DatePicker("Zeitpunkt", selection: $zeit,
                               displayedComponents: art == .taeglich ? [.hourAndMinute] : [.date, .hourAndMinute])
                    if art == .wochentag {
                        Text("Erinnert jede Woche an diesem Wochentag (\(heute)).")
                            .font(.caption).foregroundStyle(.secondary)
                    } else if art == .monatlich {
                        Text("Erinnert jeden Monat an diesem Tag des Monats.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Neue Erinnerung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { schliessen() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Anlegen") {
                        speichern(titel.trimmingCharacters(in: .whitespaces), text, zeit, art)
                        schliessen()
                    }
                    .disabled(titel.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var heute: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "EEEE"
        return f.string(from: zeit)
    }
}
