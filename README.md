# Fauna-Sammler

Hobby-iOS-App: echte heimische Tiere fotografieren, bestimmen lassen und sammeln. Jede Sichtung wird mit
Ort und Zeit im Darwin-Core-Format gespeichert, damit sie später an GBIF oder iNaturalist gehen kann.

Konzept (Spielregeln, Datenmodell, Technik): siehe Konzeptdokument im Claude-Projekt.

## Stand (Version 0.1)
- Foto aufnehmen oder aus der Mediathek übernehmen (importiert = halbe EP)
- Erkennung mit Apple Vision (offline, meist nur Tiergruppen) und Übersetzung in Systematik
- Name selbst eingeben oder korrigieren
- Sammlung, Detailansicht mit Darwin-Core-Daten, Karte mit allen Sichtungen
- Erfahrungspunkte und Level nach den Spielregeln aus dem Konzept

Als Nächstes: BioCLIP für Artbestimmung, Namensliste deutscher Tierarten (GBIF), Fragenschlüssel, Kämpfe.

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
