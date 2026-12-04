import SwiftUI
import SwiftData
import MapKit
import CoreLocation

struct SichtungDetailView: View {
    let sichtung: Sichtung

    @Environment(\.modelContext) private var kontext
    @Query private var alle: [Sichtung]
    @Query private var spielerAlle: [Spieler]
    @State private var schluesselOffen = false
    @State private var neueEP: Spielregeln.Ergebnis?
    @State private var pruefungOffen = false

    private var geprueft: Bool { sichtung.identificationVerificationStatus == "verifiedByObserver" }

    private var taxon: Taxon {
        Taxon(wissenschaftlich: sichtung.scientificName, deutsch: sichtung.vernacularName, rang: sichtung.rang,
              reich: sichtung.reich, stamm: sichtung.stamm, klasse: sichtung.klasse, ordnung: sichtung.ordnung,
              familie: sichtung.familie, gattung: sichtung.gattung)
    }

    private var schluesselStart: String? {
        guard !sichtung.istHaustierOderZoo, sichtung.rang != .art,
              !sichtung.identificationRemarks.contains("Fragenschlüssel") else { return nil }
        return Schluessel.start(fuer: taxon)
    }

    var body: some View {
        List {
            if let bild = FotoAblage.lade(sichtung.associatedMedia) {
                Section {
                    Image(uiImage: bild)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .listRowInsets(EdgeInsets())
                }
            }

            if let m = Sondermoment.nach(sichtung.sondermoment) {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: m.symbol)
                            .font(.title2).foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(m.farbe))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.name).font(.headline)
                            Text(m.text).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if let st = sichtung.fotoSterne {
                Section {
                    LabeledContent("Belegfoto") {
                        Text(String(repeating: "★", count: st) + String(repeating: "☆", count: 3 - st))
                            .foregroundStyle(.orange)
                    }
                } footer: {
                    Text("Bewertet wurden Schärfe und wie groß das Tier im Bild ist.")
                }
            }

            Section("Bestimmung") {
                LabeledContent("Name", value: sichtung.vernacularName)
                LabeledContent("Wissenschaftlich") { Text(sichtung.scientificName).italic() }
                LabeledContent("Bestimmt bis", value: sichtung.rang.deutsch)
                if let k = sichtung.klasse { LabeledContent("Klasse", value: k) }
                if let o = sichtung.ordnung { LabeledContent("Ordnung", value: o) }
                if let f = sichtung.familie { LabeledContent("Familie", value: f) }
                if let g = sichtung.gattung { LabeledContent("Gattung", value: g) }
                Text(sichtung.identificationRemarks).font(.caption).foregroundStyle(.secondary)
                if geprueft {
                    Label("Von dir als sicher bestimmt markiert", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                } else if sichtung.rang == .art && !sichtung.istHaustierOderZoo {
                    Button {
                        pruefungOffen = true
                    } label: {
                        Label("Expertenprüfung: als sicher bestimmt markieren (+\(Spielregeln.pruefungBonus) EP)",
                              systemImage: "checkmark.seal")
                    }
                }
                if let e = ArtenKatalog.geteilt.eintrag(fuer: sichtung.scientificName) {
                    NavigationLink {
                        ArtDetailView(eintrag: e)
                    } label: {
                        Label("Im Lexikon: \(e.nummer)", systemImage: "book.closed")
                    }
                }
                if schluesselStart != nil {
                    Button {
                        schluesselOffen = true
                    } label: {
                        Label("Genauer bestimmen mit Fragen (+50 % EP)", systemImage: "questionmark.bubble.fill")
                    }
                }
            }

            Section("Fund") {
                LabeledContent("Zeit", value: sichtung.eventDate.formatted(date: .long, time: .shortened))
                LabeledContent("Anzahl", value: String(sichtung.individualCount))
                LabeledContent("Erfahrungspunkte", value: String(sichtung.erfahrungspunkte))
                if !sichtung.occurrenceRemarks.isEmpty {
                    Text(sichtung.occurrenceRemarks)
                }
                if let b = sichtung.decimalLatitude, let l = sichtung.decimalLongitude {
                    let punkt = CLLocationCoordinate2D(latitude: b, longitude: l)
                    Map(initialPosition: .region(MKCoordinateRegion(center: punkt,
                                                                    latitudinalMeters: 600,
                                                                    longitudinalMeters: 600))) {
                        Marker(sichtung.vernacularName, systemImage: "pawprint.fill", coordinate: punkt)
                            .tint(.green)
                    }
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .listRowInsets(EdgeInsets())
                } else {
                    Text("Kein Standort gespeichert").foregroundStyle(.secondary)
                }
            }

            Section {
                DisclosureGroup("Darwin-Core-Daten") {
                    ForEach(sichtung.darwinCore, id: \.0) { feld in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(feld.0).font(.caption.monospaced()).foregroundStyle(.secondary)
                            Text(feld.1.isEmpty ? "–" : feld.1).font(.footnote).textSelection(.enabled)
                        }
                    }
                }
            }
        }
        .navigationTitle(sichtung.vernacularName)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $schluesselOffen) {
            if let start = schluesselStart {
                SchluesselView(start: start, bild: FotoAblage.lade(sichtung.associatedMedia)) { t, weg in
                    uebernehme(t, weg: weg)
                }
            }
        }
        .confirmationDialog("Sicher bestimmt?", isPresented: $pruefungOffen, titleVisibility: .visible) {
            Button("Ja, die Merkmale passen sicher") {
                sichtung.identificationVerificationStatus = "verifiedByObserver"
                sichtung.identificationRemarks += "; Expertenprüfung durch Beobachter"
                sichtung.erfahrungspunkte += Spielregeln.pruefungBonus
                if !sichtung.istHaustierOderZoo {
                    (spielerAlle.first ?? Spieler.laden(kontext)).marken += Marken.fuerPruefung
                }
                try? kontext.save()
                Klang.spiele(.neueArt)
            }
        } message: {
            Text("Markiere nur, wenn du die Art an Merkmalen auf dem Foto sicher erkennst und sie mit einer Bestimmungshilfe verglichen hast. Nur solche Sichtungen gehen später als geprüft an GBIF oder iNaturalist.")
        }
        .alert("Neu bestimmt", isPresented: Binding(get: { neueEP != nil }, set: { if !$0 { neueEP = nil } })) {
            Button("OK") { neueEP = nil }
        } message: {
            Text(neueEP.map { "Jetzt \($0.ep) EP für diese Sichtung\n" + $0.gruende.joined(separator: "\n") } ?? "")
        }
    }

    private func uebernehme(_ t: Taxon, weg: String) {
        let s = sichtung
        let ort: CLLocation? = {
            guard let b = s.decimalLatitude, let l = s.decimalLongitude else { return nil }
            return CLLocation(latitude: b, longitude: l)
        }()
        let andere = alle.filter { $0.occurrenceID != s.occurrenceID }
        let ep = Spielregeln.berechne(taxon: t, ausKamera: s.ausAppKamera, haustier: false,
                                      zeit: s.eventDate, ort: ort, bestehende: andere, mitSchluessel: true)
        s.scientificName = t.wissenschaftlich
        s.vernacularName = t.deutsch
        s.taxonRank = t.rang.rawValue
        s.reich = t.reich
        s.stamm = t.stamm
        s.klasse = t.klasse
        s.ordnung = t.ordnung
        s.familie = t.familie
        s.gattung = t.gattung
        s.identificationRemarks += "; nachträglich Fragenschlüssel: \(weg)"
        s.erfahrungspunkte = ep.ep
        try? kontext.save()
        neueEP = ep
    }
}
