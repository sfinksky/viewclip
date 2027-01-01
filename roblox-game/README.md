# LEVEL UP – 3D-Modelle aus Blender

Status: **3D-Modelle + Anlege-Skripte**. Das spielbare Spiel (Meilenstein M1) ist noch nicht enthalten.

| Ordner | Inhalt |
|---|---|
| `blend/` | Modelle zum Öffnen und Bearbeiten in Blender |
| `import/` | `.glb`-Dateien für Roblox Studio + `palette.png` (gemeinsame Farbtextur) |
| `previews/` | Bilder aller Modelle |
| `src/` | Luau-Skripte für Roblox Studio |
| `blender/` | Python-Generator, aus dem alles entsteht |

Enthalten: 80 Edelsteine, 80 Schwerter, 80 Stäbe, 80 Rüstungen (je Helm, Brust, Beine, Stiefel), 45 Pets, 45 Eier, 18 Monster.
Kein Mesh hat mehr als 3.904 Dreiecke (Roblox-Grenze: 20.000).

## In Blender ansehen
1. Blender installieren: https://www.blender.org/download/
2. `blend/armor.blend` doppelklicken. Oben rechts auf **Material Preview** schalten, damit man Farben sieht.

## In Roblox Studio einbauen
1. Roblox Studio installieren: https://create.roblox.com/docs/studio/setup
2. Im Explorer unter **ReplicatedStorage** einen Folder `Shared` anlegen. Darin zwei **ModuleScripts**:
   `AssetManifest` (Inhalt von `src/shared/AssetManifest.luau`) und `GearVisuals` (Inhalt von `src/shared/GearVisuals.luau`).
   Beide komplett hineinkopieren (AssetManifest ist lang, das ist normal).
3. **File > Import** und zum Beispiel `import/armor_common.glb` und `import/swords_common.glb` wählen.
   Scale Unit: **Studs**. Hilfe: https://create.roblox.com/docs/studio/importer
4. Inhalt von `src/studio/SetupImported.luau` in die **Command Bar** einfügen und Enter drücken. Das Skript räumt alles nach `ReplicatedStorage.VisualAssets`.
5. Zum Testen: in **ServerScriptService** ein Script `ArmorPreview` mit `src/server/ArmorPreview.server.luau` anlegen und **Play** drücken. Die Figur trägt dann Jade-Rüstung und Jade-Schwert. Der Avatar muss **R15** sein.

Beim Import lädt Studio die Meshes in dein eigenes Roblox-Konto hoch. Das Spiel wird dadurch nicht veröffentlicht.

## Noch nicht getestet / Annahmen
- Nicht in Roblox Studio getestet. Geprüft wurden nur die Dateien (Anzahl, Größe, Position, Dreiecke) und ob die Luau-Skripte kompilieren.
- Die Größen der R15-Körperteile sind Annahmen. Sitzt etwas nicht genau, muss `M.LimbSize` bzw. `LIMBS` in `blender/armor.py` angepasst werden.
- Monster und Pets haben noch keine Animationen. Monster sind schon in bewegliche Teile zerlegt (`Joints` im Manifest).
- Ohne eigenes Referenzbild, aus Text und ähnlichen Bildern abgeleitet: Uncommon-Edelsteine Amethyst bis Malachite, Legendary-Schwerter, Rare-Rüstungen, Monster der Ränge E, A und S.
- Es fehlen: 6 Arenen, Hub, Farm, Shops, UI und die Spiel-Logik.

## Modelle neu erzeugen
`pip install bpy pillow numpy`, dann im Ordner `blender/`:
`python export.py`, `python to_blend.py armor`, `python render.py armor Common`
