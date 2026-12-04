import SwiftUI
import SwiftData
import CoreLocation

struct KarteView: View {
    @EnvironmentObject private var standort: Standort
    @Query(sort: \Sichtung.eventDate, order: .reverse) private var sichtungen: [Sichtung]
    @Query private var spielerAlle: [Spieler]
    @State private var ausgewaehlt: Sichtung?

    var body: some View {
        let staende = Revier.staende(sichtungen)
        let punkte = sichtungen.compactMap { s -> SpielKarte.Punkt? in
            guard let b = s.decimalLatitude, let l = s.decimalLongitude else { return nil }
            return SpielKarte.Punkt(id: s.occurrenceID, titel: s.vernacularName,
                                    koordinate: CLLocationCoordinate2D(latitude: b, longitude: l))
        }
        NavigationStack {
            SpielKarte(punkte: punkte, reviere: Array(staende.values),
                       kartenstil: spielerAlle.first?.kartenstil ?? "spiel") { id in
                ausgewaehlt = sichtungen.first { $0.occurrenceID == id }
            }
            .ignoresSafeArea(edges: .top)
            .overlay(alignment: .bottom) {
                revierKarte(staende)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
            .toolbar(.hidden, for: .navigationBar)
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

    @ViewBuilder
    private func revierKarte(_ staende: [Kachel: Revier.Stand]) -> some View {
        let gesamt = staende.count
        let foerster = staende.values.filter { $0.stufe == 3 }.count
        VStack(alignment: .leading, spacing: 6) {
            if let ort = standort.letzterOrt {
                let hier = staende[Kachel(ort.coordinate)]
                HStack {
                    Image(systemName: "flag.fill").foregroundStyle(hier == nil ? Color.secondary : Color.green)
                    if let hier {
                        Text("Dieses Gebiet: \(hier.titel), \(hier.arten) Arten").font(.subheadline.bold())
                    } else {
                        Text("Unerforschtes Gebiet! Erste Sichtung erobert es.").font(.subheadline.bold())
                    }
                }
            }
            Text("\(gesamt) Gebiete erkundet · \(foerster)× Revierförster")
                .font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                legende(UIColor(red: 0.95, green: 0.75, blue: 0.30, alpha: 1), "Entdecker 1–4")
                legende(UIColor(red: 0.30, green: 0.75, blue: 0.95, alpha: 1), "Kenner 5–14")
                legende(UIColor(red: 0.55, green: 0.35, blue: 0.95, alpha: 1), "Förster 15+")
            }
            .font(.caption2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func legende(_ farbe: UIColor, _ text: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(Color(farbe)).frame(width: 10, height: 10)
            Text(text)
        }
    }
}
