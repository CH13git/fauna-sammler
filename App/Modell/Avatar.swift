import SwiftUI

/// Der Forscher-Avatar: eine flache Figur aus Formen, die man mit WildMark ausstattet.
/// Gezeichnete Spielfiguren kann diese App nicht herstellen, darum bewusst klare Silhouetten.
/// Nichts am Avatar verändert das Spiel, es ist reine Optik.
struct Ausstattung: Identifiable {
    enum Platz: String, CaseIterable, Identifiable {
        case kopf, koerper, hand, hintergrund
        var id: String { rawValue }

        var name: String {
            switch self {
            case .kopf: return "Kopf"
            case .koerper: return "Kleidung"
            case .hand: return "Ausrüstung"
            case .hintergrund: return "Hintergrund"
            }
        }
    }

    let id: String
    let platz: Platz
    let name: String
    let symbol: String
    let preis: Int
    /// Farbe des Stücks.
    let farbwert: (Double, Double, Double)

    var farbe: Color { Color(red: farbwert.0, green: farbwert.1, blue: farbwert.2) }

    static let alle: [Ausstattung] = [
        // Kopf
        Ausstattung(id: "kopf-keiner", platz: .kopf, name: "Ohne", symbol: "xmark", preis: 0,
                    farbwert: (0, 0, 0)),
        Ausstattung(id: "kopf-kappe", platz: .kopf, name: "Feldkappe", symbol: "circle.fill", preis: 10,
                    farbwert: (0.30, 0.52, 0.34)),
        Ausstattung(id: "kopf-hut", platz: .kopf, name: "Sonnenhut", symbol: "circle.fill", preis: 25,
                    farbwert: (0.86, 0.76, 0.52)),
        Ausstattung(id: "kopf-stirnlampe", platz: .kopf, name: "Stirnlampe", symbol: "circle.fill", preis: 50,
                    farbwert: (0.95, 0.88, 0.40)),
        Ausstattung(id: "kopf-muetze", platz: .kopf, name: "Wintermütze", symbol: "circle.fill", preis: 35,
                    farbwert: (0.72, 0.34, 0.32)),

        // Kleidung
        Ausstattung(id: "koerper-shirt", platz: .koerper, name: "T-Shirt", symbol: "square.fill", preis: 0,
                    farbwert: (0.42, 0.62, 0.86)),
        Ausstattung(id: "koerper-weste", platz: .koerper, name: "Feldweste", symbol: "square.fill", preis: 20,
                    farbwert: (0.52, 0.50, 0.34)),
        Ausstattung(id: "koerper-regen", platz: .koerper, name: "Regenjacke", symbol: "square.fill", preis: 40,
                    farbwert: (0.90, 0.66, 0.22)),
        Ausstattung(id: "koerper-watthose", platz: .koerper, name: "Wathose", symbol: "square.fill", preis: 65,
                    farbwert: (0.30, 0.44, 0.52)),
        Ausstattung(id: "koerper-kittel", platz: .koerper, name: "Weißer Kittel", symbol: "square.fill", preis: 80,
                    farbwert: (0.94, 0.94, 0.92)),

        // Ausrüstung
        Ausstattung(id: "hand-keine", platz: .hand, name: "Nichts", symbol: "xmark", preis: 0,
                    farbwert: (0, 0, 0)),
        Ausstattung(id: "hand-lupe", platz: .hand, name: "Lupe", symbol: "magnifyingglass", preis: 15,
                    farbwert: (0.72, 0.74, 0.78)),
        Ausstattung(id: "hand-fernglas", platz: .hand, name: "Fernglas", symbol: "binoculars.fill", preis: 45,
                    farbwert: (0.26, 0.28, 0.32)),
        Ausstattung(id: "hand-kescher", platz: .hand, name: "Kescher", symbol: "circle.dashed", preis: 55,
                    farbwert: (0.86, 0.88, 0.84)),
        Ausstattung(id: "hand-notizbuch", platz: .hand, name: "Notizbuch", symbol: "book.closed.fill", preis: 30,
                    farbwert: (0.62, 0.42, 0.30)),

        // Hintergrund
        Ausstattung(id: "grund-wiese", platz: .hintergrund, name: "Wiese", symbol: "sun.max.fill", preis: 0,
                    farbwert: (0.62, 0.84, 0.48)),
        Ausstattung(id: "grund-wald", platz: .hintergrund, name: "Wald", symbol: "tree.fill", preis: 20,
                    farbwert: (0.24, 0.52, 0.32)),
        Ausstattung(id: "grund-teich", platz: .hintergrund, name: "Teich", symbol: "drop.fill", preis: 35,
                    farbwert: (0.28, 0.66, 0.78)),
        Ausstattung(id: "grund-nacht", platz: .hintergrund, name: "Nacht", symbol: "moon.stars.fill", preis: 50,
                    farbwert: (0.14, 0.16, 0.32)),
        Ausstattung(id: "grund-winter", platz: .hintergrund, name: "Winter", symbol: "snowflake", preis: 45,
                    farbwert: (0.82, 0.88, 0.94)),
    ]

    static func nach(_ id: String?) -> Ausstattung? {
        guard let id else { return nil }
        return alle.first { $0.id == id }
    }

    static func alle(_ platz: Platz) -> [Ausstattung] { alle.filter { $0.platz == platz } }

    /// Was man ohne Kauf trägt.
    static func standard(_ platz: Platz) -> String {
        switch platz {
        case .kopf: return "kopf-keiner"
        case .koerper: return "koerper-shirt"
        case .hand: return "hand-keine"
        case .hintergrund: return "grund-wiese"
        }
    }
}

/// Zeichnet den Avatar aus Formen. Bewusst einfach gehalten.
struct AvatarAnsicht: View {
    let kopf: String
    let koerper: String
    let hand: String
    let hintergrund: String
    var groesse: CGFloat = 120

    private var hutFarbe: Color? {
        let a = Ausstattung.nach(kopf)
        return (a == nil || a!.id == "kopf-keiner") ? nil : a!.farbe
    }
    private var kleidung: Color { Ausstattung.nach(koerper)?.farbe ?? .blue }
    private var grund: Color { Ausstattung.nach(hintergrund)?.farbe ?? .green }
    private var werkzeug: Ausstattung? {
        let a = Ausstattung.nach(hand)
        return (a == nil || a!.id == "hand-keine") ? nil : a
    }

    var body: some View {
        ZStack {
            // Hintergrund
            Circle()
                .fill(LinearGradient(colors: [grund.opacity(0.95), grund.opacity(0.6)],
                                     startPoint: .top, endPoint: .bottom))
            if let symbol = Ausstattung.nach(hintergrund)?.symbol, hintergrund != "grund-wiese" {
                Image(systemName: symbol)
                    .font(.system(size: groesse * 0.22))
                    .foregroundStyle(.white.opacity(0.35))
                    .offset(x: groesse * 0.26, y: -groesse * 0.28)
            }

            // Körper
            VStack(spacing: 0) {
                Spacer()
                RoundedRectangle(cornerRadius: groesse * 0.1)
                    .fill(kleidung)
                    .frame(width: groesse * 0.44, height: groesse * 0.34)
            }
            .padding(.bottom, groesse * 0.08)

            // Kopf
            VStack(spacing: 0) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color(red: 0.92, green: 0.78, blue: 0.64))
                        .frame(width: groesse * 0.27, height: groesse * 0.27)
                    if let hutFarbe {
                        VStack(spacing: 0) {
                            Capsule()
                                .fill(hutFarbe)
                                .frame(width: groesse * 0.30, height: groesse * 0.09)
                            Spacer()
                        }
                        .frame(height: groesse * 0.27)
                        .offset(y: -groesse * 0.055)
                    }
                }
                .frame(height: groesse * 0.3)
                Spacer().frame(height: groesse * 0.36)
            }

            // Ausrüstung in der Hand
            if let werkzeug {
                Image(systemName: werkzeug.symbol)
                    .font(.system(size: groesse * 0.16, weight: .semibold))
                    .foregroundStyle(werkzeug.farbe)
                    .padding(groesse * 0.035)
                    .background(Circle().fill(.white.opacity(0.75)))
                    .offset(x: groesse * 0.22, y: groesse * 0.14)
            }
        }
        .frame(width: groesse, height: groesse)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: groesse * 0.02))
    }

    init(spieler: Spieler?, groesse: CGFloat = 120) {
        kopf = spieler?.avatarKopf ?? Ausstattung.standard(.kopf)
        koerper = spieler?.avatarKoerper ?? Ausstattung.standard(.koerper)
        hand = spieler?.avatarHand ?? Ausstattung.standard(.hand)
        hintergrund = spieler?.avatarHintergrund ?? Ausstattung.standard(.hintergrund)
        self.groesse = groesse
    }
}
