# Make a Plant — asset bible (lead: Claude). Builders read this first.

Make a Plant = reskin of Make a Robot (copy of the place). Mechanics identical. Every robot item gets a plant model with the SAME item id.
Style: brick Roblox style like our robots — studs texture on all surfaces, chunky stepped bricks, dense detail. Plants must NOT look like robots
(no humanoid chassis, no base.py geometry). Rarity by SHAPE + colours only (no chrome/gold-material look). Top tiers: big magical silhouettes,
glowing neon veins, floating bits. Approved pilot: C:/Projects/Roblox/RollPC/PlantPilot (plib.py, renders).

## Slot mapping (robot slot -> plant part). Same item ids, same categories, same sockets/envelopes as robots (models/themes/src/base.py header)
| category | robot slot | plant part | notes |
|---|---|---|---|
| gpu | legs (pair) | POT (L/R halves, mirrored) | pot in the legs envelope, soil top ~ hip |
| motherboard | torso | STEM / TRUNK | from soil up through torso envelope |
| cpu | head | BLOOM / CROWN | flower, fruit crown or canopy; cute face optional (good for animal themes) |
| ram | arms (pair) | LEAVES | big leaves / fronds per side |
| storage | shoulders (pair) | FRUITS / BUDS | hanging fruits, buds, pods per side |
| psu | reactor (back) | BACK FROND | fan of leaves / trellis / crystal fan behind the plant (silhouette booster) |
| cooling | wings (pair) | VINES / TENDRILS | curling vines; top tiers: petal-wings, glowing tendrils |
| case | core | SEED | the rolled centre item; display ~2.7 studs, shrunk x0.5 into the soil socket (like the core) |

Export exactly like robots (models/themes/src/build.py + README.md): out/<theme>/theme_<theme>.fbx/.blend/parts.json, part kinds Body/Body2..4/Dark/Accent/Glow/Eyes/Ring1/Ring2,
paired parts authored LEFT (+X) only, +Y up, +Z face, game studs at ROBOT_SCALE 1.6, budget ~3k tris per item (5k seed). Item ids from docs/manifest.json.
Never coplanar overlapping faces (black squares).

## Counts (1075 models)
117 theme sets x 8 = 936; generic 92 parts (13 per slot, 14 fruits) + 22 generic seeds; 13 case-only seeds; 12 new top seeds for crates
waffle, beetle, fiber, bigtop, toast, hornet, jester, angler, coolant, griffin, mecha, chimera.

## Theme concepts (theme id: plant). Rarity/odds per theme: docs/manifest_summary.md (component rarity drives detail; seed rarity separate)
sprout: classic sapling, two round leaves, acorn-cap pot
pixie: fairy flower, tiny wing-like petals, pink/lilac
bunny: lamb's-ear plant with bunny-ear leaves, little carrot fruits
ruby: ruby rose, deep red faceted petals
toro: bull-horn cactus, curved horn spines
rackmount: tiered bamboo stack
napcat: catnip with sleepy cat-ear buds
beacon: lighthouse lily, glowing bulb bloom
tomcat: cattail reeds with fluffy tail fruits
mochi: round pastel succulents (echeveria balls)
hexa: honeycomb hexagon succulent
stag: staghorn fern (antler fronds)
dapper: top-hat tulip, bow-tie leaves
boba: bubble-tea plant, tapioca pearl berries
telly: antenna grass with broadcast-pod buds
radar: rotating dish lotus pads
shroom: giant mushroom cluster
cocoa: cacao tree with cocoa pods
bronto: dino cycad with long neck stem
chopper: maple with helicopter samara spinners
gridlock: cube topiary hedge, lattice vines
triad: three-headed tulip triplet
imp: devil-horn chili pepper plant
tinker: sunflower with cog-shaped petals
seraph: angel-trumpet flower with halo, feather petals
regal: royal iris with crown bloom
cogsworth: clock-face daisy (pocket-watch flower)
pegasus: winged white lily, feather leaves
jingle: holly with bell flowers
glacier: frost fern, ice-crystal leaves
pulsar: pulsing blue star orchid with orbit rings
majesty: golden king protea crown
ember: fire lily with ember fruits
mainframe: mossy monolith bonsai with glowing rune cube
nebula: cosmic purple tree, nebula canopy
gourd: gourd vine with big gourds
magma: lava cactus, cracked glowing stem
jack: jack-o'-lantern pumpkin plant
frosty: snowy pine bonsai
volt: lightning plant, electric coil vines
floppy: elephant-ear plant with huge droopy leaves
shark: shark-tooth aloe with fin leaves
hardhat: oak sapling with acorn helmets
robo: iron-leaf beanstalk with bolt beans
rocket: rocket larkspur, tall launching flower spike
woofer: puppy snapdragon with floppy dog-ear petals
slam: orange tree with ball-like oranges
sundae: ice-cream cone flowers with scoop blooms
plunder: pirate palm with treasure coconuts
knight: armoured silver thistle
ranger: western saguaro with cowboy-hat bloom
beaker: pitcher plant with potion pitchers
turbo: pinwheel wind-flower
storm: storm-cloud cotton plant, raindrop fruits, lightning
tropic: tropical palm with hibiscus
rooster: cockscomb celosia, red crest blooms
pixel: 8-bit voxel flower
fennec: fox-ear fern (big ear leaves)
arcade: neon flower with joystick buds
pylon: traffic-cone orange tulips
servo: pincer-claw flytrap
saucer: UFO saucer mushroom
vinyl: black record lily pads
striker: soccer-ball allium puffs
donut: donut-ring succulent with sprinkles
skipper: water lily with ship-wheel pads
rampart: castle-wall ivy with turret buds
cactus: saguaro cactus king
isotope: radioactive glowing pod plant
checker: checkered race-flag tulips
rainbow: rainbow prism flower
surf: wave kelp with surfboard leaves
moo: cow-spotted milkweed
invader: alien space-invader carnivorous plant
elk: giant antler maple
kraken: tentacle sea-anemone plant
drake: dragon snapdragon with wing leaves
unicorn: spiral unicorn-horn flower, pastel
burger: burger-layer lettuce and tomato plant
hoot: owl-face pansy
sunny: giant smiling sunflower
trike: triceratops-frill cycad
clicky: mouse-ear plant with mouse-shaped pods
fries: potato plant with fry-stick fruits
waddle: penguin calla lily (black-white)
nutty: hazel tree with nuts and acorns
buzz: bee balm with beehive bloom
diver: coral plant with bubble pods
spots: giraffe-spotted tall acacia
rex: T-rex jaw giant flytrap
jumbo: colossal elephant-ear plant with trunk vine
batty: black bat orchid
wasd: four-leaf clover with key-shaped leaves
sub: kelp with periscope stem
widow: black-red spider lily
zapper: tesla-coil bulb plant
drone: dragonfly plant with propeller seeds
jewel: gem flower with jewel buds
twister: tornado spiral vine
reactor: glowing core lotus
geode: geode crystal cactus
hydra: multi-headed hydra flytrap
carrot: giant carrot top
melon: watermelon vine
corny: corn stalk
berry: berry bush
taco: taco-shell leaf plant with salsa buds
pineapple: pineapple bromeliad
sushi: seaweed plant with rice-ball blooms
popcorn: popcorn flower with popping kernels
ramen: noodle vine in a bowl pot
toon: cartoon daisy with big eyes
sparkle: glitter fairy bloom with ribbon bows
clap: clapping-leaf applause plant
ronin: samurai bonsai with kasa-hat bloom
kaboom: bomb-berry explosive pod plant
kunai: blade-leaf ninja iris

## World assets (after items)
M1 hub centrepiece: the MOTHER TREE (ancient giant tree ~60 studs, glowing seed-heart in the trunk, entrance circle between roots; keep footprint/sign/boss anchor of BYPC_Mainframe)
M2 Outbreak: 7 pest bosses + 7 minions (families cluster/coin/lock/worm/bolt/flame/roots -> Locust Swarm Queen, Gold Beetle, Shell-Lock Snail, Giant Caterpillar, Spark Wasp, Magma Slug, Weed Creeper)
M3 Data Center -> GREENHOUSE (keep anchor names Volet_1..6, Led_<bay>_<slot>, Fan_<bay>_a|b, Terminal, Enseigne)
M4 Fuse Machine -> GRAFTING STATION (same 37 piece names/pivots, Data.FuseMachineMaillages)
M5 Arena -> garden battle arena; M6 19 gear wearables -> gardener gear (same slots/attachments)
Enemies everywhere = PESTS (bugs, weeds, zombie plants). Events/mutations = weather.
