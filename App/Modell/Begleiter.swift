import Foundation
import SwiftUI
import SwiftData

/// Der Begleiter ist ein Tier, das mitkommt und kommentiert. Begleiten darf nur eine Art, die
/// man selbst dreimal gefunden hat, deshalb ist das Freischalten etwas Besonderes. Der Begleiter
/// verändert keine Zahlen im Spiel, er redet und gibt Tipps.
struct Begleiter: Identifiable {
    /// Wissenschaftlicher Name, gleichzeitig die Kennung.
    let id: String
    let name: String
    let charakter: String
    let symbol: String
    let willkommen: String
    let lager: [String]
    let fund: [String]
    let nacht: [String]
    let sieg: [String]
    let niederlage: [String]

    /// So oft muss man die Art gefunden haben, bevor sie mitkommt.
    static let braucht = 3

    enum Anlass { case lager, fund, nacht, sieg, niederlage }

    func spruch(_ anlass: Anlass) -> String {
        let liste: [String]
        switch anlass {
        case .lager: liste = lager
        case .fund: liste = fund
        case .nacht: liste = nacht.isEmpty ? lager : nacht
        case .sieg: liste = sieg
        case .niederlage: liste = niederlage
        }
        return liste.randomElement() ?? willkommen
    }

    var eintrag: ArtEintrag? { ArtenKatalog.geteilt.eintrag(fuer: id) }

    static func nach(_ id: String) -> Begleiter? { alle.first { $0.id == id } }

    /// Wie oft man diese Art schon gefunden hat (ohne Haus- und Zootiere).
    static func funde(_ sichtungen: [Sichtung], art: String) -> Int {
        sichtungen.filter { !$0.istHaustierOderZoo && $0.scientificName == art }.count
    }

    /// Alle Begleiter, die das Lexikon kennt. Reptilien erscheinen, sobald sie im Katalog sind.
    static func moeglich() -> [Begleiter] {
        alle.filter { ArtenKatalog.geteilt.eintrag(fuer: $0.id) != nil }
    }

    /// Begleiter, die man sich schon verdient hat.
    static func frei(_ sichtungen: [Sichtung]) -> [Begleiter] {
        moeglich().filter { funde(sichtungen, art: $0.id) >= braucht }
    }

    static let alle: [Begleiter] = [
        Begleiter(id: "Corvus corone", name: "Rabenkrähe", charakter: "Frech, klug und immer eine Spur zu direkt.",
                  symbol: "bird.fill",
                  willkommen: "Also gut, ich komme mit. Nicht weil ich dich mag, sondern weil es bei dir interessant ist.",
                  lager: ["Wir könnten jetzt rausgehen. Oder hier sitzen und älter werden.",
                          "Ich habe mir deine Karten angesehen. Da fehlt noch eine Menge.",
                          "Wenn du etwas Glänzendes findest, sag es mir zuerst."],
                  fund: ["Nicht schlecht. Für einen Menschen.", "Gut. Das nächste ist schwieriger, versprochen.",
                         "Das notiere ich mir. Also, du notierst. Ich schaue zu."],
                  nacht: ["Nachts gehöre ich eigentlich auf den Baum. Für dich mache ich eine Ausnahme."],
                  sieg: ["Natürlich gewonnen. Ich habe dich beraten."],
                  niederlage: ["Verloren. Aber immerhin schnell."]),
        Begleiter(id: "Garrulus glandarius", name: "Eichelhäher", charakter: "Die Alarmanlage des Waldes, laut und wachsam.",
                  symbol: "exclamationmark.bubble.fill",
                  willkommen: "Ich warne den ganzen Wald vor dir. Dann bist du wenigstens angekündigt.",
                  lager: ["Rätsch! Entschuldige, Gewohnheit.",
                          "Ich habe dieses Jahr vierhundert Eicheln versteckt und etwa die Hälfte wiedergefunden.",
                          "Vorsicht, hinter dir. War nichts. Aber sicher ist sicher."],
                  fund: ["Gesehen! Gemeldet! Eingetragen!", "Das sage ich allen weiter."],
                  nacht: ["Nachts bin ich still. Ganz still. Siehst du?"],
                  sieg: ["Ich habe die ganze Zeit geschrien, das hat geholfen."],
                  niederlage: ["Nächstes Mal warne ich früher."]),
        Begleiter(id: "Erithacus rubecula", name: "Rotkehlchen", charakter: "Zutraulich, neugierig und überraschend streitbar.",
                  symbol: "heart.circle.fill",
                  willkommen: "Du gräbst doch sowieso im Boden herum. Da bleibe ich lieber in der Nähe.",
                  lager: ["Wenn du etwas umdrehst, komme ich sofort.",
                          "Ich verteidige dieses Revier, falls du das wissen wolltest.",
                          "Du darfst mir ruhig näher kommen. Die anderen Vögel können das nicht."],
                  fund: ["Oh! Zeig mal! Zeig mal!", "Da war ein Wurm dabei, oder?"],
                  nacht: ["Ich singe auch unter der Straßenlaterne. Wusstest du das?"],
                  sieg: ["Klein, aber oho. Das gilt für uns beide."],
                  niederlage: ["Beim nächsten Mal mache ich mich größer."]),
        Begleiter(id: "Sciurus vulgaris", name: "Eichhörnchen", charakter: "Hektisch, hungrig und ständig am Verstecken.",
                  symbol: "leaf.circle.fill",
                  willkommen: "Ich habe gerade keine Zeit. Also gut, doch. Los!",
                  lager: ["Hast du Nüsse? Nein? Warum stehen wir dann hier?",
                          "Ich habe heute drei Verstecke angelegt und zwei vergessen.",
                          "Schnell, schnell, der Tag ist kurz!"],
                  fund: ["Mehr! Noch eins! Weiter!", "Gut gemacht, jetzt aber weiter."],
                  nacht: ["Nachts schlafe ich. Eigentlich. Wegen dir nicht."],
                  sieg: ["Schnelligkeit gewinnt. Immer."],
                  niederlage: ["Egal, ich habe noch ein Versteck."]),
        Begleiter(id: "Vulpes vulpes", name: "Rotfuchs", charakter: "Gelassen, abgeklärt und nie in Eile.",
                  symbol: "moon.circle.fill",
                  willkommen: "Ich beobachte dich schon eine Weile. Du bist in Ordnung.",
                  lager: ["Warten ist die halbe Jagd. Die andere Hälfte ist Zuhören.",
                          "In der Stadt lebt es sich leichter als im Wald. Sag es nicht weiter.",
                          "Geh langsamer. Dann siehst du mehr."],
                  fund: ["Siehst du, Geduld.", "Du lernst. Langsam, aber du lernst."],
                  nacht: ["Jetzt beginnt meine Zeit. Bleib leise."],
                  sieg: ["Ruhig geblieben, gewonnen."],
                  niederlage: ["Verloren ist nur ein anderes Wort für wieder hungrig."]),
        Begleiter(id: "Erinaceus europaeus", name: "Braunbrustigel", charakter: "Gemütlich, schnaufend und meistens müde.",
                  symbol: "circle.hexagongrid.fill",
                  willkommen: "Gut. Aber wir machen Pausen.",
                  lager: ["Unter der Hecke liegt Laub. Das ist mein Zuhause, nicht dein Abfall.",
                          "Ich schnaufe beim Laufen. Das ist normal.",
                          "Wenn du mich im Winter findest, lass mich schlafen."],
                  fund: ["Schön. Und jetzt etwas Ruhe.", "Mhm. Riecht gut."],
                  nacht: ["Jetzt bin ich wach. Endlich."],
                  sieg: ["Igelkugel, alles abgewehrt."],
                  niederlage: ["Ich rolle mich ein. Morgen wieder."]),
        Begleiter(id: "Turdus merula", name: "Amsel", charakter: "Singt gern, nimmt alles ein bisschen zu dramatisch.",
                  symbol: "music.note",
                  willkommen: "Ich begleite dich. Mit Gesang. Du kannst nichts dagegen tun.",
                  lager: ["Von der Dachantenne klingt es am besten.",
                          "Jeder Wurm ist ein kleines Drama.",
                          "Hörst du das? Das ist mein Revier, von vorn bis hinten."],
                  fund: ["Ein Fund! Ich besinge ihn später.", "Großartig. Wirklich großartig."],
                  nacht: ["Unter Laternen singe ich auch nachts. Die Stadt macht das mit uns."],
                  sieg: ["Triumph! Mit Zugabe!"],
                  niederlage: ["Tragisch. Aber dramaturgisch wertvoll."]),
        Begleiter(id: "Pica pica", name: "Elster", charakter: "Sammelt alles, vor allem was glänzt.",
                  symbol: "sparkles",
                  willkommen: "Du sammelst, ich sammle. Das passt.",
                  lager: ["Dass wir Schmuck klauen, ist übrigens ein Gerücht. Meistens.",
                          "Deine Glanzkarten gefallen mir sehr.",
                          "Ich kenne jeden Mülleimer im Umkreis."],
                  fund: ["Her damit! Also, ins Heft damit.", "Glänzt das? Nicht? Schade."],
                  nacht: ["Nachts sitzen wir in Gruppen. Ohne mich geht es nicht."],
                  sieg: ["Beute! Gewonnen ist auch Beute."],
                  niederlage: ["Nichts mitgenommen. Unerhört."]),
        Begleiter(id: "Pipistrellus pipistrellus", name: "Zwergfledermaus", charakter: "Flüstert, hört alles, wiegt so viel wie zwei Stück Zucker.",
                  symbol: "waveform",
                  willkommen: "Leise. Ich höre dich schon, bevor du etwas sagst.",
                  lager: ["Tagsüber hänge ich in einer Spalte. Weck mich nicht.",
                          "Ich rufe die ganze Zeit, du hörst es nur nicht.",
                          "In einer Nacht fange ich zweitausend Mücken. Bitte, keine Ursache."],
                  fund: ["Gehört, gesehen, gut.", "Ich hätte es früher gefunden. Mit Ultraschall."],
                  nacht: ["Jetzt. Genau jetzt ist unsere Zeit."],
                  sieg: ["Echoortung schlägt Muskeln."],
                  niederlage: ["Ich weiche aus. Nächstes Mal früher."]),
        Begleiter(id: "Rana temporaria", name: "Grasfrosch", charakter: "Feucht, freundlich und erstaunlich zuversichtlich.",
                  symbol: "drop.circle.fill",
                  willkommen: "Ich komme mit, solange es irgendwo Wasser gibt.",
                  lager: ["Im Februar wandere ich zum Tümpel. Da ist nichts zu machen.",
                          "Ein nasser Tag ist ein guter Tag.",
                          "Wenn du ein Kleingewässer anlegst, bin ich innerhalb eines Jahres da."],
                  fund: ["Quak. Das heißt: sehr gut.", "Schön feucht heute, schön erfolgreich."],
                  nacht: ["Nachts bin ich unterwegs. Pass auf die Straße auf."],
                  sieg: ["Ein Sprung, und vorbei."],
                  niederlage: ["Ich tauche weg. Das ist kein Verlieren, das ist Taktik."]),
        Begleiter(id: "Bombus terrestris", name: "Dunkle Erdhummel", charakter: "Brummt, arbeitet und friert fast nie.",
                  symbol: "camera.macro",
                  willkommen: "Ich fliege schon bei zwei Grad. Du brauchst eine Jacke.",
                  lager: ["Wildblumen. Pflanz Wildblumen. Das ist mein ganzer Rat.",
                          "Ich bin das erste, was im Frühjahr fliegt.",
                          "Brumm. Das war ein Gruß."],
                  fund: ["Fleißig. Das mag ich.", "Weiter so, der Sommer ist kurz."],
                  nacht: ["Nachts bleibe ich im Nest. Aber gut, für dich."],
                  sieg: ["Klein und zäh gewinnt."],
                  niederlage: ["Ich fliege weiter. Es gibt noch Blüten."]),
        Begleiter(id: "Strix aluco", name: "Waldkauz", charakter: "Weise, knapp, hört dein Herz schlagen.",
                  symbol: "eye.circle.fill",
                  willkommen: "Huuu. Das heißt ja.",
                  lager: ["Ich sitze und warte. Du solltest das üben.",
                          "Mein Ruf ist der aus jedem Gruselfilm. Tut mir leid.",
                          "Mäuse hören mich nicht kommen. Niemand hört mich kommen."],
                  fund: ["Gut beobachtet.", "Du siehst besser als letzte Woche."],
                  nacht: ["Endlich. Die Welt wird leise und ich werde groß."],
                  sieg: ["Lautlos. So gewinnt man."],
                  niederlage: ["Beobachte. Lerne. Komm wieder."]),
        Begleiter(id: "Lacerta agilis", name: "Zauneidechse", charakter: "Sonnenhungrig, blitzschnell, immer auf dem warmen Stein.",
                  symbol: "sun.max.circle.fill",
                  willkommen: "Nur wenn die Sonne scheint. Sonst bin ich nicht zu sprechen.",
                  lager: ["Erst aufwärmen, dann arbeiten.",
                          "Wenn mich etwas packt, lasse ich den Schwanz da. Er wächst nach.",
                          "Dieser Stein hier gehört mir."],
                  fund: ["Schnell gesehen. Fast so schnell wie ich.", "Gut. Und jetzt in die Sonne."],
                  nacht: ["Nachts? Nachts schlafe ich unter der Erde."],
                  sieg: ["Weggeflitzt, gewonnen."],
                  niederlage: ["Ich war zu kalt. Das zählt nicht."]),
    ]
}

/// Der Begleiter mit Sprechblase, für das Lager und den Ergebnis-Bildschirm.
struct BegleiterBlase: View {
    let begleiter: Begleiter
    let text: String
    var groesse: CGFloat = 74

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Group {
                if let e = begleiter.eintrag {
                    TierBild(taxon: e.taxon, groesse: groesse)
                } else {
                    Image(systemName: begleiter.symbol)
                        .font(.system(size: groesse * 0.45))
                        .frame(width: groesse, height: groesse)
                }
            }
            Text(text)
                .font(.footnote)
                .padding(.horizontal, 12).padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.primary.opacity(0.08))
                )
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Begleiter wählen: freigeschaltete Arten mit ihrem Charakter, gesperrte mit dem, was fehlt.
struct BegleiterView: View {
    @Environment(\.modelContext) private var kontext
    @Query private var sichtungen: [Sichtung]
    @Query private var spielerAlle: [Spieler]

    private var spieler: Spieler { spielerAlle.first ?? Spieler.laden(kontext) }

    var body: some View {
        let sp = spieler
        let wild = sichtungen.filter { !$0.istHaustierOderZoo }
        List {
            Section {
                if let b = Begleiter.nach(sp.begleiter) {
                    VStack(alignment: .leading, spacing: 10) {
                        BegleiterBlase(begleiter: b, text: b.spruch(.lager))
                        Button("Begleiter nach Hause schicken") {
                            sp.begleiter = ""
                            try? kontext.save()
                            Klang.tippen()
                        }
                        .font(.footnote)
                    }
                } else {
                    Text("Noch kein Begleiter unterwegs. Ein Tier kommt mit, wenn du es \(Begleiter.braucht)-mal gefunden hast.")
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("Der Begleiter redet und gibt Tipps. Auf Punkte, EP und Kämpfe hat er keinen Einfluss.")
            }

            ForEach(Begleiter.moeglich()) { b in
                let anzahl = Begleiter.funde(wild, art: b.id)
                let frei = anzahl >= Begleiter.braucht
                let aktiv = sp.begleiter == b.id
                Section {
                    HStack(alignment: .top, spacing: 12) {
                        Group {
                            if let e = b.eintrag, frei {
                                TierBild(taxon: e.taxon, groesse: 62)
                            } else {
                                Image(systemName: frei ? b.symbol : "lock.fill")
                                    .font(.title2)
                                    .frame(width: 62, height: 62)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(b.name).font(.headline).foregroundStyle(frei ? .primary : .secondary)
                            Text(b.charakter).font(.caption).foregroundStyle(.secondary)
                            if frei {
                                Text("„\(b.willkommen)“").font(.caption2).italic().foregroundStyle(.secondary)
                            } else {
                                Text("Noch \(Begleiter.braucht - anzahl) von \(Begleiter.braucht) Funden")
                                    .font(.caption2).foregroundStyle(.orange)
                            }
                        }
                        Spacer()
                        if aktiv {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        } else if frei {
                            Button("Mitnehmen") {
                                sp.begleiter = b.id
                                try? kontext.save()
                                Klang.spiele(.neueArt)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }
        }
        .navigationTitle("Mein Begleiter")
    }
}
