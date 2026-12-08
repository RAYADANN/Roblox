import sys, os; sys.path.insert(0, os.path.dirname(__file__)); import icolib as L
th = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
sc = L.reset(); sc.render.resolution_x = 1800; sc.render.resolution_y = 520; sc.render.film_transparent=False
for i, t in enumerate(th):
    objs = L.load_blend(f'{L.UP}/themes/out/{t}/theme_{t}.blend', f'{L.UP}/themes/out/{t}/parts.json')
    for o in objs: o.location.x += (i - (len(th)-1)/2) * 5.0
L.rig_lights((0,0,2.5), s=2.5)
L.camera((0,0,2.5), 25, 8, 30, lens=50)
L.render('/home/claude/icons/out/themes.png')
