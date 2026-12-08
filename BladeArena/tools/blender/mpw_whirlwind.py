# BladeArena — masterpiece skin «Whirlwind» (concept A «Вихрь» -> final) on the Kunai A v3 base.
# Idea: kunai of the wind god — the guard IS a giant two-layer fuma shuriken (spins), the blade is wrapped by two
# volumetric wind streams (painted ribbons with a tip-ward gradient + white leading edge + neon edge line), a crimson
# ninja scarf is tied to the pommel ring. Daniil 21.11: the shuriken must sit tight on the knife (no gap / offset).
# The two shuriken plates sandwich the thin blade root / tang, so the spin never clips the body.
# Units m, +Y = towards tip, +X = bottom in the side view, Z = thickness (x FAT in finishT).
# exec() in Blender:  exec(open(r"...\kn2_run.py").read()); exec(open(r"...\mpw_whirlwind.py").read()); then w_build(), w_wip("v1") ...
import bpy, math, json
from mathutils import Vector, Matrix
OUT_IMG = ROOT + r"\docs\references\weapons\masterpiece\whirlwind"
MOD = ROOT + r"\assets\models\masterpiece\whirlwind"
OUT_TEX = MOD
TAG = "Whirlwind"
if "WIND" not in SLOTS: SLOTS.append("WIND")
WIND = SLOTS.index("WIND")
_PAL0.setdefault("WIND", ("#022E52", "#04A6BE", "#22E8D6", "#D8FFFA")); PAL.setdefault("WIND", _PAL0["WIND"])
GLOW_COL.update({"whirlteal": ("#14FFD4", "#F0FFFC"), "whirlred": ("#FF1E4A", "#FFE8EC")})
SKINS["whirlwind"] = dict(glow="whirlteal", gem="whirlred", rim="#8EEFFF", pal={
    "STEEL": ("#46687C", "#C4E4EE", "#F6FFFF", "#FFFFFF"), "BLUE": ("#02343E", "#08949A", "#38EAD2", "#DCFFF8"),
    "NAVY": ("#050C1C", "#0C2240", "#1C4670", "#86B0D8"), "RED": ("#4A0010", "#C80E2C", "#FF4258", "#FFD4D6"),
    "BRASS": ("#7A3C00", "#E8A418", "#FFDC5C", "#FFFCE0"), "GUN": ("#080C14", "#1A2432", "#3A4A5E", "#9CB0C4"),
    "WHITE": ("#7E96A2", "#E2F4F4", "#FFFFFF", "#FFFFFF"), "WRAP": ("#26000A", "#680818", "#A8162C", "#FF98A6"),
    "WIND": ("#022E52", "#04A6BE", "#22E8D6", "#D8FFFA")})
P = dict(PS=0.034, R=0.048, ZL=0.0088, PH=0.0030, TIP=0.206, BY0=0.024, RC2=-0.1175, WY0=0.084, WY1=0.198,
         Rb=0.84, spt=16, wind_w=0.0120, wind_turns=1.0, wind_rx=0.033, wind_rz=0.0092, scarf=1.0, inset=0.011, wglow=0.0013)

def to_gem(k, objs):
    objs = objs if isinstance(objs, (list, tuple)) else [objs]
    for o in objs:
        for lst in (k.glow, k.parts, k.hull):
            if o in lst: lst.remove(o)
        k.gems.append(o)

def pinwheel(cx, cy, R, rin, n=4, a0=math.pi / 4, sweep=0.42, m=6):
    pts = []
    for i in range(n):
        ac = a0 + 2 * math.pi * i / n; av = ac - math.pi / n; at = ac + sweep; an = ac + math.pi / n
        for j in range(m):
            s = j / m; a = av + (at - av) * s; r = rin + (R - rin) * s ** 1.7
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        for j in range(m):
            s = j / m; a = at + (an - at) * s; r = R - (R - rin) * s ** 0.45
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return ccw(pts)

def grad_tweak(skin, slot, y0, y1, base_mul, tip_col, tip_amt=0.5, tip_from=0.55, mid_mul="#FFFFFF", mid_pos=0.55):
    """painted material: multiply by base_mul at y0 (-> white at mid) and screen tip_col towards y1 (object Y, post grip shift)."""
    m = bpy.data.materials[f"KS1_{skin}_{slot}"]; nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n for n in N if n.type == 'EMISSION'][0]; src = em.inputs['Color'].links[0].from_socket
    tc = [n for n in N if n.type == 'TEX_COORD'][0]
    sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = y0; mr.inputs['From Max'].default_value = y1
    L(sp.outputs['Y'], mr.inputs['Value'])
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = 0.0; cr.elements[0].color = (*srgb(base_mul), 1); cr.elements[1].position = mid_pos; cr.elements[1].color = (*srgb(mid_mul), 1)
    L(mr.outputs['Result'], rp.inputs['Fac'])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7])
    tm = N.new('ShaderNodeMapRange'); tm.inputs['From Min'].default_value = tip_from; tm.inputs['From Max'].default_value = 1.0
    tm.inputs['To Max'].default_value = tip_amt; L(mr.outputs['Result'], tm.inputs['Value'])
    scr = N.new('ShaderNodeMix'); scr.data_type = 'RGBA'; scr.blend_type = 'SCREEN'
    L(tm.outputs['Result'], scr.inputs[0]); L(mul.outputs[2], scr.inputs[6]); scr.inputs[7].default_value = (*srgb(tip_col), 1)
    L(scr.outputs[2], em.inputs['Color'])

def wind_ribbon(k, y0, y1, turns, a0, Rx, Rz, wf, tf, spt=None, bowk=0.30, edge_glow=True):
    spt = spt or P["spt"]
    """volumetric wind stream: crescent-section band (broad face outward) on a helix around the blade."""
    N = max(8, int(turns * spt) + 1); rings = []; glow_rings = []
    for i in range(N):
        f = i / (N - 1); th = a0 + 2 * math.pi * turns * f
        p = Vector((Rx(f) * math.cos(th), y0 + (y1 - y0) * f, Rz(f) * math.sin(th)))
        f2 = min(1.0, f + 1e-3); th2 = a0 + 2 * math.pi * turns * f2; f1 = max(0.0, f - 1e-3); th1 = a0 + 2 * math.pi * turns * f1
        q2 = Vector((Rx(f2) * math.cos(th2), y0 + (y1 - y0) * f2, Rz(f2) * math.sin(th2)))
        q1 = Vector((Rx(f1) * math.cos(th1), y0 + (y1 - y0) * f1, Rz(f1) * math.sin(th1)))
        tg = (q2 - q1).normalized(); rad = Vector((math.cos(th), 0, math.sin(th)))
        b1 = (rad - tg * rad.dot(tg)).normalized(); b2 = tg.cross(b1).normalized()
        if b2.y < 0: b2 = -b2
        w = wf(f); t = tf(f); bow = bowk * w
        pt = lambda s, sg: p + b2 * (0.5 * w * s) + b1 * (bow * (1 - s * s) + sg * t * math.sqrt(max(0.0, 1 - s * s)))
        rings.append([tuple(pt(s, 1)) for s in (-1.0, -0.5, 0.0, 0.5, 1.0)] + [tuple(pt(s, -1)) for s in (0.5, 0.0, -0.5)])
        c = p + b2 * (0.5 * w + 0.0002); r = P["wglow"] * min(1.0, w / 0.005)
        glow_rings.append([tuple(c + b1 * r * math.cos(2 * math.pi * q / 3) + b2 * r * math.sin(2 * math.pi * q / 3)) for q in range(3)])
    sm_ = [WIND, WIND, WIND, WHITE, WIND, WIND, WIND, WIND]
    k.loft(rings, lambda i: sm_[i], cap0=WIND, cap1=WIND, hull=True, glow=False)
    if edge_glow: k.loft(glow_rings, lambda i: 0, cap0=0, cap1=0, hull=False, glow=True)

def gslab(k, poly, z0, sgn, h=0.0002):
    """thin glow decal on one face (sgn=+1 front / -1 back): bare 2-ring slab, no ink, no outline."""
    k.slab(poly, h, 0.0, BLUE, zc=sgn * (z0 + h), hull=False, glow=True, ink=False)

def plate_s(k, poly, z0, sgn, h, ch, mat):
    """painted plate on one face only; back face = x-mirrored poly rotated 180 deg about Y (keeps normals)."""
    if sgn > 0: return k.plate(poly, z0, h, ch, mat, both=False)
    s0 = snap(k); k.plate(ccw([(-x, y) for (x, y) in poly]), z0, h, ch, mat, both=False)
    xform_since(k, s0, Matrix.Rotation(math.pi, 4, 'Y'))

def tomoe(k, cx, cy, z0, R=0.0060, n=3, a0=0.3):
    for i in range(n):
        a = a0 + 2 * math.pi * i / n
        hc = (cx + 0.0036 * math.cos(a), cy + 0.0036 * math.sin(a))
        for sg in (1, -1): gslab(k, circle(hc[0], hc[1], 0.0021, 6), z0, sg)
        pts = [(cx + (0.0036 + 0.0022 * s) * math.cos(a + 1.9 * s), cy + (0.0036 + 0.0022 * s) * math.sin(a + 1.9 * s)) for s in [j / 3 for j in range(4)]]
        for sg in (1, -1): gslab(k, band(pts, [0.0040 * (1 - s) + 0.0004 for s in [j / 3 for j in range(4)]]), z0, sg)

def Wbase(t):
    if t < 0.40: return 0.0085 + 0.0125 * sm(t / 0.40)
    if t < 0.555: return 0.0210 - 0.0105 * sm((t - 0.40) / 0.155)
    if t < 0.60: return 0.0105 + 0.0060 * sm((t - 0.555) / 0.045)
    return 0.0165 * (1 - ((t - 0.60) / 0.40) ** 1.15) + 0.0002

def build_whirlwind():
    k = KitK2(TAG, "whirlwind")
    PS, R, ZL, TIP, BY0 = P["PS"], P["R"], P["ZL"], P["TIP"], P["BY0"]
    # ---- blade: wind arrowhead, two swept lobes, slightly asymmetric (twisted gust); thin root between the shuriken plates
    path = lambda t: (0.0, BY0 + (TIP - BY0) * t)
    Wl = Wbase; Wr = lambda t: Wbase(max(0.0, t - 0.035 * math.sin(math.pi * t)))
    T = lambda t: 0.0036 * (1 - t) ** 0.5 + 0.0004
    ts = [0, .2, .33, .40, .47, .555, .60, .68, .78, .88, .96, 1]
    cblade(k, path, ts, Wl, Wr, T, edge=STEEL, face=BLUE, inlay=NAVY)
    k.gline(path, [0.33, .45, .58, .71, .84], lambda t: 0.0012, lambda t: T(t) + 0.0006 * (1 - t))
    # ---- flat tang under the shuriken (thin: |z| < plates) + gold collar on the handle top
    k.slab(ccw([(-0.0105, -0.021), (0.0105, -0.021), (0.0118, 0.004), (0.0086, BY0 + 0.003), (-0.0086, BY0 + 0.003), (-0.0118, 0.004)]),
           0.0040, 0.0008, GUN)
    k.plate(ccw([(-0.0062, -0.017), (0.0062, -0.017), (0.0070, 0.002), (0.0050, 0.014), (-0.0050, 0.014), (-0.0070, 0.002)]), 0.0040, 0.0004, 0.0003, NAVY)
    k.tube(-0.0235, -0.0170, 0.0142, 0.0132, BRASS, n=12, ch=0.0007)
    k.tube(-0.0214, -0.0191, 0.0146, 0.0136, n=12, ink=False, glow=True, hull=False)
    # ---- handle: crimson wraps over navy core, gold ring band; pommel neck; ring tight on the neck
    k.tube(-0.090, -0.019, 0.0108, 0.0098, NAVY, n=10, ink=False)
    k.wraps2(-0.0855, 5, 0.0110, 0.0022, 0.0128, 0.0118, RED, ring_at=2, ring_mat=BRASS, tilts=(0.30, -0.30))
    pommel_neck(k, STEEL, BRASS)
    RC2 = P["RC2"]
    k.ring(0, RC2, 0.0182, 0.0112, 0.0050, 0.0008, STEEL, inner=NAVY, n=16)
    k.ring(0, RC2, 0.0166, 0.0152, 0.0055, 0.0, BRASS, n=16, hull=False, ink=False)
    k.ring(0, RC2, 0.0134, 0.0122, 0.0056, 0.0, n=16, ink=False, glow=True, hull=False)
    # ---- giant fuma shuriken: two plates sandwiching the blade root (spins about the face normal)
    k.begin("Shuriken", anim="Spin", axis="Z", speed=420, pivot=(0.0, PS, 0.0),
            note="two-plate fuma shuriken guard spins about the face normal 420 deg/s (x2 while flying); plates sandwich the blade root, no clipping")
    PH = P["PH"]; pol = lambda r, a: (r * math.cos(a), PS + r * math.sin(a))
    # front plate: 4 big diagonal arms; back plate: 4 shorter arms rotated 45 deg -> reads as one 8-point fuma from any side
    for sgn, a0, RR in ((1, math.pi / 4, R), (-1, 0.0, R * P["Rb"])):
        pw = pinwheel(0, PS, RR, 0.013, a0=a0, sweep=0.55, m=5)
        pin = pinwheel(0, PS, RR - P["inset"] * RR / R, 0.015, a0=a0, sweep=0.55, m=5)
        k.slab(pw, PH, 0.0007, STEEL, side=GUN, zc=sgn * ZL)
        plate_s(k, pin, ZL + PH, sgn, 0.0005, 0.0004, RED)
        for i in range(4):
            ac = a0 + math.pi / 2 * i
            lp, _ = leaf_poly(pol(0.019 * RR / R, ac + 0.20), pol(0.043 * RR / R, ac + 0.48), 0.0040, bend=-0.06, n=4)
            gslab(k, lp, ZL + PH + 0.0005, sgn)
        k.ring(0, PS, 0.0160, 0.0094, PH + 0.0007, 0.0007, BRASS, inner=GUN, n=12, zc=sgn * ZL, hull=False)
        k.ring(0, PS, 0.0180, 0.0166, PH - 0.0002, 0.0, n=12, zc=sgn * ZL, ink=False, glow=True, hull=False)
    k.plate(circle(0, PS, 0.0098, 12), ZL + PH - 0.0006, 0.0008, 0.0004, NAVY)
    tomoe(k, 0, PS, ZL + PH + 0.0002)
    k.gem(0, PS, 0.0016, ZL + PH + 0.0006, h=0.0010, n=6, bezel=None)
    k.end()
    # ---- wind streams around the blade (sway about the blade axis)
    k.begin("Wind", anim="Sway", axis="Y", amp=16, freq=0.9, pivot=(0.0, P["WY0"], 0.0),
            note="two wind streams twist back and forth around the blade axis +-16 deg 0.9 Hz (reads as swirling wind)")
    wmax, rx, rz = P["wind_w"], P["wind_rx"], P["wind_rz"]
    for a0 in (0.0, math.pi):
        wind_ribbon(k, P["WY0"], P["WY1"], P["wind_turns"], a0,
                    lambda f: rx * (1 - f) ** 0.8 + 0.009, lambda f: rz - 0.0030 * f,
                    lambda f: wmax * sm(f / 0.28) * (1 - f) ** 0.55 + 0.0005, lambda f: 0.0011 * (1 - 0.5 * f) + 0.0002)
    k.end()
    # ---- crimson ninja scarf knotted on the ring (short tails, total length <= 0.38)
    KY = RC2 - 0.0182
    k.begin("Scarf", anim="Sway", axis="Z", amp=12, freq=1.5, pivot=(0.0, KY, 0.0),
            note="scarf tails flutter +-12 deg 1.5 Hz around the knot; stream behind on throw")
    k.slab(ell(0.0, KY - 0.0004, 0.0062, 0.0050, 0.0, 12), 0.0064, 0.0008, RED)
    for sx in (1, -1):
        s0 = snap(k)
        k.ring(0, 0, 0.0056, 0.0024, 0.0030, 0.0006, RED, inner=WRAP, n=8, sx=1.5, hull=False)
        xform_since(k, s0, Matrix.Translation((sx * 0.0090, KY + 0.0012, 0)) @ Matrix.Rotation(sx * 0.35, 4, 'Z'))
    sc = P["scarf"]
    for (x0, dx, L, w0, ph) in ((0.0020, 0.028, 0.030, 0.0125, 0.0), (-0.0020, -0.014, 0.026, 0.0105, 1.7)):
        pts = []; ws = []
        for i in range(7):
            f = i / 6
            pts.append((x0 + dx * sc * f ** 1.2 + 0.0035 * math.sin(2 * math.pi * f + ph) * f, KY - 0.0040 - L * sc * f))
            ws.append(w0 * (1 - 0.40 * f) * (0.85 + 0.15 * math.cos(2 * math.pi * 1.5 * f + ph)))
        poly = band(pts, ws)
        n = len(pts); Rr = poly[:n] if True else None
        dlast = (Vector(pts[-1]) - Vector(pts[-2])).normalized()
        notch = tuple(Vector(pts[-1]) - dlast * 0.0045)
        Rs = []; Ls = []
        for i, p_ in enumerate(pts):
            a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(n - 1, i + 1)]); d = (b - a).normalized(); nn = Vector((-d.y, d.x)) * (ws[i] / 2)
            Ls.append((p_[0] + nn.x, p_[1] + nn.y)); Rs.append((p_[0] - nn.x, p_[1] - nn.y))
        k.slab(ccw(Rs + [notch] + Ls[::-1]), 0.0013, 0.0005, RED)
        k.ribbon(pts[1:-1], 0.0016, 0.0013, 0.0002, BRASS)
    k.end()
    fx = kfx2((0.0, TIP), (0, 0.100, 0.005), (0, 0.170, 0.004), ew=0.030, ey=0.100,
              extra={"Ring": (0, RC2), "Shuriken": (0, PS, 0.0), "Scarf": (0.012, KY - 0.020, 0.0)})
    body = finishK2(k, fx, (0.0, TIP))
    # gradients: blade face deep->bright to the tip; wind deep sea-blue at the root -> mint/white at the tip
    grad_tweak("whirlwind", "BLUE", 0.090, 0.243, "#3A6AD0", "#E8FFFA", tip_amt=0.45)
    grad_tweak("whirlwind", "WIND", 0.118, 0.236, "#4A86FF", "#E8FFFA", tip_amt=0.22, tip_from=0.60, mid_mul="#70FFEA", mid_pos=1.0)
    return body

BUILDERS[TAG] = build_whirlwind; NAMES[TAG] = "whirlwind"

def w_build(**kw):
    P.update(kw)
    for c in list(bpy.data.collections):
        if c.name.startswith("KN2_Kunai_MP_"):
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
            bpy.data.collections.remove(c)
    return build([TAG])[TAG]

def pose_w(body, mode):
    if mode == "low":   # 3/4 from below, tip receding — like the knife in the first-person hand
        body.matrix_world = Matrix.Rotation(math.radians(-38), 4, 'Z') @ Matrix.Rotation(math.radians(-58), 4, 'X') @ Matrix.Rotation(math.radians(-35), 4, 'Y')
        body.location = (0, 0, 0)
    else: pose(body, mode)

def w_render(mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(TAG)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{TAG}_Body"]; keep = body.matrix_world.copy()
    pose_w(body, mode); frame(cam, body, 1.10 if mode == "low" else 1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def w_wip(ver, samples=20, modes=("hero", "side", "low")):
    for m in modes: w_render(m, OUT_IMG + rf"\_wip\{ver}_{m}.png", res=(1200, 750), samples=samples)

def w_final(samples=64):
    st = stats(TAG)
    bake_export(TAG)
    set_preview(TAG, True)
    for m in ("hero", "side", "low"): w_render(m, OUT_IMG + rf"\whirlwind_{m}.png", samples=samples)
    for i, ph in enumerate((0.0, 1.0)):
        keep = anim_pose(TAG, ph)
        w_render("side", OUT_IMG + rf"\_wip\motion{i}.png", res=(1400, 875), samples=32)
        w_render("hero", OUT_IMG + rf"\_wip\motion_hero{i}.png", res=(1200, 750), samples=32)
        for o, m in keep: o.matrix_basis = m
    set_preview(TAG, False)
    bpy.context.view_layer.update(); body = bpy.data.objects[f"{TAG}_Body"]
    pts = [o.matrix_world @ Vector(c) for o in all_meshes(body) for c in o.bound_box]
    st["len"] = round(max(p.y for p in pts) - min(p.y for p in pts), 4); st["wid"] = round(max(p.x for p in pts) - min(p.x for p in pts), 4)
    st["anchors"] = {n: [round(v, 4) for v in bpy.data.objects[f"{TAG}_{n}"].location] for n in ("Grip", "Tip", "TrailA", "TrailB")}
    anims = {}
    for o in bpy.data.objects:
        if o.name.startswith(TAG + "_Anim_") and "Anim" in o.keys():
            d = {k_: o[k_] for k_ in ("Anim", "Axis", "Speed", "Amp", "Freq", "Note") if k_ in o.keys()}
            d["pivot_rel_body"] = [round(v, 5) for v in o.location]; d["children"] = sorted(c.name for c in o.children); anims[o.name] = d
    json.dump(anims, open(MOD + r"\anim_parts.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    json.dump(st, open(OUT_IMG + r"\_wip\_stats.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    return st
