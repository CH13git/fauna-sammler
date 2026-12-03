# Fauna-Sammler auf das iPhone bringen (Windows-PC, kostenlose Apple-ID)

Das geht genau wie bei deiner CFU-App mit Sideloadly. Die App muss **alle 7 Tage neu signiert** werden
(etwa eine Minute am PC). Deine Sichtungen bleiben dabei erhalten, solange du die App nicht löschst.

## A. Die .ipa herunterladen
1. Im Repository `fauna-sammler` auf GitHub: Reiter **Actions** → Workflow **build-ipa**.
2. Den neuesten grünen Lauf öffnen (oder **Run workflow** klicken und etwa 5 bis 10 Minuten warten).
3. Unten unter **Artifacts** auf **FaunaSammler-unsigned-ipa** klicken, die ZIP entpacken.
   Darin liegt `FaunaSammler-0.x-unsigned.ipa`.

## B. Installieren mit Sideloadly
1. iPhone per Kabel an den PC, Sideloadly starten, iPhone oben auswählen.
2. Die .ipa ins Fenster ziehen, Apple-ID eingeben, **Start**.
3. Auf dem iPhone: Einstellungen → Allgemein → VPN & Geräteverwaltung → deine Apple-ID → **Vertrauen**.
4. Entwicklermodus muss an sein (Einstellungen → Datenschutz & Sicherheit → Entwicklermodus). Bei deiner
   CFU-App hast du das schon eingeschaltet.

Hinweis: Mit einer kostenlosen Apple-ID dürfen höchstens 3 selbst installierte Apps gleichzeitig aktiv sein.
CFU-App und Fauna-Sammler zusammen passen also.

## C. Beim ersten Start
- **Standort erlauben** („Beim Verwenden der App“), sonst landen Sichtungen nicht auf der Karte.
- **Kamera erlauben**, wenn die App fragt.

## Update auf eine neue Version
Neue .ipa wie in A holen und wie in B installieren. Die gleiche App wird ersetzt, die Daten bleiben.
