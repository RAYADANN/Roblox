# BladeArena maps v5 — layout DSL. X east, Z south, Y up. Floor top = 0. 1 unit = 1 stud.
import json, math
class Map:
    def __init__(s, id, display, hx, hz, wallH=24):
        s.id=id; s.display=display; s.hx=hx; s.hz=hz; s.wallH=wallH
        s.parts=[]; s.props=[]; s.decals=[]; s.spawns=[]; s.bots=[]; s.lights=[]; s.attrs={}
    # box: material key m in {panel, floor, grid, hazard, plain, concrete, metal, wood, neon, glass, water, fabric}
    def box(s, n, f, x0, x1, z0, z1, y0, y1, m, c, tags=(), col=True, shadow=True, sight=None, walk=None, kind=None, trans=0):
        p=dict(t='box', n=n, f=f, x0=min(x0,x1), x1=max(x0,x1), z0=min(z0,z1), z1=max(z0,z1), y0=y0, y1=y1, m=m, c=c,
               tags=list(tags), col=col, sh=shadow, tr=trans, kind=kind)
        # sight: blocks eye-level sight (default: collidable and spans eye band of floor 0)
        p['sight']=sight; p['walk']=walk
        s.parts.append(p); return p
    def wedge(s, n, f, x0, x1, z0, z1, y0, y1, up, m, c, tags=()):
        # ramp rising toward 'up' in {+x,-x,+z,-z}
        p=dict(t='wedge', n=n, f=f, x0=min(x0,x1), x1=max(x0,x1), z0=min(z0,z1), z1=max(z0,z1), y0=y0, y1=y1, up=up, m=m, c=c,
               tags=list(tags), col=True, sh=True, tr=0, kind='ramp', sight=False, walk=None)
        s.parts.append(p); return p
    def cyl(s, n, f, x, z, y0, y1, d, m, c, tags=(), col=True):
        p=dict(t='cyl', n=n, f=f, x0=x-d/2, x1=x+d/2, z0=z-d/2, z1=z+d/2, y0=y0, y1=y1, m=m, c=c, tags=list(tags), col=col, sh=True, tr=0, kind='cyl', sight=None, walk=None)
        s.parts.append(p); return p
    def prop(s, k, x, z, y=0, rot=0, c=(200,200,200), m='plain', sc=1.0, col='box', f='Props', fp=None, sight=None, shadow=True):
        # fp = footprint (w,d,h) for plan/metrics (w along X when rot=0)
        s.props.append(dict(k=k, x=x, z=z, y=y, r=rot, c=c, m=m, sc=sc, col=col, f=f, fp=fp, sight=sight, sh=shadow)); 
    def decal(s, part, face, img, c=(255,255,255), tr=0, tile=None):
        s.decals.append(dict(p=part, face=face, img=img, c=c, tr=tr, tile=tile))
    def spawn(s, x, z, y, fx, fz): s.spawns.append((x, z, y, fx, fz))
    def bot(s, x, z, y=0): s.bots.append((x, z, y))
    def light(s, kind, x, y, z, c, br, rng, face=None, ang=None, shadows=False):
        s.lights.append(dict(k=kind, x=x, y=y, z=z, c=c, b=br, r=rng, face=face, a=ang, sh=shadows))
    def perimeter(s, m, c, capc, h=None):
        h=h or s.wallH; hx, hz=s.hx, s.hz
        T=['WallRunnable','NoClimb']
        for n,a in [('PerimN',(-hx-4,hx+4,-hz-4,-hz)),('PerimS',(-hx-4,hx+4,hz,hz+4)),('PerimW',(-hx-4,-hx,-hz,hz)),('PerimE',(hx,hx+4,-hz,hz))]:
            s.box(n,'Perimeter',*a,0,h,m,c,T,kind='perim')
            s.box(n+'Cap','Perimeter',a[0]-0.5 if n in('PerimW',) else a[0], a[1]+0.5 if n=='PerimE' else a[1], a[2]-0.5 if n=='PerimN' else a[2], a[3]+0.5 if n=='PerimS' else a[3], h, h+1.2,'plain',capc,['NoClimb'],kind='cap',sight=False)
            s.box(n+'Base','Perimeter',a[0]-(0 if n!='PerimE' else 0.6), a[1]+(0.6 if n=='PerimW' else 0), a[2]-(0 if n!='PerimS' else 0.6), a[3]+(0.6 if n=='PerimN' else 0), 0, 1.2,'plain',capc,['NoParkour'],kind='skirt',sight=False,col=False)
    def floor(s, m, c, y=0, pad=0):
        hx,hz=s.hx+pad,s.hz+pad
        s.box('Ground','Floor',-hx,hx,-hz,hz,y-2,y,m,c,['NoParkour'],kind='floor',sight=False)
    def export(s):
        return dict(id=s.id, display=s.display, hx=s.hx, hz=s.hz, parts=s.parts, props=s.props, decals=s.decals,
                    spawns=s.spawns, bots=s.bots, lights=s.lights, attrs=s.attrs)

# ---- prop footprints (w along X, d along Z, h) at rot 0, for plan & metrics
FP={'Container':(8,24,8.5),'Crate':(6,6,6),'Pallet':(6,6,0.8),'Jersey':(2.4,8,3.5),'Cone':(1.9,1.9,2.6),'Barrel':(2.4,2.4,3.6),
    'TankBody':(8,20.4,8.75),'TankStand':(7.6,13.6,6.4),'Railing':(0.45,8,3.5),'Lamp':(1.5,1.5,14),'CraneLeg':(4.5,4.5,28),
    'CraneGirder':(3.4,40,3.4),'TreeTrunk':(1.4,1.4,9),'TreeCrown':(9.7,8.8,8.4),'PalmTrunk':(1.2,1.2,12.7),'PalmLeaves':(13,13,2.4),
    'Stall':(10,3,3.5),'Awning':(10.8,6.6,2.5),'BoatHull':(6,14.5,2.6),'Bollard':(1.4,1.4,2),'Vent':(4,3,3.2),'CraneHook':(2.6,2.6,13)}
def prop_rect(p):
    w,d,h=p['fp'] or FP[p['k']]
    w*=p['sc']; d*=p['sc']; h*=p['sc']
    r=p['r']%180
    if r==90: w,d=d,w
    return (p['x']-w/2,p['x']+w/2,p['z']-d/2,p['z']+d/2,p['y'],p['y']+h)
