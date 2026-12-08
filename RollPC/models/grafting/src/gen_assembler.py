# python gen_assembler.py  -> ../out/GardenAssemble.lua (ModuleScript for ServerStorage.RobotWave1Tools)
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))
G = json.load(open(os.path.join(HERE, '..', 'out', 'grafting_parts.json')))
E = json.load(open(os.path.join(HERE, '..', '..', 'gardengear', 'out', 'gardengear_parts.json')))
def f(v): return '%.4f' % v
lines = []
def add(recs):
    by = {}
    for r in recs: by.setdefault(r['objet'], []).append(r)
    for ob, rs in by.items():
        lines.append('\t%s = {' % ob)
        for r in rs:
            col = ('"%s"' % r['couleur']) if r.get('couleur') else 'nil'
            lines.append('\t\t{ "%s", %s, { %s }, { %s }, %s },' % (r['nom'], 'true' if r['neon'] else 'false',
                         ', '.join(f(x) for x in r['centre']), ', '.join(f(x) for x in r['taille']), col))
        lines.append('\t},')
add(G['meshes']); add(E['meshes'])
labels = ',\n'.join('\t%s = { "%s", "%s", "%s" }' % (k, v['label'], v['set'], v['rarity']) for k, v in E['objets'].items())
tpl = open(os.path.join(HERE, 'GardenAssemble.template.lua'), encoding='utf-8').read()
src = tpl.replace('--@@DATA@@', '\n'.join(lines)).replace('--@@LABELS@@', labels)
open(os.path.join(HERE, '..', 'out', 'GardenAssemble.lua'), 'w', encoding='utf-8').write(src)
print('GEN', len(src))
