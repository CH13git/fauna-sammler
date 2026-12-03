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
        .modelContainer(for: Sichtung.self)
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            SammlungView()
                .tabItem { Label("Sammlung", systemImage: "square.grid.2x2") }
            KarteView()
                .tabItem { Label("Karte", systemImage: "map") }
            ProfilView()
                .tabItem { Label("Profil", systemImage: "person.crop.circle") }
        }
        .tint(.green)
    }
}
