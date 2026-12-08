# Kart cases v2 builders. Requires caselib2 exec'd first.
import bpy, math
from mathutils import Vector

PAL = {
    'SkillCase':   dict(main='#1877FF', main2='#0A2E9E', sec='#22D3FF', sec2='#0A7FD6', trim='#FFD21E', trim2='#FF9A0A', acc='#FFFFFF', glow='#5CF4FF', dark='#0B1E5C', icon='bolt'),
    'EffectCase':  dict(main='#A23CFF', main2='#4A12B0', sec='#FF4FD2', sec2='#B0127E', trim='#2EE6FF', trim2='#0A86D0', acc='#FFFFFF', glow='#FF8CF0', dark='#2A0A5C', icon='star4'),
    'CarCase':     dict(main='#FF6A14', main2='#E8380A', sec='#FFD21E', sec2='#F08A0A', trim='#2E8CFF', trim2='#0E3FB8', acc='#FFFFFF', glow='#FFB81E', emis=1.5, dark='#1E2A55', icon='gear'),
    'DemonicCase': dict(main='#E8104A', main2='#6A0430', sec='#FFC21E', sec2='#FF6A0A', trim='#FF3A1A', trim2='#A80C0A', acc='#FFE24A', glow='#FFA21E', emis=1.7, dark='#3A0418', icon='demon',
                        horn='#FFF0C0', horn2='#FF4A12'),
}

def mats_for(name):
    P = PAL[name]
    return dict(
        main=mat(name + '_Main', P['main'], 'plastic', P['main2']),
        sec=mat(name + '_Sec', P['sec'], 'plastic', P['sec2']),
        trim=mat(name + '_Trim', P['trim'], 'plastic', P['trim2']),
        acc=mat(name + '_Acc', P['acc'], 'plastic', P.get('trim2')),
        glow=mat(name + '_Glow', P['glow'], 'glow', emis=P.get('emis', 2.2)),
        dark=mat(name + '_Inner', P['dark'], 'plastic', '#0A0618'),
        seam=mat(name + '_Seam', P['sec'], 'glow', emis=1.1),
        horn=mat(name + '_Horn', P.get('horn', P['trim']), 'plastic', P.get('horn2', P['trim2'])),
    )

# hinge position (Blender coords): back-top edge of body
HINGE = {'A': Vector((0, 1.40, 2.10)), 'B': Vector((0, 1.30, 1.75))}

TOP = 3.57  # top of lid3

def ex_skill(M, P, ox, B, BG, L, LG):
    L.append(cyl('socket', 0.55, 0.22, ox + Vector((0, 0, TOP + 0.08)), M['sec'], 16, bev=0.06, seg=2))
    pts = scaled(shape('bolt'), 1.35)
    L.append(prism('topBolt', pts, 0.42, ox + Vector((0, 0, TOP + 0.78)), M['trim'], 0.08, 2))
    LG.append(prism('topBoltG', scaled(shape('bolt'), 0.95), 0.46, ox + Vector((0, -0.02, TOP + 0.8)), M['glow'], 0.02, 1))

def ex_effect(M, P, ox, B, BG, L, LG):
    L.append(box('crBase', (1.9, 0.9, 0.2), ox + Vector((0, 0, TOP + 0.06)), M['trim'], 0.08, 2))
    for x, s_, tilt in ((-0.62, 0.8, 18), (0, 1.15, 0), (0.62, 0.8, -18)):
        d = [(0, 1.15 * s_), (0.3 * s_, 0.25 * s_), (0, -0.15 * s_), (-0.3 * s_, 0.25 * s_)]
        L.append(prism('crys', d, 0.5 * s_, ox + Vector((x, 0, TOP + 0.12)), M['sec'], 0.05, 1, rot=(math.radians(90), math.radians(tilt), 0)))
        LG.append(prism('crysG', scaled(d, 0.62, 0, 0.12 * s_), 0.54 * s_, ox + Vector((x, 0, TOP + 0.12)), M['glow'], 0.02, 1, rot=(math.radians(90), math.radians(tilt), 0)))

def ex_car(M, P, ox, B, BG, L, LG):
    z = TOP + 0.62
    L.append(box('tBase', (1.4, 0.7, 0.22), ox + Vector((0, 0, TOP + 0.06)), M['sec'], 0.08, 2))
    L.append(cyl('tire', 0.82, 0.5, ox + Vector((0, 0, z + 0.14)), M['dark'], 16, rot=(math.radians(90), 0, 0), bev=0.14, seg=1))
    L.append(cyl('rimw', 0.5, 0.58, ox + Vector((0, 0, z + 0.14)), M['sec'], 14, rot=(math.radians(90), 0, 0), bev=0.05, seg=1))
    LG.append(prism('hub', scaled(shape('octa'), 0.6), 0.64, ox + Vector((0, 0, z + 0.14)), M['glow'], 0.0, 1))

def ex_demon(M, P, ox, B, BG, L, LG):
    for sx in (-1, 1):
        L.append(horn('hornBig', ox + Vector((sx * 1.15, 0.1, TOP - 0.25)), M['horn'], sx, 1.2, 6, 7))
        B.append(horn('hornLow', ox + Vector((sx * 2.25, -0.3, 0.9)), M['horn'], sx, 0.5, 4, 6))
    for z in (2.42, 2.66):
        for sx in (-1, 1):
            LG.append(box('groove', (0.36, 0.06, 0.07), ox + Vector((sx * 0.72, -1.47, z)), M['glow'], 0, 1))
    for sx in (-1, 1):
        LG.append(box('grooveS', (0.06, 1.9, 0.07), ox + Vector((sx * 2.09, 0, 2.55)), M['glow'], 0, 1))
        for z in (0.82, 1.58):
            BG.append(box('grooveB', (0.06, 1.05, 0.06), ox + Vector((sx * 2.17, 0, z)), M['glow'], 0, 1))
    flame = [(-0.42, -0.5), (0.42, -0.5), (0.5, -0.05), (0.34, 0.25), (0.3, 0.05), (0.14, 0.32), (0.2, 0.62), (0.0, 0.45), (-0.1, 0.7), (-0.22, 0.3), (-0.34, 0.42), (-0.5, -0.05)]
    BG.append(prism('icon', scaled(flame, 1.0), 0.16, ox + Vector((0, -1.72, 1.18)), M['glow'], 0.03, 1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            L.append(cyl('spike', 0.24, 0.5, ox + Vector((sx * 1.98, sy * 1.36, 3.2)), M['acc'], 8, r2=0.0, bev=0.0))
    # fire crown
    for x, h in ((-0.6, 0.7), (-0.3, 0.95), (0, 1.25), (0.3, 0.95), (0.6, 0.7)):
        f = [(-0.2, 0), (0.2, 0), (0.12, h * 0.55), (0.0, h), (-0.12, h * 0.55)]
        LG.append(prism('flame', scaled(f, 0.8), 0.22, ox + Vector((x, 0, TOP - 0.05)), M['glow'], 0.0, 1))
        f2 = [(-0.28, 0), (0.28, 0), (0.17, h * 0.5), (0.0, h * 0.82 + 0.1), (-0.17, h * 0.5)]
        L.append(prism('flameO', f2, 0.16, ox + Vector((x, 0.12, TOP - 0.05)), M['trim'], 0.0, 1))

EXTRAS = {'SkillCase': ex_skill, 'EffectCase': ex_effect, 'CarCase': ex_car, 'DemonicCase': ex_demon}

def chest_A(name, x0=0.0):
    """Chunky royal chest (Pet Sim 99 MVP / Garg chest language): stepped blocks, fat corner pillars, big front plate."""
    M = mats_for(name); P = PAL[name]; ox = Vector((x0, 0, 0))
    B, BG, L, LG = [], [], [], []
    B.append(box('plinth', (4.45, 3.15, 0.42), ox + Vector((0, 0, 0.21)), M['trim'], 0.12, 2))
    B.append(box('body', (4.0, 2.75, 1.75), ox + Vector((0, 0, 1.25)), M['main'], 0.14, 2))
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.append(box('pillar', (0.78, 0.78, 1.72), ox + Vector((sx * 1.98, sy * 1.36, 1.25)), M['trim'], 0.16, 3))
            if sy < 0:  # gem on front pillars
                B.append(cyl('gem', 0.27, 0.14, ox + Vector((sx * 1.98, -1.76, 1.25)), M['acc'], 10, rot=(math.radians(90), 0, 0), bev=0.05, seg=1, r2=0.16))
            B.append(box('pfoot', (0.92, 0.92, 0.36), ox + Vector((sx * 1.98, sy * 1.36, 0.3)), M['sec'], 0.12, 2))
    B.append(box('rim', (4.25, 2.98, 0.3), ox + Vector((0, 0, 2.0)), M['trim'], 0.1, 2))
    # front & back straps
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.append(box('strap', (0.42, 0.16, 1.55), ox + Vector((sx * 1.12, sy * 1.42, 1.2)), M['sec'], 0.06, 2))
    # front plate with icon
    B.append(box('plate', (1.62, 0.34, 1.5), ox + Vector((0, -1.45, 1.2)), M['trim'], 0.16, 3))
    B.append(box('plateIn', (1.28, 0.2, 1.16), ox + Vector((0, -1.6, 1.2)), M['dark'], 0.1, 2))
    if P['icon'] != 'demon': BG.append(prism('icon', scaled(shape(P['icon']), 1.0), 0.16, ox + Vector((0, -1.72, 1.2)), M['glow'], 0.0 if P['icon'] == 'gear' else 0.035, 1))
    # side plates with small icon
    for sx in (-1, 1):
        B.append(box('splate', (0.24, 1.3, 1.1), ox + Vector((sx * 2.04, 0, 1.2)), M['sec'], 0.08, 2))
        BG.append(prism('sicon', scaled(shape('diamond'), 0.6), 0.1, ox + Vector((sx * 2.17, 0, 1.2)), M['glow'], 0.02, 1, rot=(math.radians(90), 0, math.radians(90))))
    # glow seam between body and lid
    BG.append(box('seam', (3.92, 2.66, 0.14), ox + Vector((0, 0, 2.18)), M['seam'], 0.04, 1))
    L.append(box('lidIn', (3.5, 2.3, 0.08), ox + Vector((0, 0.02, 2.235)), M['sec'], 0.03, 1))
    # ---- lid ----
    L.append(box('lid1', (4.15, 2.9, 0.55), ox + Vector((0, 0, 2.53)), M['main'], 0.14, 3))
    L.append(box('lid2', (3.55, 2.4, 0.5), ox + Vector((0, 0, 3.02)), M['main'], 0.16, 3, taper=(0.93, 0.9)))
    L.append(box('lid3', (2.3, 1.45, 0.34), ox + Vector((0, 0, 3.4)), M['sec'], 0.12, 3, taper=(0.9, 0.88)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            L.append(box('lcap', (0.86, 0.86, 0.62), ox + Vector((sx * 1.98, sy * 1.36, 2.55)), M['trim'], 0.16, 3))
            L.append(cyl('lstud', 0.26, 0.2, ox + Vector((sx * 1.98, sy * 1.36, 2.93)), M['sec'], 10, bev=0.05, seg=1))
    for sx in (-1, 1):  # lid straps over the top
        L.append(box('lstrapF', (0.44, 0.18, 0.62), ox + Vector((sx * 1.12, -1.46, 2.55)), M['sec'], 0.06, 2))
        L.append(box('lstrapT', (0.44, 2.5, 0.16), ox + Vector((sx * 1.12, 0, 3.27)), M['sec'], 0.06, 2, taper=(1, 0.95)))
    # lock tongue
    L.append(box('lock', (0.95, 0.4, 0.9), ox + Vector((0, -1.5, 2.25)), M['trim'], 0.12, 3))
    LG.append(prism('keyhole', scaled(shape('diamond'), 0.42), 0.1, ox + Vector((0, -1.72, 2.25)), M['glow'], 0.02, 1))
    ex = EXTRAS.get(name)
    if ex: ex(M, P, ox, B, BG, L, LG)
    return dict(Base=B, BaseGlow=BG, Lid=L, LidGlow=LG, M=M, style='A')

def chest_B(name, x0=0.0):
    """Armored loot case (RIVALS / Jump for Cases language): wide box, ribbed lid, rubber bumpers, latches."""
    M = mats_for(name); P = PAL[name]; ox = Vector((x0, 0, 0))
    B, BG, L, LG = [], [], [], []
    B.append(box('body', (4.6, 2.6, 1.5), ox + Vector((0, 0, 0.95)), M['main'], 0.16, 3))
    B.append(box('foot', (4.3, 2.3, 0.25), ox + Vector((0, 0, 0.12)), M['dark'], 0.08, 2))
    for sx in (-1, 1):
        for sy in (-1, 1):
            B.append(box('bump', (0.7, 0.7, 1.62), ox + Vector((sx * 2.12, sy * 1.12, 0.95)), M['trim'], 0.2, 3))
    for k in (-1, 0, 1):  # horizontal ribs on body
        pass
    B.append(box('band', (4.7, 2.7, 0.22), ox + Vector((0, 0, 1.55)), M['sec'], 0.08, 2))
    for sx in (-1, 1):
        B.append(box('latchB', (0.6, 0.22, 0.5), ox + Vector((sx * 1.2, -1.36, 1.28)), M['trim'], 0.08, 2))
        B.append(box('handle', (0.25, 1.2, 0.3), ox + Vector((sx * 2.42, 0, 1.25)), M['dark'], 0.1, 2))
    B.append(box('plate', (1.4, 0.24, 0.95), ox + Vector((0, -1.36, 0.95)), M['sec'], 0.12, 3))
    BG.append(prism('icon', scaled(shape(P['icon']), 0.62), 0.12, ox + Vector((0, -1.5, 0.95)), M['glow'], 0.03, 1))
    BG.append(box('seam', (4.45, 2.45, 0.12), ox + Vector((0, 0, 1.72)), M['glow'], 0.04, 1))
    L.append(box('lid', (4.6, 2.6, 0.75), ox + Vector((0, 0, 2.15)), M['main'], 0.2, 3, taper=(0.96, 0.92)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            L.append(box('lbump', (0.72, 0.72, 0.8), ox + Vector((sx * 2.12, sy * 1.12, 2.15)), M['trim'], 0.2, 3))
    for k in (-1, 0, 1):
        L.append(box('rib', (0.42 if k else 1.5, 2.3, 0.3), ox + Vector((k * 1.15, 0, 2.6)), M['sec'] if k else M['trim'], 0.1, 2))
    LG.append(prism('ticon', scaled(shape(P['icon']), 0.55), 0.1, ox + Vector((0, 0, 2.78)), M['glow'], 0.02, 1, rot=(0, 0, 0)))
    for sx in (-1, 1):
        L.append(box('latchL', (0.6, 0.24, 0.42), ox + Vector((sx * 1.2, -1.36, 1.92)), M['trim'], 0.08, 2))
        LG.append(box('latchG', (0.3, 0.06, 0.14), ox + Vector((sx * 1.2, -1.49, 1.95)), M['glow'], 0.02, 1))
    return dict(Base=B, BaseGlow=BG, Lid=L, LidGlow=LG, M=M, style='B')

def set_origin(o, p):
    from mathutils import Matrix
    o.data.transform(Matrix.Translation(o.location - p)); o.location = p

def finalize(name, parts, x0=0.0):
    out = {}
    for k in ('Base', 'BaseGlow', 'Lid', 'LidGlow'):
        if parts[k]: out[k] = group(parts[k], name + '_' + k)
    hinge = HINGE[parts['style']] + Vector((x0, 0, 0)); base0 = Vector((x0, 0, 0))
    set_origin(out['Base'], base0)
    set_origin(out['Lid'], hinge)
    if 'BaseGlow' in out:
        set_origin(out['BaseGlow'], base0); out['BaseGlow'].parent = out['Base']
    if 'LidGlow' in out:
        set_origin(out['LidGlow'], hinge); out['LidGlow'].parent = out['Lid']
        out['LidGlow'].location = (0, 0, 0)
    if 'BaseGlow' in out: out['BaseGlow'].location = (0, 0, 0)
    out['tris'] = sum(tris(o) for o in out.values())
    return out
