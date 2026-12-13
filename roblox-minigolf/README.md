# ⛳ Putt Party: Minigolf für Roblox

Ein Minigolf-Spiel für Roblox: alleine, mit Freunden (jeder gegen jeden) oder im Team-Duell.
Die Lobby, **10 Welten mit je 9 Bahnen**, die Deko und die Oberfläche werden beim Start **per Code
gebaut**. Du musst nichts von Hand in Studio zusammenklicken.

> Warum das Spiel so aufgebaut ist (Reichweite, Wiederkommen, Einnahmen), steht in
> **[docs/STRATEGIE.md](docs/STRATEGIE.md)**.

## Was drin ist

### Welt
- **Lobby-Insel** mit Brunnen und drehendem Pokal, Willkommensbogen, tanzenden Brainrot-Figuren
  auf einer Bühne, Palmen, Ballons, Möwen und Delfinen. Dazu kommen **10 Portale** im Kreis, eins pro Welt.
- **Team-Duell-Feld**: zufällige Welt, zwei Teams, gewertet wird pro Bahn der beste Ball im Team.
- **Pro-Shop** und **Schatztruhe** (Tagesbonus) in der Lobby, mit Taste/Tippen öffnen.
- **4 Ranglisten** als Tafeln: meiste Siege, meiste verdiente Münzen, meiste Spielzeit, meiste Hole-in-Ones.
- **10 Inseln** auf einem Ring um die Lobby. Jede hat ein eigenes Wahrzeichen, eigene Tiere und Figuren,
  eigenes Licht und Wetter:

| # | Welt | Ab Level | Besonderheit |
|---|---|---|---|
| 1 | 🏝️ Tropeninsel | 1 | Klassiker mit Windmühle und Riesen-Golfball |
| 2 | 🦈 Brainrot-Chaos | 1 | eigene Brainrot-Figuren als Deko und Hindernisse |
| 3 | 🌊 Windige Küste | 1 | Wind auf jeder Bahn, Leuchtturm, Möwen |
| 4 | 🦖 Dino-Tal | 2 | T-Rex, Brachiosaurus, Wasserfall, Teergruben |
| 5 | 🍭 Candyland | 3 | Süßigkeiten-Schloss, Gummibären |
| 6 | ❄️ Winterwunderland | 5 | Eis (rutscht!), Schneemänner, Pinguine |
| 7 | 🤠 Wilder Westen | 7 | Saloon, Geier, Steppenläufer |
| 8 | 🚀 Mondbasis | 9 | wenig Schwerkraft, Rakete, UFO |
| 9 | 👻 Spukschloss | 12 | Nacht, Geister, Fledermäuse |
| 10 | 🌋 Vulkaninsel | 15 | Lava, Drache, Glut |

- Bahnen mit Sand, Matsch, Eis, Wasser, Schluchten, Turbo-Feldern, Sprungschanzen, Teleportern,
  Bumpern, Drehbalken, Schiebern, Toren und Pendeln.
- **Animierte 3D-Deko** (läuft auf dem Client, nur in der Nähe der Kamera): kreisende Vögel und Drachen,
  springende Delfine, wackelnde Dinos, tanzende Figuren, drehende Windmühlen und Planeten.

### Spielgefühl
- **Kamera aus der Vogelperspektive**, schräg von oben und nah am Ball. Sie schaut automatisch etwas
  in Richtung Loch bzw. in die Zielrichtung und fliegt zu Beginn jeder Bahn einmal darüber.
  - Drehen: `Q`/`E`, `A`/`D`, Pfeiltasten, rechte Maustaste, zwei Finger oder der rechte Stick.
  - Zoomen: Mausrad oder zwei Finger.
  - `Tab` bzw. 🗺️ zeigt die ganze Bahn.
- **Schlagen**: drücken, zurückziehen, loslassen. Die Ziellinie zeigt die Richtung inklusive erster Bande.
  - Die Figur steht seitlich zum Ball und holt beim Zurückziehen schon aus.
  - Beim Loslassen schwingt sie den Schläger. Es wird **keine Laufanimation** mehr abgespielt,
    also kein „Rennen auf der Stelle“ mehr.
- Turbo-Felder können den Ball nicht mehr endlos zwischen Wand und Feld festhalten (Bug auf Bahn 7 behoben):
  - Turbo wirkt pro Schlag nur 2,5 Sekunden.
  - Ein Ball, der sich bewegt, aber nicht vom Fleck kommt, wird erkannt.
  - Nach spätestens 15 Sekunden wird jeder Ball sicher abgelegt.

### Belohnungen und Shop
- Münzen und XP gibt es für jede Runde. Extra-Münzen bekommst du für:
  - Schläge unter Par
  - Hole-in-Ones
  - Siege
  - den ersten Abschluss einer Welt
  - Spielen mit Freunden (+25 %)
- Mit dem **Level** werden neue Welten freigeschaltet. In der Gruppe darf jeder mit, wenn einer die Welt schon hat.
- **Pro-Shop mit 64 Gegenständen**: Bälle, Schweife, Schläger, Einloch-Effekte und Titel.
  - Es gibt täglich wechselnde Angebote mit 25 % Rabatt.
  - Manche Gegenstände gibt es nur über Erfolge oder das Level.
- **Tagesbonus** mit 7-Tage-Serie und **Geschenke** nach 3, 10, 20, 35 und 60 Minuten Spielzeit.
- **Willkommensgeschenk** (100 Münzen) und auf Wunsch ein Bonus für Mitglieder deiner Roblox-Gruppe.
- **Robux-Seite** im Shop mit VIP-Pass, Pass für doppelte Münzen und Münzpaketen. Die Seite ist ausgeblendet,
  bis du IDs einträgst (siehe unten).

## Schnellstart (ohne Vorkenntnisse)

1. Installiere **Roblox Studio** (kostenlos): https://create.roblox.com
2. Lade die Datei **`PuttParty.rbxlx`** aus diesem Ordner herunter.
3. Öffne sie per Doppelklick oder über *Datei → Öffnen* in Roblox Studio.
4. Drück oben auf **Play** (▶). Folge der goldenen Linie zum ersten Portal oder tippe links auf **SPIELEN**.

> Vor dem Drücken auf Play ist die Welt leer, das ist Absicht. Lobby und Inseln baut der Server
> erst beim Start auf. Die Lobby steht sofort, die 10 Inseln entstehen in den ersten Sekunden
> nacheinander (eine Welt ist spielbar, sobald sie fertig ist).

### Mit mehreren Spielern testen
Oben im Reiter **Test** wählst du bei *Clients and Servers* 2–3 Spieler und klickst **Start**.
Stellt euch gemeinsam in ein Portal, dann startet nach 10 Sekunden eine gemeinsame Runde.
Mit dem Knopf **JETZT STARTEN** geht es sofort los.

### Wichtige Einstellungen in Studio
- **Speichern aktivieren**: *Home → Game Settings → Security → „Enable Studio Access to API Services“*.
  Ohne diese Einstellung läuft alles, aber Münzen, Level und Ranglisten werden nicht gespeichert.
  Dafür muss das Spiel einmal veröffentlicht sein.
- **Avatar-Typ**: *Game Settings → Avatar → R15* (empfohlen). R6 funktioniert auch, R15 sieht beim
  Schlagen besser aus.

## Veröffentlichen und Geld verdienen

1. In Studio: *Datei → Publish to Roblox*, dann Name, Beschreibung, Icon und Vorschaubilder.
2. Auf https://create.roblox.com bei deinem Spiel unter *Zugriff/Privacy* auf **Öffentlich** stellen.
3. **Gamepasses anlegen** (*Creator Dashboard → dein Spiel → Monetarisierung → Pässe*):
   - „VIP“, Preisvorschlag 299 Robux
   - „Doppelte Münzen“, Preisvorschlag 199 Robux
4. **Entwicklerprodukte anlegen** (*Monetarisierung → Entwicklerprodukte*) für die Münzpakete:
   - 500 Münzen: 49 Robux
   - 2.000 Münzen: 149 Robux
   - 6.000 Münzen: 399 Robux
   - 15.000 Münzen: 899 Robux
5. Die IDs in `src/shared/Config.luau` unter `Monetization` eintragen, Datei neu bauen und veröffentlichen.
   Solange dort `0` steht, zeigt der Shop „Bald verfügbar“.
6. Optional: eine Roblox-Gruppe anlegen und deren ID bei `GroupId` eintragen. Mitglieder bekommen dann
   einmalig 500 Münzen, das bringt Gruppen-Mitglieder (die Benachrichtigungen bekommen).

Mehr dazu, inklusive Startplan und Video-Ideen: [docs/STRATEGIE.md](docs/STRATEGIE.md).

## Eigene Bahnen bauen

Alle Welten liegen in `src/shared/Courses/`, eine Datei pro Welt. Jede Bahn ist ein kleines Textbild,
ein Zeichen ist ein Feld von 4×4 Studs:

| Zeichen | Bedeutung |
|---|---|
| `.` | Rasen |
| `T` | Abschlag (genau 1×) |
| `O` | Loch (genau 1×) |
| `#` | nichts, dort steht automatisch eine Bande |
| `s` | Sandbunker (bremst stark) |
| `m` | Matsch (bremst) |
| `i` | Eis (rutscht weit) |
| `~` | Wasser/Lava/Teer je nach Welt (+1 Strafschlag) |
| `_` | Schlucht (+1 Strafschlag) |
| `J` | Sprungschanze (der Ball springt in seiner Rollrichtung) |
| `+` | Bumper (Prellpfosten) |
| `>` `<` `^` `v` | Turbo-Feld in Pfeilrichtung (`^` = zur ersten Zeile hin) |
| `1` → `2`, `3` → `4` | Teleporter (Eingang → Ausgang) |

Beispiel:

```lua
{
	name = "Meine Bahn",
	par = 3,
	wind = { 2, 0 }, -- optional: Wind nach rechts
	map = {
		"..O..",
		".....",
		"~~.~~",
		".....",
		"..T..",
	},
	obstacles = {
		{ kind = "spinner", tile = { 3, 4 }, length = 2.8, speed = 1.4 },
		{ kind = "gate", tile = { 3, 2 }, size = { 3, 1 }, period = 3, phase = 0 },
	},
},
```

Hindernisse: `spinner` (Drehbalken), `slider` (Schieber von `from` nach `to`), `gate` (Tor, das
auf- und zugeht) und `pendulum` (Pendel). Eine neue Welt trägst du in `src/shared/CourseList.luau` ein.

Danach prüfst du die Bahnen mit `luau tests/courses.test.luau`. Der Test schaut z. B., ob das Loch
erreichbar ist, ob Sprünge sicher landen und ob Turbo-Felder nicht direkt in eine Wand zeigen.
Anschließend baust du die Datei neu (siehe unten).

Spielwerte wie Schlagkraft, Reibung, Kamera, Zeitlimit, Münzen und Tagesbonus stehen in
`src/shared/Config.luau`. Alle Shop-Gegenstände stehen in `src/shared/Items.luau`.

## Für Fortgeschrittene: Rojo

Das Projekt ist ein [Rojo](https://rojo.space)-Projekt:

```bash
rojo build default.project.json -o PuttParty.rbxlx   # Datei bauen
rojo serve                                           # live mit Studio synchronisieren (Rojo-Plugin nötig)
```

Ordner:

```
src/shared/        → ReplicatedStorage.Shared   (Config, Welten, Items, Themen, TileMap)
src/server/        → ServerScriptService.Server (Runden, Ball, Daten, Shop, Belohnungen, Ranglisten, Robux)
src/server/World/  → Welt-Bau (Lobby, Inseln, Bahnen, Hindernisse, Deko, Tiere, Wahrzeichen)
src/client/        → StarterPlayerScripts.Client (Kamera, Steuerung, Golfer-Pose, Menüs, Deko-Animation)
tests/             → Tests außerhalb von Roblox
docs/              → Strategie
```

Tests:

```bash
luau tests/courses.test.luau                    # alle 90 Bahnen prüfen
sh tests/analyze.sh                             # Luau-Analyse aller Dateien
lune run tests/smoke.lune.luau PuttParty.rbxlx  # Welt, Shop, Belohnungen und Oberfläche mit nachgebildeter Roblox-API
```

## Ehrlicher Stand

Alles ist automatisch geprüft: die Bahnen, die Typ-Analyse und ein Rauchtest mit der echten
Roblox-API (Lune). Der Rauchtest baut alle 10 Welten, wendet jeden Shop-Gegenstand an, rechnet die
Deko-Animationen und baut alle Menüs auf. **Echte Physik, Kamera und Animationen kann man aber nur
in Roblox Studio sehen.** Kleinigkeiten wie die genaue Schläger-Haltung, Ballgefühl oder
Kamera-Abstand lassen sich in `Config.luau` nachjustieren.
