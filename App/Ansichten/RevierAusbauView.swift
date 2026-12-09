import SwiftUI
import SwiftData
import CoreLocation

/// Revier ausbauen: in jedem erkundeten Gebiet kann man echte Hilfsmittel aufstellen.
/// Bezahlt wird mit WildMark, sichtbar ist es auf der Karte und hier.
struct RevierAusbauView: View {
    @Environment(\.modelContext) private var kontext
    @EnvironmentObject private var standort: Standort
    @Query private var sichtungen: [Sichtung]
    @Query private var bauten: [Revierbau]
    @Query private var spielerAlle: [Spieler]

    @State private var gewaehlt: String?

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }

    private var staende: [Revier.Stand] {
        Revier.staende(sichtungen).values.sorted { $0.arten > $1.arten }
    }

    private var hier: String? {
        standort.letzterOrt.map { Kachel($0.coordinate).kennung }
    }

    var body: some View {
        let sp = spieler
        let reviere = staende
        let aktuell = gewaehlt ?? hier ?? reviere.first?.kachel.kennung

        List {
            Section {
                HStack {
                    WildMarkZeichen(groesse: 28)
                    Text("\(sp.marken) WildMark").font(.headline)
                    Spacer()
                }
            } footer: {
                Text("Jedes Hilfsmittel gibt es wirklich und hilft wirklich bei dem, was es verspricht. Im Spiel bringt es mehr EP für passende Funde in diesem Revier.")
            }

            if reviere.isEmpty {
                Section {
                    Text("Noch kein Revier erkundet. Die erste Sichtung an einem Ort macht ihn zu deinem Revier.")
                        .foregroundStyle(.secondary)
                }
            } else {
                Section("Revier wählen") {
                    Picker("Revier", selection: Binding(get: { aktuell ?? "" },
                                                        set: { gewaehlt = $0 })) {
                        ForEach(reviere, id: \.kachel.kennung) { r in
                            Text("\(r.titel) · \(r.arten) Arten\(r.kachel.kennung == hier ? " (hier)" : "")")
                                .tag(r.kachel.kennung)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                if let aktuell, let stand = reviere.first(where: { $0.kachel.kennung == aktuell }) {
                    let gebaut = Set(bauten.filter { $0.kachel == aktuell }.map(\.ausbauID))
                    Section {
                        RevierzustandZeile(zustand: Revierzustand.fuer(kachel: aktuell,
                                                                       sichtungen: sichtungen,
                                                                       bauten: bauten))
                    } header: {
                        Text("Zustand dieses Reviers")
                    } footer: {
                        Text("Der Zustand zählt Arten, Tiergruppen, Monate und Ausbauten. Er entscheidet, wie stark die wilden Gegner hier sind und wie viel ein Kampf hier bringt.")
                    }
                    Section {
                        ForEach(Ausbau.alle) { a in
                            zeile(a, revier: aktuell, stufe: stand.stufe, gebaut: gebaut.contains(a.id), sp: sp)
                        }
                    } header: {
                        Text("Ausbau in diesem Revier (\(gebaut.count) von \(Ausbau.alle.count))")
                    } footer: {
                        Text("Mehr Ausbau gibt es mit höherer Revierstufe: Entdecker ab 1 Art, Kenner ab 5, Revierförster ab 15.")
                    }
                }
            }
        }
        .navigationTitle("Revier ausbauen")
    }

    private func zeile(_ a: Ausbau, revier: String, stufe: Int, gebaut: Bool, sp: Spieler) -> some View {
        let frei = stufe >= a.abStufe
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: gebaut ? a.symbol : (frei ? a.symbol : "lock.fill"))
                .font(.title3)
                .frame(width: 30)
                .foregroundStyle(gebaut ? a.farbe : .secondary)
            VStack(alignment: .leading, spacing: 3) {
                Text(a.name).foregroundStyle(frei ? .primary : .secondary)
                Text(a.was).font(.caption).foregroundStyle(.secondary)
                Text("Mehr EP für \(a.bonusAuf): +\(Int(a.bonus * 100)) %")
                    .font(.caption2).foregroundStyle(a.farbe)
                if !frei {
                    Text("Ab Revierstufe \(a.abStufe)").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if gebaut {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Button {
                    baue(a, revier: revier, sp: sp)
                } label: {
                    HStack(spacing: 3) {
                        WildMarkZeichen(groesse: 14)
                        Text("\(a.preis)").font(.subheadline.bold().monospacedDigit())
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!frei || sp.marken < a.preis)
            }
        }
    }

    private func baue(_ a: Ausbau, revier: String, sp: Spieler) {
        guard sp.marken >= a.preis else { return }
        guard !bauten.contains(where: { $0.kachel == revier && $0.ausbauID == a.id }) else { return }
        sp.marken -= a.preis
        sp.ausgegebeneMarken += a.preis
        sp.merke("Revier ausgebaut: \(a.name)")
        kontext.insert(Revierbau(kachel: revier, ausbauID: a.id))
        try? kontext.save()
        Klang.spiele(.neueArt)
    }
}

/// Ankleide für den Forscher-Avatar.
struct AvatarView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var spielerAlle: [Spieler]

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }

    var body: some View {
        let sp = spieler
        List {
            Section {
                VStack(spacing: 10) {
                    AvatarAnsicht(spieler: sp, groesse: 160)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: sp.avatarKopf)
                    HStack {
                        WildMarkZeichen(groesse: 20)
                        Text("\(sp.marken) WildMark").font(.subheadline.bold())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } footer: {
                Text("Der Avatar ist reine Optik und verändert im Spiel nichts.")
            }

            ForEach(Ausstattung.Platz.allCases) { platz in
                Section(platz.name) {
                    ForEach(Ausstattung.alle(platz)) { stueck in
                        zeile(stueck, sp: sp)
                    }
                }
            }
        }
        .navigationTitle("Mein Forscher")
    }

    private func zeile(_ stueck: Ausstattung, sp: Spieler) -> some View {
        let hat = stueck.preis == 0 || sp.hat(stueck.id)
        let traegt = sp.traegt(stueck.platz) == stueck.id
        return HStack(spacing: 12) {
            Image(systemName: stueck.symbol)
                .frame(width: 26)
                .foregroundStyle(stueck.preis == 0 ? Color.secondary : stueck.farbe)
            Text(stueck.name).foregroundStyle(hat ? .primary : .secondary)
            Spacer()
            if hat {
                Button(traegt ? "Getragen" : "Anziehen") {
                    sp.trage(stueck)
                    try? kontext.save()
                    Klang.tippen()
                }
                .buttonStyle(.bordered)
                .disabled(traegt)
            } else {
                Button {
                    kaufe(stueck, sp: sp)
                } label: {
                    HStack(spacing: 3) {
                        WildMarkZeichen(groesse: 14)
                        Text("\(stueck.preis)").font(.subheadline.bold().monospacedDigit())
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(sp.marken < stueck.preis)
            }
        }
    }

    private func kaufe(_ stueck: Ausstattung, sp: Spieler) {
        guard sp.marken >= stueck.preis, !sp.hat(stueck.id) else { return }
        sp.marken -= stueck.preis
        sp.ausgegebeneMarken += stueck.preis
        sp.gekauft.append(stueck.id)
        sp.trage(stueck)
        try? kontext.save()
        Klang.spiele(.neueArt)
    }
}
