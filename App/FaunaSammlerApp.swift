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
        .modelContainer(for: [Sichtung.self, Bonus.self, Spieler.self, Erinnerung.self, Revierbau.self, Erhebungslauf.self, Individuum.self])
    }
}

struct ContentView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var spielerAlle: [Spieler]

    @State private var einstiegOffen = false
    @State private var ersteSichtung = false

    var body: some View {
        let sp = spielerAlle.first
        TabView {
            LagerView()
                .tabItem { Label("Lager", systemImage: "tent.fill") }
            SammelheftView()
                .tabItem { Label("Sammelheft", systemImage: "square.grid.3x3.fill") }
            KarteView()
                .tabItem { Label("Karte", systemImage: "map") }
            EntdeckenView()
                .tabItem { Label("Entdecken", systemImage: "sparkle.magnifyingglass") }
            KampfView()
                .tabItem { Label("Kämpfe", systemImage: "bolt.shield") }
        }
        .tint(.green)
        .environment(\.albumrahmen, sp?.albumrahmen ?? "schlicht")
        .fullScreenCover(isPresented: $einstiegOffen) {
            EinstiegView { jetztFotografieren in
                spielerAlle.first?.einstiegGesehen = true
                try? kontext.save()
                einstiegOffen = false
                if jetztFotografieren { ersteSichtung = true }
            }
        }
        .sheet(isPresented: $ersteSichtung) {
            NeueSichtungView()
        }
        .task {
            let spieler = spielerAlle.first ?? Spieler.laden(kontext)
            Klang.uebernehme(spieler)
            if !spieler.einstiegGesehen { einstiegOffen = true }
        }
    }
}
