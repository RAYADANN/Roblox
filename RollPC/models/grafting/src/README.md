# Grafting Station (Roll A Plant!) - replaces the robot Fuse Machine (objet `fuseMachine`)

Gardener grafting bench: potting deck + greenhouse cabinet (clay roof), 3 input clay planters (dock1-3) with leaf clamps
(pince1-3), big glowing central pot (plateforme) with wooden lid (plaque), wooden cog wheels (ventiloG/D), seedling trays
whose sprouts glow per deposit (ram1-3), water-pump handle with a glowing berry (levier), sunflower sign with 8 neon faces
(ecran + visage_*), stepping-stone ring (anneau), watering globe, misting arms at the eventG/eventD fx points, hoses/vines.
Same 37 piece names as Data.FuseMachineMaillages; every piece is built around its old rig pivot, FuseMachineAnims unchanged.
Neon colour is painted at runtime by FuseMachineController (FuseMachineAnims.NEON #3BE8FF = "magic water" cyan).

Build (headless, also via subprocess from the Blender MCP):
  blender -b --factory-startup -P build_graft.py -- v1     -> ../out/grafting_v1.fbx, grafting.blend, grafting_parts.json
  blender -b --factory-startup -P render_graft.py -- v1    -> ../../../renders/grafting/grafting_sheet_v1.png
  blender -b --factory-startup --python-expr "import runpy;runpy.run_path('gen_assembler.py')"  -> ../out/GardenAssemble.lua
Helpers: glib.py (shared with ../../gardengear), robot toolkit ../../gear/src (gearlib/lib6/lib2/tlib).
Studio: import grafting_<tag>.fbx (+ gardengear_<tag>.fbx) as models, then
  require(game.ServerStorage.RobotWave1Tools.GardenAssemble).Assemble(<grafting model>, <gardengear model>, "<tag>")
-> finished templates in ReplicatedStorage.BYPC_VoxelGabarits (Charger skips them), robot ones backed up.
