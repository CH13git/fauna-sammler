import SwiftUI
import MapKit

struct SichtungDetailView: View {
    let sichtung: Sichtung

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

            Section("Bestimmung") {
                LabeledContent("Name", value: sichtung.vernacularName)
                LabeledContent("Wissenschaftlich") { Text(sichtung.scientificName).italic() }
                LabeledContent("Bestimmt bis", value: sichtung.rang.deutsch)
                if let k = sichtung.klasse { LabeledContent("Klasse", value: k) }
                if let o = sichtung.ordnung { LabeledContent("Ordnung", value: o) }
                if let f = sichtung.familie { LabeledContent("Familie", value: f) }
                if let g = sichtung.gattung { LabeledContent("Gattung", value: g) }
                Text(sichtung.identificationRemarks).font(.caption).foregroundStyle(.secondary)
                if sichtung.rang != .art && !sichtung.istHaustierOderZoo {
                    Label("Genauere Bestimmung per Fragen kommt in einer der nächsten Versionen (mit EP-Bonus).",
                          systemImage: "questionmark.bubble")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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
    }
}
