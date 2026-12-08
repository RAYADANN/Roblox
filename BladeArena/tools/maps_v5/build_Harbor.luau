local DATA = {id="Harbor",display="Harbor",hx=80,hz=72,parts={{t="box",n="GroundN",f="Floor",x0=-80,x1=80,z0=-72,z1=-8,y0=-10,y1=0,m="floor",c={214,198,170},tags={"NoParkour"},kind="floor"},{t="box",n="GroundS",f="Floor",x0=-80,x1=80,z0=8,z1=72,y0=-10,y1=0,m="floor",c={214,198,170},tags={"NoParkour"},kind="floor"},{t="box",n="CanalBed",f="Canal",x0=-80,x1=80,z0=-8,z1=8,y0=-10,y1=-8,m="floor",c={170,172,182},tags={"NoParkour"},kind="floor"},{t="box",n="Water",f="Canal",x0=-80,x1=80,z0=-8,z1=8,y0=-8,y1=-6.9,m="water",c={50,170,190},tags={"NoParkour"},col=false,tr=0.35,kind="paint"},{t="box",n="QuayN",f="Canal",x0=-80,x1=80,z0=-8.8,z1=-8,y0=-0.2,y1=0.5,m="plain",c={170,172,182},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="QuayS",f="Canal",x0=-80,x1=80,z0=8,z1=8.8,y0=-0.2,y1=0.5,m="plain",c={170,172,182},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimN",f="Perimeter",x0=-84,x1=84,z0=-76,z1=-72,y0=0,y1=24,m="panel",c={240,228,204},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimNCap",f="Perimeter",x0=-84,x1=84,z0=-76.5,z1=-72,y0=24,y1=25.2,m="plain",c={54,160,158},tags={"NoClimb"},kind="cap"},{t="box",n="PerimNBase",f="Perimeter",x0=-84,x1=84,z0=-76,z1=-71.4,y0=0,y1=1.2,m="plain",c={54,160,158},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimS",f="Perimeter",x0=-84,x1=84,z0=72,z1=76,y0=0,y1=24,m="panel",c={240,228,204},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimSCap",f="Perimeter",x0=-84,x1=84,z0=72,z1=76.5,y0=24,y1=25.2,m="plain",c={54,160,158},tags={"NoClimb"},kind="cap"},{t="box",n="PerimSBase",f="Perimeter",x0=-84,x1=84,z0=71.4,z1=76,y0=0,y1=1.2,m="plain",c={54,160,158},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimW",f="Perimeter",x0=-84,x1=-80,z0=-72,z1=72,y0=-10,y1=24,m="panel",c={240,228,204},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimWCap",f="Perimeter",x0=-84.5,x1=-80,z0=-72,z1=72,y0=24,y1=25.2,m="plain",c={54,160,158},tags={"NoClimb"},kind="cap"},{t="box",n="PerimWBase",f="Perimeter",x0=-84,x1=-79.4,z0=-72,z1=72,y0=0,y1=1.2,m="plain",c={54,160,158},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimE",f="Perimeter",x0=80,x1=84,z0=-72,z1=72,y0=-10,y1=24,m="panel",c={240,228,204},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimECap",f="Perimeter",x0=80,x1=84.5,z0=-72,z1=72,y0=24,y1=25.2,m="plain",c={54,160,158},tags={"NoClimb"},kind="cap"},{t="box",n="PerimEBase",f="Perimeter",x0=79.4,x1=84,z0=-72,z1=72,y0=0,y1=1.2,m="plain",c={54,160,158},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="StepsW0",f="Canal",x0=-72,x1=-64,z0=6,z1=8,y0=-8,y1=0.0,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsE0",f="Canal",x0=64,x1=72,z0=-8,z1=-6,y0=-8,y1=0.0,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsW1",f="Canal",x0=-72,x1=-64,z0=4,z1=6,y0=-8,y1=-1.6,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsE1",f="Canal",x0=64,x1=72,z0=-6,z1=-4,y0=-8,y1=-1.6,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsW2",f="Canal",x0=-72,x1=-64,z0=2,z1=4,y0=-8,y1=-3.2,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsE2",f="Canal",x0=64,x1=72,z0=-4,z1=-2,y0=-8,y1=-3.2,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsW3",f="Canal",x0=-72,x1=-64,z0=0,z1=2,y0=-8,y1=-4.8,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsE3",f="Canal",x0=64,x1=72,z0=-2,z1=0,y0=-8,y1=-4.8,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsW4",f="Canal",x0=-72,x1=-64,z0=-2,z1=0,y0=-8,y1=-6.4,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="StepsE4",f="Canal",x0=64,x1=72,z0=0,z1=2,y0=-8,y1=-6.4,m="panel",c={170,172,182},tags={"NoParkour"},kind="step"},{t="box",n="BridgeW",f="Bridges",x0=-58,x1=-46,z0=-8,z1=8,y0=-1.2,y1=0,m="wood",c={176,124,80},tags={"NoParkour"},kind="bridge"},{t="box",n="BridgeWRail-57.6",f="Bridges",x0=-58.0,x1=-57.2,z0=-8,z1=8,y0=0,y1=3.2,m="wood",c={204,168,116},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="BridgeWRail-46.4",f="Bridges",x0=-46.8,x1=-46.0,z0=-8,z1=8,y0=0,y1=3.2,m="wood",c={204,168,116},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="BridgeC",f="Bridges",x0=-9,x1=9,z0=-8,z1=8,y0=-2,y1=0,m="panel",c={170,172,182},tags={"NoParkour"},kind="bridge"},{t="box",n="BridgeCArch",f="Bridges",x0=-9.4,x1=9.4,z0=-8,z1=8,y0=-2.8,y1=-2,m="panel",c={170,172,182},tags={"NoParkour"},col=false,kind="bridge"},{t="box",n="BridgeCPar-8",f="Bridges",x0=-9,x1=-7,z0=-8,z1=8,y0=0,y1=3.5,m="panel",c={240,228,204},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="BridgeCPar8",f="Bridges",x0=7,x1=9,z0=-8,z1=8,y0=0,y1=3.5,m="panel",c={240,228,204},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="BridgeE",f="Bridges",x0=46,x1=56,z0=-8,z1=8,y0=-1,y1=0,m="metal",c={40,70,120},tags={"NoParkour"},kind="bridge"},{t="box",n="HouseN1",f="Buildings",x0=-80,x1=-48,z0=-72,z1=-54,y0=0,y1=22,m="panel",c={206,108,78},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HouseN1Roof",f="Buildings",x0=-81,x1=-47,z0=-73,z1=-53,y0=22,y1=23.5,m="plain",c={180,80,60},tags={"NoParkour"},kind="cap"},{t="box",n="Balcony",f="Buildings",x0=-80,x1=-48,z0=-54,z1=-44,y0=8,y1=9,m="wood",c={176,124,80},tags={"Climbable"},kind="deck"},{t="box",n="BalconyPost-78",f="Buildings",x0=-78.7,x1=-77.3,z0=-45.4,z1=-44,y0=0,y1=8,m="wood",c={204,168,116},tags={"NoParkour"},kind="col"},{t="box",n="BalconyPost-64",f="Buildings",x0=-64.7,x1=-63.3,z0=-45.4,z1=-44,y0=0,y1=8,m="wood",c={204,168,116},tags={"NoParkour"},kind="col"},{t="box",n="BalconyPost-50",f="Buildings",x0=-50.7,x1=-49.3,z0=-45.4,z1=-44,y0=0,y1=8,m="wood",c={204,168,116},tags={"NoParkour"},kind="col"},{t="wedge",n="BalconyRamp",f="Buildings",x0=-48,x1=-28,z0=-54,z1=-46,y0=0,y1=9,up="-x",m="wood",c={176,124,80},tags={"NoParkour"},kind="ramp"},{t="box",n="AwningN1",f="Buildings",x0=-80,x1=-48,z0=-44,z1=-41,y0=12,y1=12.6,m="fabric",c={214,70,64},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="HouseN2",f="Buildings",x0=44,x1=80,z0=-72,z1=-50,y0=0,y1=16,m="panel",c={240,228,204},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HouseN2Roof",f="Buildings",x0=43,x1=81,z0=-73,z1=-49,y0=16,y1=17,m="plain",c={54,160,158},tags={"NoParkour"},kind="cap"},{t="cyl",n="Lighthouse",f="Landmark",x0=61.0,x1=71.0,z0=-67.0,z1=-57.0,y0=17,y1=52,m="panel",c={240,240,244},tags={"NoParkour"},col=false,kind="cyl"},{t="cyl",n="LHBand0",f="Landmark",x0=60.8,x1=71.2,z0=-67.2,z1=-56.8,y0=25,y1=29,m="plain",c={214,70,64},tags={"NoParkour"},col=false,kind="cyl"},{t="cyl",n="LHBand1",f="Landmark",x0=60.8,x1=71.2,z0=-67.2,z1=-56.8,y0=37,y1=41,m="plain",c={214,70,64},tags={"NoParkour"},col=false,kind="cyl"},{t="cyl",n="LHLamp",f="Landmark",x0=62.5,x1=69.5,z0=-65.5,z1=-58.5,y0=52,y1=57,m="neon",c={255,236,170},tags={"NoParkour"},col=false,kind="cyl"},{t="cyl",n="LHCap",f="Landmark",x0=61.75,x1=70.25,z0=-66.25,z1=-57.75,y0=57,y1=60,m="plain",c={214,70,64},tags={"NoParkour"},col=false,kind="cyl"},{t="cyl",n="FountainRim",f="Market",x0=-5.0,x1=9.0,z0=-31.0,z1=-17.0,y0=0,y1=3.2,m="panel",c={170,172,182},tags={"Vaultable","NoWallRun"},kind="cyl"},{t="cyl",n="FountainWater",f="Market",x0=-4.3,x1=8.3,z0=-30.3,z1=-17.7,y0=0,y1=2.8,m="water",c={50,170,190},tags={"NoParkour"},col=false,kind="cyl"},{t="cyl",n="FountainCol",f="Market",x0=0.8,x1=3.2,z0=-25.2,z1=-22.8,y0=0,y1=9,m="panel",c={240,228,204},tags={"NoClimb"},kind="cyl"},{t="cyl",n="FountainBowl",f="Market",x0=-1.0,x1=5.0,z0=-27.0,z1=-21.0,y0=7,y1=8,m="panel",c={170,172,182},tags={"NoParkour"},col=false,kind="cyl"},{t="box",n="PlanterN",f="Market",x0=40,x1=52,z0=-44,z1=-40,y0=0,y1=3,m="panel",c={206,108,78},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="HouseN3",f="Buildings",x0=8,x1=26,z0=-72,z1=-56,y0=0,y1=12,m="panel",c={240,170,120},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HouseN3Roof",f="Buildings",x0=7.4,x1=26.6,z0=-72,z1=-55.4,y0=12,y1=13,m="plain",c={54,160,158},tags={"NoParkour"},kind="cap"},{t="box",n="HouseN3Awn",f="Buildings",x0=10,x1=24,z0=-56,z1=-53,y0=8,y1=8.5,m="fabric",c={214,70,64},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="Boathouse",f="Buildings",x0=56,x1=72,z0=-40,z1=-26,y0=0,y1=9,m="panel",c={54,160,158},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="BoathouseRoof",f="Buildings",x0=55.4,x1=72.6,z0=-40.6,z1=-25.4,y0=9,y1=9.6,m="plain",c={240,228,204},tags={"Climbable"},kind="cap"},{t="box",n="Kiosk",f="Buildings",x0=26,x1=36,z0=14,z1=24,y0=0,y1=9,m="panel",c={240,180,40},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="KioskRoof",f="Buildings",x0=25.4,x1=36.6,z0=13.4,z1=24.6,y0=9,y1=9.6,m="plain",c={206,108,78},tags={"Climbable"},kind="cap"},{t="box",n="SeaWall",f="Market",x0=-24,x1=-8,z0=-40,z1=-38,y0=0,y1=3.5,m="panel",c={170,172,182},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="HouseS0",f="Buildings",x0=-80,x1=-56,z0=54,z1=72,y0=0,y1=18,m="panel",c={240,170,120},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HouseS0Roof",f="Buildings",x0=-80.6,x1=-55.4,z0=53.4,z1=72,y0=18,y1=19.4,m="plain",c={180,80,60},tags={"NoParkour"},kind="cap"},{t="box",n="HouseS0Awn",f="Buildings",x0=-77,x1=-59,z0=51,z1=54,y0=9,y1=9.5,m="fabric",c={214,70,64},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="HouseS1",f="Buildings",x0=-56,x1=-30,z0=54,z1=72,y0=0,y1=22,m="panel",c={240,228,204},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HouseS1Roof",f="Buildings",x0=-56.6,x1=-29.4,z0=53.4,z1=72,y0=22,y1=23.4,m="plain",c={54,160,158},tags={"NoParkour"},kind="cap"},{t="box",n="HouseS1Awn",f="Buildings",x0=-53,x1=-33,z0=51,z1=54,y0=9,y1=9.5,m="fabric",c={54,160,158},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="HouseS2",f="Buildings",x0=30,x1=52,z0=54,z1=72,y0=0,y1=20,m="panel",c={54,160,158},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HouseS2Roof",f="Buildings",x0=29.4,x1=52.6,z0=53.4,z1=72,y0=20,y1=21.4,m="plain",c={180,80,60},tags={"NoParkour"},kind="cap"},{t="box",n="HouseS2Awn",f="Buildings",x0=33,x1=49,z0=51,z1=54,y0=9,y1=9.5,m="fabric",c={240,180,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="HouseS3",f="Buildings",x0=52,x1=80,z0=54,z1=72,y0=0,y1=16,m="panel",c={206,108,78},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="HouseS3Roof",f="Buildings",x0=51.4,x1=80.6,z0=53.4,z1=72,y0=16,y1=17.4,m="plain",c={220,190,140},tags={"NoParkour"},kind="cap"},{t="box",n="HouseS3Awn",f="Buildings",x0=55,x1=77,z0=51,z1=54,y0=9,y1=9.5,m="fabric",c={214,70,64},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="OfficeN_a",f="Office",x0=-20,x1=-4,z0=22,z1=24,y0=0,y1=9,m="panel",c={240,228,204},tags={"Climbable"},kind="wall"},{t="box",n="OfficeN_b",f="Office",x0=4,x1=20,z0=22,z1=24,y0=0,y1=9,m="panel",c={240,228,204},tags={"Climbable"},kind="wall"},{t="box",n="OfficeN_l",f="Office",x0=-4,x1=4,z0=22,z1=24,y0=8,y1=9,m="panel",c={240,228,204},tags={"Climbable"},kind="lintel"},{t="box",n="OfficeS_a",f="Office",x0=-20,x1=-8,z0=38,z1=40,y0=0,y1=9,m="panel",c={240,228,204},tags={"Climbable"},kind="wall"},{t="box",n="OfficeS_b",f="Office",x0=0,x1=20,z0=38,z1=40,y0=0,y1=9,m="panel",c={240,228,204},tags={"Climbable"},kind="wall"},{t="box",n="OfficeS_l",f="Office",x0=-8,x1=0,z0=38,z1=40,y0=8,y1=9,m="panel",c={240,228,204},tags={"Climbable"},kind="lintel"},{t="box",n="OfficeW",f="Office",x0=-20,x1=-18,z0=24,z1=38,y0=0,y1=9,m="panel",c={206,108,78},tags={"Climbable"},kind="wall"},{t="box",n="OfficeE_a",f="Office",x0=18,x1=20,z0=24,z1=28,y0=0,y1=9,m="panel",c={206,108,78},tags={"Climbable"},kind="wall"},{t="box",n="OfficeE_s",f="Office",x0=18,x1=20,z0=28,z1=34,y0=0,y1=3.5,m="panel",c={206,108,78},tags={"Vaultable","NoWallRun"},kind="low"},{t="box",n="OfficeE_l",f="Office",x0=18,x1=20,z0=28,z1=34,y0=7.5,y1=9,m="panel",c={206,108,78},tags={"Climbable"},kind="lintel"},{t="box",n="OfficeE_b",f="Office",x0=18,x1=20,z0=34,z1=38,y0=0,y1=9,m="panel",c={206,108,78},tags={"Climbable"},kind="wall"},{t="box",n="OfficeRoof",f="Office",x0=-20,x1=20,z0=22,z1=40,y0=8,y1=9,m="wood",c={176,124,80},tags={"Climbable"},kind="deck"},{t="box",n="OfficeParN",f="Office",x0=-20,x1=20,z0=22,z1=22.8,y0=9,y1=11.2,m="plain",c={54,160,158},tags={"Vaultable"},kind="cap"},{t="box",n="OfficeParS",f="Office",x0=-12,x1=20,z0=39.2,z1=40,y0=9,y1=11.2,m="plain",c={54,160,158},tags={"Vaultable"},kind="cap"},{t="box",n="OfficeTable",f="Office",x0=-12,x1=-4,z0=29,z1=33,y0=0,y1=3.2,m="wood",c={204,168,116},tags={"Vaultable","NoWallRun"},kind="low"},{t="wedge",n="OfficeRamp",f="Office",x0=-28,x1=-20,z0=22,z1=40,y0=0,y1=9,up="+z",m="wood",c={176,124,80},tags={"NoParkour"},kind="ramp"},{t="box",n="SeaN",f="Background",x0=-400,x1=400,z0=-400,z1=-76,y0=-12,y1=-5,m="water",c={60,150,190},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG0",f="Background",x0=-122.726,x1=-91.128,z0=-41.137,z1=-9.539,y0=0,y1=14.167,m="panel",c={220,210,190},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG1",f="Background",x0=-26.163,x1=2.945,z0=111.728,z1=140.836,y0=0,y1=18.405,m="panel",c={54,160,158},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG2",f="Background",x0=135.408,x1=153.405,z0=106.357,z1=124.354,y0=0,y1=27.163,m="panel",c={220,210,190},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG3",f="Background",x0=-154.842,x1=-124.629,z0=22.582,z1=52.795,y0=0,y1=37.069,m="panel",c={206,108,78},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG4",f="Background",x0=-109.366,x1=-79.46,z0=88.505,z1=118.411,y0=0,y1=37.696,m="panel",c={54,160,158},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG5",f="Background",x0=-85.935,x1=-54.107,z0=122.656,z1=154.485,y0=0,y1=15.425,m="panel",c={54,160,158},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG6",f="Background",x0=100.527,x1=120.789,z0=-82.302,z1=-62.041,y0=0,y1=33.142,m="panel",c={240,228,204},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG7",f="Background",x0=132.426,x1=164.542,z0=74.175,z1=106.29,y0=0,y1=19.279,m="panel",c={240,228,204},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG8",f="Background",x0=112.435,x1=138.749,z0=84.834,z1=111.148,y0=0,y1=27.977,m="panel",c={240,170,120},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG9",f="Background",x0=-140.777,x1=-123.095,z0=-29.214,z1=-11.532,y0=0,y1=29.075,m="panel",c={240,170,120},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG10",f="Background",x0=127.713,x1=153.704,z0=-151.348,z1=-125.356,y0=0,y1=29.766,m="panel",c={240,170,120},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG11",f="Background",x0=69.356,x1=87.54,z0=125.121,z1=143.305,y0=0,y1=32.342,m="panel",c={240,170,120},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG12",f="Background",x0=-122.867,x1=-93.619,z0=-13.642,z1=15.606,y0=0,y1=35.987,m="panel",c={220,210,190},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG13",f="Background",x0=19.893,x1=37.873,z0=-145.52,z1=-127.541,y0=0,y1=36.924,m="panel",c={206,108,78},tags={"NoParkour"},col=false,sh=false,kind="bg"}},props={{k="BoatHull",x=-30,z=1,y=-8,r=90,c={214,70,64},m="wood",f="Canal"},{k="BoatHull",x=34,z=-2,y=-8,r=90,c={54,160,158},m="wood",f="Canal"},{k="Railing",x=46.3,z=0,c={40,70,120},m="metal",f="Bridges"},{k="Railing",x=55.7,z=0,c={40,70,120},m="metal",f="Bridges"},{k="Railing",x=-72,z=-44.3,y=9,r=90,c={240,240,244},f="Buildings"},{k="Railing",x=-64,z=-44.3,y=9,r=90,c={240,240,244},f="Buildings"},{k="Railing",x=-56,z=-44.3,y=9,r=90,c={240,240,244},f="Buildings"},{k="Stall",x=-24,z=-30,c={204,168,116},m="wood",f="Market"},{k="Awning",x=-24,z=-30,c={214,70,64},m="fabric",col="none",f="Market"},{k="Stall",x=-8,z=-48,c={204,168,116},m="wood",f="Market"},{k="Awning",x=-8,z=-48,c={54,160,158},m="fabric",col="none",f="Market"},{k="Stall",x=22,z=-34,r=90,c={204,168,116},m="wood",f="Market"},{k="Awning",x=22,z=-34,r=90,c={240,180,40},m="fabric",col="none",f="Market"},{k="Crate",x=30,z=-16,r=8,c={204,168,116},m="wood",f="Quay"},{k="Crate",x=35,z=-17,r=-6,c={204,168,116},m="wood",sc=0.66,f="Quay"},{k="Barrel",x=-36,z=-14,c={70,110,180},m="metal",f="Quay"},{k="Barrel",x=-33.5,z=-13.5,c={214,70,64},m="metal",f="Quay"},{k="Crate",x=-70,z=-22,c={204,168,116},m="wood",f="Quay"},{k="Pallet",x=-62,z=-24,c={176,124,80},m="wood",f="Quay"},{k="Crate",x=48,z=-20,r=15,c={204,168,116},m="wood",f="Quay"},{k="Bollard",x=-72,z=-10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=-60,z=10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=-48,z=-10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=-36,z=10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=-24,z=-10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=-12,z=10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=0,z=-10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=12,z=10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=24,z=-10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=36,z=10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=48,z=-10,c={60,64,74},m="metal",f="Quay"},{k="Bollard",x=60,z=10,c={60,64,74},m="metal",f="Quay"},{k="Stall",x=-56,z=-30,r=90,c={204,168,116},m="wood",f="Market"},{k="Awning",x=-56,z=-30,r=90,c={54,160,158},m="fabric",col="none",f="Market"},{k="PalmTrunk",x=-20,z=64,c={130,96,70},m="wood",f="Plants"},{k="PalmLeaves",x=-20,z=64,c={70,160,80},col="none",f="Plants"},{k="PalmTrunk",x=20,z=62,r=180,c={130,96,70},m="wood",f="Plants"},{k="PalmLeaves",x=20,z=62,r=180,c={70,160,80},col="none",f="Plants"},{k="Vent",x=8,z=30,y=9,c={220,220,226},m="metal",f="Office"},{k="Container",x=-62,z=30,r=90,c={196,72,62},m="metal",f="Containers"},{k="Container",x=-46,z=44,c={52,100,204},m="metal",f="Containers"},{k="Crate",x=-74,z=44,r=10,c={204,168,116},m="wood",f="Containers"},{k="Stall",x=50,z=30,r=90,c={204,168,116},m="wood",f="Market"},{k="Awning",x=50,z=30,r=90,c={240,180,40},m="fabric",col="none",f="Market"},{k="Crate",x=66,z=22,r=-12,c={204,168,116},m="wood",f="Quay"},{k="Barrel",x=72,z=40,c={70,110,180},m="metal",f="Quay"},{k="Jersey",x=36,z=44,r=90,c={240,240,244},m="concrete",f="Quay"},{k="TreeTrunk",x=-40,z=18,c={110,84,64},m="wood",f="Plants"},{k="TreeCrown",x=-40,z=18,c={90,170,90},col="none",f="Plants"},{k="TreeTrunk",x=36,z=-56,c={110,84,64},m="wood",f="Plants"},{k="TreeCrown",x=36,z=-56,c={90,170,90},col="none",f="Plants"},{k="Lamp",x=-40,z=-40,c={40,60,90},m="metal",col="none",f="Decor"},{k="Lamp",x=40,z=-14,r=180,c={40,60,90},m="metal",col="none",f="Decor"},{k="Lamp",x=-14,z=48,r=90,c={40,60,90},m="metal",col="none",f="Decor"},{k="Lamp",x=60,z=48,c={40,60,90},m="metal",col="none",f="Decor"}},decals={{p="HouseN1",face="South",img="LblHarbor",c={255,255,255},tr=0},{p="Boathouse",face="West",img="ZoneC",c={255,255,255},tr=0},{p="Kiosk",face="North",img="ZoneD",c={255,255,255},tr=0},{p="OfficeN_b",face="North",img="ZoneB",c={60,70,110},tr=0},{p="HouseS0",face="North",img="ZoneA",c={255,255,255},tr=0}},spawns={{-74,-38,0,1,0.3},{-60,-48,9,1,0.6},{-20,-66,0,0.3,1},{30,-66,0,-0.4,1},{76,-46,0,-1,0.5},{76,-20,0,-1,0.2},{74,48,0,-1,-0.3},{40,50,0,0.4,-1},{0,50,0,0,-1},{-76,50,0,1,-0.5},{-76,18,0,1,0},{0,32,0,0,-1}},bots={{-64,-30,0},{-40,-28,0},{-10,-36,0},{14,-22,0},{40,-28,0},{64,-46,0},{-62,-48,9},{0,0,0},{-52,0,0},{51,0,0},{-44,4,-8},{20,0,-8},{-60,20,0},{-30,32,0},{0,31,0},{0,30,9},{30,30,0},{60,20,0},{-50,50,0},{50,44,0},{0,48,0}},lights={{k="point",x=66,y=54,z=-62,c={255,230,170},b=3,r=40,sh=false},{k="point",x=0,y=7,z=31,c={255,236,200},b=1.4,r=22,sh=false}},attrs={ClockTime=16.6,Brightness=3.0,Ambient={130,116,112},OutdoorAmbient={170,150,140},FogColor={250,220,190},AtmDensity=0.3,AtmHaze=1.6,AtmColor={250,224,200},AtmDecay={200,150,140},ExposureCompensation=0.15}}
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
