local DATA = {id="TestSite",display="Test Site",hx=76,hz=76,parts={{t="box",n="Ground",f="Floor",x0=-76,x1=76,z0=-76,z1=76,y0=-2,y1=0,m="grid",c={236,238,246},tags={"NoParkour"},kind="floor"},{t="box",n="PerimN",f="Perimeter",x0=-80,x1=80,z0=-80,z1=-76,y0=0,y1=24,m="panel",c={232,236,244},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimNCap",f="Perimeter",x0=-80,x1=80,z0=-80.5,z1=-76,y0=24,y1=25.2,m="plain",c={58,118,228},tags={"NoClimb"},kind="cap"},{t="box",n="PerimNBase",f="Perimeter",x0=-80,x1=80,z0=-80,z1=-75.4,y0=0,y1=1.2,m="plain",c={58,118,228},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimS",f="Perimeter",x0=-80,x1=80,z0=76,z1=80,y0=0,y1=24,m="panel",c={232,236,244},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimSCap",f="Perimeter",x0=-80,x1=80,z0=76,z1=80.5,y0=24,y1=25.2,m="plain",c={58,118,228},tags={"NoClimb"},kind="cap"},{t="box",n="PerimSBase",f="Perimeter",x0=-80,x1=80,z0=75.4,z1=80,y0=0,y1=1.2,m="plain",c={58,118,228},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimW",f="Perimeter",x0=-80,x1=-76,z0=-76,z1=76,y0=0,y1=24,m="panel",c={232,236,244},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimWCap",f="Perimeter",x0=-80.5,x1=-76,z0=-76,z1=76,y0=24,y1=25.2,m="plain",c={58,118,228},tags={"NoClimb"},kind="cap"},{t="box",n="PerimWBase",f="Perimeter",x0=-80,x1=-75.4,z0=-76,z1=76,y0=0,y1=1.2,m="plain",c={58,118,228},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="PerimE",f="Perimeter",x0=76,x1=80,z0=-76,z1=76,y0=0,y1=24,m="panel",c={232,236,244},tags={"WallRunnable","NoClimb"},kind="perim"},{t="box",n="PerimECap",f="Perimeter",x0=76,x1=80.5,z0=-76,z1=76,y0=24,y1=25.2,m="plain",c={58,118,228},tags={"NoClimb"},kind="cap"},{t="box",n="PerimEBase",f="Perimeter",x0=75.4,x1=80,z0=-76,z1=76,y0=0,y1=1.2,m="plain",c={58,118,228},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="Tower",f="Tower",x0=-6,x1=6,z0=-6,z1=6,y0=0,y1=44,m="panel",c={58,118,228},tags={"NoClimb","WallRunnable"},kind="wall"},{t="box",n="TowerBand0",f="Tower",x0=-6.4,x1=6.4,z0=-6.4,z1=6.4,y0=12,y1=14,m="hazard",c={232,236,244},tags={"NoParkour"},kind="trim"},{t="box",n="TowerBand1",f="Tower",x0=-6.4,x1=6.4,z0=-6.4,z1=6.4,y0=24,y1=26,m="hazard",c={232,236,244},tags={"NoParkour"},kind="trim"},{t="box",n="TowerBand2",f="Tower",x0=-6.4,x1=6.4,z0=-6.4,z1=6.4,y0=36,y1=38,m="hazard",c={232,236,244},tags={"NoParkour"},kind="trim"},{t="box",n="TowerTop",f="Tower",x0=-7,x1=7,z0=-7,z1=7,y0=44,y1=45.5,m="plain",c={250,140,40},tags={"NoParkour"},kind="cap"},{t="box",n="TowerBase",f="Tower",x0=-8,x1=8,z0=-8,z1=8,y0=0,y1=1.2,m="plain",c={250,140,40},tags={"NoParkour"},col=false,kind="skirt"},{t="box",n="LwallAN",f="Bunkers",x0=34,x1=62,z0=34,z1=36,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LwallBN",f="Bunkers",x0=34,x1=36,z0=36,z1=62,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LcapAN",f="Bunkers",x0=34,x1=62,z0=33.7,z1=36.3,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="LcapBN",f="Bunkers",x0=33.7,x1=36.3,z0=36,z1=62,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="CornerPlatN",f="Platforms",x0=60,x1=76,z0=60,z1=76,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="CornerRampN",f="Platforms",x0=38,x1=60,z0=69,z1=76,y0=0,y1=9,up="+x",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CornerEdgeN",f="Platforms",x0=60,x1=60.6,z0=60,z1=76,y0=9,y1=10,m="plain",c={232,236,244},tags={"Vaultable"},col=false,kind="cap"},{t="box",n="LanePlatN",f="Platforms",x0=66,x1=76,z0=-10,z1=10,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="LaneRampN",f="Platforms",x0=66,x1=76,z0=10,z1=28,y0=0,y1=9,up="-z",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CubeN",f="Blocks",x0=18,x1=28,z0=18,z1=28,y0=0,y1=9,m="panel",c={44,92,190},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="CubeTopN",f="Blocks",x0=17.6,x1=28.4,z0=17.6,z1=28.4,y0=9,y1=9.5,m="plain",c={232,236,244},tags={"Climbable"},kind="cap"},{t="wedge",n="PlateN",f="Blocks",x0=44,x1=56,z0=18,z1=26,y0=0,y1=5,up="-x",m="grid",c={250,140,40},tags={"Climbable"},kind="ramp"},{t="box",n="LaneStripeN",f="Paint",x0=16,x1=64,z0=-0.4,z1=0.4,y0=0,y1=0.04,m="plain",c={250,140,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="PocketPadN",f="Paint",x0=40,x1=58,z0=40,z1=58,y0=0,y1=0.04,m="grid",c={200,214,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="LwallAE",f="Bunkers",x0=-36,x1=-34,z0=34,z1=62,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LwallBE",f="Bunkers",x0=-62,x1=-36,z0=34,z1=36,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LcapAE",f="Bunkers",x0=-36.3,x1=-33.7,z0=34,z1=62,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="LcapBE",f="Bunkers",x0=-62,x1=-36,z0=33.7,z1=36.3,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="CornerPlatE",f="Platforms",x0=-76,x1=-60,z0=60,z1=76,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="CornerRampE",f="Platforms",x0=-76,x1=-69,z0=38,z1=60,y0=0,y1=9,up="+z",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CornerEdgeE",f="Platforms",x0=-76,x1=-60,z0=60,z1=60.6,y0=9,y1=10,m="plain",c={232,236,244},tags={"Vaultable"},col=false,kind="cap"},{t="box",n="LanePlatE",f="Platforms",x0=-10,x1=10,z0=66,z1=76,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="LaneRampE",f="Platforms",x0=-28,x1=-10,z0=66,z1=76,y0=0,y1=9,up="+x",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CubeE",f="Blocks",x0=-28,x1=-18,z0=18,z1=28,y0=0,y1=9,m="panel",c={44,92,190},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="CubeTopE",f="Blocks",x0=-28.4,x1=-17.6,z0=17.6,z1=28.4,y0=9,y1=9.5,m="plain",c={232,236,244},tags={"Climbable"},kind="cap"},{t="wedge",n="PlateE",f="Blocks",x0=-26,x1=-18,z0=44,z1=56,y0=0,y1=5,up="-z",m="grid",c={250,140,40},tags={"Climbable"},kind="ramp"},{t="box",n="LaneStripeE",f="Paint",x0=-0.4,x1=0.4,z0=16,z1=64,y0=0,y1=0.04,m="plain",c={250,140,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="PocketPadE",f="Paint",x0=-58,x1=-40,z0=40,z1=58,y0=0,y1=0.04,m="grid",c={200,214,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="LwallAS",f="Bunkers",x0=-62,x1=-34,z0=-36,z1=-34,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LwallBS",f="Bunkers",x0=-36,x1=-34,z0=-62,z1=-36,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LcapAS",f="Bunkers",x0=-62,x1=-34,z0=-36.3,z1=-33.7,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="LcapBS",f="Bunkers",x0=-36.3,x1=-33.7,z0=-62,z1=-36,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="CornerPlatS",f="Platforms",x0=-76,x1=-60,z0=-76,z1=-60,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="CornerRampS",f="Platforms",x0=-60,x1=-38,z0=-76,z1=-69,y0=0,y1=9,up="-x",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CornerEdgeS",f="Platforms",x0=-60.6,x1=-60,z0=-76,z1=-60,y0=9,y1=10,m="plain",c={232,236,244},tags={"Vaultable"},col=false,kind="cap"},{t="box",n="LanePlatS",f="Platforms",x0=-76,x1=-66,z0=-10,z1=10,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="LaneRampS",f="Platforms",x0=-76,x1=-66,z0=-28,z1=-10,y0=0,y1=9,up="+z",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CubeS",f="Blocks",x0=-28,x1=-18,z0=-28,z1=-18,y0=0,y1=9,m="panel",c={44,92,190},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="CubeTopS",f="Blocks",x0=-28.4,x1=-17.6,z0=-28.4,z1=-17.6,y0=9,y1=9.5,m="plain",c={232,236,244},tags={"Climbable"},kind="cap"},{t="wedge",n="PlateS",f="Blocks",x0=-56,x1=-44,z0=-26,z1=-18,y0=0,y1=5,up="+x",m="grid",c={250,140,40},tags={"Climbable"},kind="ramp"},{t="box",n="LaneStripeS",f="Paint",x0=-64,x1=-16,z0=-0.4,z1=0.4,y0=0,y1=0.04,m="plain",c={250,140,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="PocketPadS",f="Paint",x0=-58,x1=-40,z0=-58,z1=-40,y0=0,y1=0.04,m="grid",c={200,214,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="LwallAW",f="Bunkers",x0=34,x1=36,z0=-62,z1=-34,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LwallBW",f="Bunkers",x0=36,x1=62,z0=-36,z1=-34,y0=0,y1=12,m="panel",c={58,118,228},tags={"WallRunnable","NoClimb"},kind="wall"},{t="box",n="LcapAW",f="Bunkers",x0=33.7,x1=36.3,z0=-62,z1=-34,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="LcapBW",f="Bunkers",x0=36,x1=62,z0=-36.3,z1=-33.7,y0=12,y1=12.6,m="plain",c={250,140,40},tags={"NoClimb"},kind="cap"},{t="box",n="CornerPlatW",f="Platforms",x0=60,x1=76,z0=-76,z1=-60,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="CornerRampW",f="Platforms",x0=69,x1=76,z0=-60,z1=-38,y0=0,y1=9,up="-z",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CornerEdgeW",f="Platforms",x0=60,x1=76,z0=-60.6,z1=-60,y0=9,y1=10,m="plain",c={232,236,244},tags={"Vaultable"},col=false,kind="cap"},{t="box",n="LanePlatW",f="Platforms",x0=-10,x1=10,z0=-76,z1=-66,y0=0,y1=9,m="grid",c={250,140,40},tags={"Climbable"},kind="deck"},{t="wedge",n="LaneRampW",f="Platforms",x0=10,x1=28,z0=-76,z1=-66,y0=0,y1=9,up="-x",m="grid",c={232,236,244},tags={"NoParkour"},kind="ramp"},{t="box",n="CubeW",f="Blocks",x0=18,x1=28,z0=-28,z1=-18,y0=0,y1=9,m="panel",c={44,92,190},tags={"Climbable","WallRunnable"},kind="cont"},{t="box",n="CubeTopW",f="Blocks",x0=17.6,x1=28.4,z0=-28.4,z1=-17.6,y0=9,y1=9.5,m="plain",c={232,236,244},tags={"Climbable"},kind="cap"},{t="wedge",n="PlateW",f="Blocks",x0=18,x1=26,z0=-56,z1=-44,y0=0,y1=5,up="+z",m="grid",c={250,140,40},tags={"Climbable"},kind="ramp"},{t="box",n="LaneStripeW",f="Paint",x0=-0.4,x1=0.4,z0=-64,z1=-16,y0=0,y1=0.04,m="plain",c={250,140,40},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="PocketPadW",f="Paint",x0=40,x1=58,z0=-58,z1=-40,y0=0,y1=0.04,m="grid",c={200,214,240},tags={"NoParkour"},col=false,kind="paint"},{t="box",n="BG0",f="Background",x0=120.157,x1=135.808,z0=-7.825,z1=7.825,y0=0,y1=43.427,m="panel",c={120,170,240},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG1",f="Background",x0=105.563,x1=119.88,z0=33.869,z1=48.186,y0=0,y1=50.174,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG2",f="Background",x0=108.699,x1=134.941,z0=89.098,z1=115.341,y0=0,y1=35.765,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG3",f="Background",x0=56.727,x1=73.49,z0=104.39,z1=121.153,y0=0,y1=30.672,m="panel",c={120,170,240},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG4",f="Background",x0=21.77,x1=36.181,z0=157.123,z1=171.533,y0=0,y1=54.19,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG5",f="Background",x0=-36.162,x1=-19.067,z0=148.061,z1=165.156,y0=0,y1=39.633,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG6",f="Background",x0=-71.732,x1=-48.038,z0=91.877,z1=115.57,y0=0,y1=55.555,m="panel",c={120,170,240},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG7",f="Background",x0=-106.375,x1=-84.797,z0=69.417,z1=90.995,y0=0,y1=29.931,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG8",f="Background",x0=-117.773,x1=-99.102,z0=30.132,z1=48.804,y0=0,y1=57.016,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG9",f="Background",x0=-172.709,x1=-150.575,z0=-11.067,z1=11.067,y0=0,y1=44.214,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG10",f="Background",x0=-138.633,x1=-122.052,z0=-55.731,z1=-39.15,y0=0,y1=39.425,m="panel",c={58,118,228},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG11",f="Background",x0=-102.212,x1=-80.81,z0=-87.488,z1=-66.086,y0=0,y1=69.889,m="panel",c={170,200,245},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG12",f="Background",x0=-84.935,x1=-68.614,z0=-141.137,z1=-124.816,y0=0,y1=55.646,m="panel",c={58,118,228},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG13",f="Background",x0=-32.533,x1=-15.291,z0=-144.233,z1=-126.99,y0=0,y1=53.837,m="panel",c={232,236,244},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG14",f="Background",x0=11.237,x1=32.211,z0=-133.69,z1=-112.716,y0=0,y1=51.906,m="panel",c={120,170,240},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG15",f="Background",x0=74.561,x1=90.177,z0=-150.475,z1=-134.859,y0=0,y1=28.711,m="panel",c={120,170,240},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG16",f="Background",x0=88.128,x1=111.444,z0=-95.388,z1=-72.073,y0=0,y1=63.932,m="panel",c={58,118,228},tags={"NoParkour"},col=false,sh=false,kind="bg"},{t="box",n="BG17",f="Background",x0=116.755,x1=133.596,z0=-53.98,z1=-37.14,y0=0,y1=46.197,m="panel",c={58,118,228},tags={"NoParkour"},col=false,sh=false,kind="bg"}},props={{k="Jersey",x=44,z=7,c={250,140,40},m="concrete",f="Cover"},{k="Jersey",x=26,z=-8,c={232,236,244},m="concrete",f="Cover"},{k="Crate",x=50,z=50,r=12,c={214,220,232},f="Cover"},{k="Crate",x=54.5,z=47,r=350,c={214,220,232},sc=0.66,f="Cover"},{k="Cone",x=40,z=40,c={250,140,40},col="none",f="Cover"},{k="Jersey",x=-7,z=44,r=90,c={250,140,40},m="concrete",f="Cover"},{k="Jersey",x=8,z=26,r=90,c={232,236,244},m="concrete",f="Cover"},{k="Crate",x=-50,z=50,r=102,c={214,220,232},f="Cover"},{k="Crate",x=-47,z=54.5,r=80,c={214,220,232},sc=0.66,f="Cover"},{k="Cone",x=-40,z=40,r=90,c={250,140,40},col="none",f="Cover"},{k="Jersey",x=-44,z=-7,r=180,c={250,140,40},m="concrete",f="Cover"},{k="Jersey",x=-26,z=8,r=180,c={232,236,244},m="concrete",f="Cover"},{k="Crate",x=-50,z=-50,r=192,c={214,220,232},f="Cover"},{k="Crate",x=-54.5,z=-47,r=170,c={214,220,232},sc=0.66,f="Cover"},{k="Cone",x=-40,z=-40,r=180,c={250,140,40},col="none",f="Cover"},{k="Jersey",x=7,z=-44,r=270,c={250,140,40},m="concrete",f="Cover"},{k="Jersey",x=-8,z=-26,r=270,c={232,236,244},m="concrete",f="Cover"},{k="Crate",x=50,z=-50,r=282,c={214,220,232},f="Cover"},{k="Crate",x=47,z=-54.5,r=260,c={214,220,232},sc=0.66,f="Cover"},{k="Cone",x=40,z=-40,r=270,c={250,140,40},col="none",f="Cover"}},decals={{p="LwallAN",face="South",img="ZoneA",c={255,255,255},tr=0},{p="LwallAE",face="West",img="ZoneB",c={255,255,255},tr=0},{p="LwallAS",face="North",img="ZoneC",c={255,255,255},tr=0},{p="LwallAW",face="East",img="ZoneD",c={255,255,255},tr=0}},spawns={{70,46,0,-1,0.2},{48,62,0,0.2,-1},{68,68,9,-1,-1},{-46,70,0,-0.2,-1},{-62,48,0,1,0.2},{-68,68,9,1,-1},{-70,-46,0,1,-0.2},{-48,-62,0,-0.2,1},{-68,-68,9,1,1},{46,-70,0,0.2,1},{62,-48,0,-1,-0.2},{68,-68,9,-1,1}},bots={{40,0,0},{60,30,0},{22,40,0},{50,50,0},{70,0,9},{68,68,9},{14,14,0},{0,40,0},{-30,60,0},{-40,22,0},{-50,50,0},{0,70,9},{-68,68,9},{-14,14,0},{-40,0,0},{-60,-30,0},{-22,-40,0},{-50,-50,0},{-70,0,9},{-68,-68,9},{-14,-14,0},{0,-40,0},{30,-60,0},{40,-22,0},{50,-50,0},{0,-70,9},{68,-68,9},{14,-14,0}},lights={},attrs={ClockTime=13.2,Brightness=3.0,Ambient={120,124,140},OutdoorAmbient={150,156,176},FogColor={200,220,250},AtmDensity=0.25,AtmHaze=0.8,AtmColor={210,226,250},AtmDecay={110,150,220},ExposureCompensation=0.0}}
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
