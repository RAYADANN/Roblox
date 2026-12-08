local DATA = {id="Depot",display="Depot",hx=80,hz=72,parts={{t="box",n="Ground",f="Floor",x0=-80,x1=80,z0=-72,z1=72,y0=-2,y1=0,m="floor",c={168,174,204},tags={"NoParkour"},kind="floor"},{t="box",n="PerimN",f="Perimeter",x0=-84,x1=84,z0=-76,z1=-72,y0=0,y1=24,m="panel",c={196,200,214},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimNCap",f="Perimeter",x0=-84,x1=84,z0=-76.5,z1=-72,y0=24,y1=25.2,m="plain",c={52,100,204},tags={"NoClimb"},kind="cap"},{t="box",n="PerimNBase",f="Perimeter",x0=-84,x1=84,z0=-76,z1=-71.4,y0=0,y1=1.2,m="plain",c={52,100,204},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimS",f="Perimeter",x0=-84,x1=84,z0=72,z1=76,y0=0,y1=24,m="panel",c={196,200,214},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimSCap",f="Perimeter",x0=-84,x1=84,z0=72,z1=76.5,y0=24,y1=25.2,m="plain",c={52,100,204},tags={"NoClimb"},kind="cap"},{t="box",n="PerimSBase",f="Perimeter",x0=-84,x1=84,z0=71.4,z1=76,y0=0,y1=1.2,m="plain",c={52,100,204},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimW",f="Perimeter",x0=-84,x1=-80,z0=-72,z1=72,y0=0,y1=24,m="panel",c={196,200,214},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimWCap",f="Perimeter",x0=-84.5,x1=-80,z0=-72,z1=72,y0=24,y1=25.2,m="plain",c={52,100,204},tags={"NoClimb"},kind="cap"},{t="box",n="PerimWBase",f="Perimeter",x0=-84,x1=-79.4,z0=-72,z1=72,y0=0,y1=1.2,m="plain",c={52,100,204},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimE",f="Perimeter",x0=80,x1=84,z0=-72,z1=72,y0=0,y1=24,m="panel",c={196,200,214},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimECap",f="Perimeter",x0=80,x1=84.5,z0=-72,z1=72,y0=24,y1=25.2,m="plain",c={52,100,204},tags={"NoClimb"},kind="cap"},{t="box",n="PerimEBase",f="Perimeter",x0=79.4,x1=84,z0=-72,z1=72,y0=0,y1=1.2,m="plain",c={52,100,204},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="GalleryDeck",f="Gallery",x0=-80,x1=10,z0=-72,z1=-60,y0=8,y1=9,m="grid",c={120,132,170},tags={"Climbable"},kind="deck"},{t="box",n="GalleryEdge",f="Gallery",x0=-80,x1=10,z0=-60.6,z1=-60,y0=8,y1=9,m="hazard",c={236,236,240},tags={"Climbable"},kind="trim"},{t="box",n="GalleryCol-62",f="Gallery",x0=-62.8,x1=-61.2,z0=-61.6,z1=-60,y0=0,y1=8,m="metal",c={44,70,140},tags={"NoParkour"},kind="col"},{t="box",n="GalleryCol-38",f="Gallery",x0=-38.8,x1=-37.2,z0=-61.6,z1=-60,y0=0,y1=8,m="metal",c={44,70,140},tags={"NoParkour"},kind="col"},{t="box",n="GalleryCol-14",f="Gallery",x0=-14.8,x1=-13.2,z0=-61.6,z1=-60,y0=0,y1=8,m="metal",c={44,70,140},tags={"NoParkour"},kind="col"},{t="box",n="GalleryCol6",f="Gallery",x0=5.2,x1=6.8,z0=-61.6,z1=-60,y0=0,y1=8,m="metal",c={44,70,140},tags={"NoParkour"},kind="col"},{t="wedge",n="RampE",f="Gallery",x0=10,x1=34,z0=-72,z1=-62,y0=0,y1=9,up="-x",m="grid",c={120,132,170},tags={"NoParkour"},kind="ramp"},{t="box",n="RampEEdge",f="Gallery",x0=10,x1=34,z0=-62.4,z1=-62,y0=0,y1=0.4,m="hazard",c={236,236,240},tags={"NoParkour"},col=false,kind="trim"},{t="wedge",n="RampS",f="Gallery",x0=-50,x1=-40,z0=-60,z1=-36,y0=0,y1=9,up="-z",m="grid",c={120,132,170},tags={"NoParkour"},kind="ramp"},{t="box",n="RampSSideW",f="Gallery",x0=-50.6,x1=-50,z0=-60,z1=-36,y0=0,y1=1,m="hazard",c={236,236,240},tags={"NoParkour"},col=false,kind="trim"},{t="box",n="RampSSideE",f="Gallery",x0=-40,x1=-39.4,z0=-60,z1=-36,y0=0,y1=1,m="hazard",c={236,236,240},tags={"NoParkour"},col=false,kind="trim"},{t="box",n="HallS_0",f="Hall",x0=40,x1=50,z0=-30,z1=-28,y0=0,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HallS_lintel1",f="Hall",x0=50,x1=62,z0=-30,z1=-28,y0=10,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="lintel"},{t="box",n="HallS_2",f="Hall",x0=62,x1=68,z0=-30,z1=-28,y0=0,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HallS_sill3",f="Hall",x0=68,x1=74,z0=-30,z1=-28,y0=0,y1=3.5,m="panel",c={226,150,28},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="HallS_lintel4",f="Hall",x0=68,x1=74,z0=-30,z1=-28,y0=8,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="lintel"},{t="box",n="HallS_5",f="Hall",x0=74,x1=80,z0=-30,z1=-28,y0=0,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HallW_0",f="Hall",x0=40,x1=42,z0=-72,z1=-68,y0=0,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HallW_lintel1",f="Hall",x0=40,x1=42,z0=-68,z1=-58,y0=10,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="lintel"},{t="box",n="HallW_2",f="Hall",x0=40,x1=42,z0=-58,z1=-46,y0=0,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HallW_sill3",f="Hall",x0=40,x1=42,z0=-46,z1=-38,y0=0,y1=3.5,m="panel",c={226,150,28},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="HallW_lintel4",f="Hall",x0=40,x1=42,z0=-46,z1=-38,y0=8,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="lintel"},{t="box",n="HallW_5",f="Hall",x0=40,x1=42,z0=-38,z1=-30,y0=0,y1=14,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HallRoof0",f="Hall",x0=40,x1=80,z0=-72,z1=-62,y0=14,y1=15,m="panel",c={196,200,214},tags={"NoClimb","NoWallRun"},kind="roof"},{t="box",n="HallRoof1",f="Hall",x0=40,x1=80,z0=-58,z1=-46,y0=14,y1=15,m="panel",c={196,200,214},tags={"NoClimb","NoWallRun"},kind="roof"},{t="box",n="HallRoof2",f="Hall",x0=40,x1=80,z0=-42,z1=-30,y0=14,y1=15,m="panel",c={196,200,214},tags={"NoClimb","NoWallRun"},kind="roof"},{t="box",n="HallTruss-60",f="Hall",x0=40,x1=80,z0=-60.4,z1=-59.6,y0=12.8,y1=14,m="metal",c={44,70,140},tags={"NoParkour"},kind="truss"},{t="box",n="HallTruss-44",f="Hall",x0=40,x1=80,z0=-44.4,z1=-43.6,y0=12.8,y1=14,m="metal",c={44,70,140},tags={"NoParkour"},kind="truss"},{t="box",n="HallRack",f="Hall",x0=72,x1=79,z0=-70,z1=-40,y0=0,y1=8.5,m="metal",c={52,100,204},tags={"Climbable"},kind="cont"},{t="box",n="HallFloorPaint",f="Hall",x0=44,x1=70,z0=-50,z1=-49.6,y0=0,y1=0.04,m="plain",c={240,200,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="CraneCab",f="Crane",x0=-4,x1=4,z0=-16,z1=16,y0=31.4,y1=33.6,m="panel",c={52,100,204},tags={"NoParkour"},col=false,kind="high"},{t="box",n="YardLineN",f="Paint",x0=-34,x1=34,z0=-34.3,z1=-33.7,y0=0,y1=0.04,m="plain",c={250,206,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="YardLineS",f="Paint",x0=-34,x1=34,z0=33.7,z1=34.3,y0=0,y1=0.04,m="plain",c={250,206,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="YardHazard-30",f="Paint",x0=-34,x1=-26,z0=-6,z1=6,y0=0,y1=0.04,m="hazard",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="YardHazard30",f="Paint",x0=26,x1=34,z0=-6,z1=6,y0=0,y1=0.04,m="hazard",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="LaneWall0",f="Lane",x0=-58,x1=-56,z0=-36,z1=-20,y0=0,y1=12,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LaneWallCap0",f="Lane",x0=-58.3,x1=-55.7,z0=-36,z1=-20,y0=12,y1=12.6,m="plain",c={52,100,204},tags={"NoClimb"},kind="cap"},{t="box",n="LaneWall1",f="Lane",x0=-58,x1=-56,z0=-10,z1=18,y0=0,y1=12,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LaneWallCap1",f="Lane",x0=-58.3,x1=-55.7,z0=-10,z1=18,y0=12,y1=12.6,m="plain",c={52,100,204},tags={"NoClimb"},kind="cap"},{t="box",n="LaneWall2",f="Lane",x0=-58,x1=-56,z0=28,z1=44,y0=0,y1=12,m="panel",c={240,176,34},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LaneWallCap2",f="Lane",x0=-58.3,x1=-55.7,z0=28,z1=44,y0=12,y1=12.6,m="plain",c={52,100,204},tags={"NoClimb"},kind="cap"},{t="box",n="Booth",f="Cover",x0=-44,x1=-36,z0=-2,z1=6,y0=0,y1=9,m="panel",c={52,100,204},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="BoothRoof",f="Cover",x0=-44.6,x1=-35.4,z0=-2.6,z1=6.6,y0=9,y1=9.6,m="plain",c={236,236,240},tags={"Climbable"},kind="cap"},{t="box",n="Cabin",f="Tanks",x0=42,x1=54,z0=-26,z1=-18,y0=0,y1=9,m="panel",c={90,130,200},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="CabinRoof",f="Tanks",x0=41.4,x1=54.6,z0=-26.6,z1=-17.4,y0=9,y1=9.6,m="plain",c={236,236,240},tags={"Climbable"},kind="cap"},{t="box",n="PipeLow",f="Tanks",x0=44,x1=76,z0=-14,z1=-12.4,y0=0,y1=3.2,m="metal",c={90,96,110},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="OfficeN_a",f="Office",x0=-80,x1=-76,z0=46,z1=48,y0=0,y1=9,m="panel",c={196,200,214},tags={"Climbable"},kind="wall"},{t="box",n="OfficeN_b",f="Office",x0=-68,x1=-44,z0=46,z1=48,y0=0,y1=9,m="panel",c={196,200,214},tags={"Climbable"},kind="wall"},{t="box",n="OfficeN_door",f="Office",x0=-76,x1=-68,z0=46,z1=48,y0=8,y1=9,m="panel",c={196,200,214},tags={"Climbable"},kind="lintel"},{t="box",n="OfficeE_a",f="Office",x0=-46,x1=-44,z0=48,z1=56,y0=0,y1=9,m="panel",c={196,200,214},tags={"Climbable"},kind="wall"},{t="box",n="OfficeE_sill",f="Office",x0=-46,x1=-44,z0=56,z1=66,y0=0,y1=3.5,m="panel",c={196,200,214},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="OfficeE_lin",f="Office",x0=-46,x1=-44,z0=56,z1=66,y0=7.5,y1=9,m="panel",c={196,200,214},tags={"Climbable"},kind="lintel"},{t="box",n="OfficeE_b",f="Office",x0=-46,x1=-44,z0=66,z1=72,y0=0,y1=9,m="panel",c={196,200,214},tags={"Climbable"},kind="wall"},{t="box",n="OfficeRoof",f="Office",x0=-80,x1=-44,z0=46,z1=72,y0=8,y1=9,m="grid",c={120,132,170},tags={"Climbable"},kind="deck"},{t="box",n="OfficeParapetN",f="Office",x0=-80,x1=-44,z0=46,z1=46.8,y0=9,y1=11,m="plain",c={52,100,204},tags={"Vaultable"},kind="cap"},{t="box",n="OfficeParapetE",f="Office",x0=-44.8,x1=-44,z0=46,z1=64,y0=9,y1=11,m="plain",c={52,100,204},tags={"Vaultable"},kind="cap"},{t="box",n="OfficeDesk",f="Office",x0=-66,x1=-56,z0=60,z1=64,y0=0,y1=3.2,m="wood",c={204,168,116},tags={"Vaultable","NoWallRun"},kind="low"},{t="wedge",n="OfficeStairs",f="Office",x0=-44,x1=-36,z0=48,z1=72,y0=0,y1=9,up="+z",m="grid",c={120,132,170},tags={"NoParkour"},kind="ramp"},{t="box",n="TrailerBed",f="Bay",x0=58,x1=66,z0=38,z1=64,y0=2.2,y1=3.2,m="metal",c={60,64,76},tags={"NoParkour"},kind="low"},{t="box",n="TrailerAxle42",f="Bay",x0=57,x1=67,z0=40.8,z1=43.2,y0=0,y1=2.2,m="metal",c={40,40,46},tags={"NoParkour"},kind="low"},{t="box",n="TrailerAxle60",f="Bay",x0=57,x1=67,z0=58.8,z1=61.2,y0=0,y1=2.2,m="metal",c={40,40,46},tags={"NoParkour"},kind="low"},{t="box",n="DoorHazard50",f="Paint",x0=50,x1=62,z0=-27,z1=-25,y0=0,y1=0.04,m="hazard",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="DoorHazard38",f="Paint",x0=38,x1=40,z0=-68,z1=-58,y0=0,y1=0.04,m="hazard",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine0",f="Paint",x0=-24.3,x1=-23.7,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine1",f="Paint",x0=-16.3,x1=-15.7,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine2",f="Paint",x0=-8.3,x1=-7.7,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine3",f="Paint",x0=-0.3,x1=0.3,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine4",f="Paint",x0=7.7,x1=8.3,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine5",f="Paint",x0=15.7,x1=16.3,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine6",f="Paint",x0=23.7,x1=24.3,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BayLine7",f="Paint",x0=31.7,x1=32.3,z0=36,z1=46,y0=0,y1=0.04,m="plain",c={236,236,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="WalkLine",f="Paint",x0=-54,x1=40,z0=-41.3,z1=-40.7,y0=0,y1=0.04,m="plain",c={250,206,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BG0",f="Background",x0=-130.0,x1=-70.0,z0=-122.0,z1=-98.0,y0=0,y1=30,m="panel",c={150,160,190},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG1",f="Background",x0=-55.0,x1=-5.0,z0=-130.0,z1=-106.0,y0=0,y1=40,m="panel",c={170,176,200},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG2",f="Background",x0=15.0,x1=85.0,z0=-124.0,z1=-100.0,y0=0,y1=26,m="panel",c={140,156,190},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG3",f="Background",x0=110.0,x1=140.0,z0=-42.0,z1=-18.0,y0=0,y1=36,m="panel",c={160,170,200},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG4",f="Background",x0=98.0,x1=138.0,z0=38.0,z1=62.0,y0=0,y1=28,m="panel",c={150,164,196},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG5",f="Background",x0=-135.0,x1=-105.0,z0=18.0,z1=42.0,y0=0,y1=44,m="panel",c={160,166,196},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG6",f="Background",x0=-80.0,x1=0.0,z0=100.0,z1=124.0,y0=0,y1=22,m="panel",c={170,176,204},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG7",f="Background",x0=40.0,x1=80.0,z0=106.0,z1=130.0,y0=0,y1=34,m="panel",c={150,160,190},tags={"NoParkour"},col=false,sh=false,kind="bg"}},props={{k="Railing",x=-72,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=-64,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=-56,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=-48,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=-32,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=-24,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=-16,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=-8,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Railing",x=0,z=-60.4,y=9,r=90,c={44,70,140},m="metal",f="Gallery"},{k="Crate",x=-20,z=-68,y=9,c={204,168,116},m="wood",f="Gallery"},{k="Crate",x=-66,z=-68,y=9,r=15,c={204,168,116},m="wood",f="Gallery"},{k="Barrel",x=-58,z=-70,y=9,c={52,100,204},m="metal",f="Gallery"},{k="Barrel",x=-55.5,z=-70.4,y=9,c={198,72,62},m="metal",f="Gallery"},{k="Crate",x=75.5,z=-66,y=8.5,c={204,168,116},m="wood",sc=0.66,f="Hall"},{k="Crate",x=75.5,z=-58,y=8.5,c={204,168,116},m="wood",sc=0.66,f="Hall"},{k="Crate",x=75.5,z=-50,y=8.5,c={204,168,116},m="wood",sc=0.66,f="Hall"},{k="Crate",x=75.5,z=-42,y=8.5,c={204,168,116},m="wood",sc=0.66,f="Hall"},{k="Crate",x=56,z=-60,c={204,168,116},m="wood",f="Hall"},{k="Crate",x=56,z=-60,y=6,r=20,c={204,168,116},m="wood",sc=0.66,f="Hall"},{k="Pallet",x=48,z=-66,c={204,168,116},m="wood",f="Hall"},{k="Crate",x=48,z=-66,y=0.8,c={204,168,116},m="wood",sc=0.66,f="Hall"},{k="Jersey",x=60,z=-40,r=90,c={236,236,240},m="concrete",f="Hall"},{k="CraneLeg",x=-22,z=-14,c={240,176,34},m="metal",f="Crane"},{k="CraneLeg",x=22,z=-14,c={240,176,34},m="metal",f="Crane"},{k="CraneLeg",x=-22,z=14,c={240,176,34},m="metal",f="Crane"},{k="CraneLeg",x=22,z=14,c={240,176,34},m="metal",f="Crane"},{k="CraneGirder",x=0,z=-14,y=28,r=90,c={240,176,34},m="metal",col="none",f="Crane"},{k="CraneGirder",x=0,z=14,y=28,r=90,c={240,176,34},m="metal",col="none",f="Crane"},{k="CraneHook",x=0,z=0,y=26,c={60,60,70},m="metal",col="none",f="Crane"},{k="Container",x=0,z=0,r=90,c={198,72,62},m="metal",f="Containers"},{k="Jersey",x=-26,z=22,r=90,c={220,86,96},m="concrete",f="Cover"},{k="Jersey",x=26,z=-22,r=90,c={220,86,96},m="concrete",f="Cover"},{k="Crate",x=-28,z=-26,r=10,c={204,168,116},m="wood",f="Cover"},{k="Crate",x=-23.5,z=-27.5,r=-8,c={204,168,116},m="wood",sc=0.66,f="Cover"},{k="Pallet",x=-23.5,z=-27.5,r=-8,c={204,168,116},m="wood",f="Cover"},{k="Crate",x=28,z=26,r=-12,c={204,168,116},m="wood",f="Cover"},{k="Cone",x=-10,z=22,c={236,122,40},col="none",f="Cover"},{k="Cone",x=-6,z=23,c={236,122,40},col="none",f="Cover"},{k="Cone",x=10,z=-22,c={236,122,40},col="none",f="Cover"},{k="Jersey",x=-74,z=-26,r=90,c={236,236,240},m="concrete",f="Lane"},{k="Jersey",x=-63,z=30,r=90,c={220,86,96},m="concrete",f="Lane"},{k="Crate",x=-75,z=4,r=6,c={204,168,116},m="wood",f="Lane"},{k="TankStand",x=52,z=4,c={44,70,140},m="metal",f="Tanks"},{k="TankBody",x=52,z=4,y=6,c={198,72,62},m="metal",f="Tanks"},{k="TankStand",x=68,z=4,c={44,70,140},m="metal",f="Tanks"},{k="TankBody",x=68,z=4,y=6,c={90,130,200},m="metal",f="Tanks"},{k="Barrel",x=46,z=22,c={52,100,204},m="metal",f="Tanks"},{k="Barrel",x=48.6,z=23,c={52,100,204},m="metal",f="Tanks"},{k="Barrel",x=47,z=25.4,c={198,72,62},m="metal",f="Tanks"},{k="Jersey",x=74,z=24,c={236,236,240},m="concrete",f="Tanks"},{k="Crate",x=40,z=-6,c={204,168,116},m="wood",f="Tanks"},{k="Vent",x=-60,z=66,y=9,c={200,204,214},m="metal",f="Office"},{k="Vent",x=-72,z=56,y=9,r=90,c={200,204,214},m="metal",f="Office"},{k="Container",x=-16,z=52,r=90,c={52,100,204},m="metal",f="Containers"},{k="Container",x=12,z=56,c={42,150,150},m="metal",f="Containers"},{k="Container",x=36,z=66,r=90,c={236,122,40},m="metal",f="Containers"},{k="Container",x=36,z=66,y=8.5,r=90,c={198,72,62},m="metal",f="Containers"},{k="Crate",x=-2,z=46,r=-6,c={204,168,116},m="wood",f="Containers"},{k="Container",x=62,z=51,y=3.2,c={70,150,90},m="metal",f="Bay"},{k="Pallet",x=74,z=40,c={204,168,116},m="wood",f="Bay"},{k="Crate",x=74,z=40,y=0.8,r=8,c={204,168,116},m="wood",sc=0.66,f="Bay"},{k="Cone",x=52,z=36,c={236,122,40},col="none",f="Bay"},{k="Pallet",x=-30,z=-67,c={204,168,116},m="wood",f="Gallery"},{k="Pallet",x=-30,z=-67,y=0.8,r=10,c={204,168,116},m="wood",f="Gallery"},{k="Barrel",x=16,z=-40,c={198,72,62},m="metal",f="Cover"},{k="Barrel",x=18.5,z=-41.5,c={52,100,204},m="metal",f="Cover"},{k="Cone",x=44,z=-32,c={236,122,40},col="none",f="Hall"},{k="Cone",x=66,z=-32,c={236,122,40},col="none",f="Hall"},{k="Crate",x=-66,z=42,r=-14,c={204,168,116},m="wood",sc=0.66,f="Lane"},{k="Lamp",x=-36,z=-34,c={70,76,96},m="metal",col="none",f="Decor"},{k="Lamp",x=36,z=34,r=180,c={70,76,96},m="metal",col="none",f="Decor"},{k="Lamp",x=36,z=-34,r=90,c={70,76,96},m="metal",col="none",f="Decor"},{k="Lamp",x=-36,z=34,r=-90,c={70,76,96},m="metal",col="none",f="Decor"}},decals={{p="LaneWall1",face="East",img="Arrow",c={255,255,255},tr=0},{p="Booth",face="East",img="ZoneA",c={255,255,255},tr=0},{p="Cabin",face="West",img="ZoneB",c={255,255,255},tr=0},{p="OfficeN_b",face="North",img="LblDepot",c={60,70,110},tr=0}},spawns={{-74,-66,0,1,1},{-30,-66,9,1,0.3},{30,-46,0,-0.4,1},{68,-70,0,-1,0.6},{76,-8,0,-1,0},{76,34,0,-1,-0.5},{72,68,0,-1,-1},{22,68,0,0,-1},{-30,66,0,0.3,-1},{-74,66,0,0.3,-1},{-76,22,0,1,0},{-48,8,0,1,0.2}},bots={{-68,-40,0},{-68,10,0},{-68,38,0},{-40,-66,9},{-10,-66,9},{20,-50,0},{50,-50,0},{66,-40,0},{60,-18,0},{60,16,0},{30,40,0},{0,30,0},{-30,0,0},{30,0,0},{0,-30,0},{-30,40,0},{-52,58,0},{-60,60,9},{48,56,0},{20,62,0},{-56,-48,0}},lights={{k="surface",x=60,y=13.4,z=-67,c={255,236,200},b=2.2,r=40,face="Bottom",a=90,sh=false},{k="surface",x=60,y=13.4,z=-52,c={255,236,200},b=2.2,r=40,face="Bottom",a=90,sh=false},{k="surface",x=60,y=13.4,z=-36,c={255,236,200},b=2.2,r=40,face="Bottom",a=90,sh=false},{k="point",x=-62,y=7,z=58,c={255,238,210},b=1.5,r=24,sh=false}},attrs={ClockTime=14.2,Brightness=3.2,Ambient={118,112,128},OutdoorAmbient={150,146,160},FogColor={190,214,240},AtmDensity=0.28,AtmHaze=1.2,AtmColor={200,220,245},AtmDecay={120,150,200},ExposureCompensation=0.1}}
-- BladeArena maps v5 builder (generated data above). Builds ServerStorage.Maps_v5_build.<Id>; does not delete anything.
local CS = game:GetService("CollectionService")
local SS = game:GetService("ServerStorage")
local KIT = SS:FindFirstChild("MapKit_v5")
assert(KIT, "ServerStorage.MapKit_v5 missing")
local MESH = KIT:FindFirstChild("Meshes")
local stage = SS:FindFirstChild("Maps_v5_build") or Instance.new("Folder")
stage.Name = "Maps_v5_build"; stage.Parent = SS
local old = stage:FindFirstChild(DATA.id)
if old then old.Name = DATA.id .. "_old" .. os.time(); old.Parent = SS:FindFirstChild("_old_maps") or stage end
local model = Instance.new("Model"); model.Name = DATA.id
model:SetAttribute("DisplayName", DATA.display); model:SetAttribute("LayoutVersion", "v5")
model.ModelStreamingMode = Enum.ModelStreamingMode.Default
local folders = {}
local function F(name)
	local f = folders[name]
	if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = model; folders[name] = f end
	return f
end
local function C(c) return Color3.fromRGB(c[1], c[2], c[3]) end
local VAR = { panel = { Enum.Material.SmoothPlastic, "BA_ProtoPanel" }, floor = { Enum.Material.Concrete, "BA_ProtoFloor" },
	grid = { Enum.Material.SmoothPlastic, "BA_ProtoGrid" }, hazard = { Enum.Material.SmoothPlastic, "BA_Hazard" },
	wood = { Enum.Material.SmoothPlastic, "BA_ProtoPanel" } }
local function mat(p, m)
	local v = VAR[m]
	if v then p.Material = v[1]; p.MaterialVariant = v[2]; return end
	if m == "neon" then p.Material = Enum.Material.Neon
	elseif m == "fabric" then p.Material = Enum.Material.Fabric
	elseif m == "water" then p.Material = Enum.Material.Glass; p.Transparency = 0.45; p.Reflectance = 0.1
	elseif m == "metal" then p.Material = Enum.Material.SmoothPlastic; p.Reflectance = 0.04
	else p.Material = Enum.Material.SmoothPlastic end
end
local FACE = { North = Enum.NormalId.Front, South = Enum.NormalId.Back, East = Enum.NormalId.Right, West = Enum.NormalId.Left,
	Top = Enum.NormalId.Top, Bottom = Enum.NormalId.Bottom }
local FACEV = { North = Vector3.new(0, 0, -1), South = Vector3.new(0, 0, 1), East = Vector3.new(1, 0, 0), West = Vector3.new(-1, 0, 0) }
local DIRV = { ["+x"] = Vector3.new(1, 0, 0), ["-x"] = Vector3.new(-1, 0, 0), ["+z"] = Vector3.new(0, 0, 1), ["-z"] = Vector3.new(0, 0, -1) }
local byName = {}
local count = 0
local function finish(p, d)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = C(d.c); mat(p, d.m)
	if d.tr and d.tr > 0 then p.Transparency = d.tr end
	if d.col == false then p.CanCollide = false; p.CanQuery = false; p.CanTouch = false end
	if d.sh == false then p.CastShadow = false end
	for _, t in d.tags do CS:AddTag(p, t) end
	if d.kind then p:SetAttribute("Kind", d.kind) end
	byName[p.Name] = p; count += 1
end
local n = 0
for _, d in DATA.parts do
	local sx, sy, sz = d.x1 - d.x0, d.y1 - d.y0, d.z1 - d.z0
	local pos = Vector3.new((d.x0 + d.x1) / 2, (d.y0 + d.y1) / 2, (d.z0 + d.z1) / 2)
	local p
	if d.t == "wedge" then
		local dv = DIRV[d.up]
		local len = if math.abs(dv.X) > 0 then sx else sz
		local wid = if math.abs(dv.X) > 0 then sz else sx
		p = Instance.new("WedgePart"); p.Name = d.n; p.Size = Vector3.new(wid, sy, len); p.CFrame = CFrame.lookAt(pos, pos - dv)
	elseif d.t == "cyl" then
		p = Instance.new("Part"); p.Name = d.n; p.Shape = Enum.PartType.Cylinder; p.Size = Vector3.new(sy, sx, sz)
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	else
		p = Instance.new("Part"); p.Name = d.n; p.Size = Vector3.new(sx, sy, sz); p.CFrame = CFrame.new(pos)
	end
	finish(p, d)
	p.Parent = F(d.f)
	n += 1
	if n % 60 == 0 then task.wait() end
end
-- props from kit
local SHADOWLESS = { Cone = true, Barrel = true, Bollard = true, Railing = true, Pallet = true, CraneHook = true, LampGlow = true }
local missing = {}
for _, d in DATA.props do
	local src = MESH and MESH:FindFirstChild(d.k)
	if not src then missing[d.k] = true; continue end
	local p = src:Clone()
	d.sc = d.sc or 1; d.y = d.y or 0; d.r = d.r or 0; d.m = d.m or "plain"; d.col = d.col or "box"
	p.Size = src.Size * d.sc
	local rot = CFrame.Angles(0, math.rad(-d.r), 0)
	local off = (src:GetAttribute("OriginOffset") or Vector3.new(0, src.Size.Y / 2, 0)) * d.sc
	p.CFrame = CFrame.new(d.x, d.y, d.z) * rot * CFrame.new(off)
	p.Anchored = true
	p.Color = C(d.c); mat(p, d.m)
	p.CastShadow = not SHADOWLESS[d.k] and d.sh ~= false
	if d.col == "none" then p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	elseif d.col == "hull" then p.CollisionFidelity = Enum.CollisionFidelity.Hull
	else p.CollisionFidelity = Enum.CollisionFidelity.Box end
	p.CanTouch = false
	if d.k == "Lamp" then
		local g = MESH:FindFirstChild("LampGlow"):Clone()
		g.Anchored = true; g.Material = Enum.Material.Neon; g.Color = Color3.fromRGB(255, 236, 190); g.CanCollide = false; g.CanQuery = false; g.CanTouch = false; g.CastShadow = false
		local goff = g:GetAttribute("OriginOffset") or Vector3.zero
		g.CFrame = CFrame.new(d.x, d.y, d.z) * rot * CFrame.new(goff); g.Parent = F(d.f)
	end
	if d.k == "Container" or d.k == "Crate" or d.k == "TankBody" then CS:AddTag(p, "Climbable") end
	p.Parent = F(d.f)
	n += 1
	if n % 60 == 0 then task.wait() end
end
-- decals: sign plates on faces
local IMG = KIT:GetAttributes()
for _, d in DATA.decals do
	local host = byName[d.p]
	local img = IMG["img_" .. d.img]
	if host and img then
		local v = FACEV[d.face]
		local hs = host.Size
		local wide = string.sub(d.img, 1, 3) == "Lbl"
		local w = if wide then 18 else 7
		local h = if wide then 4.5 else 7
		local depth = if math.abs(v.X) > 0 then hs.X else hs.Z
		local y = math.min(hs.Y / 2 - h / 2 - 1.5, 1.5)
		local pos = host.Position + v * (depth / 2 + 0.06) + Vector3.new(0, y, 0)
		local plate = Instance.new("Part"); plate.Name = "Sign_" .. d.img; plate.Size = Vector3.new(w, h, 0.05)
		plate.CFrame = CFrame.lookAt(pos, pos + v); plate.Transparency = 1; plate.Anchored = true
		plate.CanCollide = false; plate.CanQuery = false; plate.CanTouch = false; plate.CastShadow = false
		local dc = Instance.new("Decal"); dc.Texture = img; dc.Face = Enum.NormalId.Front; dc.Color3 = C(d.c); dc.Transparency = d.tr or 0
		dc.Parent = plate; plate.Parent = F("Signs")
	end
end
-- lights
for i, l in DATA.lights do
	local a = Instance.new("Part"); a.Name = "Light" .. i; a.Size = Vector3.new(1, 0.2, 1); a.Transparency = 1; a.Anchored = true
	a.CanCollide = false; a.CanQuery = false; a.CanTouch = false; a.CastShadow = false; a.Position = Vector3.new(l.x, l.y, l.z)
	local L
	if l.k == "surface" then L = Instance.new("SurfaceLight"); L.Face = Enum.NormalId.Bottom; L.Angle = l.a or 90
	else L = Instance.new("PointLight") end
	L.Color = C(l.c); L.Brightness = l.b; L.Range = l.r; L.Shadows = l.sh
	L.Parent = a; a.Parent = F("Lights")
end
-- spawns / bot points
for i, s in DATA.spawns do
	local pos = Vector3.new(s[1], s[3] - 0.5, s[2])
	local look = Vector3.new(s[4], 0, s[5])
	local p = Instance.new("Part"); p.Name = string.format("Spawn%02d", i); p.Size = Vector3.new(4, 1, 4)
	p.CFrame = CFrame.lookAt(pos, pos + look); p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1; p.Color = Color3.fromRGB(60, 200, 90); p.Parent = F("Spawns")
end
for i, b in DATA.bots do
	local p = Instance.new("Part"); p.Name = string.format("BP%02d", i); p.Size = Vector3.new(2, 1, 2)
	p.CFrame = CFrame.new(b[1], b[3] - 0.5, b[2]); p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.Transparency = 1; p.Parent = F("BotPoints")
end
-- recommended lighting (applied by code later / by lead): attributes on folder "Lighting"
local lf = Instance.new("Configuration"); lf.Name = "LightingPreset"
for k, v in DATA.attrs do
	if type(v) == "table" then lf:SetAttribute(k, C(v)) else lf:SetAttribute(k, v) end
end
lf.Parent = model
model.Parent = stage
local miss = {} for k in missing do table.insert(miss, k) end
return "built " .. DATA.id .. " parts=" .. count .. " total=" .. #model:GetDescendants() .. " missingKit=" .. table.concat(miss, ",")
