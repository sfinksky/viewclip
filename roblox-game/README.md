# LEVEL UP

Stand: **alle sechs Ränge E bis S und fast alle Systeme aus dem Plan sind gebaut.** Automatisch geprüft, aber noch **nicht in Roblox Studio getestet** (siehe unten).

## Spielen
1. Roblox Studio installieren: https://create.roblox.com/docs/studio/setup
2. `LevelUp.rbxl` doppelklicken.
3. Oben auf **Play** drücken. Der gelbe Pfeil zeigt, wohin du gehen musst.

Steuerung: WASD laufen, roten **ATTACK**-Knopf oder Maustaste gedrückt halten zum Angreifen, `1` Schwert, `2` Stab. Läden und Portale gehen **von selbst auf**, wenn du hingehst (oder `E`). `Enter` drückt im Menü den grünen Knopf. Controller: R2.

**Speichern:** In einer nur lokal geöffneten Datei startet jeder Test von vorn ("Test mode"). Gespeichert wird erst, wenn der Ort bei Roblox liegt und der API-Zugriff für Studio an ist: https://create.roblox.com/docs/cloud-services/data-stores

## Was drin ist
- **Dungeons:** E Forgotten Mine (ab Level 1), D Cursed Crypt (10), C Frozen Temple (25), B Molten Cavern (40), A Celestial Ruins (60), S Void Citadel (80). Jeder hat eine eigene Arena und 6 / 3 / 1 eigene Gegner. Die Bosse haben zusammen sieben verschiedene Attacken, alle vorher am Boden markiert.
- **Hard-Modus** nach dem ersten Sieg: stärkere Gegner, eine Extra-Attacke, 1,5x Gold und XP
- **Gruppen** mit bis zu 3 Spielern; jeder bekommt eigene Edelsteine. +10 % XP mit einem Roblox-Freund
- **Weltboss** Crystal Colossus hinter dem Startpunkt, für alle Level, bis 8 Spieler
- **Schmied:** 80 Schwerter, 80 Stäbe, 80 Rüstungssets mit je 4 Teilen, Upgrades bis +5, Set-Bonus, Waffen-Meisterschaft bis +10 %
- **Egg Shop:** 8 Eier, eins pro Seltenheit. In jedem Ei ist ein zufälliges Pet dieser Seltenheit, alle Chancen stehen im Laden unter **Chances**. Eier kosten nur Spielgold, kein Robux, und brauchen kein Level. Alle 5 Minuten neuer Vorrat, auf allen Servern gleich: Common immer, Uncommon 75 %, Rare 50 %, Epic 25 %, Legendary 10 %, Mythical 7 % (eigene Annahme), Secret 5 %, Eternal 2,5 % (`src/shared/Config/Stock.luau`)
- **Nester:** Eier schlüpfen nur in Nestern auf der eigenen Farm (1 frei, 2 mit Gold). Ist ein Ei fertig, wackelt es, bis du es öffnest. Beim Öffnen geht im Nest ein Portal auf, saugt das Ei ein und wechselt die Farbe bis zur Seltenheit des Eis, dann läuft eine lange Reihe Pets vorbei und bleibt bei deinem stehen
- **Bestenlisten:** drei Tafeln hinter dem Startplatz: meistes Gold pro Sekunde, längste Spielzeit, meiste Robux im Spiel. Für alle Server zusammen, alle 2 Minuten neu. Gezählt wird ab Version 12 (Spielzeit ab Version 10). Studio-Tests zählen nicht als Robux. Ohne Speichern zeigen sie nur die Spieler auf dem Server (`src/server/Services/Leaderboards.luau`)
- **Lucky Wheel:** Glücksrad im Dorf, die 5 Preise stehen auf dem Rad, und es dreht sich selbst (kein Fenster), kostenlos, nach 1 Stunde Spielen, dann alle 3 Stunden. 1 % Chance auf den Goldenen Drachen für die Farm. **In Studio** ist es zum Testen schon nach 1 Minute bereit (`src/shared/Config/Wheel.luau`)
- **Schneller Start:** Level 4 nach dem ersten Dungeon, Level 10 nach etwa 7
- **Pets:** Farm bis 5 Plätze (mit Pässen bis 8), Gold kommt automatisch aufs Konto (auch offline), Begleiter, Größen (nur Aussehen), 10 Wetter-Mutationen durch Aufgaben, fremde Farmen ansehen
- **Mehr:** 22 Quests, Titel, Gem- und Pet-Sammlung, Rangliste des Servers, 2 Ausrüstungs-Presets, Übungspuppe, Suche und Filter, Einstellungen, Tutorial wiederholbar, Tag und Nacht, Wetter

- **Große Animationen** (`src/client/Show.luau`, abschaltbar mit **Fewer effects**): Portal saugt dich ein und du fliegst durch einen Tunnel, Otto wirft dir das gekaufte Ei zu, Bruno schmiedet mit drei Schlägen, Hammer beim Upgrade, der Boss fällt vom Himmel (1,7 Sekunden), Kleeblatt-Regen bei Server Luck, das Glücksrad holt Schwung und blinkt
- **Anime-Effekte** (`src/client/Anime.luau`): Tempolinien, Blitze, Druckwellen, leicht dunkler Rand. Jede der 8 Ei-Seltenheiten schlüpft anders, ruhig und ohne Kameraschnitte (`Anime.Signature`). Schwert mit 3er-Kombo, Stab mit Zauberkreis; je seltener der Edelstein, desto mehr Effekt
- **Leucht-Effekte und Boss-Finisher (Version 16):** Leucht-Bänder (Roblox-`Beam`, keine fremden Bilder), glühende Risse, schwebende Steine, Funken (`Anime.Stream`, `Swirl`, `Crack`, `Rocks`, `Sparks`, `Heavy`). Angriffe mit ganzem Körper, auch Beine; der dritte Schwertschlag ist ein Salto mit Einschlag (`MOVES` in `Scene.luau`). Beim letzten Treffer auf einen Boss wird es dunkel und ein Riesenschwert in der Farbe deines Edelsteins fällt vom Himmel (`Show.Finale`, 2,2 Sekunden). Belohnungen und Fenster warten so lange. Alles nur Bild: Schaden und Regeln sind gleich. **Fewer effects** schaltet es ab
- **Glanz-Dungeons, Inventar und ruhige Töne (Version 17):** Der Dungeon-Boden spiegelt wie eine nasse Straße (`src/client/Mirror.luau`: dunklere Kopien der hellen Teile stehen kopfüber unter einem Glasboden; Spieler und Monster spiegeln sich nicht), Lichtstrahlen von oben, stärkeres Leuchten, glänzende Waffen und Rüstung. **Fewer effects** schaltet Spiegel und Strahlen ab. Das **Inventory** zeigt alles in einem Fenster (Ausrüstung, Edelsteine, Pets, Eier, Outfits): Bild antippen, rechts stehen Text und Knöpfe. Nach jedem Film steht die Kamera wieder hinter dem Spieler. Schrift wieder FredokaOne (`Config/Fonts.luau`)
- **Eier in der Leiste unten (Version 18):** Neben Schwert und Stab liegen deine Eier, das seltenste zuerst (bis zu 3 Sorten, Tasten 3 bis 5). Einmal tippen: du kommst auf deine Farm und das Ei liegt im ersten freien Nest (`HotEgg` im Server). Im Dungeon ist die Eier-Leiste weg
- **Royal Egg und Bilder überall (Version 19):** Das Royal Egg (Produkt `RoyalEgg`, 99 Robux, seit Version 20 mit echter Nummer 3759077164) gibt ein Pet: Legendary 78 %, Mythical 20 %, Secret 2 % (`Eggs.RoyalChance`, TEST-Werte). Die Zahlen stehen vor dem Kauf da, und wer kein bezahltes Glück kaufen darf, sieht das Angebot nicht. Jede Zeile in jedem Menü hat ein Bild; die kleinen 3D-Bilder ohne eigenes Modell sind in `src/shared/Models/Things.luau` gezeichnet. Nach dem Dungeon siehst du deine Edelsteine als Bilder
- **Spaß auf der Karte:** Fußballplatz mit Ball und Toren, Teich mit Riesen-Ente, Lagerfeuer zum Hinsetzen, Heißluftballons, Eiswagen, Banane, fünf versteckte Gartenzwerge, Piratenschiff, Strand mit Schneemann, Spielplatz mit Rutsche und Karussell, Dino, Regenbogen (`World.luau`, Modell `Fun`)
- **Licht im Dungeon:** `Scene.CaveLight` in `src/client/Scene.luau` (1 = hell, kleiner = dunkler)
- **Schriften:** nur an einer Stelle festgelegt: `src/shared/Config/Fonts.luau`
- **Animationen:** fliegende Münzen und hochzählendes Gold, Konfetti, Level-Up, Treffer-Stern mit Würfeln, hüpfende Pets. Weniger davon: **More > Settings > Fewer effects**
- **Dorf in den Bergen:** runde Häuser mit spitzen Dächern, hohe Berge mit Schnee, ein Wasserfall. Abends wird das Licht warm, aber nie richtig dunkel (Eier schlüpfen abends schneller)
- **Wegweiser im Tutorial:** gelbe Pfeile am Boden, ein großer Pfeil und ein Lichtstrahl über dem Ziel, eine Hand zeigt auf den richtigen Knopf. Wenn Roblox auf Deutsch steht, sind die Tutorial-Texte deutsch
- **Spaß im Dorf:** Pilze sind Jumppads, sie werfen dich hoch in die Luft, dann öffnet sich ein Regenbogen-Gleiter (Springen schließt ihn). Dazu Doppelsprung und Combo-Anzeige im Kampf
- **Leute an den Ständen:** Opa Otto (Eier), Madam Luna (Edelsteine), Big Bruno (Schmied), alle bewegen sich
- **Pfeil:** bleibt auch nach dem Tutorial und zeigt zum besten offenen Portal; der Knopf „Pfeil: AN“ schaltet ihn aus. Unten links steht die Version
- **Menüs:** jeder Reiter hat ein Bild, oben steht ein kurzer Tipp, grüne Pfeile zeigen bessere Ausrüstung, **Wear my best gear** zieht alles Beste an, rote Punkte zeigen, wo etwas wartet

## Werbung
`werbung/LevelUp_Werbung.mp4`: 29 Sekunden im Hochformat (1080 x 1920) für YouTube Shorts. Die Bilder sind aus den echten Modellen und Animationen des Spiels berechnet, aber **keine Aufnahme aus Roblox**. Musik und Töne sind die eigenen aus `audio/`. Erst posten, wenn das Spiel online ist.

## Musik und Töne
Alle Töne liegen in Studio unter **SoundService > LevelUpAudio** (anklicken, dann im Fenster Properties auf den Play-Knopf). Im Spiel: **More > Settings > Music / Sound**.
- Musik ist sofort eingestellt: drei Lieder, deren Nummern aus den offiziellen Roblox-Anleitungen stammen (https://create.roblox.com/docs/sound/objects und https://create.roblox.com/docs/tutorials/use-case-tutorials/audio/add-2D-audio). Sie wurden hier **nicht angehört**.
- In `audio/` liegen **eigene Lieder** für Hub, Dungeon und Boss und sieben eigene Töne, selbst komponiert mit `audio/compose.py`, ohne fremde Samples. Einbauen:
  1. https://create.roblox.com/dashboard/creations öffnen, **Development Items > Audio**, `music_hub.mp3`, `music_dungeon.mp3` und `music_boss.mp3` hochladen (Hilfe: https://create.roblox.com/docs/audio/assets).
  2. Die Asset ID kopieren und in Studio bei `Music_Hub`, `Music_Dungeon`, `Music_Boss` in **SoundId** eintragen: `rbxassetid://NUMMER`.
- Die kurzen Töne sind noch eingebaute Roblox-Dateien, neu und leiser gemischt (`src/shared/Config/Sounds.luau`, `MIX` in `src/client/Scene.luau`). Höchstens 7 Töne gleichzeitig, ein Begrenzer hält laute Stellen leise. **More > Settings > Sound volume**: Quiet, Normal, Loud
- In `audio/sounds/` liegen **16 lizenzfreie Töne** (CC0, von kenney.nl). Roblox spielt nur Töne, die bei Roblox hochgeladen sind. Also: https://create.roblox.com/dashboard/creations, **Development Items > Audio**, hochladen, und die Nummern in `src/shared/Config/OwnSounds.luau` eintragen. Steht dort 0, spielt der eingebaute Ton

## Aussehen
Waffen, Rüstungen, Edelsteine, Pets, Eier und Gegner wurden automatisch aus den Blender-Modellen in Roblox-Bausteine umgerechnet (`blender/parts.py`). **Du musst nichts importieren.** Die Form ist etwas einfacher als in Blender.
Wer die genauen Blender-Meshes will: in Studio **File > Import** (https://create.roblox.com/docs/studio/importer), Scale Unit **Studs**, Dateien aus `import/`, danach den Inhalt von `src/studio/SetupImported.luau` in die Command Bar einfügen. Das Spiel nimmt dann automatisch diese. Studio lädt sie dabei in dein eigenes Roblox-Konto hoch.
Menüs, Hub, Läden und Mine sind im bunten Cartoon-Stil: dicke Umrisse, glänzende Knöpfe, 3D-Bilder, große drehende Zeichen auf den Dächern.
Hub, Arenen und der Weltboss sind direkt aus Blöcken gebaut. Der Weltboss ist ein eigener Entwurf, weil der Plan kein Aussehen festlegt.

## Robux-Shop
In `src/shared/Config/Store.luau` stehen 15 Pässe und 6 Produkte. Seit Version 21 haben alle eine echte Nummer von Roblox (Spiel 10799238815) und kosten im echten Spiel echte Robux. Eine Sache mit `Id = 0` kann niemand kaufen. **In Studio** öffnet sich das Kauf-Fenster von Roblox nur als Test, ohne echte Robux. Was jemand schon hat (auch durch ein größeres Bundle), kann er nicht noch einmal kaufen. Wer einen Preis ändert, muss ihn bei Roblox und hier ändern:
- **Pässe** (für immer): https://create.roblox.com/docs/production/monetization/passes
- **Produkte** (immer wieder kaufbar): https://create.roblox.com/docs/production/monetization/developer-products
- **New Eggs, 9 Robux:** jedes ausverkaufte Ei bekommt noch einmal seine Chance, nur für diesen Spieler und bis zum nächsten Vorrat. Es kann auch nichts dazukommen. Eier, die schon da sind, bleiben.
- **Royal Egg, 99 Robux:** ein Ei mit guten Pets, Chancen siehe oben. Es kommt auch dann an, wenn die Tasche voll ist.
- **Server Luck, 15 Minuten für alle auf dem Server:** x2 (199), x3 (299), x4 (449), x5 (649). Bei x2 wird jeder Edelstein zweimal gewürfelt, der bessere zählt. Die feste Secret-Chance (2 % bei Rang S) ändert sich nicht.

Alle drei sind bezahltes Glück. Roblox verlangt dafür sichtbare Zahlen vor dem Kauf und ein Verbot für manche Spieler (Alter, Land); das Spiel fragt `PolicyService` und blendet es dort aus: https://create.roblox.com/docs/production/monetization/paid-random-items
Der Kaufweg ist nur nachgestellt getestet, nicht mit echten Robux.

**Codes:** in **Shop > Codes** eintippen, jeder Code geht einmal pro Spieler. Die Codes `LEVELUP`, `PUPPY` und `GEMS` sind nur Beispiele und stehen in `src/server/Services/Codes.luau` (nur auf dem Server lesbar).

Nicht gebaut: Custom Animations und Pet Skins (dafür fehlen Animationen und Entwürfe).

## Aufbau
| Ordner | Inhalt |
|---|---|
| `LevelUp.rbxl` | das fertige Spiel |
| `src/shared` | Zahlen, Texte, Formeln, Aussehen |
| `src/server` | Regeln, Dungeon, Welt, Speichern (hier wird alles entschieden) |
| `src/client` | Anzeigen, Menüs, Steuerung, Animationen |
| `audio/` | eigene Musik und Töne |
| `pictures/` | Spiel-Icon und Knopf-Bilder, teils mit ForgeGUI gemacht (selbst gezeichnet: Logo, Schwert, Stab, Shop, More, My Farm, alle Shop-Karten und Planeten), die Knopf-Bilder sind bei Roblox hochgeladen, das Icon noch nicht (Nummern in `src/shared/Config/Pictures.luau`) |
| `tools/`, `tests/` | Datei bauen und automatisch prüfen |
| `blend/`, `import/`, `previews/`, `blender/` | 3D-Modelle, Importdateien, Bilder, Generator |

Objekte: `ReplicatedStorage` (Shared, VisualAssets, Remotes: RequestAction, GameState, CombatFeedback, Notification), `ServerScriptService` (Bootstrap, Services), `StarterPlayerScripts.LevelUp`, `Workspace.WorldHub`.

## Geprüft und nicht geprüft
- `sh tools/build.sh`, dann `sh tests/all.sh`: spielt das Tutorial, alle sechs Dungeons normal und schwer, eine Gruppe und den Weltboss mit Test-Spielern in einer **nachgebauten** Roblox-Umgebung. Dazu Schummelversuche, Speichern, zwei Server, 8 Spieler, Beute-Werte, alle Modelle und die Menüs.
- Mit passender Ausrüstung (empfohlenes Set, +2) dauern die Dungeons im Test 36 bis 74 Sekunden. Echte Spieler brauchen eher länger.
- Nicht geprüft: echtes Roblox Studio, echte Avatare und Animationen, echte Handys, echter DataStore, Netzwerk, Leistung auf langsamen Geräten, und ob die eingebauten Roblox-Sounds (`Config/Sounds.luau`) überall vorhanden sind. Fehlt einer, bleibt es dort still.

## Annahmen (Testwerte in `src/shared/Config/Balance.luau`)
- Skill-Punkt: Strength/Magic +2 % Schaden, Agility +0,5 % Tempo (max. 30 %), Defense +2 Rüstung, Vitality +5 HP
- Beute-Chancen pro Rang so gewählt, dass die Edelsteine im Schnitt etwa 100 / 400 / 1.500 / 6.000 / 22.500 / 75.000 Gold wert sind. Secret: fest 2 % pro geschafftem S-Dungeon, durch nichts veränderbar
- Ei-Vorrat, Inkubator-Preise (10.000 / 100.000), Größen-Preise, Quest-Belohnungen, Meisterschaft, Wetter-Aufgaben (5 bis 100 Dungeons, x1,5 bis x10 Gold), Hard-Modus, Weltboss (400 Gold, 200 XP)
- Jede fertige Quest gibt +2 % kostenloses Glück für normale Edelsteine, höchstens 2x
- HP heilen im Hub und Dungeon langsam nach (Roblox-Standard)
- Maximal 8 Spieler: muss beim späteren Veröffentlichen in den Spiel-Einstellungen gesetzt werden

## Noch offen
Test in Studio mit echten Spielern, Feinschliff der Testwerte, endgültige Robux-Preise. Tauschen und Verzauberungen sind laut Plan absichtlich nicht eingebaut.

## Modelle neu erzeugen
`pip install bpy pillow numpy`, dann im Ordner `blender/`: `python export.py`, `python to_blend.py armor`, `python render.py armor Common`
Bausteine für das Spiel: `python parts.py` (oder nur `python parts.py Swords`)
