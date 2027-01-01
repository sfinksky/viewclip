# LEVEL UP

Stand: **Meilenstein M1 – erste spielbare Version**. Noch **nicht in Roblox Studio getestet** (siehe unten).

## Spielen
1. Roblox Studio installieren: https://create.roblox.com/docs/studio/setup
2. `LevelUp.rbxl` doppelklicken.
3. Oben auf **Play** drücken. Der gelbe Pfeil zeigt, wohin du gehen musst.

Steuerung: WASD laufen, Maustaste (gedrückt halten) angreifen, `1` Schwert, `2` Stab, `E` mit Händlern und Portalen reden. Handy: ATTACK-Knopf. Controller: R2.

**Speichern:** In einer nur lokal geöffneten Datei startet jeder Test von vorn ("Test mode"). Gespeichert wird erst, wenn der Ort bei Roblox liegt und der API-Zugriff für Studio an ist: https://create.roblox.com/docs/cloud-services/data-stores

## Was drin ist
- Hub mit 6 Portalen (nur E offen), 3 Händlern und 8 Farmen; Tag und Nacht
- E-Rank-Dungeon "The Forgotten Mine": 6 Slimes, 3 Wächter, Golem mit rot markiertem Bodenschlag
- HP, XP, Level, Gold, Gem-Drops, Sieg, Tod ohne Verlust, Rückkehr, "Play again"
- Edelsteine verkaufen; Schwert, Stab und 4 Rüstungsteile schmieden, anlegen, verbessern (+1 bis +5)
- Eier kaufen, ausbrüten (nachts 5x), Pets auf die Farm setzen, Gold auch offline
- Skill-Punkte, Tutorial mit 9 Schritten, Speichern mit Sperre gegen doppelte Server

## Platzhalter
Rüstungen, Waffen, Gegner und Pets sehen zuerst aus wie **einfache Blöcke**. Die echten Blender-Modelle kommen so hinein:
1. In Studio **File > Import** (Hilfe: https://create.roblox.com/docs/studio/importer), Scale Unit **Studs**. Aus `import/` für M1: `monsters_rank_e`, `pets_common`, und je `_common` und `_uncommon` von `swords`, `staffs`, `armor`.
2. Unten in die **Command Bar** den Inhalt von `src/studio/SetupImported.luau` einfügen, Enter.
3. Speichern. Das Spiel nimmt ab dann automatisch die echten Modelle.

Studio lädt die Meshes dabei in dein eigenes Roblox-Konto hoch. Das Spiel wird dadurch nicht veröffentlicht.
Hub und Mine sind einfache, aus Blöcken gebaute Versionen; Blender-Versionen folgen.

## Aufbau
| Ordner | Inhalt |
|---|---|
| `LevelUp.rbxl` | das fertige Spiel |
| `src/shared` | Zahlen, Texte, Formeln, Aussehen |
| `src/server` | Regeln, Dungeon, Welt, Speichern (hier wird alles entschieden) |
| `src/client` | Anzeigen, Menüs, Steuerung, Animationen |
| `tools/`, `tests/` | Datei bauen und automatisch prüfen |
| `blend/`, `import/`, `previews/`, `blender/` | 3D-Modelle, Importdateien, Bilder, Generator |

Objekte: `ReplicatedStorage` (Shared, VisualAssets, Remotes: RequestAction, GameState, CombatFeedback, Notification), `ServerScriptService` (Bootstrap, Services), `StarterPlayerScripts.LevelUp`, `Workspace.WorldHub`.

## Geprüft und nicht geprüft
- `tools/build.sh`, dann `lune run tests/run`: spielt das Tutorial und einen Dungeon mit Test-Spielern in einer **nachgebauten** Roblox-Umgebung, dazu Schummelversuche, Speichern, zwei Server, 8 Spieler und alle Menüs.
- Nicht geprüft: echtes Roblox Studio, echte Avatare und Animationen, Handy, echter DataStore, Netzwerk.

## Annahmen (Testwerte in `src/shared/Config/Balance.luau`)
- Skill-Punkt: Strength/Magic +2 % Schaden, Agility +0,5 % Tempo (max. 30 %), Defense +2 Rüstung, Vitality +5 HP
- E-Rank-Beute 92 % Common / 8 % Uncommon, im Schnitt etwa 100 Gold; Gegner-Leben, -Tempo und -Schaden
- HP heilen im Hub und Dungeon langsam nach (Roblox-Standard)
- Maximal 8 Spieler: muss beim späteren Veröffentlichen in den Spiel-Einstellungen gesetzt werden

## Fehlt noch (spätere Meilensteine)
Ränge D bis S, Gruppen bis 3 Spieler, Eier ab den höheren Seltenheiten, Sounds, Gem-Index, Ranglisten, echte Käufe, Blender-Karten.

## Modelle neu erzeugen
`pip install bpy pillow numpy`, dann im Ordner `blender/`: `python export.py`, `python to_blend.py armor`, `python render.py armor Common`
