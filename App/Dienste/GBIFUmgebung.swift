import Foundation
import CoreLocation

/// Fragt GBIF, welche Tierarten im Umkreis gemeldet wurden (braucht Internet, kostenlos, ohne Schlüssel).
enum GBIFUmgebung {
    struct Treffer: Identifiable {
        let eintrag: ArtEintrag
        let funde: Int
        var id: Int { eintrag.key }
    }

    static func artenInDerNaehe(_ ort: CLLocation, radiusKm: Int = 5) async throws -> [Treffer] {
        var k = URLComponents(string: "https://api.gbif.org/v1/occurrence/search")!
        k.queryItems = [
            URLQueryItem(name: "geoDistance", value: String(format: "%.4f,%.4f,%dkm",
                                                            ort.coordinate.latitude, ort.coordinate.longitude, radiusKm)),
            URLQueryItem(name: "kingdomKey", value: "1"),
            URLQueryItem(name: "year", value: "2000,2100"),
            URLQueryItem(name: "limit", value: "0"),
            URLQueryItem(name: "facet", value: "speciesKey"),
            URLQueryItem(name: "facetLimit", value: "1000"),
        ]
        let (daten, _) = try await URLSession.shared.data(from: k.url!)
        struct Antwort: Decodable {
            struct Facette: Decodable {
                struct Zahl: Decodable { let name: String; let count: Int }
                let counts: [Zahl]
            }
            let facets: [Facette]
        }
        let a = try JSONDecoder().decode(Antwort.self, from: daten)
        let katalog = ArtenKatalog.geteilt
        return (a.facets.first?.counts ?? []).compactMap { z in
            guard let key = Int(z.name), let e = katalog.eintrag(key: key) else { return nil }
            return Treffer(eintrag: e, funde: z.count)
        }
    }
}
