# FP finger-zone check: max distance from the knife axis of any vertex inside the grip zone (pre-shift kunai y -0.088..0.0135, dragon -0.088..0.002)
def fp_check(tags):
    out = {}
    for t in tags:
        body = bpy.data.objects[f"{t}_Body"]; bpy.context.view_layer.update()
        gy = 0.037 if t.startswith("Kunai") else 0.030; y1 = 0.0135 if t.startswith("Kunai") else 0.002
        mx = 0.0; worst = None
        for o in all_meshes(body):
            if o.name.endswith("_Outline"): continue
            M = o.matrix_world
            for v in o.data.vertices:
                p = M @ v.co; y = p.y - gy
                if -0.088 <= y <= y1:
                    r = (p.x ** 2 + (p.z / 1.4) ** 2) ** 0.5
                    if r > mx: mx = r; worst = (o.name, round(p.x, 4), round(y, 4), round(p.z, 4))
        out[t] = (round(mx, 4), worst)
    return out
