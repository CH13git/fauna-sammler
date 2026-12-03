# Fauna-Sammler

Hobby-iOS-App: echte heimische Tiere fotografieren, bestimmen lassen und sammeln. Jede Sichtung wird mit
Ort und Zeit im Darwin-Core-Format gespeichert, damit sie später an GBIF oder iNaturalist gehen kann.

Konzept (Spielregeln, Datenmodell, Technik): siehe Konzeptdokument im Claude-Projekt.

## Stand (Version 0.3)
- Foto aufnehmen oder aus der Mediathek übernehmen (importiert = halbe EP)
- Artbestimmung mit BioCLIP (offline) gegen die ~4000 in Deutschland häufigsten Tierarten (GBIF), Sicherheit je Stufe (Art, Gattung, Familie, Ordnung, Klasse)
- Apple Vision als Vorprüfung (Haustiere)
- Fragenschlüssel (Gliederfüßer, Insektenordnungen, Käfer, Schmetterlinge, Amphibien) mit +50 % EP, danach Artauswahl aus BioCLIP innerhalb der Gruppe; auch nachträglich in der Detailansicht
- Abzeichen im Profil
- Name selbst eingeben oder korrigieren
- Sammlung, Detailansicht mit Darwin-Core-Daten, Karte mit allen Sichtungen
- Erfahrungspunkte und Level nach den Spielregeln aus dem Konzept

Als Nächstes: Kämpfe.

## Bauen und installieren
Ohne Mac: siehe [INSTALL_WINDOWS.md](INSTALL_WINDOWS.md).

## Aufbau
| Ordner | Inhalt |
| --- | --- |
| `App/Modell` | `Sichtung` (Darwin Core), `Taxon`, `Spielregeln` |
| `App/Erkennung` | Fotoerkennung (Apple Vision) und Übersetzung in Taxa |
| `App/Dienste` | Standort, Fotoablage |
| `App/Ansichten` | Oberfläche (SwiftUI) |
| `project.yml` | XcodeGen-Projekt, wird auf dem GitHub-Runner zu einem Xcode-Projekt |
| `.github/workflows/build-ipa.yml` | baut die unsignierte .ipa |

## BioCLIP
Der Workflow `bioclip` (Linux) lädt BioCLIP, holt die Artenliste von GBIF, berechnet die Art-Vektoren,
wandelt das Bildmodell in Core ML um und legt alles im Release `bioclip-v1` ab. `build-ipa` holt es von dort.
Skript: `werkzeuge/bioclip_vorbereiten.py`.
