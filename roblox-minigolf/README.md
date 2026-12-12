# ⛳ Putt Party: Minigolf für Roblox

Ein Minigolf-Spiel für Roblox: alleine, mit Freunden (jeder gegen jeden) oder in Teams.
Die Lobby, alle Bahnen und die Oberfläche werden beim Start **per Code gebaut**. Du musst
nichts von Hand in Studio zusammenklicken.

## Was schon drin ist

- **Lobby (Clubhaus-Insel)** mit drei leuchtenden Spielfeldern:
  - 🟢 **Solo**: draufstellen und sofort losspielen
  - 🔵 **Jeder gegen Jeden**: alle, die auf dem Feld stehen, spielen nach 12 s Countdown zusammen
  - 🔴 **Teams**: *Team Kokos* gegen *Team Ananas*, ab 2 Spielern. Gewertet wird pro Bahn das beste Ergebnis im Team („Best Ball“).
- **Welt 1: Tropeninsel** mit 9 Bahnen: Aufwärmen, Die Kurve, Sandbank, Windmühle (drehender Balken),
  Lagune (Wasser), Sprungschanze (über eine Schlucht springen), Turbo-Kehre (Turbo-Felder),
  Flipper (Bumper) und Großes Finale (alles zusammen und ein fahrender Block)
- **Steuerung**: klicken bzw. auf den Ball tippen, zurückziehen, loslassen (wie eine Schleuder).
  Das funktioniert mit Maus, Handy/Tablet und Controller (R2 gedrückt halten).
- Par, Schlagzähler, max. 8 Schläge, 90 Sekunden pro Bahn, Strafschlag bei Wasser und Absturz
- Meldungen wie „Birdie!“ und „HOLE IN ONE!“, eine Scorecard nach jeder Bahn und ein Endergebnis mit Konfetti
- **Münzen** und Statistik (Hole-in-Ones, Siege) werden gespeichert und in der Spielerliste angezeigt
- Knopf **„Freunde einladen“** (funktioniert im veröffentlichten Spiel)

## Schnellstart (ohne Vorkenntnisse)

1. Installiere **Roblox Studio** (kostenlos): https://create.roblox.com
2. Lade die Datei **`PuttParty.rbxlx`** aus diesem Ordner herunter.
3. Öffne sie per Doppelklick oder über *Datei → Öffnen* in Roblox Studio.
4. Drück oben auf **Play** (▶). Lauf auf das grüne **SOLO**-Feld, und schon geht es los.

> Vor dem Drücken auf Play ist die Welt leer, das ist Absicht. Insel, Lobby und Bahnen
> baut der Server erst beim Start auf.

### Mit mehreren Spielern testen
Oben im Reiter **Test** wählst du bei *Clients and Servers* 2–3 Spieler und klickst **Start**.
Es öffnen sich mehrere Fenster, in jedem ist ein Spieler. Stellt euch gemeinsam auf das blaue
oder rote Feld.

### Speichern der Münzen in Studio aktivieren
*Home → Game Settings → Security → „Enable Studio Access to API Services“* einschalten.
Ohne diese Einstellung läuft alles, die Münzen werden aber nicht gespeichert.
Dafür muss das Spiel vorher einmal veröffentlicht sein (siehe unten).

## Veröffentlichen, damit Freunde mitspielen können

1. In Studio: *Datei → Publish to Roblox*, dann Name und Beschreibung eingeben.
2. Auf https://create.roblox.com bei deinem Spiel unter *Zugriff/Privacy* auf **Öffentlich** stellen.
3. Freunde finden das Spiel über dein Profil oder den Einladen-Knopf in der Lobby.
   Wenn du im Spiel bist, können sie dir auch direkt „nachjoinen“.
4. Wer ganz unter sich sein will: *Monetization → Private Servers* aktivieren (geht auch kostenlos).

## Eigene Bahnen bauen

Alle Bahnen stehen in `src/shared/Courses/Tropical.luau` als kleine Textbilder. Ein Zeichen ist
ein Feld von 4×4 Studs:

| Zeichen | Bedeutung |
|---|---|
| `.` | Rasen |
| `T` | Abschlag (genau 1×) |
| `O` | Loch (genau 1×) |
| `#` | nichts, dort steht automatisch eine Bande |
| `s` | Sandbunker (bremst stark) |
| `~` | Wasser (+1 Strafschlag) |
| `_` | Schlucht (+1 Strafschlag) |
| `J` | Sprungschanze |
| `+` | Bumper (Prellpfosten) |
| `>` `<` `^` `v` | Turbo-Feld in Pfeilrichtung (`^` = zur ersten Zeile hin) |

Beispiel:

```lua
{
	name = "Meine Bahn",
	par = 3,
	map = {
		"..O..",
		".....",
		"~~.~~",
		".....",
		"..T..",
	},
	obstacles = {
		{ kind = "spinner", tile = { 3, 4 }, length = 2.8, speed = 1.4 },
	},
},
```

Danach testest du die Bahnen mit `luau tests/courses.test.luau` (prüft z. B., ob das Loch
erreichbar ist) und baust die Datei neu (siehe unten).

Spielwerte wie Schlagkraft, Reibung, Zeitlimit und Münzen findest du in `src/shared/Config.luau`.

## Für Fortgeschrittene: Rojo

Das Projekt ist ein [Rojo](https://rojo.space)-Projekt:

```bash
rojo build default.project.json -o PuttParty.rbxlx   # Datei bauen
rojo serve                                           # live mit Studio synchronisieren (Rojo-Plugin nötig)
```

Ordner:

```
src/shared/   → ReplicatedStorage.Shared   (Config, Bahnen, TileMap)
src/server/   → ServerScriptService.Server (Main, Runden, Ball, Lobby, Speichern)
src/client/   → StarterPlayerScripts.Client (Oberfläche, Steuerung)
tests/        → Tests außerhalb von Roblox
```

Tests:

```bash
luau tests/courses.test.luau                    # Bahnen prüfen
lune run tests/smoke.lune.luau PuttParty.rbxlx  # Welt mit nachgebildeter Roblox-API aufbauen
```

## Nächste Schritte (Ideen)

- [ ] Shop für Ball-Skins, Schweife und Hüte (Münzen gibt es schon)
- [ ] Weitere Welten: Candyland, Vulkan, Mond (wenig Schwerkraft), Spukschloss
- [ ] Bestenlisten (global und pro Bahn)
- [ ] Party-Codes für private Runden
- [ ] Chaos-Modus mit Power-ups
- [ ] Tägliche Aufgaben und Badges
