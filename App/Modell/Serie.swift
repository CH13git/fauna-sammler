import Foundation
import SwiftUI

/// Sammelserien wie die Tütchen aus dem Kiosk: eine feste Auswahl von Arten, die wirklich
/// zusammen an einem Ort und zu einer Zeit vorkommen. Wer eine Serie vollständig hat, bekommt
/// EP, WildMark und die Glanzkarte der Serie.
struct Serie: Identifiable {
    let id: String
    let name: String
    let erklaerung: String
    let symbol: String
    let farbe: Color
    /// Wissenschaftliche Namen der Arten in der Serie.
    let arten: [String]
    let ep: Int
    let wildmark: Int
    /// Art, die die Glanzkarte der Serie trägt.
    let held: String

    static let alle: [Serie] = [
        Serie(id: "stadt", name: "Stadtvögel",
              erklaerung: "Die zwölf Vögel, die in jeder deutschen Stadt zwischen Häusern leben.",
              symbol: "building.2.fill", farbe: Color(red: 0.42, green: 0.56, blue: 0.86),
              arten: ["Passer domesticus", "Turdus merula", "Parus major", "Cyanistes caeruleus",
                      "Phoenicurus ochruros", "Apus apus", "Corvus corone", "Pica pica",
                      "Columba palumbus", "Streptopelia decaocto", "Sturnus vulgaris", "Delichon urbicum"],
              ep: 400, wildmark: 40, held: "Apus apus"),
        Serie(id: "hecke", name: "Hecke im Winter",
              erklaerung: "Wer im Winter eine dichte Hecke beobachtet, bekommt diese zehn zu sehen.",
              symbol: "snowflake", farbe: Color(red: 0.36, green: 0.62, blue: 0.72),
              arten: ["Erithacus rubecula", "Turdus merula", "Cyanistes caeruleus", "Parus major",
                      "Chloris chloris", "Fringilla coelebs", "Troglodytes troglodytes",
                      "Prunella modularis", "Garrulus glandarius", "Sitta europaea"],
              ep: 350, wildmark: 35, held: "Erithacus rubecula"),
        Serie(id: "blueten", name: "Blütenbesucher",
              erklaerung: "Alles, was im Sommer an eine Blüte kommt, vom Hummelbrummen bis zum Falter.",
              symbol: "camera.macro", farbe: Color(red: 0.90, green: 0.62, blue: 0.22),
              arten: ["Apis mellifera", "Bombus terrestris", "Bombus lapidarius", "Bombus pascuorum",
                      "Pieris rapae", "Aglais io", "Vanessa atalanta", "Episyrphus balteatus",
                      "Cetonia aurata", "Gonepteryx rhamni"],
              ep: 350, wildmark: 35, held: "Aglais io"),
        Serie(id: "teich", name: "Am Teichrand",
              erklaerung: "Zehn Arten, die am Wasser leben. Im Frühjahr sind sie am leichtesten zu finden.",
              symbol: "drop.fill", farbe: Color(red: 0.26, green: 0.60, blue: 0.62),
              arten: ["Rana temporaria", "Bufo bufo", "Lissotriton vulgaris", "Ichthyosaura alpestris",
                      "Anas platyrhynchos", "Fulica atra", "Gallinula chloropus", "Ardea cinerea",
                      "Anax imperator", "Aeshna cyanea"],
              ep: 400, wildmark: 40, held: "Anax imperator"),
        Serie(id: "nacht", name: "Nachts am Haus",
              erklaerung: "Was nach Sonnenuntergang an Mauer, Lampe und Mülltonne unterwegs ist.",
              symbol: "moon.stars.fill", farbe: Color(red: 0.34, green: 0.32, blue: 0.62),
              arten: ["Pipistrellus pipistrellus", "Erinaceus europaeus", "Asio otus", "Martes foina",
                      "Autographa gamma", "Noctua pronuba", "Porcellio scaber", "Arion vulgaris",
                      "Eratigena atrica"],
              ep: 450, wildmark: 45, held: "Pipistrellus pipistrellus"),
        Serie(id: "waldboden", name: "Waldboden",
              erklaerung: "Unter Laub und Totholz lebt mehr als über dem Kopf. Neun Arten zum Umdrehen von Steinen.",
              symbol: "leaf.fill", farbe: Color(red: 0.34, green: 0.52, blue: 0.30),
              arten: ["Lucanus cervus", "Carabus auronitens", "Salamandra salamandra",
                      "Apodemus sylvaticus", "Myodes glareolus", "Nicrophorus vespilloides",
                      "Lithobius forficatus", "Helix pomatia", "Talpa europaea"],
              ep: 450, wildmark: 45, held: "Salamandra salamandra"),
    ]

    static func bonusKennung(_ s: Serie) -> String { "serie-\(s.id)" }

    /// Wie viele Arten der Serie man hat.
    func stand(_ anzahlen: [String: Int]) -> Int {
        arten.filter { (anzahlen[$0] ?? 0) > 0 }.count
    }

    func voll(_ anzahlen: [String: Int]) -> Bool { stand(anzahlen) == arten.count }

    /// Die Arten der Serie als Lexikoneinträge, in der Reihenfolge der Serie.
    func eintraege() -> [ArtEintrag] {
        let katalog = ArtenKatalog.geteilt
        return arten.compactMap { katalog.eintrag(fuer: $0) }
    }

    var heldEintrag: ArtEintrag? { ArtenKatalog.geteilt.eintrag(fuer: held) }
}

/// Die Glanzkarte einer vollen Serie: goldener Rahmen, Name der Serie, das Tier der Serie.
struct Glanzkarte: View {
    let serie: Serie
    var breite: CGFloat = 150

    @State private var schimmer = false

    private var gold: LinearGradient {
        LinearGradient(colors: [Color(red: 1.0, green: 0.86, blue: 0.45),
                                Color(red: 0.85, green: 0.62, blue: 0.16),
                                Color(red: 1.0, green: 0.92, blue: 0.62)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                gold
                if let e = serie.heldEintrag {
                    TierBild(taxon: e.taxon, groesse: breite * 0.8)
                } else {
                    Image(systemName: serie.symbol).font(.system(size: breite * 0.3))
                }
                LinearGradient(colors: [.white.opacity(schimmer ? 0.45 : 0.0), .clear],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .blendMode(.screen)
            }
            .frame(height: breite * 1.0)

            VStack(spacing: 2) {
                Text("Glanzkarte").font(.system(size: breite * 0.08, weight: .bold))
                    .foregroundStyle(Color(red: 0.62, green: 0.44, blue: 0.08))
                Text(serie.name).font(.system(size: breite * 0.095, weight: .semibold)).lineLimit(1)
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .frame(width: breite)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(gold, lineWidth: 3))
        .shadow(color: Color(red: 0.85, green: 0.62, blue: 0.16).opacity(0.5), radius: 8, y: 3)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { schimmer = true }
        }
    }
}
