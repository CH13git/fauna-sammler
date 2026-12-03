import SwiftUI
import SwiftData

@main
struct FaunaSammlerApp: App {
    @StateObject private var standort = Standort()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(standort)
                .onAppear { standort.start() }
        }
        .modelContainer(for: [Sichtung.self, Bonus.self])
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            SammlungView()
                .tabItem { Label("Sammlung", systemImage: "square.grid.2x2") }
            LexikonView()
                .tabItem { Label("Lexikon", systemImage: "book.closed") }
            KarteView()
                .tabItem { Label("Karte", systemImage: "map") }
            EntdeckenView()
                .tabItem { Label("Entdecken", systemImage: "sparkle.magnifyingglass") }
            ProfilView()
                .tabItem { Label("Profil", systemImage: "person.crop.circle") }
        }
        .tint(.green)
    }
}
