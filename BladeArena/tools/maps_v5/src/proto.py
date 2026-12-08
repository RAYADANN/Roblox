from m5lib import *
WHITE=(232,236,244); BLUE=(58,118,228); BLUE2=(44,92,190); ORNG=(250,140,40); FLOOR=(236,238,246); GREY=(150,160,180); PINK=(232,90,110); NAVY=(40,56,110)
def rot(x,z,k):
    for _ in range(k): x,z=-z,x
    return x,z
def rrect(x0,x1,z0,z1,k):
    a=rot(x0,z0,k); b=rot(x1,z1,k)
    return min(a[0],b[0]),max(a[0],b[0]),min(a[1],b[1]),max(a[1],b[1])
UPROT={'+x':'+z','+z':'-x','-x':'-z','-z':'+x'}
def build():
    M=Map('TestSite','Test Site',76,76)
    M.floor('grid',FLOOR)
    M.perimeter('panel',WHITE,BLUE)
    WALL=['WallRunnable','NoClimb']; MID=['Climbable']; LOW=['Vaultable','NoWallRun']
    # centre tower (landmark)
    M.box('Tower','Tower',-6,6,-6,6,0,44,'panel',BLUE,['NoClimb','WallRunnable'],kind='wall')
    for i,y in enumerate((12,24,36)):
        M.box(f'TowerBand{i}','Tower',-6.4,6.4,-6.4,6.4,y,y+2,'hazard',WHITE,['NoParkour'],kind='trim',sight=False)
    M.box('TowerTop','Tower',-7,7,-7,7,44,45.5,'plain',ORNG,['NoParkour'],kind='cap',sight=False)
    M.box('TowerBase','Tower',-8,8,-8,8,0,1.2,'plain',ORNG,['NoParkour'],kind='skirt',sight=False,col=False)
    for k in range(4):
        sfx='NESW'[k]
        def B(n,f,x0,x1,z0,z1,y0,y1,m,c,tags=(),**kw):
            r=rrect(x0,x1,z0,z1,k); return M.box(n+sfx,f,*r,y0,y1,m,c,tags,**kw)
        def W(n,f,x0,x1,z0,z1,y0,y1,up,m,c,tags=()):
            r=rrect(x0,x1,z0,z1,k); u=up
            for _ in range(k): u=UPROT[u]
            return M.wedge(n+sfx,f,*r,y0,y1,u,m,c,tags)
        def P(kind,x,z,y=0,r=0,**kw):
            xx,zz=rot(x,z,k); M.prop(kind,xx,zz,y,(r+90*k)%360,**kw)
        # L bunker
        B('LwallA','Bunkers',34,62,34,36,0,12,'panel',BLUE,WALL,kind='wall')
        B('LwallB','Bunkers',34,36,36,62,0,12,'panel',BLUE,WALL,kind='wall')
        B('LcapA','Bunkers',34,62,33.7,36.3,12,12.6,'plain',ORNG,['NoClimb'],kind='cap',sight=False)
        B('LcapB','Bunkers',33.7,36.3,36,62,12,12.6,'plain',ORNG,['NoClimb'],kind='cap',sight=False)
        # corner platform + ramp
        B('CornerPlat','Platforms',60,76,60,76,0,9,'grid',ORNG,['Climbable'],kind='deck',walk=9)
        W('CornerRamp','Platforms',38,60,69,76,0,9,'+x','grid',WHITE,['NoParkour'])
        B('CornerEdge','Platforms',60,60.6,60,76,9,10,'plain',WHITE,['Vaultable'],kind='cap',sight=False,col=False)
        # lane-end platform + ramp
        B('LanePlat','Platforms',66,76,-10,10,0,9,'grid',ORNG,['Climbable'],kind='deck',walk=9)
        W('LaneRamp','Platforms',66,76,10,28,0,9,'-z','grid',WHITE,['NoParkour'])
        # mid cube (perch) + slanted plate
        B('Cube','Blocks',18,28,18,28,0,9,'panel',BLUE2,['Climbable','WallRunnable'],kind='cont')
        B('CubeTop','Blocks',17.6,28.4,17.6,28.4,9,9.5,'plain',WHITE,['Climbable'],kind='cap',sight=False)
        W('Plate','Blocks',44,56,18,26,0,5,'-x','grid',ORNG,['Climbable'])
        # lane cover
        P('Jersey',44,7,0,0,c=ORNG,m='concrete',f='Cover')
        P('Jersey',26,-8,0,0,c=WHITE,m='concrete',f='Cover')
        # pocket cover
        P('Crate',50,50,0,12,c=(214,220,232),m='plain',f='Cover')
        P('Crate',54.5,47,0,-10,c=(214,220,232),m='plain',sc=0.66,f='Cover')
        P('Cone',40,40,0,0,c=ORNG,m='plain',col='none',f='Cover',sight=False)
        # floor zone markings: big letter decal on L wall inner face, stripes in lanes
        B('LaneStripe','Paint',16,64,-0.4,0.4,0,0.04,'plain',ORNG,['NoParkour'],col=False,sight=False,kind='paint')
        B('PocketPad','Paint',40,58,40,58,0,0.04,'grid',(200,214,240),['NoParkour'],col=False,sight=False,kind='paint')
        # spawns
        sx,sz=rot(70,46,k); fx,fz=rot(-1,0.2,k); M.spawn(sx,sz,0,fx,fz)
        sx,sz=rot(48,62,k); fx,fz=rot(0.2,-1,k); M.spawn(sx,sz,0,fx,fz)
        sx,sz=rot(68,68,k); fx,fz=rot(-1,-1,k); M.spawn(sx,sz,9,fx,fz)
        for b in [(40,0),(60,30),(22,40),(50,50),(70,0,9),(68,68,9),(14,14)]:
            bx,bz=rot(b[0],b[1],k); M.bot(bx,bz,b[2] if len(b)>2 else 0)
    # decals: zone letters on outer faces of L walls (face toward pocket)
    for k,L in enumerate('ABCD'):
        M.decal('LwallA'+'NESW'[k],['South','West','North','East'][k],'Zone'+L)
    M.attrs=dict(ClockTime=13.2, Brightness=3.0, Ambient=(120,124,140), OutdoorAmbient=(150,156,176), FogColor=(200,220,250),
                 AtmDensity=0.25, AtmHaze=0.8, AtmColor=(210,226,250), AtmDecay=(110,150,220), ExposureCompensation=0.0)
    # background: abstract blue/white blocks far outside
    import random; R=random.Random(4)
    for i in range(18):
        a=i/18*2*math.pi; r=R.uniform(115,170)
        x,z=math.cos(a)*r,math.sin(a)*r; w=R.uniform(14,30); h=R.uniform(26,70)
        c=R.choice([BLUE,(120,170,240),WHITE,(170,200,245)])
        M.box(f'BG{i}','Background',x-w/2,x+w/2,z-w/2,z+w/2,0,h,'panel',c,['NoParkour'],col=False,sight=False,kind='bg',shadow=False)
    return M
