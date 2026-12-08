# Midgards Erbe

Ein nordisches Idle-Aufbauspiel für Windows und Android, gebaut mit **Godot 4.7**.
Die letzte Flotte eines verratenen Clans landet auf einer Nebelinsel. Geschwächte Götter sitzen als Gäste in deiner Halle. Bau eine Siedlung, erkunde die Insel und erstarke durch Glauben und Opfer, bis Ragnarök die Welt neu beginnen lässt.

> Stand: **erstes spielbares Stück**. Spielbar ist die Herkunft Fischer/in: Njörd treibt in deinem Netz und gibt dir Aufgaben, und nach vier Kapiteln mit Entscheidungen wirst du Jarl. Bis dahin baut der alte Jarl das Dorf selbst.
> Die Grafik besteht noch aus Platzhaltern. Die anderen Herkünfte, Raubzüge, Kämpfe und die Seekarte folgen.
> Die Geschichte steht in `data/saga/<herkunft>.json` und lässt sich ohne Code bearbeiten. Die Namen Hrafn, Ulfr und Nebelholm sind Platzhalter.

## Starten

1. [Godot 4.7](https://godotengine.org/download) herunterladen (Standard-Version, nicht .NET).
2. In Godot **Importieren** wählen, dann `project.godot` aus diesem Ordner öffnen.
3. Mit **F5** starten.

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
