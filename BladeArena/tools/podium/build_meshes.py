# BladeArena podium v2 — Blender mesh kit (A: night dojo, B: neon arena)
# coords: x right, -y toward camera, z up; origin = winner pod base center (stage top). 1 unit = 1 stud.
import bpy, bmesh, math, json, sys
from mathutils import Vector, Matrix
OUT = sys.argv[-1] if sys.argv[-1].endswith('/') else '/tmp/podium/'
FONT = '/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf'

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def link(obj):
    bpy.context.scene.collection.objects.link(obj); return obj

def from_bm(name, bm):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    return link(bpy.data.objects.new(name, me))

def bevel(obj, w=0.06, seg=2, angle=40):
    if w <= 0: return obj
    m = obj.modifiers.new('bev', 'BEVEL'); m.width = w; m.segments = seg
    m.limit_method = 'ANGLE'; m.angle_limit = math.radians(angle); m.harden_normals = False
    return obj

def finish(obj, smooth_angle=35):
    bpy.context.view_layer.objects.active = obj
    for o in bpy.context.selected_objects: o.select_set(False)
    obj.select_set(True)
    for m in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    es = obj.modifiers.new('es', 'EDGE_SPLIT'); es.split_angle = math.radians(smooth_angle)
    bpy.ops.object.modifier_apply(modifier='es')
    for p in obj.data.polygons: p.use_smooth = True
    return obj

def box(name, size, loc, w=0.06, rot=(0,0,0)):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    o = from_bm(name, bm); o.location = loc; o.rotation_euler = rot
    return bevel(o, w)

def prism(name, sides, r, z0, z1, loc=(0,0,0), w=0.06, rot_off=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r, radius2=r, depth=z1-z0)
    off = rot_off if rot_off is not None else math.pi/sides - math.pi  # flat face toward -y
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0,0,0), matrix=Matrix.Rotation(off, 3, 'Z'))
    bmesh.ops.translate(bm, vec=Vector((0,0,(z0+z1)/2)), verts=bm.verts)
    o = from_bm(name, bm); o.location = loc
    return bevel(o, w)

def ring_prism(name, sides, r_out, r_in, z0, z1, loc=(0,0,0), w=0.02, rot_off=None):
    o = prism(name, sides, r_out, z0, z1, loc, 0, rot_off)
    cut = prism(name+'_cut', sides, r_in, z0-1, z1+1, loc, 0, rot_off)
    b = o.modifiers.new('bool', 'BOOLEAN'); b.object = cut; b.operation = 'DIFFERENCE'; b.solver = 'EXACT'
    bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='bool')
    bpy.data.objects.remove(cut)
    return bevel(o, w)

def cyl(name, r, depth, loc, rot=(0,0,0), seg=24, w=0.03):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=depth)
    o = from_bm(name, bm); o.location = loc; o.rotation_euler = rot
    return bevel(o, w)

def cone(name, r1, r2, depth, loc, rot=(0,0,0), seg=24, w=0.0):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=depth)
    o = from_bm(name, bm); o.location = loc; o.rotation_euler = rot
    return bevel(o, w)

def torus(name, R, r, loc, rot=(0,0,0), maj=48, mn=12):
    bm = bmesh.new()
    verts = []
    for i in range(maj):
        a = 2*math.pi*i/maj
        ring = []
        for j in range(mn):
            b = 2*math.pi*j/mn
            x = (R + r*math.cos(b))*math.cos(a); y = (R + r*math.cos(b))*math.sin(a); z = r*math.sin(b)
            ring.append(bm.verts.new((x,y,z)))
        verts.append(ring)
    for i in range(maj):
        for j in range(mn):
            a = verts[i][j]; b2 = verts[(i+1)%maj][j]; c = verts[(i+1)%maj][(j+1)%mn]; d = verts[i][(j+1)%mn]
            bm.faces.new((a,b2,c,d))
    o = from_bm(name, bm); o.location = loc; o.rotation_euler = rot
    return o

def tube(name, pts, r, seg=8, closed=False):
    cu = bpy.data.curves.new(name, 'CURVE'); cu.dimensions = '3D'
    sp = cu.splines.new('POLY'); sp.points.add(len(pts)-1)
    for i,p in enumerate(pts): sp.points[i].co = (p[0],p[1],p[2],1)
    sp.use_cyclic_u = closed
    cu.bevel_depth = r; cu.bevel_resolution = 2; cu.use_fill_caps = True
    o = link(bpy.data.objects.new(name, cu))
    bpy.context.view_layer.objects.active = o
    for s in bpy.context.selected_objects: s.select_set(False)
    o.select_set(True); bpy.ops.object.convert(target='MESH')
    return bpy.context.view_layer.objects.active

def text(name, s, size, depth, loc, rot=(math.pi/2,0,0), w=0.012):
    cu = bpy.data.curves.new(name, 'FONT'); cu.body = s; cu.size = size; cu.extrude = depth
    cu.font = bpy.data.fonts.load(FONT); cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
    cu.bevel_depth = w; cu.bevel_resolution = 1; cu.resolution_u = 5
    o = link(bpy.data.objects.new(name, cu)); o.location = loc; o.rotation_euler = rot
    bpy.context.view_layer.objects.active = o
    for s2 in bpy.context.selected_objects: s2.select_set(False)
    o.select_set(True); bpy.ops.object.convert(target='MESH')
    return bpy.context.view_layer.objects.active

def join(name, objs):
    for s in bpy.context.selected_objects: s.select_set(False)
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name
    return o

def knife_shape(L=1.0):
    # stylised blade silhouette (tip +x), for emblems; 2D points in xz
    return [(-0.50*L,0.00),(-0.50*L,0.05*L),(-0.18*L,0.05*L),(-0.18*L,0.11*L),(-0.14*L,0.11*L),(-0.14*L,0.06*L),
            (0.30*L,0.07*L),(0.50*L,0.0),(0.30*L,-0.03*L),(-0.14*L,-0.04*L),(-0.14*L,-0.09*L),(-0.18*L,-0.09*L),(-0.18*L,-0.04*L),(-0.50*L,-0.04*L)]

def flat_poly(name, pts2d, depth, loc, rot=(0,0,0), w=0.02):
    bm = bmesh.new(); vs = [bm.verts.new((x,0,z)) for x,z in pts2d]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); 
    ex = [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0,depth,0), verts=ex)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = from_bm(name, bm); o.location = loc; o.rotation_euler = rot
    return bevel(o, w, 1, 30)

# ---------------- PODS ----------------
PODS = {1:(0.0,3.4), 2:(-7.2,2.5), 3:(7.2,1.8)}

def pods_A():
    for i,(x,h) in PODS.items():
        L=(x,0,0); S=8
        prism(f'A_Pod{i}_Plinth', S, 3.45, 0.0, 0.42, L, 0.09)
        prism(f'A_Pod{i}_Body', S, 2.95, 0.42, h-0.34, L, 0.05)
        ring_prism(f'A_Pod{i}_TrimLow', S, 3.06, 2.9, 0.42, 0.62, L, 0.02)
        prism(f'A_Pod{i}_TrimTop', S, 3.16, h-0.36, h-0.16, L, 0.03)
        prism(f'A_Pod{i}_Cap', S, 3.08, h-0.16, h, L, 0.04)
        ring_prism(f'A_Pod{i}_Ring', 48, 2.55, 2.32, h-0.02, h+0.04, L, 0.0)
        ap = 2.95*math.cos(math.pi/S)
        bh = (h-0.34)-0.62; pz = 0.62 + bh/2
        ph = min(1.9, bh*0.86); pw = min(2.0, ph*1.05+0.4)
        box(f'A_Pod{i}_Plaque', (pw,0.14,ph), (x,-ap-0.05,pz), 0.05)
        box(f'A_Pod{i}_PlaqueIn', (pw-0.24,0.1,ph-0.24), (x,-ap-0.09,pz), 0.03)
        text(f'A_Pod{i}_Num', str(i), ph*1.22, 0.08, (x,-ap-0.13,pz+ph*0.02))
        # corner studs (metal rivets) on trim top: 8 small domes
        studs=[]
        for k in range(S):
            a = 2*math.pi*k/S
            studs.append(cyl(f'st{i}{k}', 0.1, 0.08, (x+3.18*math.cos(a), 3.18*math.sin(a), h-0.26), (0,math.pi/2,a), 8, 0))
        for s in studs: s.rotation_euler = (0, math.pi/2, 2*math.pi*studs.index(s)/S)
        join(f'A_Pod{i}_Studs', studs)

def pods_B():
    for i,(x,h) in PODS.items():
        L=(x,0,0); S=6
        prism(f'B_Pod{i}_Base', S, 3.7, 0.0, 0.36, L, 0.08)
        prism(f'B_Pod{i}_Body', S, 3.12, 0.36, h-0.32, L, 0.1)
        prism(f'B_Pod{i}_Top', S, 3.34, h-0.32, h, L, 0.07)
        ring_prism(f'B_Pod{i}_LedTop', S, 3.2, 3.0, h-0.44, h-0.34, L, 0.0)
        ring_prism(f'B_Pod{i}_LedBase', S, 3.76, 3.5, 0.36, 0.44, L, 0.0)
        # vertical LED bars at hex corners
        bars=[]
        for k in range(S):
            a = (math.pi/S - math.pi/2) + 2*math.pi*k/S
            cx = x + 3.1*math.cos(a); cy = 3.1*math.sin(a)
            bars.append(box(f'lb{i}{k}', (0.12,0.12,(h-0.32)-0.36-0.25), (cx,cy,(0.36+h-0.32)/2), 0.0, (0,0,a)))
        join(f'B_Pod{i}_LedBars', bars)
        ap = 3.12*math.cos(math.pi/S)
        bh = (h-0.44)-0.44; pz = 0.44+bh/2
        ph = min(1.8, bh*0.82); pw = ph*1.15+0.5
        box(f'B_Pod{i}_Panel', (pw,0.12,ph), (x,-ap-0.04,pz), 0.04)
        text(f'B_Pod{i}_Num', str(i), ph*1.2, 0.05, (x,-ap-0.16,pz))
        # chevron brackets [ ] around panel
        br=[]
        for sx in (-1,1):
            px = x + sx*(pw/2+0.12)
            br.append(box(f'bv{i}{sx}', (0.09,0.06,ph*0.9), (px,-ap-0.05,pz), 0))
            br.append(box(f'bt{i}{sx}', (0.3,0.06,0.09), (px - sx*0.1,-ap-0.05,pz+ph*0.45), 0))
            br.append(box(f'bb{i}{sx}', (0.3,0.06,0.09), (px - sx*0.1,-ap-0.05,pz-ph*0.45), 0))
        join(f'B_Pod{i}_Brackets', br)

# ---------------- A: NIGHT DOJO ----------------
def dojo():
    WY = 14.0
    posts=[]; bases=[]
    for x in (-32,-20,-8,8,20,32):
        posts.append(box(f'p{x}', (1.0,1.0,20.5), (x,WY,10.25-1.0), 0.07))
        bases.append(box(f'pb{x}', (1.5,1.5,0.6), (x,WY,-0.7), 0.08))
    join('A_Posts', posts); join('A_PostBases', bases)
    beams=[box('bl',(76,0.8,0.7),(0,WY,0.35),0.06), box('bm',(76,0.9,0.9),(0,WY,14.6),0.07), box('bt',(78,1.1,1.1),(0,WY,19.6),0.08)]
    join('A_Beams', beams)
    # shoji lattice in bays (not centre)
    frames=[]
    for (x0,x1) in ((-32,-20),(-20,-8),(8,20),(20,32)):
        for k in range(2):
            a = x0+0.5 + k*(x1-x0-1)/2; b = a + (x1-x0-1)/2; cx=(a+b)/2; wdt=b-a; z0,z1=0.7,14.15; hz=z1-z0
            frames += [box('f',(wdt,0.3,0.28),(cx,WY-0.3,z0+0.14),0.03), box('f',(wdt,0.3,0.28),(cx,WY-0.3,z1-0.14),0.03),
                       box('f',(0.28,0.3,hz),(a+0.14,WY-0.3,(z0+z1)/2),0.03), box('f',(0.28,0.3,hz),(b-0.14,WY-0.3,(z0+z1)/2),0.03)]
            for j in range(1,3): frames.append(box('v',(0.1,0.18,hz-0.3),(a+wdt*j/3,WY-0.3,(z0+z1)/2),0))
            for j in range(1,7): frames.append(box('h',(wdt-0.3,0.18,0.1),(cx,WY-0.3,z0+hz*j/7),0))
            # kick panel (koshi-ita)
            frames.append(box('k',(wdt-0.4,0.2,1.6),(cx,WY-0.32,z0+0.95),0.02))
    join('A_Shoji', frames)
    # ranma slats above mid beam
    sl=[]
    for x in [i*0.9 for i in range(-41,42)]:
        if abs(x) < 8.5: continue
        sl.append(box('s',(0.22,0.25,3.9),(x,WY,17.1),0))
    join('A_Ranma', sl)
    # centre wall with moon window
    cw = box('A_CenterWall',(16,0.4,13.9),(0,WY+0.1,7.65),0.0)
    cut = cyl('cut',6.0,4,(0,WY,8.2),(math.pi/2,0,0),64,0)
    b = cw.modifiers.new('bool','BOOLEAN'); b.object=cut; b.operation='DIFFERENCE'; b.solver='EXACT'
    bpy.context.view_layer.objects.active=cw; bpy.ops.object.modifier_apply(modifier='bool'); bpy.data.objects.remove(cut)
    torus('A_MoonRing', 6.15, 0.38, (0,WY-0.25,8.2), (math.pi/2,0,0), 72, 12)
    torus('A_MoonRingIn', 5.6, 0.1, (0,WY-0.45,8.2), (math.pi/2,0,0), 72, 8)
    # front ceiling beam + posts for lanterns
    join('A_FrontBeam',[box('fb',(56,0.9,1.0),(0,3.5,19.4),0.07), box('fp1',(1,1,21),(-26,3.5,9.0),0.07), box('fp2',(1,1,21),(26,3.5,9.0),0.07)])
    # paper lanterns (chochin)
    for k,(x,zz) in enumerate(((-19,15.6),(-12.5,16.2),(12.5,16.2),(19,15.6))):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=1.0)
        for v in bm.verts:
            v.co.z *= 1.35
            ang = math.atan2(v.co.y, v.co.x)
        o = from_bm(f'A_Chochin{k}', bm); o.location=(x,3.5,zz); o.scale=(1.05,1.05,1.0)
        bpy.context.view_layer.objects.active=o; bpy.ops.object.transform_apply(scale=True)
        ribs=[torus(f'r{k}{j}',1.06*math.sqrt(max(0.05,1-((j-3)/3.6)**2)),0.035,(x,3.5,zz+(j-3)*0.38),(0,0,0),24,4) for j in range(7)]
        join(f'A_ChochinRibs{k}', ribs)
        join(f'A_ChochinCaps{k}',[cyl('ct',0.62,0.32,(x,3.5,zz+1.38),(0,0,0),20,0.03), cyl('cb',0.62,0.32,(x,3.5,zz-1.38),(0,0,0),20,0.03),
                                    cyl('cs',0.04,19.4-zz-1.5,(x,3.5,(19.4+zz+1.5)/2),(0,0,0),6,0), cyl('tas',0.14,0.7,(x,3.5,zz-1.9),(0,0,0),8,0)])
    # stone lanterns (toro)
    for k,x in enumerate((-17.5,17.5)):
        y=-1.5
        st=[prism('b0',6,1.25,0,0.45,(x,y,0),0.06), prism('b1',6,0.95,0.45,0.75,(x,y,0),0.05), cyl('sh',0.42,2.6,(x,y,2.05),(0,0,0),12,0.05),
            prism('pl',6,1.15,3.35,3.75,(x,y,0),0.06), prism('pl2',6,0.85,3.75,3.85,(x,y,0),0.03)]
        # fire box posts
        for j in range(6):
            a=2*math.pi*j/6+math.pi/6
            st.append(box('fp',(0.18,0.18,1.4),(x+0.72*math.cos(a),y+0.72*math.sin(a),4.55),0.02))
        st += [cone('roof',1.7,0.35,1.0,(x,y,5.75),(0,0,math.pi/6),6,0.06), prism('roofb',6,1.75,5.2,5.32,(x,y,0),0.03),
               cyl('nk',0.22,0.35,(x,y,6.4),(0,0,0),10,0.02)]
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=12,v_segments=8,radius=0.32); o=from_bm('jw',bm); o.location=(x,y,6.85); o.scale=(1,1,1.3); st.append(o)
        join(f'A_Toro{k}', st)
        prism(f'A_ToroGlow{k}',6,0.66,3.85,5.2,(x,y,0),0.0)
    # banners
    for k,x in enumerate((-14,14)):
        y=WY-1.4; top=17.6; bot=7.4; wdt=3.6
        bm=bmesh.new(); nx,nz=14,20
        grid=[[bm.verts.new((x-wdt/2+wdt*i/nx, y+0.18*math.sin(i/nx*math.pi*2.0+k)+0.05*math.sin(j*0.7), top-(top-bot)*j/nz)) for i in range(nx+1)] for j in range(nz+1)]
        # pointed bottom (swallow-tail notch)
        for i in range(nx+1):
            t=abs(i/nx-0.5)*2; grid[nz][i].co.z = bot + 0.9*(1-t)
            for j in range(nz): pass
        for j in range(nz):
            for i in range(nx):
                bm.faces.new((grid[j][i],grid[j][i+1],grid[j+1][i+1],grid[j+1][i]))
        grid=[[tuple(v.co) for v in row] for row in grid]
        class P:
            def __init__(s,c): s.co=Vector(c)
        grid=[[P(c) for c in row] for row in grid]
        o=from_bm(f'A_Banner{k}',bm); m=o.modifiers.new('so','SOLIDIFY'); m.thickness=0.08
        # trim: border tubes
        edge=[ (grid[j][0].co.x,grid[j][0].co.y-0.06,grid[j][0].co.z) for j in range(nz+1)]
        edge2=[ (grid[j][nx].co.x,grid[j][nx].co.y-0.06,grid[j][nx].co.z) for j in range(nz+1)]
        bottom=[ (grid[nz][i].co.x,grid[nz][i].co.y-0.06,grid[nz][i].co.z) for i in range(nx+1)]
        tr=[tube('t1',edge,0.09), tube('t2',edge2,0.09), tube('t3',bottom,0.09)]
        inner=[ (grid[3][i].co.x,grid[3][i].co.y-0.08,grid[3][i].co.z) for i in range(1,nx)]
        tr.append(tube('t4',inner,0.05))
        join(f'A_BannerTrim{k}', tr)
        ey=y+0.18*math.sin(0.5*math.pi*2+k)-0.12
        cyl(f'A_BannerDisc{k}',1.25,0.08,(x,ey,12.6),(math.pi/2,0,0),40,0.02)
        kn=[flat_poly('k1',knife_shape(2.3),0.08,(x,ey-0.05,12.6),(0,math.radians(45),0),0.01),
            flat_poly('k2',knife_shape(2.3),0.08,(x,ey-0.05,12.6),(0,math.radians(135),0),0.01)]
        join(f'A_BannerKnives{k}',kn)
        join(f'A_BannerRod{k}',[cyl('rod',0.13,wdt+1.0,(x,y,top+0.15),(0,math.pi/2,0),12,0.02),
            cyl('c1',0.025,2.2,(x-1.0,y,top+1.1),(0,math.radians(-28),0),6,0), cyl('c2',0.025,2.2,(x+1.0,y,top+1.1),(0,math.radians(28),0),6,0)])
        fin=[]
        for sx in (-1,1):
            bm2=bmesh.new(); bmesh.ops.create_uvsphere(bm2,u_segments=12,v_segments=8,radius=0.22); f=from_bm('fn',bm2); f.location=(x+sx*(wdt/2+0.55),y,top+0.15); fin.append(f)
            fin.append(cone('fc',0.18,0.0,0.4,(x+sx*(wdt/2+0.9),y,top+0.15),(0,sx*math.pi/2,0),10,0))
        join(f'A_BannerFinials{k}',fin)
    # weapon racks (katana-kake)
    for k,x in enumerate((-22.5,22.5)):
        y=3.0; parts=[box('bs',(4.4,1.4,0.35),(x,y,0.18),0.06)]
        for sx in (-1,1):
            parts.append(box('up',(0.45,0.45,4.6),(x+sx*1.8,y,2.6),0.05))
            for j,zz in enumerate((1.6,2.8,4.0)):
                parts.append(box('hk',(0.5,0.9,0.22),(x+sx*1.8,y-0.4,zz),0.04))
                parts.append(box('hl',(0.5,0.22,0.45),(x+sx*1.8,y-0.75,zz+0.2),0.03))
        parts.append(box('top',(4.8,0.6,0.35),(x,y,5.0),0.05))
        join(f'A_Rack{k}',parts)

# ---------------- B: NEON ARENA ----------------
def arena():
    cyl('B_Dais',14.0,0.9,(0,2,-0.45),(0,0,0),64,0.12)
    cyl('B_DaisStep',15.6,0.6,(0,2,-1.0),(0,0,0),64,0.1)
    torus('B_DaisRing',14.05,0.09,(0,2,-0.12),(0,0,0),96,6)
    torus('B_DaisRing2',15.65,0.07,(0,2,-0.72),(0,0,0),96,6)
    lines=[]
    for k in range(16):
        a=2*math.pi*k/16
        if -0.9 < math.sin(a) < -0.05 and abs(math.cos(a))<0.75: continue  # keep front clean-ish
        lines.append(box('ln',(0.1,8.5,0.04),(9.2*math.cos(a),2+9.2*math.sin(a),0.0),0,(0,0,a-math.pi/2)))
    join('B_DaisLines',lines)
    # back arch: angular gate frame
    ay=13.5
    fr=[box('al',(1.4,1.4,20),(-10.5,ay,10),0.12), box('ar',(1.4,1.4,20),(10.5,ay,10),0.12), box('at',(23,1.4,1.6),(0,ay,20.2),0.12),
        box('ab',(23,1.6,0.8),(0,ay,0.4),0.1)]
    join('B_Arch',fr)
    join('B_ArchLed',[box('l1',(0.14,0.2,17),(-9.75,ay-0.75,9.5),0), box('l2',(0.14,0.2,17),(9.75,ay-0.75,9.5),0), box('l3',(18,0.2,0.14),(0,ay-0.75,19.35),0)])
    # neon sign: ring + crossed knives outline
    torus('B_SignRing',6.0,0.16,(0,ay+0.3,10.2),(math.pi/2,0,0),96,8)
    torus('B_SignRing2',6.55,0.07,(0,ay+0.3,10.2),(math.pi/2,0,0),96,6)
    ks=[]
    for ang in (45,135):
        pts=[(x*9.5,z*9.5) for x,z in knife_shape(1.0)]
        ca,sa=math.cos(math.radians(ang)),math.sin(math.radians(ang))
        p3=[(x*ca - z*sa, ay+0.2, 10.2 + x*sa + z*ca) for x,z in pts]
        ks.append(tube('ko',p3,0.13,6,True))
    join('B_SignKnives',ks)
    cyl('B_SignBack',6.9,0.3,(0,ay+0.6,10.2),(math.pi/2,0,0),64,0.05)
    # LED wall side panels (angled)
    for k,sx in enumerate((-1,1)):
        fr=[]
        for j in range(3):
            cx=sx*(15+j*6.2); cy=ay-1.5+j*1.8
            fr.append(box('pf',(6.0,0.6,13),(cx,cy,7.2),0.08,(0,0,sx*math.radians(-14))))
        join(f'B_ScreenFrames{k}',fr)
    # truss towers
    def truss(name, x, y, H):
        e=[]; s=1.1
        for cx in (-s/2,s/2):
            for cy in (-s/2,s/2):
                e.append(cyl('c',0.09,H,(x+cx,y+cy,H/2),(0,0,0),8,0))
        n=int(H/1.1)
        for j in range(n):
            z=j*1.1+0.55
            for (ax,ay2,bx,by) in ((-1,-1,1,-1),(1,-1,1,1),(1,1,-1,1),(-1,1,-1,-1)):
                p0=Vector((x+ax*s/2,y+ay2*s/2,z-0.55)); p1=Vector((x+bx*s/2,y+by*s/2,z+0.55))
                d=p1-p0; o=cyl('d',0.045,d.length,(p0+p1)/2,(0,0,0),6,0)
                o.rotation_mode='QUATERNION'; o.rotation_quaternion=d.to_track_quat('Z','Y'); e.append(o)
        return join(name,e)
    truss('B_TrussL',-17,4,21); truss('B_TrussR',17,4,21)
    # horizontal truss across top
    e=[]
    for cy in (-0.55,0.55):
        for cz in (-0.55,0.55):
            o=cyl('c',0.09,35,(0,4+cy,21.6+cz),(0,math.pi/2,0),8,0); e.append(o)
    for j in range(31):
        x=-16.5+j*1.1
        for cy in (-0.55,0.55):
            p0=Vector((x,4+cy,21.05)); p1=Vector((x+1.1,4+cy,22.15)); d=p1-p0
            o=cyl('d',0.045,d.length,(p0+p1)/2,(0,0,0),6,0); o.rotation_mode='QUATERNION'; o.rotation_quaternion=d.to_track_quat('Z','Y'); e.append(o)
    join('B_TrussTop',e)
    # spot heads (on top truss, aimed down-forward) + side ones
    for k,(x,z) in enumerate(((-11,20.7),(-5,20.7),(5,20.7),(11,20.7))):
        sp=[cyl('can',0.55,1.4,(x,4,z),(math.radians(-60),0,0),16,0.05), box('yk',(1.5,0.2,0.9),(x,4,z+0.4),0.03)]
        join(f'B_Spot{k}',sp)
        cyl(f'B_SpotLens{k}',0.45,0.06,(x,4-0.62*math.cos(math.radians(30))*1,z-0.61*math.sin(math.radians(60))*0.7),(math.radians(-60),0,0),16,0)
    # pyro boxes front
    for k,x in enumerate((-12.5,12.5)):
        join(f'B_Pyro{k}',[box('pb',(1.4,1.4,0.9),(x,-5.6,0.45),0.08), box('pv',(0.9,0.9,0.1),(x,-5.6,0.92),0.02)])

def mirror_and_markers(prefix):
    # markers for axis fit
    box(prefix+'_MX',(0.5,0.5,0.5),(20,0,0),0); box(prefix+'_MF',(0.5,0.5,0.5),(0,-20,0),0); box(prefix+'_MU',(0.5,0.5,0.5),(0,0,20),0)
    info={}
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH': continue
        finish(o) if not o.name.endswith(('_MX','_MF','_MU')) else None
    # Open Cloud import mirrors X -> pre-mirror
    for o in bpy.context.scene.objects:
        if o.type!='MESH': continue
        bpy.context.view_layer.objects.active=o
        for s in bpy.context.selected_objects: s.select_set(False)
        o.select_set(True); bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        mw=o.matrix_world.copy()
        # Open Cloud import = поворот 180° вокруг вертикали (не зеркало) -> ничего не зеркалим
        bpy.context.view_layer.update()
        bb=[o.matrix_world@Vector(c) for c in o.bound_box]
        mn=Vector((min(v.x for v in bb),min(v.y for v in bb),min(v.z for v in bb))); mx=Vector((max(v.x for v in bb),max(v.y for v in bb),max(v.z for v in bb)))
        c=(mn+mx)/2
        info[o.name]={'c':[c.x,c.y,c.z],'s':list(mx-mn),'tris':sum(len(p.vertices)-2 for p in o.data.polygons)}
    return info

def export(path):
    for o in bpy.context.scene.objects: o.select_set(o.type=='MESH')
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={'MESH'}, apply_unit_scale=True,
        mesh_smooth_type='FACE', path_mode='COPY', bake_anim=False, axis_forward='-Z', axis_up='Y')

for tag, fns in (('A',[pods_A,dojo]),('B',[pods_B,arena])):
    reset()
    for f in fns: f()
    # remove leftover non-mesh
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH': bpy.data.objects.remove(o)
    info=mirror_and_markers(tag)
    export(OUT+f'Podium_{tag}.fbx')
    json.dump(info, open(OUT+f'Podium_{tag}.json','w'), indent=0)
    print(tag, len(info), 'objects', sum(v['tris'] for v in info.values()), 'tris')
