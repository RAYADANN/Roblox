S = "C:\\Projects\\Roblox\\Kart\\assets\\cases\\v2\\src\\"
import json
D = "C:\\Projects\\Roblox\\Kart\\assets\\cases\\v2\\studio\\"
clear_scene(); MATS.clear()
p = chest_A('DemonicCase'); json.dump(manifest(p, HINGE['A']), open(D + 'DemonicCase.json', 'w'))
ONLY = ('DemonicCase',)
exec(open(S + "job_export.py").read(), globals())
