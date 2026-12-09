import SwiftUI
import SwiftData
import PhotosUI
import CoreLocation

/// Ablauf einer neuen Sichtung: Foto → Erkennung → Auswahl/Korrektur → Speichern mit EP.
struct NeueSichtungView: View {
    @Environment(\.dismiss) private var schliessen
    @Environment(\.modelContext) private var kontext
    @EnvironmentObject private var standort: Standort
    @Query private var bestehende: [Sichtung]
    @Query private var spielerAlle: [Spieler]
    @Query private var bauten: [Revierbau]
    @Query private var laeufe: [Erhebungslauf]
    @Query private var individuen: [Individuum]

    @State private var kameraOffen = false
    @State private var mediathekAuswahl: PhotosPickerItem?

    @State private var bild: UIImage?
    @State private var ausKamera = true
    @State private var zeit = Date()
    @State private var ort: CLLocation?

    @State private var erkennt = false
    @State private var ergebnis: ErkennungsErgebnis?
    @State private var gewaehlt: Vorschlag?

    @State private var eigeneEingabe = false
    @State private var eigenerName = ""
    @State private var eigenerWissName = ""
    @State private var eigenerRang: Rang = .art

    @State private var haustier = false
    @State private var anzahl = 1
    @State private var stadium: Lebensstadium = .erwachsen
    @State private var geschlecht = "unbekannt"
    /// Kennung des gewählten Einzeltiers, "neu" für ein neues, leer für keines.
    @State private var einzeltier = ""
    @State private var tierName = ""
    @State private var tierMerkmal = ""
    @State private var notiz = ""
    @State private var lebensraum = ""
    @State private var verhalten = ""
    @State private var wetter = ""

    @State private var abschluss: Abschluss?
    @State private var fotoBewertung: Fotobewertung.Ergebnis?

    @State private var schluesselOffen = false
    @State private var schluesselTaxon: Taxon?
    @State private var schluesselWeg = ""

    private var mitSchluessel: Bool { schluesselTaxon != nil && !eigeneEingabe }

    private var taxon: Taxon? {
        if eigeneEingabe {
            let wiss = eigenerWissName.trimmingCharacters(in: .whitespaces)
            let de = eigenerName.trimmingCharacters(in: .whitespaces)
            guard !wiss.isEmpty || !de.isEmpty else { return nil }
            // Eigene Eingabe: höhere Systematik bleibt leer, bis die Namensliste (GBIF) eingebaut ist.
            var t = Taxon(wissenschaftlich: "", deutsch: "", rang: eigenerRang)
            t.wissenschaftlich = wiss.isEmpty ? de : wiss
            t.deutsch = de.isEmpty ? wiss : de
            t.rang = eigenerRang
            if eigenerRang == .gattung { t.gattung = t.wissenschaftlich }
            if eigenerRang == .art { t.gattung = t.wissenschaftlich.split(separator: " ").first.map(String.init) ?? t.gattung }
            return t
        }
        return schluesselTaxon ?? gewaehlt?.taxon
    }

    private var vorschau: Spielregeln.Ergebnis? {
        guard let taxon else { return nil }
        return Spielregeln.berechne(taxon: taxon, ausKamera: ausKamera, haustier: haustier,
                                    zeit: zeit, ort: ort, bestehende: bestehende, mitSchluessel: mitSchluessel,
                                    stadium: stadium, sterne: katalogEintrag(taxon)?.sterne,
                                    fotoSterne: fotoBewertung?.sterne,
                                    revierBonus: revierBonus,
                                    neueVariante: neueVariante,
                                    stammgast: stammgast)
    }

    /// Varianten, die man bei dieser Art überhaupt angeben kann.
    private var variantenMoeglich: [Variante] {
        guard let t = taxon, let e = katalogEintrag(t) else { return [] }
        return Variante.fuer(e)
    }

    /// Welche Variante dieser Fund wäre, aus Entwicklungsstufe und Geschlecht.
    private var varianteJetzt: Variante? {
        guard let t = taxon, let e = katalogEintrag(t) else { return nil }
        let moeglich = Variante.fuer(e)
        if stadium != .erwachsen,
           let v = moeglich.first(where: { $0.id == "stadium-\(stadium.rawValue)" }) { return v }
        switch geschlecht {
        case "male": return moeglich.first { $0.id == "m" }
        case "female": return moeglich.first { $0.id == "w" }
        default: return moeglich.first { $0.id == "stadium-\(stadium.rawValue)" }
        }
    }

    /// Name der Variante, wenn sie neu im Heft wäre.
    private var neueVariante: String? {
        guard !haustier, let t = taxon, t.rang == .art, let v = varianteJetzt else { return nil }
        let hat = Variante.gesammelt(bestehende, art: t.wissenschaftlich)
        return hat.contains(v.id) ? nil : v.name
    }

    /// Bei dieser Art kann man Einzeltiere unterscheiden.
    private var einzeltierMoeglich: Bool {
        guard let t = taxon, t.rang == .art else { return false }
        return Einzeltier.moeglich(t.wissenschaftlich)
    }

    /// Schon bekannte Einzeltiere dieser Art.
    private var bekannteTiere: [Individuum] {
        guard let t = taxon else { return [] }
        return Einzeltier.bekannte(individuen, art: t.wissenschaftlich)
    }

    /// Wiedersehen mit einem bekannten Einzeltier: EP-Bonus und Name für die Begründung.
    private var stammgast: (ep: Int, name: String)? {
        guard !haustier, !einzeltier.isEmpty, einzeltier != "neu",
              let tier = individuen.first(where: { $0.kennung == einzeltier }) else { return nil }
        return (tier.stammgastEP, tier.name)
    }

    private var revierBonus: (anteil: Double, grund: String?) {
        Revierausbau.bonus(taxon: taxon, ort: ort, haustier: haustier, bauten: bauten)
    }

    var body: some View {
        NavigationStack {
            Form {
                fotoBereich
                if bild != nil {
                    erkennungsBereich
                    schluesselBereich
                    eigeneEingabeBereich
                    fotoBewertungBereich
                    fundBereich
                    einzeltierBereich
                    notizbuchBereich
                    if let v = vorschau {
                        Section("Erfahrungspunkte") {
                            ForEach(v.gruende, id: \.self) { Text($0).font(.footnote) }
                            Text("Gesamt: \(v.ep) EP").bold()
                        }
                    }
                }
            }
            .navigationTitle("Neue Sichtung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { schliessen() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") { speichern() }
                        .disabled(bild == nil || taxon == nil)
                }
            }
            .fullScreenCover(isPresented: $kameraOffen) {
                KameraAufnahme { neu in
                    kameraOffen = false
                    if let neu {
                        uebernehme(neu, ausKamera: true, zeit: Date(), ort: standort.letzterOrt)
                    }
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $schluesselOffen) {
                if let basis = gewaehlt?.taxon, let start = Schluessel.start(fuer: basis) {
                    SchluesselView(start: start, bild: bild) { t, weg in
                        schluesselTaxon = t
                        schluesselWeg = weg
                        eigeneEingabe = false
                    }
                }
            }
            .onChange(of: mediathekAuswahl) { _, neu in
                guard let neu else { return }
                Task {
                    guard let daten = try? await neu.loadTransferable(type: Data.self),
                          let b = UIImage(data: daten) else { return }
                    let meta = FotoAblage.metadaten(aus: daten)
                    uebernehme(b, ausKamera: false, zeit: meta.zeit ?? Date(), ort: meta.ort)
                }
            }
            .fullScreenCover(item: $abschluss) { a in
                ErgebnisView(abschluss: a) {
                    abschluss = nil
                    schliessen()
                }
            }
        }
    }

    // MARK: Bereiche

    private var fotoBereich: some View {
        Section {
            if let bild {
                Image(uiImage: bild)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 280)
                    .frame(maxWidth: .infinity)
                    .listRowInsets(EdgeInsets())
            }
            Button {
                kameraOffen = true
            } label: {
                Label(bild == nil ? "Foto aufnehmen" : "Neues Foto aufnehmen", systemImage: "camera")
            }
            PhotosPicker(selection: $mediathekAuswahl, matching: .images) {
                Label("Foto aus der Mediathek (halbe EP)", systemImage: "photo.on.rectangle")
            }
        } footer: {
            if bild != nil {
                if let ort {
                    Text("Standort: \(ort.coordinate.latitude, specifier: "%.5f"), \(ort.coordinate.longitude, specifier: "%.5f") (± \(Int(ort.horizontalAccuracy)) m)")
                } else {
                    Text(standort.erlaubt ? "Kein Standort gefunden." : "Standort nicht erlaubt: Einstellungen → Fauna-Sammler → Standort.")
                }
            }
        }
    }

    private var erkennungsBereich: some View {
        Section {
            if erkennt {
                HStack { ProgressView(); Text("Erkenne Tier …") }
            } else if let ergebnis {
                if ergebnis.vorschlaege.isEmpty {
                    Text("Kein Tier erkannt. Du kannst den Namen unten selbst eingeben.")
                        .foregroundStyle(.secondary)
                }
                ForEach(ergebnis.vorschlaege) { v in
                    Button {
                        gewaehlt = v
                        haustier = v.haustier
                        eigeneEingabe = false
                        schluesselTaxon = nil
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(v.taxon.deutsch).foregroundStyle(.primary)
                                Text("\(v.taxon.wissenschaftlich) · \(v.taxon.rang.deutsch)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(Int((v.sicherheit * 100).rounded())) %").foregroundStyle(.secondary)
                            if gewaehlt?.id == v.id && !eigeneEingabe && schluesselTaxon == nil {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            }
                        }
                    }
                }
                if !ergebnis.rohLabels.isEmpty {
                    DisclosureGroup("Was Apple Vision sieht") {
                        ForEach(ergebnis.rohLabels, id: \.0) { l in
                            LabeledContent(l.0, value: "\(Int((l.1 * 100).rounded())) %")
                                .font(.caption)
                        }
                    }
                }
            }
        } header: {
            Text("Vorschläge der Fotoerkennung")
        } footer: {
            if Erkennung.bioclipVerfuegbar {
                Text("BioCLIP vergleicht dein Foto mit den in Deutschland häufigsten Tierarten. Vorausgewählt ist die genaueste Stufe mit mindestens 70 % Sicherheit.")
            } else {
                Text("Ohne BioCLIP erkennt diese Version meist nur Tiergruppen.")
            }
        }
    }

    @ViewBuilder
    private var schluesselBereich: some View {
        if let basis = gewaehlt?.taxon, !haustier, basis.rang != .art, Schluessel.start(fuer: basis) != nil {
            Section {
                if let t = schluesselTaxon, !eigeneEingabe {
                    VStack(alignment: .leading, spacing: 2) {
                        Label("\(t.deutsch) (\(t.rang.deutsch))", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                        Text(t.wissenschaftlich).font(.caption).italic().foregroundStyle(.secondary)
                    }
                    Button("Nochmal mit Fragen bestimmen") { schluesselOffen = true }
                    Button("Fragen-Ergebnis verwerfen", role: .destructive) { schluesselTaxon = nil }
                } else {
                    Button {
                        schluesselOffen = true
                    } label: {
                        Label("Genauer bestimmen mit Fragen (+50 % EP)", systemImage: "questionmark.bubble.fill")
                    }
                }
            } header: {
                Text("Genauer bestimmen")
            } footer: {
                Text("Die Fotoerkennung ist nur bis \(basis.rang.deutsch) sicher. Mit ein paar Fragen zu Merkmalen kommst du weiter.")
            }
        }
    }

    private var eigeneEingabeBereich: some View {
        Section("Selbst bestimmen") {
            Toggle("Name selbst eingeben", isOn: $eigeneEingabe)
            if eigeneEingabe {
                TextField("Deutscher Name, z. B. Rotkehlchen", text: $eigenerName)
                TextField("Wissenschaftlich, z. B. Erithacus rubecula", text: $eigenerWissName)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Picker("Bestimmt bis", selection: $eigenerRang) {
                    ForEach(Rang.allCases.reversed()) { r in Text(r.deutsch).tag(r) }
                }
            }
        }
    }

    @ViewBuilder private var einzeltierBereich: some View {
        if einzeltierMoeglich, let t = taxon {
            Section {
                Picker("Einzeltier", selection: $einzeltier) {
                    Text("Nicht zugeordnet").tag("")
                    ForEach(bekannteTiere) { tier in
                        Text("\(tier.name) (\(tier.treffer)× gesehen)").tag(tier.kennung)
                    }
                    Text("Neues Einzeltier").tag("neu")
                }
                if einzeltier == "neu" {
                    TextField("Name, z. B. Narbe oder Dreibein", text: $tierName)
                    TextField("Erkennungsmerkmal", text: $tierMerkmal, axis: .vertical)
                } else if let g = stammgast {
                    Label("Wiedersehen mit \(g.name): +\(g.ep) EP", systemImage: "star.fill")
                        .font(.caption).foregroundStyle(.orange)
                }
            } header: {
                Text("Einzeltier")
            } footer: {
                Text(Einzeltier.hinweis(t.wissenschaftlich) ?? "")
            }
        }
    }

    private var fundBereich: some View {
        Section("Fund") {
            Stepper("Anzahl: \(anzahl)", value: $anzahl, in: 1...999)
            Picker("Entwicklungsstufe", selection: $stadium) {
                ForEach(Lebensstadium.allCases) { st in
                    Text(st.name(ordnung: taxon?.ordnung, klasse: taxon?.klasse)).tag(st)
                }
            }
            if !variantenMoeglich.filter({ $0.id == "m" }).isEmpty {
                Picker("Geschlecht", selection: $geschlecht) {
                    Text("unbekannt").tag("unbekannt")
                    Text("Männchen").tag("male")
                    Text("Weibchen").tag("female")
                }
                if let v = neueVariante {
                    Label("Neue Variante im Heft: \(v)", systemImage: "sparkles")
                        .font(.caption).foregroundStyle(.green)
                }
            }
            if let t = taxon, let e = katalogEintrag(t) {
                LabeledContent("Lexikon", value: "\(e.nummer) · \(String(repeating: "★", count: e.sterne))")
                if let g = e.gefaehrdung, g.warnt {
                    Label(g.text + " (IUCN). Bitte nicht stören!", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            }
            Toggle("Haus- oder Zootier", isOn: $haustier)
            TextField("Notiz (z. B. am Waldrand unter Totholz)", text: $notiz, axis: .vertical)
        }
    }

    @ViewBuilder
    private var fotoBewertungBereich: some View {
        if let b = fotoBewertung {
            Section {
                HStack(spacing: 10) {
                    Text(String(repeating: "★", count: b.sterne) + String(repeating: "☆", count: 3 - b.sterne))
                        .font(.title3).foregroundStyle(.orange)
                    Text(b.text).font(.footnote)
                }
            } header: {
                Text("Belegfoto")
            } footer: {
                Text("Bewertet werden Schärfe und wie groß das Tier im Bild ist. Beides zählt auch wissenschaftlich, weil nur daran Merkmale nachprüfbar sind. Zwei Sterne geben 10 % mehr EP, drei Sterne 25 %.")
            }
        }
    }

    /// Zusatzfelder, wenn das Feldnotizbuch in der Werkstatt gekauft ist.
    @ViewBuilder
    private var notizbuchBereich: some View {
        if spielerAlle.first?.hat("werkzeug-notizbuch") == true {
            Section {
                TextField("Lebensraum, z. B. Laubwald, Totholz", text: $lebensraum)
                TextField("Verhalten, z. B. sonnend, fressend", text: $verhalten)
                TextField("Wetter, z. B. 14 °C, bewölkt", text: $wetter)
            } header: {
                Text("Feldnotizbuch")
            } footer: {
                Text("Diese drei Angaben gehen als Darwin-Core-Felder habitat, behavior und eventRemarks mit in den Export.")
            }
        }
    }

    // MARK: Ablauf

    private func uebernehme(_ neu: UIImage, ausKamera: Bool, zeit: Date, ort: CLLocation?) {
        bild = neu
        self.ausKamera = ausKamera
        self.zeit = zeit
        self.ort = ort
        ergebnis = nil
        gewaehlt = nil
        schluesselTaxon = nil
        fotoBewertung = nil
        erkennt = true
        Task {
            fotoBewertung = await Fotobewertung.bewerte(neu)
        }
        Task {
            let e = await Erkennung.erkenne(neu)
            ergebnis = e
            gewaehlt = e.bester
            haustier = e.bester?.haustier ?? false
            erkennt = false
        }
    }

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }

    private func speichern() {
        guard let bild, let taxon else { return }
        let spieler = self.spieler
        // Dieselbe Rechnung wie in der Vorschau, damit nichts auseinanderläuft.
        guard let ep = vorschau else { return }
        let id = UUID().uuidString.lowercased()
        let datei = FotoAblage.speichere(bild, name: id)

        var weg: [String] = []
        if let g = gewaehlt, !eigeneEingabe {
            weg.append("Foto-KI: \(g.quelle), \(Int((g.sicherheit * 100).rounded())) %")
        } else {
            weg.append("Selbst bestimmt")
            if let g = gewaehlt { weg.append("Vorschlag war: \(g.taxon.wissenschaftlich)") }
        }
        if mitSchluessel { weg.append("Fragenschlüssel: \(schluesselWeg)") }
        if !ausKamera { weg.append("Foto importiert") }

        let s = Sichtung(taxon: taxon,
                         eventDate: zeit,
                         breite: ort?.coordinate.latitude,
                         laenge: ort?.coordinate.longitude,
                         genauigkeit: ort.map { $0.horizontalAccuracy },
                         bestimmungsweg: weg.joined(separator: "; "),
                         anzahl: anzahl,
                         foto: datei,
                         notiz: notiz,
                         erfahrungspunkte: ep.ep,
                         ausAppKamera: ausKamera,
                         istHaustierOderZoo: haustier,
                         occurrenceID: "urn:uuid:" + id)
        s.lifeStage = stadium.rawValue
        s.sex = geschlecht == "unbekannt" ? nil : geschlecht
        // Einzeltier anlegen oder wiedersehen.
        if einzeltierMoeglich {
            if einzeltier == "neu" {
                let name = tierName.trimmingCharacters(in: .whitespaces)
                let tier = Individuum(art: taxon.wissenschaftlich,
                                      deutsch: taxon.deutsch,
                                      name: name.isEmpty ? "Unbenannt" : name,
                                      merkmal: tierMerkmal.trimmingCharacters(in: .whitespaces),
                                      kachel: ort.map { Kachel($0.coordinate).kennung })
                kontext.insert(tier)
                s.organismID = tier.kennung
            } else if let tier = individuen.first(where: { $0.kennung == einzeltier }) {
                tier.treffer += 1
                tier.letzte = zeit
                s.organismID = tier.kennung
            }
        }
        // Läuft gerade eine Erhebung, gehört dieser Fund dazu.
        if let lauf = Erhebungslauf.laufend(laeufe) {
            s.eventID = lauf.kennung
            s.samplingProtocol = lauf.art?.protokoll
        }
        let leer = { (t: String) -> String? in
            let x = t.trimmingCharacters(in: .whitespaces)
            return x.isEmpty ? nil : x
        }
        s.habitat = leer(lebensraum)
        s.behavior = leer(verhalten)
        s.eventRemarks = leer(wetter)
        s.fotoSterne = fotoBewertung?.sterne
        kontext.insert(s)
        try? kontext.save()
        var gesamt = ep
        if let e = katalogEintrag(taxon), !haustier {
            let kette = Lebensstadium.kette(e)
            let gesammelt = Set((bestehende + [s]).filter { $0.scientificName == e.art }
                .map { $0.lifeStage ?? Lebensstadium.erwachsen.rawValue })
            let kennung = "kette-\(e.key)"
            let schonVergeben = ((try? kontext.fetchCount(FetchDescriptor<Bonus>(predicate: #Predicate { $0.kennung == kennung }))) ?? 0) > 0
            if kette.count >= 2, !schonVergeben, kette.allSatisfy({ gesammelt.contains($0.rawValue) }) {
                let b = Bonus(kennung: kennung, grund: "Entwicklungskette vollständig: \(e.name)", ep: Spielregeln.ketteBonus)
                kontext.insert(b)
                try? kontext.save()
                gesamt.ep += b.ep
                gesamt.gruende.append("Ganze Entwicklungskette gesammelt: +\(b.ep) EP")
                spieler.marken += Marken.fuerKette
            }
        }
        laendercode(fuer: s)

        // WildMark für Qualität, Fundstück als Beifang, Sondermoment mit Glück.
        var marken = Marken.fuer(rang: taxon.rang, mitSchluessel: mitSchluessel, haustier: haustier,
                                 fotoSterne: fotoBewertung?.sterne)
        spieler.marken += marken.anzahl

        let moment = Sondermoment.ziehe(s, eintrag: katalogEintrag(taxon))
        if let moment {
            s.sondermoment = moment.id
            gesamt.ep += moment.ep
            gesamt.gruende.append("\(moment.name): +\(moment.ep) EP")
            spieler.marken += moment.wildmark
            marken.anzahl += moment.wildmark
            marken.grund = [marken.grund, moment.name].compactMap { $0 }.joined(separator: ", ")
            spieler.merke("Sondermoment: \(moment.name) bei \(taxon.deutsch)")
        }

        var fund: Fundstueck?
        if !haustier, let f = Fundstueck.ziehe(vorhanden: spieler.fundstuecke) {
            fund = f
            spieler.fundstuecke.append(f.id)
        }

        let alleSichtungen = bestehende + [s]
        let epVorher = bestehende.reduce(0) { $0 + $1.erfahrungspunkte }
            + ((try? kontext.fetch(FetchDescriptor<Bonus>())) ?? []).reduce(0) { $0 + $1.ep }
        let belohnungen = Belohnungen.pruefe(kontext: kontext, sichtungen: alleSichtungen, spieler: spieler)
        let epNachher = epVorher + gesamt.ep + belohnungen.reduce(0) { $0 + $1.ep }

        let neueArt = taxon.rang == .art && !bestehende.contains {
            !$0.istHaustierOderZoo && $0.scientificName == taxon.wissenschaftlich
        } && !haustier
        if neueArt { spieler.merke("Neu im Album: \(taxon.deutsch)") }
        let stufeVorher = Spielregeln.level(fuer: epVorher)
        let stufeNachher = Spielregeln.level(fuer: epNachher)
        if stufeNachher > stufeVorher { spieler.merke("Level \(stufeNachher) erreicht") }
        try? kontext.save()

        abschluss = Abschluss(name: taxon.deutsch,
                              wissenschaftlich: taxon.wissenschaftlich,
                              rang: taxon.rang,
                              foto: datei,
                              neueArt: neueArt,
                              ep: gesamt.ep,
                              gruende: gesamt.gruende,
                              marken: marken.anzahl,
                              markenGrund: marken.grund,
                              fundstueck: fund,
                              sondermoment: moment,
                              fotoSterne: fotoBewertung?.sterne,
                              belohnungen: belohnungen,
                              artKey: katalogEintrag(taxon)?.key,
                              artAnzahl: alleSichtungen.filter { !$0.istHaustierOderZoo && $0.scientificName == taxon.wissenschaftlich }.count,
                              levelVorher: stufeVorher,
                              levelNachher: stufeNachher,
                              epGesamt: epNachher)
    }

    private func katalogEintrag(_ t: Taxon?) -> ArtEintrag? {
        guard let t, t.rang == .art else { return nil }
        return ArtenKatalog.geteilt.eintrag(fuer: t.wissenschaftlich)
    }

    /// Ermittelt den Ländercode (z. B. DE) aus dem Standort, sobald Netz da ist.
    private func laendercode(fuer s: Sichtung) {
        guard let ort else { return }
        Task {
            if let code = try? await CLGeocoder().reverseGeocodeLocation(ort).first?.isoCountryCode {
                s.countryCode = code
                try? kontext.save()
            }
        }
    }
}
