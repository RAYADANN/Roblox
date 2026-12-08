# Garden Pests (Roll A Plant! Outbreak bosses + minions)

7 bosses + 7 minions, one pair per Outbreak family id (unchanged keys): botnet=Locust Swarm (cluster), cryptojacker=Gold
Beetles (coin), ransomware=Shell Snails (lock), memoryleak=Caterpillars (worm), surge=Spark Wasps (bolt), meltdown=Magma
Slugs (flame), rootkit=Weed Creepers (roots). Brick style via models/themes/src (tlib/lib6), game studs, +Z face in Blender.

Run headless (works via subprocess from the Blender MCP):
  blender -b --factory-startup -P build_pests.py -- v2        -> ../out/pests_v2.fbx, pests.blend, parts.json, palettes
  blender -b --factory-startup -P preview_pests.py -- out.png boss|minion 25

Kinds: Body (family colour at runtime), Glow (family neon at runtime), Body2/Body3/Eyes fixed per family (pests.PAL),
Dark graphite, Glow2 white glint. Minions = one joined mesh with palette UVs (128x64, 8x4 cells: row0 Body/Glow
transparent, Dark, Glow2; rows1-3 per family Body2/Body3/Eyes). Palette rbxassetid://86370904236463, emissive mask
rbxassetid://89609107303300 (uploaded 2026-12-01).

Studio: upload pests_<tag>.fbx (Model, NEW file name each time), insert_asset into ServerStorage, then
  require(ServerStorage.RobotWave1Tools.PestAssemble).Assemble(<inserted model>, "<tag>")
It builds ServerStorage.RogueBots (Boss_<id> / Minion_<id>, same contract as the rogue bots: Noyau PrimaryPart,
RogueKind, Famille, Etendue; boss face turned to -Z for Outbreak.PoseBossTitan) and moves the robot templates to
ServerStorage.BYPC_RobotPilotBackup.RogueBots_RobotVersion. Preview: .Preview(Vector3) -> Workspace._PestPreview.
Renders: ../../renders/pests/.
