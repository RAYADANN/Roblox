import sys, os
from animlib import to_rbxmx, ground_report
import forest, pets, ice, desert
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'anims')
os.makedirs(OUT, exist_ok=True)
which = [x for x in sys.argv[1:] if not x.startswith('-')]
write = '-w' in sys.argv
for mk in forest.ALL + pets.ALL + ice.ALL + desert.ALL:
    a = mk()
    if which and a.name not in which: continue
    if a.rigname == 'Forest' and '-q' not in sys.argv and bool(which):
        print(a.name); print(ground_report(a))
    if write:
        x = to_rbxmx(a); open(os.path.join(OUT, a.name + '.rbxmx'), 'w').write(x)
        print('wrote', a.name, len(x) // 1024, 'KB', 'frames', len(a.frames()))
