import SwiftUI

/// Eine Sammelkarte wie aus einem Klebealbum: vorne das Comic-Bild der Art auf der Farbe ihrer
/// Gruppe, der Rahmen zeigt die Seltenheit. Noch nicht gefundene Arten erscheinen nur als Schatten.
/// Ein Tippen dreht die Karte um; hinten stehen die Daten und der Nachweis des Beispielfotos.
struct Sammelkarte: View {
    let eintrag: ArtEintrag
    /// Wie oft die Art schon gefunden wurde (0 = Schatten).
    let anzahl: Int
    var breite: CGFloat = 150
    /// Eigenes Foto der besten Sichtung, kommt auf die Rückseite.
    var eigenesFoto: String?
    /// Wird vom Knopf auf der Rückseite aufgerufen (Steckbrief öffnen).
    var mehr: (() -> Void)?

    @State private var gedreht = false
    @State private var bild: UIImage?
    @State private var laedt = true
    @State private var erschienen = false

    private var gruppe: Tiergruppe { Tiergruppe.fuer(eintrag) }
    private var gefunden: Bool { anzahl > 0 }
    private var stufe: Kartenstufe { Kartenstufe.fuer(anzahl) }
    private var hoehe: CGFloat { breite * 1.45 }

    var body: some View {
        ZStack {
            if gedreht {
                ruecken
            } else {
                vorderseite
            }
        }
        .frame(width: breite, height: hoehe)
        .rotation3DEffect(.degrees(gedreht ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        .scaleEffect(erschienen ? 1 : 0.85)
        .opacity(erschienen ? 1 : 0)
        .onTapGesture {
            Klang.tippen()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { gedreht.toggle() }
        }
        .task {
            withAnimation(.easeOut(duration: 0.25)) { erschienen = true }
            await ladeBild()
        }
    }

    // MARK: Vorderseite

    private var vorderseite: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: gefunden
                               ? [gruppe.farbe.opacity(0.85), gruppe.dunkel]
                               : [Color.secondary.opacity(0.18), Color.secondary.opacity(0.28)],
                               startPoint: .top, endPoint: .bottom)
                if let bild {
                    Image(uiImage: bild)
                        .resizable()
                        .scaledToFit()
                        .padding(6)
                        .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                } else if laedt {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: gruppe.symbol)
                        .font(.system(size: breite * 0.35))
                        .foregroundStyle(gefunden ? .white.opacity(0.9) : .secondary.opacity(0.5))
                }
                if !gefunden {
                    Text("?")
                        .font(.system(size: breite * 0.3, weight: .black, design: .rounded))
                        .foregroundStyle(.white.opacity(0.35))
                }
            }
            .frame(height: hoehe * 0.66)
            .clipped()

            VStack(spacing: 2) {
                Text(gefunden ? eintrag.name : "? ? ?")
                    .font(.system(size: breite * 0.095, weight: .bold, design: .rounded))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 3) {
                    Text(eintrag.nummer).font(.system(size: breite * 0.062).monospacedDigit())
                    Text(String(repeating: "★", count: eintrag.sterne))
                        .font(.system(size: breite * 0.062))
                        .foregroundStyle(.orange)
                }
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(stufe.rahmen(seltenheit: eintrag.sterne), lineWidth: gefunden ? 3 : 1.5)
        )
        .overlay(alignment: .topTrailing) {
            if gefunden, stufe.stufe > 0 {
                Text(stufe.kurz)
                    .font(.system(size: breite * 0.065, weight: .bold, design: .rounded))
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(Capsule().fill(stufe.farbe))
                    .foregroundStyle(.black.opacity(0.75))
                    .padding(5)
            }
        }
        .shadow(color: .black.opacity(gefunden ? 0.2 : 0.05), radius: 4, y: 2)
    }

    // MARK: Rückseite

    private var ruecken: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eintrag.art)
                .font(.system(size: breite * 0.08, weight: .semibold))
                .italic()
                .lineLimit(2)
            Divider()
            zeile("Gruppe", gruppe.name)
            zeile("Familie", eintrag.familie)
            zeile("Saison", eintrag.saisonText)
            if gefunden {
                zeile("Gefunden", "\(anzahl)×")
                zeile("Karte", stufe.name)
            } else {
                Text("Noch nicht gefunden.")
                    .font(.system(size: breite * 0.07)).foregroundStyle(.secondary)
            }
            if let g = eintrag.gefaehrdung, g.warnt {
                Text(g.text).font(.system(size: breite * 0.065)).foregroundStyle(.red)
            }
            if let mehr {
                Button {
                    Klang.tippen()
                    mehr()
                } label: {
                    HStack(spacing: 3) {
                        Text("Steckbrief")
                        Image(systemName: "chevron.right")
                    }
                    .font(.system(size: breite * 0.062, weight: .semibold))
                    .padding(.horizontal, 7).padding(.vertical, 4)
                    .background(Capsule().fill(gruppe.farbe.opacity(0.25)))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
            if let f = eigenesFoto, let eigen = FotoAblage.vorschau(f) {
                HStack(spacing: 4) {
                    Image(uiImage: eigen)
                        .resizable().scaledToFill()
                        .frame(width: breite * 0.25, height: breite * 0.25)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    Text("dein Foto").font(.system(size: breite * 0.06)).foregroundStyle(.secondary)
                }
            }
            if let b = eintrag.bild {
                Text("Vorlage: \(b.urheber.isEmpty ? "unbekannt" : b.urheber), \(b.lizenz), über GBIF")
                    .font(.system(size: breite * 0.052))
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(8)
        .frame(width: breite, height: hoehe, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14).strokeBorder(gruppe.dunkel, lineWidth: 2)
        )
        .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
    }

    private func zeile(_ titel: String, _ wert: String) -> some View {
        HStack(alignment: .top, spacing: 4) {
            Text(titel).foregroundStyle(.secondary)
            Spacer(minLength: 2)
            Text(wert).multilineTextAlignment(.trailing).lineLimit(2)
        }
        .font(.system(size: breite * 0.065))
    }

    private func ladeBild() async {
        let art: Kartenbilder.Art = gefunden ? .comic : .schatten
        if let b = Kartenbilder.vorhanden(eintrag.key, art) {
            bild = b
            laedt = false
            return
        }
        let b = await Kartenbilder.bild(fuer: eintrag, art: art)
        withAnimation(.easeIn(duration: 0.2)) {
            bild = b
            laedt = false
        }
    }
}

/// Kartenstufen: dieselbe Art mehrfach zu finden hebt die Karte. Die Schwellen sind absichtlich
/// hoch, damit Gold etwas bedeutet.
struct Kartenstufe {
    let stufe: Int
    let name: String
    let kurz: String
    let farbe: Color
    /// Nächste Schwelle, oder nil bei der höchsten Stufe.
    let naechste: Int?

    static let schwellen = [3, 8, 20, 50, 100]

    static func fuer(_ anzahl: Int) -> Kartenstufe {
        let erreicht = schwellen.filter { anzahl >= $0 }.count
        let naechste = schwellen.first { anzahl < $0 }
        switch erreicht {
        case 0: return Kartenstufe(stufe: 0, name: "Grundkarte", kurz: "",
                                   farbe: .secondary, naechste: naechste)
        case 1: return Kartenstufe(stufe: 1, name: "Bronze", kurz: "B",
                                   farbe: Color(red: 0.80, green: 0.52, blue: 0.25), naechste: naechste)
        case 2: return Kartenstufe(stufe: 2, name: "Silber", kurz: "S",
                                   farbe: Color(red: 0.78, green: 0.80, blue: 0.84), naechste: naechste)
        case 3: return Kartenstufe(stufe: 3, name: "Gold", kurz: "G",
                                   farbe: Color(red: 0.95, green: 0.78, blue: 0.25), naechste: naechste)
        case 4: return Kartenstufe(stufe: 4, name: "Platin", kurz: "P",
                                   farbe: Color(red: 0.72, green: 0.85, blue: 0.88), naechste: naechste)
        default: return Kartenstufe(stufe: 5, name: "Glanzkarte", kurz: "✦",
                                    farbe: Color(red: 0.90, green: 0.60, blue: 0.95), naechste: nil)
        }
    }

    /// Rahmenfarbe: die Seltenheit der Art bestimmt die Farbe, die Kartenstufe macht sie kräftiger.
    func rahmen(seltenheit: Int) -> AnyShapeStyle {
        if stufe >= 5 {
            return AnyShapeStyle(AngularGradient(colors: [.pink, .yellow, .cyan, .purple, .pink],
                                                 center: .center))
        }
        let grund: Color
        switch seltenheit {
        case ...1: grund = Color(red: 0.62, green: 0.65, blue: 0.68)
        case 2: grund = Color(red: 0.40, green: 0.72, blue: 0.45)
        case 3: grund = Color(red: 0.30, green: 0.58, blue: 0.92)
        case 4: grund = Color(red: 0.70, green: 0.40, blue: 0.90)
        default: grund = Color(red: 0.95, green: 0.62, blue: 0.20)
        }
        guard stufe > 0 else { return AnyShapeStyle(grund.opacity(0.6)) }
        return AnyShapeStyle(LinearGradient(colors: [grund, farbe], startPoint: .topLeading,
                                            endPoint: .bottomTrailing))
    }
}

/// Karte für eigene Funde, die im Lexikon keinen Eintrag haben: grob bestimmte Tiere
/// (nur bis Familie oder Ordnung) und selbst eingetippte Namen. Vorne das eigene Foto.
struct EigeneKarte: View {
    let sichtung: Sichtung
    let anzahl: Int
    var breite: CGFloat = 150

    @State private var erschienen = false

    private var gruppe: Tiergruppe { Tiergruppe.fuer(sichtung) }
    private var hoehe: CGFloat { breite * 1.45 }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: [gruppe.farbe.opacity(0.85), gruppe.dunkel],
                               startPoint: .top, endPoint: .bottom)
                if let bild = FotoAblage.vorschau(sichtung.associatedMedia) {
                    Image(uiImage: bild)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: gruppe.symbol)
                        .font(.system(size: breite * 0.35))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(height: hoehe * 0.66)
            .clipped()

            VStack(spacing: 2) {
                Text(sichtung.vernacularName)
                    .font(.system(size: breite * 0.095, weight: .bold, design: .rounded))
                    .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.7)
                Text("\(sichtung.rang.deutsch)\(anzahl > 1 ? " · \(anzahl)×" : "")")
                    .font(.system(size: breite * 0.062))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .frame(width: breite, height: hoehe)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(gruppe.dunkel, style: StrokeStyle(lineWidth: 2.5, dash: [5, 3]))
        )
        .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
        .scaleEffect(erschienen ? 1 : 0.85)
        .opacity(erschienen ? 1 : 0)
        .task { withAnimation(.easeOut(duration: 0.25)) { erschienen = true } }
    }
}
