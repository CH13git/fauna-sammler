import SwiftUI

/// Der in der Werkstatt gekaufte Albumrahmen. Reine Optik, überall im Album gleich.
struct Albumrahmen {
    let rand: Color
    let breite: CGFloat
    let hintergrund: Color
    let ecken: CGFloat

    static func stil(_ id: String) -> Albumrahmen {
        switch id {
        case "rahmen-holz":
            return Albumrahmen(rand: Color(red: 0.45, green: 0.30, blue: 0.16), breite: 3,
                               hintergrund: Color(red: 0.96, green: 0.90, blue: 0.80), ecken: 8)
        case "rahmen-messing":
            return Albumrahmen(rand: Color(red: 0.72, green: 0.58, blue: 0.24), breite: 2.5,
                               hintergrund: Color(red: 0.14, green: 0.13, blue: 0.11), ecken: 4)
        case "rahmen-herbar":
            return Albumrahmen(rand: Color(red: 0.80, green: 0.74, blue: 0.58), breite: 1.5,
                               hintergrund: Color(red: 0.97, green: 0.95, blue: 0.86), ecken: 2)
        default:
            return Albumrahmen(rand: .clear, breite: 0, hintergrund: Color.secondary.opacity(0.15), ecken: 8)
        }
    }
}

private struct AlbumrahmenSchluessel: EnvironmentKey {
    static let defaultValue = "schlicht"
}

extension EnvironmentValues {
    /// Kennung des gewählten Albumrahmens (siehe `WerkstattWare`).
    var albumrahmen: String {
        get { self[AlbumrahmenSchluessel.self] }
        set { self[AlbumrahmenSchluessel.self] = newValue }
    }
}
