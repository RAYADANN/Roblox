
VIEWS={"Helmets":((2.6,-3.4,2.9),(0,0,1.75),70),"Goggles":((2.0,-3.6,2.2),(0,-0.3,1.62),75),"Neck":((2.3,-3.4,2.0),(0,0,1.35),70),
       "Backpacks":((3.6,5.2,2.6),(0,0.4,0.2),50),"Gloves":((3.4,-3.8,0.6),(0.9,0,-0.85),50)}
def show_only(cname):
    for c in bpy.data.collections:
        if c.name.startswith("Gear_") or c.name=="BoardParts":
            c.hide_render = (c.name!=cname)
    bpy.data.collections["Mannequin"].hide_render = (cname=="BoardParts")
def render_item(iid, fname=None):
    it=G.BY_ID[iid]; show_only("Gear_"+iid); cam=bpy.data.objects["Cam"]
    loc,tgt,lens=VIEWS[it["Cat"]]; cam.data.lens=lens; BB._aim(cam,loc,tgt)
    sc=bpy.context.scene; sc.render.filepath=os.path.join(SHOTS,(fname or iid)+".png"); bpy.ops.render.render(write_still=True)

def render_boardparts():
    sc = bpy.context.scene; cam = bpy.data.objects["Cam"]; bp = bpy.data.collections["BoardParts"]
    show_only("BoardParts"); objs = list(bp.objects)
    # bindings on the Rookie Stripes deck, one image each
    for bd in G.BINDINGS:
        for o in objs: o.hide_render = not (o.name == "Deck_Rookie_Stripes" or o.name.startswith(bd["Id"]))
        for o in objs: o.rotation_euler = (0, 0, math.radians(-38))
        cam.data.type = "PERSP"; cam.data.lens = 58; BB._aim(cam, (4.2, -4.6, 4.4), (0, 0, 0.25))
        sc.render.filepath = os.path.join(SHOTS, bd["Id"] + ".png"); bpy.ops.render.render(write_still=True)
    # graphics: 12 decks in a grid, top then base
    decks = [o for o in objs if o.name.startswith("Deck_")]
    for o in objs: o.hide_render = not o.name.startswith("Deck_")
    for k, o in enumerate(decks):
        r, c = divmod(k, 6); o.location = ((c - 2.5) * 1.6, 0, 0); o.rotation_euler = (0, 0, 0)
        o.location.y = 0 if r == 0 else -6.0; o.location.y += 3.0
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 12.5; cam.location = (0, 0, 20); cam.rotation_euler = (0, 0, 0)
    sc.render.resolution_x = 1400; sc.render.resolution_y = 1400
    sc.render.filepath = os.path.join(SHOTS, "_graphics_top.png"); bpy.ops.render.render(write_still=True)
    for o in decks: o.rotation_euler = (0, math.radians(180), 0); o.location.z = 0.1
    sc.render.filepath = os.path.join(SHOTS, "_graphics_base.png"); bpy.ops.render.render(write_still=True)
    for o in objs: o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0); o.hide_render = False
    cam.data.type = "PERSP"; sc.render.resolution_x = sc.render.resolution_y = 500
