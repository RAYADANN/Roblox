# Twin Fang "Rainbow Crystal" RECOLOR (21.11): same mesh as build_crystal (tw1_skins.py), 4 premium crystal colourways A..D.
# The blade uses ONE painted slot (BLUE, grey ramp) whose bake is remapped by crystal_tint(): gradient along the blade (t: root->tip
# per half), opal / aurora warps, spectral "fire" flashes, inner Voronoi facets + fractures, glowing centre facet.
# exec() after tw1_run.py. Then rc_build(v), rc_bake(v), rc_render(v).
import bpy, math
from mathutils import Matrix
RC_OUT = OUT_IMG + r"\_wip\rc"
SILVER = ("#4A5070", "#B8C0E0", "#EEF2FF", "#FFFFFF")
GREY = ("#34344A", "#9A9AB0", "#E4E4F0", "#FFFFFF")
RCV = {
 "A": dict(name="Amethyst Frost", glow=("#A060FF", "#F6EEFF"), gem=("#8A3AFF", "#D8B8FF"), rim="#E8DCFF", heart=False,
   pal={"WHITE": ("#160632", "#45168A", "#7A44D0", "#D8C0FF"), "BRASS": SILVER, "STEEL": SILVER, "BLUE": GREY,
        "NAVY": ("#B8A8F0", "#F0E8FF", "#FFFFFF", "#FFFFFF")},
   stops=[(0.0, "#1A0538", "#5A12B8", "#A060FF"), (0.30, "#24075A", "#7A2AE8", "#BC8AFF"), (0.58, "#33269A", "#9C88F6", "#DCD2FF"),
          (0.84, "#4E68B8", "#CFE2FF", "#F2F8FF"), (1.0, "#6A8AC8", "#EEF8FF", "#FFFFFF")],
   key=dict(kt=1.0, kn=0.10), core=("#F2D8FF", 0.85), frac=0.45, jit=0.55, flash=None, stars=0.0),
 "B": dict(name="Rose Opal", glow=("#FF3AA8", "#FFE6F4"), gem=("#2AE8C0", "#B8FFEE"), rim="#FFE0F0", heart=True,
   pal={"WHITE": ("#A07890", "#F8E2EE", "#FFF6FA", "#FFFFFF"), "BRASS": GOLD, "STEEL": GOLD, "BLUE": GREY,
        "NAVY": ("#F0B8D8", "#FFF0F8", "#FFFFFF", "#FFFFFF")},
   stops=[(0.0, "#5A0838", "#D81E7E", "#FF7ABE"), (0.45, "#6E1250", "#F2489E", "#FFA8D6"), (0.80, "#7E3070", "#FF86C2", "#FFD8EE"),
          (1.0, "#8A4A80", "#FFB8DC", "#FFF4FA")],
   key=dict(kt=1.0, kn=0.25, ns=90), core=("#FFE0F2", 0.75), frac=0.30, jit=0.35,
   flash=dict(scale=70, thr=0.56, amt=0.70, cols=["#7AFFE0", "#8AC8FF", "#C8A0FF", "#FFE08A", "#7AFFE0"]), stars=0.0),
 "C": dict(name="Aurora", glow=("#2AF0D0", "#E8FFFA"), gem=("#8A40FF", "#D0B0FF"), rim="#D0FFF6", heart=False,
   pal={"WHITE": ("#061A2E", "#0E3A5A", "#1E6A88", "#A0E0F0"), "BRASS": ("#3A5A70", "#A8D0E0", "#E8FAFF", "#FFFFFF"),
        "STEEL": ("#3A5A70", "#A8D0E0", "#E8FAFF", "#FFFFFF"), "BLUE": GREY, "NAVY": ("#A8F0E8", "#ECFFFC", "#FFFFFF", "#FFFFFF")},
   stops=[(0.0, "#02283A", "#079AA6", "#4CF0DE"), (0.28, "#03384A", "#0FC8BE", "#86FFE6"), (0.52, "#0A2A6C", "#2878E8", "#86C6FF"),
          (0.76, "#28096A", "#7838E8", "#C6A0FF"), (1.0, "#3C0A5C", "#B048F0", "#F2C8FF")],
   key=dict(kt=0.85, kn=0.18, ns=60, ks=0.16, fx=420.0, fy=55.0, fn=7.0), core=("#D8FFF6", 0.80), frac=0.30, jit=0.35,
   flash=None, stars=0.9),
 "D": dict(name="Black Opal Prism", glow=("#FF4AC8", "#FFE8F8"), gem=("#22C8FF", "#C8F4FF"), rim="#C8D0FF", heart=False,
   pal={"WHITE": ("#8A90B8", "#EEF0FF", "#FFFFFF", "#FFFFFF"), "BRASS": GOLD, "STEEL": GOLD, "BLUE": GREY,
        "NAVY": ("#3A3A90", "#8A90E0", "#D0D4FF", "#FFFFFF")},
   stops=[(0.0, "#070624", "#1C1A6A", "#4A4CC0"), (0.55, "#0C0C3A", "#2A2C8E", "#6A72DA"), (0.85, "#202A70", "#5A6AC8", "#B8C4FF"),
          (1.0, "#4A5AA8", "#C0CCFF", "#FFFFFF")],
   key=dict(kt=1.0, kn=0.06), core=("#E8ECFF", 0.70), frac=0.35, jit=0.45, rimd=0.35,
   flash=dict(scale=95, thr=0.50, amt=0.95, cols=["#FF2E7A", "#FF8A1E", "#FFE22E", "#2EE87A", "#22B4FF", "#8A40FF", "#FF2E7A"]),
   stars=0.7),
}

def rc_skin(v):
    s = RCV[v]; key = f"rc{v}"
    GLOW_COL[key + "g"] = s["glow"]; GLOW_COL[key + "m"] = s["gem"]
    pal = dict(SKINS["crystal"]["pal"]); pal.update(s["pal"])
    SKINS[key] = dict(glow=key + "g", gem=key + "m", rim=s["rim"], pal=pal)
    return key

def _ramp(N, stops, idx):
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = stops[0][0]; cr.elements[0].color = (*srgb(stops[0][idx]), 1)
    cr.elements[1].position = stops[-1][0]; cr.elements[1].color = (*srgb(stops[-1][idx]), 1)
    for st in stops[1:-1]:
        e = cr.elements.new(st[0]); e.color = (*srgb(st[idx]), 1)
    return rp

def crystal_tint(m, s):
    nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n for n in N if n.type == 'EMISSION'][0]; final = em.inputs['Color'].links[0].from_node
    src = final.inputs[7].links[0].from_socket
    def M(op, a, b=None, clamp=False):
        n = N.new('ShaderNodeMath'); n.operation = op; n.use_clamp = clamp
        for i, x in enumerate((a, b)):
            if x is None: continue
            if isinstance(x, (int, float)): n.inputs[i].default_value = x
            else: L(x, n.inputs[i])
        return n.outputs[0]
    def MR(v, a, b, c=0.0, d=1.0):
        n = N.new('ShaderNodeMapRange'); n.interpolation_type = 'SMOOTHSTEP'
        n.inputs['From Min'].default_value = a; n.inputs['From Max'].default_value = b
        n.inputs['To Min'].default_value = c; n.inputs['To Max'].default_value = d; L(v, n.inputs['Value']); return n.outputs[0]
    def MIX(f, a, b, blend='MIX'):
        n = N.new('ShaderNodeMix'); n.data_type = 'RGBA'; n.blend_type = blend
        if isinstance(f, (int, float)): n.inputs[0].default_value = f
        else: L(f, n.inputs[0])
        for i, x in ((6, a), (7, b)):
            if isinstance(x, str): n.inputs[i].default_value = (*srgb(x), 1)
            else: L(x, n.inputs[i])
        return n.outputs[2]
    def VS(sc):
        n = N.new('ShaderNodeVectorMath'); n.operation = 'MULTIPLY'; n.inputs[1].default_value = sc; L(tc.outputs['Object'], n.inputs[0]); return n.outputs[0]
    tc = N.new('ShaderNodeTexCoord'); sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    x, y = sp.outputs['X'], sp.outputs['Y']
    ay = M('ABSOLUTE', y); g = M('GREATER_THAN', y, 0.0)
    den = M('MULTIPLY_ADD', g, 0.037); den.node.inputs[2].default_value = 0.120
    a = M('SUBTRACT', ay, 0.045); t = M('DIVIDE', a, den, clamp=True)
    blade = M('GREATER_THAN', a, 0.0)
    K = s["key"]
    nz = N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 1.0; nz.inputs['Detail'].default_value = 2.0
    ns = K.get("ns", 40); L(VS((ns, ns * 0.3, ns)), nz.inputs['Vector']); nf = M('SUBTRACT', nz.outputs['Fac'], 0.5)
    key = M('MULTIPLY_ADD', t, K["kt"]); L(M('MULTIPLY', nf, K["kn"]), key.node.inputs[2])
    if K.get("ks"):
        ph = M('MULTIPLY_ADD', x, K["fx"]); L(M('MULTIPLY_ADD', y, K["fy"]), ph.node.inputs[2])
        M_ = ph.node.inputs[2].links[0].from_node; L(M('MULTIPLY', nz.outputs['Fac'], K["fn"]), M_.inputs[2])
        key = M('ADD', key, M('MULTIPLY', M('SINE', ph), K["ks"]))
    key = M('ADD', key, 0.0, clamp=True)
    # inner facets: per-Voronoi-cell brightness jitter of the painted light value
    vo = N.new('ShaderNodeTexVoronoi'); vo.inputs['Scale'].default_value = 1.0; L(VS((150, 45, 150)), vo.inputs['Vector'])
    cbw = N.new('ShaderNodeRGBToBW'); L(vo.outputs['Color'], cbw.inputs[0])
    lbw = N.new('ShaderNodeRGBToBW'); L(src, lbw.inputs[0]); lum = lbw.outputs[0]
    jit = M('MULTIPLY_ADD', M('SUBTRACT', cbw.outputs[0], 0.5), s["jit"]); jit.node.inputs[2].default_value = 1.0
    lum2 = M('MULTIPLY', lum, M('ADD', M('MULTIPLY', M('SUBTRACT', jit, 1.0), blade), 1.0))
    f1 = MR(lum2, 0.06, 0.50); f2 = MR(lum2, 0.62, 1.0)
    D_, Mi, Li = (_ramp(N, s["stops"], i) for i in (1, 2, 3))
    for r in (D_, Mi, Li): L(key, r.inputs['Fac'])
    col = MIX(f1, D_.outputs['Color'], Mi.outputs['Color']); col = MIX(f2, col, Li.outputs['Color'])
    # fractures (Voronoi cell edges) -> light lines inside the crystal
    ve = N.new('ShaderNodeTexVoronoi'); ve.feature = 'DISTANCE_TO_EDGE'; ve.inputs['Scale'].default_value = 1.0
    L(VS((110, 32, 110)), ve.inputs['Vector'])
    fr = M('MULTIPLY', MR(ve.outputs['Distance'], 0.0, 0.05, 1.0, 0.0), s["frac"] * 1.3); fr = M('MULTIPLY', fr, blade)
    col = MIX(fr, col, Li.outputs['Color'])
    # spectral / opal flashes
    if s["flash"]:
        F = s["flash"]; n2 = N.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = 1.0; n2.inputs['Detail'].default_value = 3.0
        L(VS((F["scale"], F["scale"] * 0.30, F["scale"])), n2.inputs['Vector'])
        n3 = N.new('ShaderNodeTexNoise'); n3.inputs['Scale'].default_value = 1.0; n3.inputs['Detail'].default_value = 1.0
        L(VS((F["scale"] * 0.7, F["scale"] * 0.5, F["scale"] * 0.7)), n3.inputs['Vector'])
        hr = N.new('ShaderNodeValToRGB'); cr = hr.color_ramp; cr.interpolation = 'LINEAR'; cs = F["cols"]
        cr.elements[0].position = 0.25; cr.elements[0].color = (*srgb(cs[0]), 1)
        cr.elements[1].position = 0.75; cr.elements[1].color = (*srgb(cs[-1]), 1)
        for i, c_ in enumerate(cs[1:-1]):
            e = cr.elements.new(0.25 + 0.5 * (i + 1) / (len(cs) - 1)); e.color = (*srgb(c_), 1)
        L(n3.outputs['Fac'], hr.inputs['Fac'])
        fl = M('MULTIPLY', MR(n2.outputs['Fac'], F["thr"], F["thr"] + 0.07), F["amt"])
        fl = M('MULTIPLY', M('MULTIPLY', fl, blade), M('ADD', M('MULTIPLY', f1, 0.6), 0.4))
        flc = MIX(M('MULTIPLY', f2, 0.55), hr.outputs['Color'], "#FFFFFF")
        col = MIX(fl, col, flc)
    # volume: outer facets sink to the deep colour, centre stays lit (bright core / dark rim gem read)
    rimf = M('MULTIPLY', MR(M('ABSOLUTE', x), 0.0040, 0.0105), s.get("rimd", 0.55))
    col = MIX(M('MULTIPLY', rimf, blade), col, D_.outputs['Color'])
    # glowing centre facet
    cc, ca = s["core"]
    core = MR(M('ABSOLUTE', x), 0.0008, 0.0042, 1.0, 0.0)
    core = M('MULTIPLY', M('MULTIPLY', core, blade), M('MULTIPLY_ADD', t, -0.35))
    core.node.inputs[2].default_value = 1.0
    col = MIX(M('MULTIPLY', core, ca), col, cc, 'MIX')
    # starry specks
    if s["stars"]:
        vs = N.new('ShaderNodeTexVoronoi'); vs.inputs['Scale'].default_value = 1.0; vs.inputs['Randomness'].default_value = 1.0
        L(VS((520, 260, 520)), vs.inputs['Vector'])
        sb = N.new('ShaderNodeRGBToBW'); L(vs.outputs['Color'], sb.inputs[0])
        st = M('MULTIPLY', MR(vs.outputs['Distance'], 0.16, 0.06), MR(sb.outputs[0], 0.62, 0.70))
        col = MIX(M('MULTIPLY', M('MULTIPLY', st, s["stars"]), blade), col, "#FFFFFF")
    # painted edge highlight stays bright
    col = MIX(M('MULTIPLY', MR(lum, 0.88, 1.0), 0.55), col, "#FFFFFF")
    L(col, final.inputs[7])

def rc_build(v):
    s = RCV[v]; skin = rc_skin(v); tag = f"TwinFang_RainbowCrystal_{v}"
    for c in list(bpy.data.collections):
        if c.name == f"TW1_{tag}":
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    k = KitTW(tag, skin)
    tips = {}
    for (y0, d, L_, R0) in ((0.038, 1, 0.157, 0.0178), (-0.052, -1, 0.120, 0.0162)):
        hex_crystal(k, y0, d, L_, 0.0105, R0, [BLUE] * 7)
        tips[d] = P(y0 + d * L_, 0.0)
        for (a_deg, ln, r_) in ((48, 0.036, 0.0058), (-42, 0.028, 0.0048), (78, 0.022, 0.0042)):
            a = math.radians(a_deg); th = a if d > 0 else math.pi - a
            sp = k.lathe([(0.0, r_ * 0.7), (0.004, r_), (ln * 0.72, r_ * 1.05), (ln, 0.0001)], [BLUE, BLUE, BLUE], n=6, rzk=0.72, rot=0.0, hull=False, glow=True)
            to_gem(k, sp)
            bx, by = P(y0 + d * 0.006, 0.0040 * (1 if a_deg > 0 else -1))
            xf(sp, Matrix.Translation((bx, by, 0)) @ Matrix.Rotation(th, 4, 'Z'))
    grip(k, STEEL, ((0.0120, 0.0335, (WHITE, BRASS)), (-0.0465, -0.0250, (BRASS, WHITE))), n_each=4, gap=0.0007)
    ferrule(k, 0.0335, 0.0380, 0.0118, BRASS); ferrule(k, -0.0520, -0.0465, 0.0118, BRASS)
    k.slab(circle(*P(YC, 0), 0.0150, 24), 0.0100, 0.0008, BRASS)
    if s["heart"]:
        hp = heart_pts(*P(YC, -0.0010), 0.00072, n=28)
        gg = gemshape(k, hp, 0.0100, 0.0030, 0.0024)
    else:   # big faceted stone instead of the heart
        gg = gemshape(k, circle(*P(YC, 0), 0.0122, 8, 1.0, math.pi / 8), 0.0100, 0.0042, 0.0062)
    for o in gg: k.gems.remove(o); k.glow.append(o)
    k.begin("Shards", anim="Spin", axis="Y", speed=90, pivot=(0.0, YC, 0.0),
            note="3 small crystal shards orbit around the grip axis (local Y) 90 deg/s")
    for phi in (30, 150, 270):
        p = math.radians(phi); x, z = 0.0235 * math.cos(p), 0.0235 * math.sin(p) / 1.4
        sh = k.lathe([(-0.0085, 0.0001), (-0.0030, 0.0042), (0.0030, 0.0042), (0.0085, 0.0001)], [NAVY, BLUE, NAVY], n=6, rzk=0.72, rot=0.0)
        xf(sh, Matrix.Translation((x, YC, z)))
    k.end()
    crystal_tint(k.mats[BLUE], s)
    fx = tfx((*P(0.090, 0.0), 0.010), (*P(0.160, 0.0), 0.008), tips[1], tips[-1],
             extra={"Heart": P(YC, 0), "SpurF": P(0.060, 0.020), "SpurR": P(-0.075, 0.020)})
    finishTW(k, fx, tips[1])
    return stats(tag)

def rc_bake(v, samples=32):
    tag = f"TwinFang_RainbowCrystal_{v}"; body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix(); show_only(tag)
    for o in all_meshes(body)[1:]: o.hide_render = True
    uv_unwrap(body)
    im = bake_color(body, f"T_RainbowCrystal_{v}_COLOR", 2048, samples)
    body.data.materials.clear(); body.data.materials.append(final_mat(f"M_RC_{v}", im))
    for p in body.data.polygons: p.material_index = 0
    for o in all_meshes(body)[1:]: o.hide_render = False
    names = split_anim(tag)
    objs = [body] + [o for o in bpy.data.objects if o.name.startswith(tag + "_") and o is not body]
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.fbx(filepath=MOD + rf"\{tag}.fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
                             use_mesh_modifiers=True, path_mode='COPY', embed_textures=True, bake_anim=False,
                             use_custom_props=True, axis_forward='-Z', axis_up='Y')
    return names

def rc_render(v, samples=48, res=(1600, 1000)):
    import os; os.makedirs(RC_OUT, exist_ok=True)
    tag = f"TwinFang_RainbowCrystal_{v}"; body = bpy.data.objects[f"{tag}_Body"]
    im = bpy.data.images[f"T_RainbowCrystal_{v}_COLOR"]; m = preview_mat(f"M_RC_{v}_preview", im)
    keep = body.data.materials[0]; body.data.materials[0] = m
    for o in body.children:
        if o.name.startswith(tag + "_Anim_") and o.type == 'MESH' and "grp" in o.data.attributes: o.data.materials[0] = m
    for mode in ("hero", "side"):
        render(tag, mode, RC_OUT + rf"\rc_{v}_{mode}.png", res=res, samples=samples)
    body.data.materials[0] = keep
    for o in body.children:
        if o.name.startswith(tag + "_Anim_") and o.type == 'MESH' and "grp" in o.data.attributes: o.data.materials[0] = keep
    return "ok"
