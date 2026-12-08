"""level-v5: экспорт варианта в Terrain/Parts для Studio.
python export5.py var_v1 V5A 8000 2  → terrain_data/V5A_hm_XX.luau + V5A_layout.luau (Zone 2, мир X = x + 8000)
python export5.py var_v3 V5C 16000 3 → Zone 3 рядом (X + 16000)"""
import sys, os, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit5
mod, prefix, xoff, zone = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
out = sys.argv[5] if len(sys.argv) > 5 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'terrain_data')
V, forest = importlib.import_module(mod).build()
kit5.giants_check(V)
kit5.place_kit(V)
for r in getattr(V, 'rail_specs', []):
    kit5.rail(V, *r)
print(kit5.decor(V, forest))
YOFF, lay = kit5.export(V, prefix, out, xoff, zone=zone, label=V.title)
print(prefix, 'YOFF', YOFF, 'kickers', len(lay['kickers']), 'rails', len(lay['rails']), 'nodes', len(lay['nodes']), 'dropins', len(lay['dropins']),
      'trees', len(lay['trees']), 'rocks', len(lay['rocks']), 'pickups', len(lay['pickups']), 'lights', len(lay['lights']))
