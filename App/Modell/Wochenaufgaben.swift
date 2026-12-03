import Foundation

/// Drei Aufgaben pro Kalenderwoche, für alle gleich ausgewürfelt aus der Wochennummer.
struct Wochenaufgabe: Identifiable {
    let id: String          // z. B. "woche-2026-49-0"
    let titel: String
    let symbol: String
    let ziel: Int
    let ep: Int
    let zaehle: ([Sichtung]) -> Int
}

enum Wochenaufgaben {
    static func wochenkennung(_ datum: Date = Date()) -> (jahr: Int, woche: Int) {
        let cal = Calendar(identifier: .iso8601)
        let k = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: datum)
        return (k.yearForWeekOfYear ?? 0, k.weekOfYear ?? 0)
    }

    static func wochenbeginn(_ datum: Date = Date()) -> Date {
        Calendar(identifier: .iso8601).dateInterval(of: .weekOfYear, for: datum)?.start ?? datum
    }

    private static func arten(_ s: [Sichtung], _ passt: (Sichtung) -> Bool) -> Int {
        Set(s.filter { $0.rang == .art && passt($0) }.map(\.scientificName)).count
    }

    /// Alle möglichen Aufgaben (ohne Kennung); die Woche wählt drei davon aus.
    private static let vorlagen: [(String, String, Int, Int, ([Sichtung]) -> Int)] = [
        ("Finde 3 verschiedene Käferarten", "ladybug.fill", 3, 120, { Wochenaufgaben.arten($0) { $0.ordnung == "Coleoptera" } }),
        ("Finde 3 verschiedene Vogelarten", "bird.fill", 3, 100, { Wochenaufgaben.arten($0) { $0.klasse == "Aves" } }),
        ("Finde 2 Schmetterlingsarten", "leaf.fill", 2, 120, { Wochenaufgaben.arten($0) { $0.ordnung == "Lepidoptera" } }),
        ("Finde eine Spinne oder einen Weberknecht", "circle.hexagongrid.fill", 1, 80, { s in s.filter { $0.klasse == "Arachnida" }.count }),
        ("Fotografiere 5 verschiedene Arten", "camera.fill", 5, 150, { Wochenaufgaben.arten($0) { _ in true } }),
        ("Bestimme 2 Tiere mit dem Fragenschlüssel", "questionmark.bubble.fill", 2, 120,
         { s in s.filter { $0.identificationRemarks.contains("Fragenschlüssel") }.count }),
        ("Finde eine Art mit mindestens 3 Sternen", "star.fill", 1, 150,
         { s in s.filter { (ArtenKatalog.geteilt.eintrag(fuer: $0.scientificName)?.sterne ?? 0) >= 3 }.count }),
        ("Finde ein Tier in einer anderen Entwicklungsstufe (Ei, Larve, Puppe …)", "arrow.triangle.2.circlepath", 1, 120,
         { s in s.filter { ($0.lifeStage ?? "adult") != "adult" }.count }),
        ("Finde 2 Arten, die gerade Saison haben", "sun.max.fill", 2, 100,
         { Wochenaufgaben.arten($0) { ArtenKatalog.geteilt.eintrag(fuer: $0.scientificName)?.hatSaison() ?? false } }),
        ("Markiere eine Sichtung nach Expertenprüfung als sicher", "checkmark.seal.fill", 1, 60,
         { s in s.filter { $0.identificationVerificationStatus == "verifiedByObserver" }.count }),
        ("Finde ein Säugetier", "pawprint.fill", 1, 100, { s in s.filter { $0.klasse == "Mammalia" }.count }),
        ("Finde eine Amphibie", "drop.fill", 1, 120, { s in s.filter { $0.klasse == "Amphibia" }.count }),
    ]

    static func aktuelle(_ datum: Date = Date()) -> [Wochenaufgabe] {
        let (jahr, woche) = wochenkennung(datum)
        var zufall = jahr * 100 + woche
        var frei = Array(vorlagen.indices)
        var gewaehlt: [Int] = []
        for _ in 0..<3 where !frei.isEmpty {
            zufall = (zufall &* 1103515245 &+ 12345) & 0x7fffffff
            gewaehlt.append(frei.remove(at: zufall % frei.count))
        }
        return gewaehlt.enumerated().map { nr, i in
            let v = vorlagen[i]
            return Wochenaufgabe(id: "woche-\(jahr)-\(woche)-\(nr)", titel: v.0, symbol: v.1, ziel: v.2, ep: v.3, zaehle: v.4)
        }
    }
}
