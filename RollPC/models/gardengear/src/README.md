# Garden gear (Roll A Plant!) - 19 tower gear wearables, gardener versions of the robot gear

Same objet ids, partie/mesh names, frame and pivots as models/gear/src (robot). gardengear.py (SETS = tower -> set),
build_gear.py (checks mesh names against the robot templates), render_gear.py (contact sheet).
  blender -b --factory-startup -P build_gear.py -- v1   -> ../out/gardengear_v1.fbx, gardengear.blend, gardengear_parts.json
  blender -b --factory-startup -P render_gear.py -- v1  -> ../../../renders/gardengear/gardengear_sheet_v1.png
Hook-up: see ../../grafting/src/README.md (GardenAssemble does both).
