import json, os
D = "C:\\Projects\\Roblox\\Kart\\assets\\cases\\v2\\studio\\"
os.makedirs(D, exist_ok=True)
res = {}
for n in ('SkillCase', 'EffectCase', 'CarCase', 'DemonicCase'):
    clear_scene(); MATS.clear()
    p = chest_A(n)
    m = manifest(p, HINGE['A'])
    json.dump(m, open(D + n + '.json', 'w'))
    res[n] = len(m['parts'])
result = res
