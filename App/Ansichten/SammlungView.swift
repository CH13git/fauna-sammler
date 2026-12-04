import SwiftUI
import SwiftData

struct SammlungView: View {
    @Environment(\.modelContext) private var kontext
    @Query(sort: \Sichtung.eventDate, order: .reverse) private var sichtungen: [Sichtung]
    @State private var neueSichtung = false
    @State private var zuLoeschen: Sichtung?

    var body: some View {
        NavigationStack {
            Group {
                if sichtungen.isEmpty {
                    ContentUnavailableView {
                        Label("Noch keine Tiere", systemImage: "pawprint")
                    } description: {
                        Text("Fotografiere dein erstes Tier. Die App schlägt vor, was es ist, und speichert Ort und Zeit.")
                    } actions: {
                        Button("Erstes Tier fotografieren") { neueSichtung = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        ForEach(sichtungen) { s in
                            NavigationLink {
                                SichtungDetailView(sichtung: s)
                            } label: {
                                SichtungZeile(sichtung: s)
                            }
                        }
                        .onDelete { indizes in
                            zuLoeschen = indizes.first.map { sichtungen[$0] }
                        }
                    }
                }
            }
            .navigationTitle("Sammlung")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        ProfilView()
                    } label: {
                        Label("Profil", systemImage: "person.crop.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        neueSichtung = true
                    } label: {
                        Label("Neue Sichtung", systemImage: "camera.fill")
                    }
                }
            }
            .sheet(isPresented: $neueSichtung) {
                NeueSichtungView()
            }
            .confirmationDialog("Sichtung löschen?",
                                isPresented: Binding(get: { zuLoeschen != nil }, set: { if !$0 { zuLoeschen = nil } }),
                                titleVisibility: .visible) {
                Button("Löschen", role: .destructive) {
                    if let s = zuLoeschen {
                        FotoAblage.loesche(s.associatedMedia)
                        kontext.delete(s)
                    }
                    zuLoeschen = nil
                }
            } message: {
                Text("Foto und Daten dieser Sichtung werden entfernt. Die EP gehen verloren.")
            }
        }
    }
}

struct SichtungZeile: View {
    let sichtung: Sichtung

    var body: some View {
        HStack(spacing: 12) {
            FotoKachel(datei: sichtung.associatedMedia, groesse: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(sichtung.vernacularName).font(.headline)
                Text(sichtung.scientificName).font(.subheadline).italic().foregroundStyle(.secondary)
                Text("\(sichtung.rang.deutsch) · \(sichtung.eventDate.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if sichtung.identificationVerificationStatus == "verifiedByObserver" {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
            }
            if sichtung.istHaustierOderZoo {
                Image(systemName: "house").foregroundStyle(.secondary)
            } else {
                Text("+\(sichtung.erfahrungspunkte)")
                    .font(.caption.bold())
                    .foregroundStyle(.green)
            }
        }
    }
}

struct FotoKachel: View {
    let datei: String?
    let groesse: CGFloat
    @Environment(\.albumrahmen) private var rahmenKennung

    var body: some View {
        let r = Albumrahmen.stil(rahmenKennung)
        Group {
            if let bild = FotoAblage.vorschau(datei) {
                Image(uiImage: bild).resizable().scaledToFill()
            } else {
                Image(systemName: "pawprint.fill").foregroundStyle(.secondary)
            }
        }
        .frame(width: groesse, height: groesse)
        .background(r.hintergrund)
        .clipShape(RoundedRectangle(cornerRadius: r.ecken))
        .overlay(
            RoundedRectangle(cornerRadius: r.ecken)
                .strokeBorder(r.rand, lineWidth: r.breite)
        )
    }
}
