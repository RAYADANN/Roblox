from m5lib import *
SAND=(214,198,170); CREAM=(240,228,204); TERRA=(206,108,78); TEAL=(54,160,158); PEACH=(240,170,120); NAVY=(40,70,120)
STONE=(170,172,182); WOOD=(176,124,80); WOOD2=(204,168,116); WATER=(50,170,190); RED=(214,70,64); WHITE=(240,240,244); ROOF=(180,80,60)
def build():
    M=Map('Harbor','Harbor',80,72)
    hx,hz=80,72
    WALL=['WallRunnable','NoClimb']; MID=['Climbable']; LOW=['Vaultable','NoWallRun']
    # ground: two banks + canal bed
    M.box('GroundN','Floor',-hx,hx,-hz,-8,-10,0,'floor',SAND,['NoParkour'],kind='floor',sight=False)
    M.box('GroundS','Floor',-hx,hx,8,hz,-10,0,'floor',SAND,['NoParkour'],kind='floor',sight=False)
    M.box('CanalBed','Canal',-hx,hx,-8,8,-10,-8,'floor',STONE,['NoParkour'],kind='floor',sight=False)
    M.box('Water','Canal',-hx,hx,-8,8,-8,-6.9,'water',WATER,['NoParkour'],col=False,sight=False,kind='paint',trans=0.35)
    M.box('QuayN','Canal',-hx,hx,-8.8,-8,-0.2,0.5,'plain',STONE,['NoParkour'],kind='skirt',sight=False,col=False)
    M.box('QuayS','Canal',-hx,hx,8,8.8,-0.2,0.5,'plain',STONE,['NoParkour'],kind='skirt',sight=False,col=False)
    M.perimeter('panel',CREAM,TEAL)
    for p in M.parts:
        if p['n'] in ('PerimW','PerimE'): p['y0']=-10  # close canal ends
    # canal floor cover: boats (cover in canal), steps out
    M.prop('BoatHull',-30,1,-8,90,RED,'wood',f='Canal',sight=False)
    M.prop('BoatHull',34,-2,-8,90,TEAL,'wood',f='Canal',sight=False)
    for i in range(5):
        M.box(f'StepsW{i}','Canal',-72,-64,8-2*(i+1),8-2*i,-8,-8+1.6*(5-i),'panel',STONE,['NoParkour'],kind='step',sight=False)
        M.box(f'StepsE{i}','Canal',64,72,-8+2*i,-8+2*(i+1),-8,-8+1.6*(5-i),'panel',STONE,['NoParkour'],kind='step',sight=False)
    # bridges (deck top 0)
    M.box('BridgeW','Bridges',-58,-46,-8,8,-1.2,0,'wood',WOOD,['NoParkour'],kind='bridge',sight=False)
    for x in (-57.6,-46.4):
        M.box(f'BridgeWRail{x}','Bridges',x-0.4,x+0.4,-8,8,0,3.2,'wood',WOOD2,LOW,kind='low')
    M.box('BridgeC','Bridges',-9,9,-8,8,-2,0,'panel',STONE,['NoParkour'],kind='bridge',sight=False)
    M.box('BridgeCArch','Bridges',-9.4,9.4,-8,8,-2.8,-2,'panel',STONE,['NoParkour'],col=False,kind='bridge',sight=False)
    for x in (-8,8):
        M.box(f'BridgeCPar{x}','Bridges',x-1,x+1,-8,8,0,3.5,'panel',CREAM,LOW,kind='low')
    M.box('BridgeE','Bridges',46,56,-8,8,-1,0,'metal',NAVY,['NoParkour'],kind='bridge',sight=False)
    M.prop('Railing',46.3,0,0,0,NAVY,'metal',f='Bridges'); M.prop('Railing',55.7,0,0,0,NAVY,'metal',f='Bridges')
    # ---------------- North bank
    # N1: tall house block NW + balcony deck 9 + ramp
    M.box('HouseN1','Buildings',-80,-48,-72,-54,0,22,'panel',TERRA,WALL,kind='wall')
    M.box('HouseN1Roof','Buildings',-81,-47,-73,-53,22,23.5,'plain',ROOF,['NoParkour'],kind='cap',sight=False)
    M.box('Balcony','Buildings',-80,-48,-54,-44,8,9,'wood',WOOD,['Climbable'],kind='deck',walk=9)
    for x in (-78,-64,-50):
        M.box(f'BalconyPost{x}','Buildings',x-0.7,x+0.7,-45.4,-44,0,8,'wood',WOOD2,['NoParkour'],kind='col')
    for i,x in enumerate(range(-76,-52,8)):
        M.prop('Railing',x+4,-44.3,9,90,WHITE,'plain',f='Buildings',sight=False)
    M.wedge('BalconyRamp','Buildings',-48,-28,-54,-46,0,9,'-x','wood',WOOD,['NoParkour'])
    M.box('AwningN1','Buildings',-80,-48,-44,-41,12,12.6,'fabric',RED,['NoParkour'],col=False,sight=False,kind='paint')
    M.decal('HouseN1','South','LblHarbor',(255,255,255))
    # N2: NE block + lighthouse on top
    M.box('HouseN2','Buildings',44,80,-72,-50,0,16,'panel',CREAM,WALL,kind='wall')
    M.box('HouseN2Roof','Buildings',43,81,-73,-49,16,17,'plain',TEAL,['NoParkour'],kind='cap',sight=False)
    M.cyl('Lighthouse','Landmark',66,-62,17,52,10,'panel',WHITE,['NoParkour'],col=False)
    for i,y in enumerate((25,37)):
        M.cyl(f'LHBand{i}','Landmark',66,-62,y,y+4,10.4,'plain',RED,['NoParkour'],col=False)
    M.cyl('LHLamp','Landmark',66,-62,52,57,7,'neon',(255,236,170),['NoParkour'],col=False)
    M.cyl('LHCap','Landmark',66,-62,57,60,8.5,'plain',RED,['NoParkour'],col=False)
    M.light('point',66,54,-62,(255,230,170),3,40)
    # N middle: market square — stalls + fountain
    for i,(x,z,r,c) in enumerate([(-24,-30,0,RED),(-8,-48,0,TEAL),(22,-34,90,(240,180,40))]):
        M.prop('Stall',x,z,0,r,WOOD2,'wood',f='Market',fp=(10,3,3.5))
        M.prop('Awning',x,z,0,r,c,'fabric',col='none',f='Market',sight=False)
    M.cyl('FountainRim','Market',2,-24,0,3.2,14,'panel',STONE,LOW)
    M.cyl('FountainWater','Market',2,-24,0,2.8,12.6,'water',WATER,['NoParkour'],col=False)
    M.cyl('FountainCol','Market',2,-24,0,9,2.4,'panel',CREAM,['NoClimb'])
    M.cyl('FountainBowl','Market',2,-24,7,8,6,'panel',STONE,['NoParkour'],col=False)
    # N2 front: crates & barrels along quay, bollards
    M.prop('Crate',30,-16,0,8,WOOD2,'wood',f='Quay'); M.prop('Crate',35,-17,0,-6,WOOD2,'wood',sc=0.66,f='Quay')
    M.prop('Barrel',-36,-14,0,0,(70,110,180),'metal',f='Quay'); M.prop('Barrel',-33.5,-13.5,0,0,RED,'metal',f='Quay')
    M.prop('Crate',-70,-22,0,0,WOOD2,'wood',f='Quay'); M.prop('Pallet',-62,-24,0,0,WOOD,'wood',f='Quay',sight=False)
    M.prop('Crate',48,-20,0,15,WOOD2,'wood',f='Quay')
    M.box('PlanterN','Market',40,52,-44,-40,0,3,'panel',TERRA,LOW,kind='low')
    for x in range(-72,72,24):
        M.prop('Bollard',x,-10,0,0,(60,64,74),'metal',col='box',f='Quay',sight=False)
        M.prop('Bollard',x+12,10,0,0,(60,64,74),'metal',col='box',f='Quay',sight=False)
    # extra blocks: kiosk N3, boathouse NE, newsstand SE (roofs 9-12)
    M.box('HouseN3','Buildings',8,26,-72,-56,0,12,'panel',PEACH,WALL,kind='wall')
    M.box('HouseN3Roof','Buildings',7.4,26.6,-72,-55.4,12,13,'plain',TEAL,['NoParkour'],kind='cap',sight=False)
    M.box('HouseN3Awn','Buildings',10,24,-56,-53,8,8.5,'fabric',RED,['NoParkour'],col=False,sight=False,kind='paint')
    M.box('Boathouse','Buildings',56,72,-40,-26,0,9,'panel',TEAL,['Climbable','WallRunnable'],kind='cont')
    M.box('BoathouseRoof','Buildings',55.4,72.6,-40.6,-25.4,9,9.6,'plain',CREAM,['Climbable'],kind='cap',sight=False)
    M.decal('Boathouse','West','ZoneC',(255,255,255))
    M.box('Kiosk','Buildings',26,36,14,24,0,9,'panel',(240,180,40),['Climbable','WallRunnable'],kind='cont')
    M.box('KioskRoof','Buildings',25.4,36.6,13.4,24.6,9,9.6,'plain',TERRA,['Climbable'],kind='cap',sight=False)
    M.decal('Kiosk','North','ZoneD',(255,255,255))
    M.box('SeaWall','Market',-24,-8,-40,-38,0,3.5,'panel',STONE,LOW,kind='low')
    M.prop('Stall',-56,-30,0,90,WOOD2,'wood',f='Market',fp=(10,3,3.5))
    M.prop('Awning',-56,-30,0,90,TEAL,'fabric',col='none',f='Market',sight=False)
    # ---------------- South bank
    # houses along south wall
    for i,(x0,x1,h,c,rc) in enumerate([(-80,-56,18,PEACH,ROOF),(-56,-30,22,CREAM,TEAL),(30,52,20,TEAL,ROOF),(52,80,16,TERRA,(220,190,140))]):
        M.box(f'HouseS{i}','Buildings',x0,x1,54,72,0,h,'panel',c,WALL,kind='wall')
        M.box(f'HouseS{i}Roof','Buildings',x0-0.6,x1+0.6,53.4,72,h,h+1.4,'plain',rc,['NoParkour'],kind='cap',sight=False)
        M.box(f'HouseS{i}Awn','Buildings',x0+3,x1-3,51,54,9,9.5,'fabric',[RED,TEAL,(240,180,40),RED][i],['NoParkour'],col=False,sight=False,kind='paint')
    # south-centre plaza between houses: open to south wall (alley) + palms
    M.prop('PalmTrunk',-20,64,0,0,(130,96,70),'wood',f='Plants',col='box',fp=(1.2,1.2,12.7),sight=False)
    M.prop('PalmLeaves',-20,64,0,0,(70,160,80),'plain',f='Plants',col='none',sight=False)
    M.prop('PalmTrunk',20,62,0,180,(130,96,70),'wood',f='Plants',col='box',fp=(1.2,1.2,12.7),sight=False)
    M.prop('PalmLeaves',20,62,0,180,(70,160,80),'plain',f='Plants',col='none',sight=False)
    # harbor office: walls 9, walkable roof, N-S passage doors, ramp on west side
    OH=9
    M.box('OfficeN_a','Office',-20,-4,22,24,0,OH,'panel',CREAM,MID,kind='wall'); M.box('OfficeN_b','Office',4,20,22,24,0,OH,'panel',CREAM,MID,kind='wall')
    M.box('OfficeN_l','Office',-4,4,22,24,8,OH,'panel',CREAM,MID,kind='lintel',sight=False)
    M.box('OfficeS_a','Office',-20,-8,38,40,0,OH,'panel',CREAM,MID,kind='wall'); M.box('OfficeS_b','Office',0,20,38,40,0,OH,'panel',CREAM,MID,kind='wall')
    M.box('OfficeS_l','Office',-8,0,38,40,8,OH,'panel',CREAM,MID,kind='lintel',sight=False)
    M.box('OfficeW','Office',-20,-18,24,38,0,OH,'panel',TERRA,MID,kind='wall')
    M.box('OfficeE_a','Office',18,20,24,28,0,OH,'panel',TERRA,MID,kind='wall'); M.box('OfficeE_s','Office',18,20,28,34,0,3.5,'panel',TERRA,LOW,kind='low')
    M.box('OfficeE_l','Office',18,20,28,34,7.5,OH,'panel',TERRA,MID,kind='lintel',sight=False); M.box('OfficeE_b','Office',18,20,34,38,0,OH,'panel',TERRA,MID,kind='wall')
    M.box('OfficeRoof','Office',-20,20,22,40,OH-1,OH,'wood',WOOD,['Climbable'],kind='deck',walk=OH,sight=False)
    M.box('OfficeParN','Office',-20,20,22,22.8,OH,OH+2.2,'plain',TEAL,['Vaultable'],kind='cap',sight=False)
    M.box('OfficeParS','Office',-12,20,39.2,40,OH,OH+2.2,'plain',TEAL,['Vaultable'],kind='cap',sight=False)
    M.box('OfficeTable','Office',-12,-4,29,33,0,3.2,'wood',WOOD2,LOW,kind='low')
    M.light('point',0,7,31,(255,236,200),1.4,22)
    M.wedge('OfficeRamp','Office',-28,-20,22,40,0,OH,'+z','wood',WOOD,['NoParkour'])
    M.prop('Vent',8,30,OH,0,(220,220,226),'metal',f='Office')
    M.decal('OfficeN_b','North','ZoneB',(60,70,110))
    # SW: containers yard
    M.prop('Container',-62,30,0,90,(196,72,62),'metal',f='Containers')
    M.prop('Container',-46,44,0,0,(52,100,204),'metal',f='Containers')
    M.prop('Crate',-74,44,0,10,WOOD2,'wood',f='Containers')
    M.decal('HouseS0','North','ZoneA',(255,255,255))
    # SE: market tents + crates
    M.prop('Stall',50,30,0,90,WOOD2,'wood',f='Market',fp=(10,3,3.5))
    M.prop('Awning',50,30,0,90,(240,180,40),'fabric',col='none',f='Market',sight=False)
    M.prop('Crate',66,22,0,-12,WOOD2,'wood',f='Quay'); M.prop('Barrel',72,40,0,0,(70,110,180),'metal',f='Quay')
    M.prop('Jersey',36,44,0,90,WHITE,'concrete',f='Quay')
    M.prop('TreeTrunk',-40,18,0,0,(110,84,64),'wood',f='Plants',col='box',fp=(1.4,1.4,9),sight=False)
    M.prop('TreeCrown',-40,18,0,0,(90,170,90),'plain',f='Plants',col='none',sight=False)
    M.prop('TreeTrunk',36,-56,0,0,(110,84,64),'wood',f='Plants',col='box',fp=(1.4,1.4,9),sight=False)
    M.prop('TreeCrown',36,-56,0,0,(90,170,90),'plain',f='Plants',col='none',sight=False)
    for (x,z,r) in [(-40,-40,0),(40,-14,180),(-14,48,90),(60,48,0)]:
        M.prop('Lamp',x,z,0,r,(40,60,90),'metal',col='none',f='Decor',sight=False)
    # spawns
    for s in [(-74,-38,0,1,0.3),(-60,-48,9,1,0.6),(-20,-66,0,0.3,1),(30,-66,0,-0.4,1),(76,-46,0,-1,0.5),(76,-20,0,-1,0.2),
              (74,48,0,-1,-0.3),(40,50,0,0.4,-1),(0,50,0,0,-1),(-76,50,0,1,-0.5),(-76,18,0,1,0),(0,32,0,0,-1)]:
        M.spawn(*s)
    for b in [(-64,-30),(-40,-28),(-10,-36),(14,-22),(40,-28),(64,-46),(-62,-48,9),(0,0),(-52,0),(51,0),(-44,4,-8),(20,0,-8),
              (-60,20),(-30,32),(0,31),(0,30,9),(30,30),(60,20),(-50,50),(50,44),(0,48)]:
        M.bot(*b)
    M.attrs=dict(ClockTime=16.6, Brightness=3.0, Ambient=(130,116,112), OutdoorAmbient=(170,150,140), FogColor=(250,220,190),
                 AtmDensity=0.3, AtmHaze=1.6, AtmColor=(250,224,200), AtmDecay=(200,150,140), ExposureCompensation=0.15)
    # background: sea + town silhouettes
    M.box('SeaN','Background',-400,400,-400,-76,-12,-5,'water',(60,150,190),['NoParkour'],col=False,sight=False,kind='bg',shadow=False)
    import random; R=random.Random(9)
    for i in range(14):
        x=R.uniform(-160,160); z=R.choice([R.uniform(90,150),R.uniform(-140,-100)]) if i%3 else R.uniform(-100,100)
        if abs(x)<100 and abs(z)<90: x=math.copysign(R.uniform(100,150),x)
        w=R.uniform(16,34); h=R.uniform(14,40); c=R.choice([CREAM,PEACH,TERRA,TEAL,(220,210,190)])
        M.box(f'BG{i}','Background',x-w/2,x+w/2,z-w/2,z+w/2,0,h,'panel',c,['NoParkour'],col=False,sight=False,kind='bg',shadow=False)
    return M
