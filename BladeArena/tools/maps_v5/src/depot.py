from m5lib import *
YEL=(240,176,34); YEL2=(226,150,28); BLUE=(52,100,204); GREYW=(196,200,214); FLOOR=(168,174,204); DECK=(120,132,170)
WOOD=(204,168,116); RED=(198,72,62); TEAL=(42,150,150); ORNG=(236,122,40); NAVY=(44,70,140); WHITE=(236,236,240); PINK=(220,86,96)
def build():
    M=Map('Depot','Depot',80,72)
    hx,hz=80,72
    M.floor('floor',FLOOR)
    M.perimeter('panel',GREYW,BLUE)
    WALL=['WallRunnable','NoClimb']; MID=['Climbable']; LOW=['Vaultable','NoWallRun']
    # ---------------- North gallery (deck top 9) along north wall, x -80..10, z -72..-60
    M.box('GalleryDeck','Gallery',-80,10,-72,-60,8,9,'grid',DECK,['Climbable'],kind='deck',walk=9)
    M.box('GalleryEdge','Gallery',-80,10,-60.6,-60,8,9,'hazard',WHITE,['Climbable'],kind='trim',sight=False)
    for x in (-62,-38,-14,6):
        M.box(f'GalleryCol{x}','Gallery',x-0.8,x+0.8,-61.6,-60,0,8,'metal',NAVY,['NoParkour'],kind='col')
    # rails on gallery edge with gaps at ramp heads
    for i,x in enumerate(range(-76,10,8)):
        if -50<=x<=-38 or x>=2: continue
        M.prop('Railing',x+4,-60.4,9,90,NAVY,'metal',col='box',f='Gallery',sight=False)
    # ramp R1: gallery east end -> down east
    M.wedge('RampE','Gallery',10,34,-72,-62,0,9,'-x','grid',DECK,['NoParkour'])
    M.box('RampEEdge','Gallery',10,34,-62.4,-62,0,0.4,'hazard',WHITE,['NoParkour'],kind='trim',sight=False,col=False)
    # ramp R2: from gallery down south into yard
    M.wedge('RampS','Gallery',-50,-40,-60,-36,0,9,'-z','grid',DECK,['NoParkour'])
    M.box('RampSSideW','Gallery',-50.6,-50,-60,-36,0,1,'hazard',WHITE,['NoParkour'],kind='trim',sight=False,col=False)
    M.box('RampSSideE','Gallery',-40,-39.4,-60,-36,0,1,'hazard',WHITE,['NoParkour'],kind='trim',sight=False,col=False)
    # crates on gallery (cover up top)
    M.prop('Crate',-20,-68,9,0,WOOD,'wood',f='Gallery')
    M.prop('Crate',-66,-68,9,15,WOOD,'wood',f='Gallery')
    M.prop('Barrel',-58,-70,9,0,BLUE,'metal',f='Gallery'); M.prop('Barrel',-55.5,-70.4,9,0,RED,'metal',f='Gallery')
    # ---------------- NE warehouse hall x 40..80, z -72..-28, walls 14, roof with skylight gaps
    H=14
    def hallwall(n,x0,x1,z0,z1,openings):
        # openings along the wall's long axis: list of (a,b,y0,y1)
        along='x' if (x1-x0)>(z1-z0) else 'z'
        a0,a1=(x0,x1) if along=='x' else (z0,z1)
        cuts=sorted(openings)
        cur=a0; k=0
        for (a,b,oy0,oy1) in cuts:
            if a>cur:
                seg=(cur,a)
                M.box(f'{n}_{k}','Hall',*(seg+(z0,z1)) if along=='x' else (x0,x1)+seg,0,H,'panel',YEL,WALL,kind='wall'); k+=1
            # below / above opening
            if oy0>0: M.box(f'{n}_sill{k}','Hall',*((a,b,z0,z1) if along=='x' else (x0,x1,a,b)),0,oy0,'panel',YEL2,LOW,kind='low'); k+=1
            M.box(f'{n}_lintel{k}','Hall',*((a,b,z0,z1) if along=='x' else (x0,x1,a,b)),oy1,H,'panel',YEL,WALL,kind='lintel',sight=False); k+=1
            cur=b
        if cur<a1:
            M.box(f'{n}_{k}','Hall',*((cur,a1,z0,z1) if along=='x' else (x0,x1,cur,a1)),0,H,'panel',YEL,WALL,kind='wall')
    hallwall('HallS',40,80,-30,-28,[(50,62,0,10),(68,74,3.5,8)])
    hallwall('HallW',40,42,-72,-30,[(-68,-58,0,10),(-46,-38,3.5,8)])
    for i,(z0,z1) in enumerate([(-72,-62),(-58,-46),(-42,-30)]):
        M.box(f'HallRoof{i}','Hall',40,80,z0,z1,H,H+1,'panel',GREYW,['NoClimb','NoWallRun'],kind='roof',sight=False)
    for z in (-60,-44):
        M.box(f'HallTruss{z}','Hall',40,80,z-0.4,z+0.4,H-1.2,H,'metal',NAVY,['NoParkour'],kind='truss',sight=False)
    M.box('HallRack','Hall',72,79,-70,-40,0,8.5,'metal',BLUE,['Climbable'],kind='cont')
    for z in (-66,-58,-50,-42):
        M.prop('Crate',75.5,z,8.5,0,WOOD,'wood',sc=0.66,f='Hall',sight=False)
    M.prop('Crate',56,-60,0,0,WOOD,'wood',f='Hall'); M.prop('Crate',56,-60,6,20,WOOD,'wood',sc=0.66,f='Hall',sight=False)
    M.prop('Pallet',48,-66,0,0,WOOD,'wood',f='Hall'); M.prop('Crate',48,-66,0.8,0,WOOD,'wood',sc=0.66,f='Hall')
    M.prop('Jersey',60,-40,0,90,WHITE,'concrete',f='Hall')
    M.box('HallFloorPaint','Hall',44,70,-50,-49.6,0,0.04,'plain',(240,200,40),['NoParkour'],col=False,sight=False,kind='paint')
    for z in (-67,-52,-36):
        M.light('surface',60,H-0.6,z,(255,236,200),2.2,40,'Bottom',90)
    # ---------------- Centre yard: gantry crane (landmark) + container under it
    for (x,z) in [(-22,-14),(22,-14),(-22,14),(22,14)]:
        M.prop('CraneLeg',x,z,0,0,(240,176,34),'metal',col='box',f='Crane',fp=(3.4,3.4,28))
    for z in (-14,14):
        M.prop('CraneGirder',0,z,28,90,(240,176,34),'metal',col='none',f='Crane',sight=False)
    M.box('CraneCab','Crane',-4,4,-16,16,31.4,33.6,'panel',BLUE,['NoParkour'],kind='high',sight=False,col=False)
    M.prop('CraneHook',0,0,26,0,(60,60,70),'metal',col='none',f='Crane',sight=False)
    M.prop('Container',0,0,0,90,RED,'metal',f='Containers')
    M.box('YardLineN','Paint',-34,34,-34.3,-33.7,0,0.04,'plain',(250,206,40),['NoParkour'],col=False,sight=False,kind='paint')
    M.box('YardLineS','Paint',-34,34,33.7,34.3,0,0.04,'plain',(250,206,40),['NoParkour'],col=False,sight=False,kind='paint')
    for x in (-30,30):
        M.box(f'YardHazard{x}','Paint',x-4,x+4,-6,6,0,0.04,'hazard',WHITE,['NoParkour'],col=False,sight=False,kind='paint')
    M.prop('Jersey',-26,22,0,90,PINK,'concrete',f='Cover'); M.prop('Jersey',26,-22,0,90,PINK,'concrete',f='Cover')
    M.prop('Crate',-28,-26,0,10,WOOD,'wood',f='Cover'); M.prop('Crate',-23.5,-27.5,0,-8,WOOD,'wood',sc=0.66,f='Cover')
    M.prop('Pallet',-23.5,-27.5,0,-8,WOOD,'wood',f='Cover',sight=False)
    M.prop('Crate',28,26,0,-12,WOOD,'wood',f='Cover')
    M.prop('Cone',-10,22,0,0,ORNG,'plain',col='none',f='Cover',sight=False); M.prop('Cone',-6,23,0,0,ORNG,'plain',col='none',f='Cover',sight=False)
    M.prop('Cone',10,-22,0,0,ORNG,'plain',col='none',f='Cover',sight=False)
    # ---------------- West lane: inner wall x -58..-56, z -36..44, gates
    for i,(z0,z1) in enumerate([(-36,-20),(-10,18),(28,44)]):
        M.box(f'LaneWall{i}','Lane',-58,-56,z0,z1,0,12,'panel',YEL,WALL,kind='wall')
        M.box(f'LaneWallCap{i}','Lane',-58.3,-55.7,z0,z1,12,12.6,'plain',BLUE,['NoClimb'],kind='cap',sight=False)
    M.decal('LaneWall1','East','Arrow',(255,255,255))
    M.prop('Jersey',-74,-26,0,90,WHITE,'concrete',f='Lane'); M.prop('Jersey',-63,30,0,90,PINK,'concrete',f='Lane')
    M.prop('Crate',-75,4,0,6,WOOD,'wood',f='Lane')
    # guard booth (west of yard) and east cabin — break long lines, roofs are perches (9)
    M.box('Booth','Cover',-44,-36,-2,6,0,9,'panel',BLUE,['Climbable','WallRunnable'],kind='cont')
    M.box('BoothRoof','Cover',-44.6,-35.4,-2.6,6.6,9,9.6,'plain',WHITE,['Climbable'],kind='cap',sight=False)
    M.decal('Booth','East','ZoneA',(255,255,255))
    M.box('Cabin','Tanks',42,54,-26,-18,0,9,'panel',(90,130,200),['Climbable','WallRunnable'],kind='cont')
    M.box('CabinRoof','Tanks',41.4,54.6,-26.6,-17.4,9,9.6,'plain',WHITE,['Climbable'],kind='cap',sight=False)
    M.decal('Cabin','West','ZoneB',(255,255,255))
    # ---------------- East: tank farm
    for x,c in [(52,RED),(68,(90,130,200))]:
        M.prop('TankStand',x,4,0,0,NAVY,'metal',f='Tanks',sight=False)
        M.prop('TankBody',x,4,6,0,c,'metal',f='Tanks',sight=False)
    M.box('PipeLow','Tanks',44,76,-14,-12.4,0,3.2,'metal',(90,96,110),LOW,kind='low')
    M.prop('Barrel',46,22,0,0,BLUE,'metal',f='Tanks'); M.prop('Barrel',48.6,23,0,0,BLUE,'metal',f='Tanks'); M.prop('Barrel',47,25.4,0,0,RED,'metal',f='Tanks')
    M.prop('Jersey',74,24,0,0,WHITE,'concrete',f='Tanks')
    M.prop('Crate',40,-6,0,0,WOOD,'wood',f='Tanks')
    # ---------------- SW office (roof 9), x -80..-44, z 46..72
    OH=9
    M.box('OfficeN_a','Office',-80,-76,46,48,0,OH,'panel',GREYW,MID,kind='wall')
    M.box('OfficeN_b','Office',-68,-44,46,48,0,OH,'panel',GREYW,MID,kind='wall')
    M.box('OfficeN_door','Office',-76,-68,46,48,8,OH,'panel',GREYW,MID,kind='lintel',sight=False)
    M.box('OfficeE_a','Office',-46,-44,48,56,0,OH,'panel',GREYW,MID,kind='wall')
    M.box('OfficeE_sill','Office',-46,-44,56,66,0,3.5,'panel',GREYW,LOW,kind='low')
    M.box('OfficeE_lin','Office',-46,-44,56,66,7.5,OH,'panel',GREYW,MID,kind='lintel',sight=False)
    M.box('OfficeE_b','Office',-46,-44,66,72,0,OH,'panel',GREYW,MID,kind='wall')
    M.box('OfficeRoof','Office',-80,-44,46,72,OH-1,OH,'grid',DECK,['Climbable'],kind='deck',walk=OH,sight=False)
    M.box('OfficeParapetN','Office',-80,-44,46,46.8,OH,OH+2,'plain',BLUE,['Vaultable'],kind='cap',sight=False)
    M.box('OfficeParapetE','Office',-44.8,-44,46,64,OH,OH+2,'plain',BLUE,['Vaultable'],kind='cap',sight=False)
    M.box('OfficeDesk','Office',-66,-56,60,64,0,3.2,'wood',WOOD,LOW,kind='low')
    M.light('point',-62,7,58,(255,238,210),1.5,24)
    M.prop('Vent',-60,66,OH,0,(200,204,214),'metal',f='Office')
    M.prop('Vent',-72,56,OH,90,(200,204,214),'metal',f='Office')
    M.wedge('OfficeStairs','Office',-44,-36,48,72,0,OH,'+z','grid',DECK,['NoParkour'])  # rises south, top at z=72? (blocked by perimeter: approach from north)
    M.decal('OfficeN_b','North','LblDepot',(60,70,110))
    # ---------------- South containers
    M.prop('Container',-16,52,0,90,BLUE,'metal',f='Containers')
    M.prop('Container',12,56,0,0,TEAL,'metal',f='Containers')
    M.prop('Container',36,66,0,90,ORNG,'metal',f='Containers'); M.prop('Container',36,66,8.5,90,RED,'metal',f='Containers')
    M.prop('Crate',-2,46,0,-6,WOOD,'wood',f='Containers')
    # ---------------- SE loading bay: trailer
    M.box('TrailerBed','Bay',58,66,38,64,2.2,3.2,'metal',(60,64,76),['NoParkour'],kind='low')
    for z in (42,60):
        M.box(f'TrailerAxle{z}','Bay',57,67,z-1.2,z+1.2,0,2.2,'metal',(40,40,46),['NoParkour'],kind='low',sight=False)
    M.prop('Container',62,51,3.2,0,(70,150,90),'metal',f='Bay')
    M.prop('Pallet',74,40,0,0,WOOD,'wood',f='Bay'); M.prop('Crate',74,40,0.8,8,WOOD,'wood',sc=0.66,f='Bay')
    M.prop('Cone',52,36,0,0,ORNG,'plain',col='none',f='Bay',sight=False)
    # ground detail (no sight blocking): paint, pallets, barrels
    for (x0,x1,z0,z1) in [(50,62,-27,-25),(38,40,-68,-58)]:
        M.box(f'DoorHazard{x0}','Paint',x0,x1,z0,z1,0,0.04,'hazard',WHITE,['NoParkour'],col=False,kind='paint')
    for i,x in enumerate(range(-24,40,8)):
        M.box(f'BayLine{i}','Paint',x-0.3,x+0.3,36,46,0,0.04,'plain',WHITE,['NoParkour'],col=False,kind='paint')
    M.box('WalkLine','Paint',-54,40,-41.3,-40.7,0,0.04,'plain',(250,206,40),['NoParkour'],col=False,kind='paint')
    M.prop('Pallet',-30,-67,0,0,WOOD,'wood',f='Gallery',sight=False); M.prop('Pallet',-30,-67,0.8,10,WOOD,'wood',f='Gallery',sight=False)
    M.prop('Barrel',16,-40,0,0,RED,'metal',f='Cover'); M.prop('Barrel',18.5,-41.5,0,0,BLUE,'metal',f='Cover')
    M.prop('Cone',44,-32,0,0,ORNG,'plain',col='none',f='Hall',sight=False); M.prop('Cone',66,-32,0,0,ORNG,'plain',col='none',f='Hall',sight=False)
    M.prop('Crate',-66,42,0,-14,WOOD,'wood',sc=0.66,f='Lane')
    # lamps
    for (x,z,r) in [(-36,-34,0),(36,34,180),(36,-34,90),(-36,34,-90)]:
        M.prop('Lamp',x,z,0,r,(70,76,96),'metal',col='none',f='Decor',sight=False)
    # ---------------- spawns (x,z,y,fx,fz)
    for s in [(-74,-66,0,1,1),(-30,-66,9,1,0.3),(30,-46,0,-0.4,1),(68,-70,0,-1,0.6),(76,-8,0,-1,0),(76,34,0,-1,-0.5),
              (72,68,0,-1,-1),(22,68,0,0,-1),(-30,66,0,0.3,-1),(-74,66,0,0.3,-1),(-76,22,0,1,0),(-48,8,0,1,0.2)]:
        M.spawn(*s)
    for b in [(-68,-40),(-68,10),(-68,38),(-40,-66,9),(-10,-66,9),(20,-50),(50,-50),(66,-40),(60,-18),(60,16),(30,40),(0,30),(-30,0),(30,0),
              (0,-30),(-30,40),(-52,58),(-60,60,9),(48,56),(20,62),(-56,-48)]:
        M.bot(*b)
    M.attrs=dict(ClockTime=14.2, Brightness=3.2, Ambient=(118,112,128), OutdoorAmbient=(150,146,160), FogColor=(190,214,240),
                 AtmDensity=0.28, AtmHaze=1.2, AtmColor=(200,220,245), AtmDecay=(120,150,200), ExposureCompensation=0.1)
    # background: distant warehouses & cranes beyond the perimeter (no collision)
    bg=[(-100,-110,60,30,'panel',(150,160,190)),(-30,-118,50,40,'panel',(170,176,200)),(50,-112,70,26,'panel',(140,156,190)),
        (125,-30,30,36,'panel',(160,170,200)),(118,50,40,28,'panel',(150,164,196)),(-120,30,30,44,'panel',(160,166,196)),
        (-40,112,80,22,'panel',(170,176,204)),(60,118,40,34,'panel',(150,160,190))]
    for i,(x,z,w,h,m,c) in enumerate(bg):
        d=24
        M.box(f'BG{i}','Background',x-w/2,x+w/2,z-d/2,z+d/2,0,h,m,c,['NoParkour'],col=False,sight=False,kind='bg',shadow=False)
    return M
