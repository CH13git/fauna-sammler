import SwiftUI
import SwiftData
import MapKit

struct KarteView: View {
    @Query(sort: \Sichtung.eventDate, order: .reverse) private var sichtungen: [Sichtung]
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var ausgewaehlt: Sichtung?

    var body: some View {
        NavigationStack {
            Map(position: $position) {
                UserAnnotation()
                ForEach(sichtungen.filter { $0.hatOrt }) { s in
                    Annotation(s.vernacularName,
                               coordinate: CLLocationCoordinate2D(latitude: s.decimalLatitude ?? 0,
                                                                  longitude: s.decimalLongitude ?? 0)) {
                        FotoKachel(datei: s.associatedMedia, groesse: 40)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white, lineWidth: 2))
                            .shadow(radius: 2)
                            .onTapGesture { ausgewaehlt = s }
                    }
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .navigationTitle("Karte")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $ausgewaehlt) { s in
                NavigationStack {
                    SichtungDetailView(sichtung: s)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Fertig") { ausgewaehlt = nil }
                            }
                        }
                }
            }
        }
    }
}
