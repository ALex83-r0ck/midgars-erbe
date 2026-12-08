# Midgards Erbe

Ein nordisches Idle-Aufbauspiel für Windows und Android, gebaut mit **Godot 4.7**.
Die letzte Flotte eines verratenen Clans landet auf einer Nebelinsel. Geschwächte Götter sitzen als Gäste in deiner Halle. Bau eine Siedlung, erkunde die Insel und erstarke durch Glauben und Opfer, bis Ragnarök die Welt neu beginnen lässt.

> Stand: **erstes spielbares Stück**. Spielbar ist die Herkunft Fischer/in: Njörd treibt in deinem Netz und gibt dir Aufgaben, und nach vier Kapiteln mit Entscheidungen wirst du Jarl. Bis dahin baut der alte Jarl das Dorf selbst.
> Als Jarl bildest du Krieger aus (Kriegerhalle), gehst mit dem Langschiff auf Raubzug (Bootshaus) und verteidigst die Insel gegen Ulfrs Angriffe (Wachturm). Angriffe kosten Vorräte und Leute, aber nie Gebäude.
> Die Grafik besteht noch aus Platzhaltern. Die anderen Herkünfte, Schlachten zum Zuschauen und die Seekarte folgen.
> Die Geschichte steht in `data/saga/<herkunft>.json` und lässt sich ohne Code bearbeiten. Die Namen Hrafn, Ulfr und Nebelholm sind Platzhalter.

## Starten (Windows)

1. **Godot holen:** Auf https://godotengine.org/download die Windows-Version **Godot Engine 4.7** laden (nicht „.NET“). Das ist eine ZIP-Datei. Entpacke sie, zum Beispiel nach `C:\Godot`. Godot muss nicht installiert werden: Die `.exe` darin ist das Programm.
2. **Projekt holen:** Auf der GitHub-Seite dieses Repos auf den grünen Knopf **Code** und dann **Download ZIP** klicken. Die ZIP entpacken, zum Beispiel nach `C:\Spiele\midgards-erbe`. Alternativ mit [GitHub Desktop](https://desktop.github.com) klonen; dann holt **Fetch/Pull** später jede neue Version mit einem Klick.
3. **In Godot öffnen:** Die Godot-`.exe` starten. In der Projektliste auf **Importieren** klicken, im entpackten Ordner die Datei `project.godot` auswählen und dann **Importieren & Bearbeiten** wählen. Beim ersten Mal dauert das etwas, weil Godot alles einliest.
4. **Spielen:** Oben rechts auf das ▶-Dreieck klicken oder **F5** drücken.

Den Spielstand löschen (neu anfangen): In Godot **Projekt → Benutzerdatenordner öffnen** und dort `spielstand.json` löschen.

### Testtasten

Nur beim Start aus dem Godot-Editor, im fertigen Spiel sind sie aus:

| Taste | Wirkung |
|---|---|
| F1 | +500 von allen Vorräten |
| F2 | 2 Minuten vorspulen |
| F3 | sofort Jarl werden (Saga überspringen) |
| F4 | Ulfr greift in Kürze an |

## Steuerung

| | Maus | Touch |
|---|---|---|
| Karte verschieben | linke Taste ziehen | ein Finger ziehen |
| Drehen und Neigen | rechte Taste ziehen | zwei Finger drehen |
| Zoomen | Mausrad | zwei Finger auseinander/zusammen |
| Feld wählen oder bauen | Klick | kurz tippen |

Unten das Baumenü wählen. Goldene Felder zeigen, wo gebaut werden kann, und die Zahl zeigt den Mehrertrag.

## Aufbau

```
data/              Inhalte als JSON: Gebäude, Götter, Herkünfte (ohne Code änderbar)
scripts/core/      Spiellogik ohne Grafik: Raster, Inselgenerator, Wirtschaft, Spielstand
  game.gd          Autoload "Game": Zeit, Speichern, Offline-Fortschritt (max. 12 h)
scripts/world/     3D-Darstellung: Insel, Kamera, Gebäude
scripts/ui/        Oberfläche (im Code gebaut)
scenes/main.tscn   Hauptszene
assets/buildings/  Hier kommen echte 3D-Modelle hin (siehe unten)
tests/             Automatische Tests der Spiellogik
prototype-web/     Der frühere Browser-Prototyp (wird von Godot ignoriert)
```

Die Logik in `scripts/core/` kennt keine Grafik. So lässt sie sich ohne Bildschirm testen, und die Darstellung kann komplett ausgetauscht werden.

## Stilprobe

`scenes/style_sample.tscn` zeigt Langhaus, Langschiff und Bewohner aus der Nähe. In Godot die Szene öffnen und **F6** drücken. Mit gedrückter Maustaste drehen, mit dem Mausrad zoomen.

Diese Modelle entstehen im Code aus Kurven und Profilen (`scripts/art/`), die Oberflächen aus Shadern (`shaders/`). Es gibt also keine Bilddateien, und sie lassen sich mit Parametern verändern.

## Echte Modelle einbauen

Lege ein Modell als `assets/buildings/<typ>.glb` ab, zum Beispiel `hall.glb` oder `long.glb`. Es ersetzt dann automatisch den Platzhalter.
Die Typen heißen: `long`, `hut`, `farm`, `fish`, `wood`, `quarry`, `temple`, `hall`.
Ein Feld ist 1 × 1 Einheit groß, und der Ursprung des Modells sollte in der Mitte am Boden liegen.

## Tests

```bash
godot --headless --path . --import
godot --headless --path . -s tests/run_tests.gd
```

## Android

In Godot: **Editor → Export-Vorlagen verwalten** (installieren), dann **Projekt → Exportieren → Android**.
Dafür brauchst du das Android SDK und ein JDK 17 (in den Editoreinstellungen unter *Export → Android* eintragen).
Für Windows reicht die Export-Vorlage.
