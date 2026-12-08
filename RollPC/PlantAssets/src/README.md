# Make a Plant - plant part generator (wave 0 toolkit)

Builds the 8 plant models of one theme (7 parts + seed) in the approved brick style and exports them in the SAME format
as the robot pipeline (`models/themes/src/build.py`): `out/<theme>/theme_<theme>.fbx`, `.blend`, `parts.json`
(same object names `<itemId>_[LegL_|ArmL_|PadL_|WingL_]<Kind>`, kinds, L/R pairs, fields). Item ids = robot ids from
`RollPC/docs/manifest.json`, so the Studio `RobotWave1Tools.Assemble` / `studio_lua.py` flow works unchanged.
Plant parts sit at their final position in the shared robot frame: any part of any theme fits any other.

| file | role |
|---|---|
| `pbase.py` | joints/envelopes (header), `X` frame builder (box, cyl, ball, vball, half `hcyl`/`hring`/`hb`, `st`, `tube`, `trunk`, `blade`, `shard`, `star`, `shuriken`, `around`), `vleaf`, `cup_petal`, `fan`, `vcrown`, `motes`, `vein`; slot chassis `pot`, `stem`, `neck`, `petiole`, `twig`, `hang`, `frond_mount`, `vine_root`; `check_env`. Uses robot `tlib`/`lib6` (Rar, studs UVs, realize). |
| `pbuild.py` | `pbuild.main(['theme', ...])` -> out/; prints tris per part (pairs = one side) + envelope warnings. |
| `ppreview.py` | `ppreview.render(png, specs, yaw)`; spec = theme name or `{slot: theme}` mix; `seeds=True` = seeds at display size. `ppreview.show(png)` -> Image Editor. |
| `themes/<name>.py` | one theme: `THEME` + `legs/torso/head/arms/shoulders/reactor/wings/core(x, R)`. |

Slots: legs = POT (half, +X), torso = STEM, head = BLOOM, arms = LEAVES (+X), shoulders = FRUITS (+X), reactor = FROND
(back), wings = VINES (+X), core = SEED (authored at display size ~2.7 studs around the origin, pbuild shrinks it x0.5 into
the soil at `SEED_SOCKET`). Exact joints + envelopes: header of `pbase.py`.

## Interactive Blender (the MCP bridge; the background CLI does not work here)
```python
import sys; sys.path.insert(0, r'C:/Projects/Roblox/RollPC/PlantAssets/src')
import importlib, pbuild, ppreview; importlib.reload(pbuild); importlib.reload(ppreview)
r = pbuild.main(['mytheme'])                 # clears the open file's objects first! work in a scratch .blend
ppreview.render(r'C:/.../renders/_t.png', ['mytheme'], yaw=30, res=(1000, 1000), samples=10, dist=8.5, cam_h=3.6)
ppreview.show(r'C:/.../renders/_t.png')      # then screenshot the IMAGE_EDITOR area
```
One heavy op per call (render ~10-50 s). pbuild reloads the theme module each run.

## Add a theme (~100-200 lines)
1. Read the bible concept + `docs/manifest_summary.md` rarity (components rank -> `R.t`: <6 T0, <12 T1, <19 T2, else T3;
   the seed has its own rank).
2. Copy the closest example: `sprout` (T0 simple), `shroom` (T1 mid), `kunai` (T3 wow) to `themes/<name>.py`.
3. `THEME['colors']` = Body..Body4, Dark (+Ring1/2 for the seed). `THEME['slot_colors'][slot]` overrides paints per
   part (e.g. pot Body = clay, bloom Body = petal). Every part MUST contain a `Body` piece (pivot host).
4. Each slot: call its chassis first (`pot`, `stem`, `neck`, `petiole`, `twig`, `frond_mount`, `vine_root`), then 3-6
   signature shapes (silhouette first: bloom, fruits, frond), then detail. Accent = rarity tint, Glow/Eyes = energy.
   The chassis already adds T1 neon / T2 glow buds / T3 floating bits; add theme extras with `R.at(n)`.
5. Rules: no coplanar overlapping faces; in paired parts never centre a piece on x = 0 (use `hcyl/hring/hb` halves,
   `x.around()` for pot decor); leaves face the camera via `vleaf(..., roll=...)`; budget ~3k tris (5k seed).
6. `pbuild.main([...])`, fix envelope warnings that matter, preview front 3/4 + one mix with another theme.

## Wave 0 (2026-11-30)
sprout (Legendary 4 / seed Uncommon), shroom (Hacked 7 / seed Supercharged), kunai (Blackout 25 / seed Blackout).
Renders: `../renders/wave0_themes.png`, `wave0_seeds.png`, `wave0_mix.png`.

## Wave 1 (2026-11-30)
pixie, bunny (Legendary 4), ruby, toro, rackmount, napcat, beacon, tomcat (Supercharged 5); all components T0, seeds T0.
pbase: added `pointy_ear(x, k, base, s, out, inner, lean)` (cat/fox ear + inner plate), used by napcat/tomcat.
Renders: `../renders/wave1_themes.png` (2 rows x 4), `wave1_seeds.png`.

## Wave 2 (2026-11-30)
mochi, hexa, stag, dapper, boba, telly (Cracked 6), radar, cocoa (Hacked 7); all components T1. Seeds: mochi/hexa/stag/dapper
Legendary (T0), boba/telly/radar Supercharged (T0), cocoa Cracked (T1). hexa = slim variant (kept slender).
pbase (additive, nothing changed): `rosette(x, c, rings, ...)` succulent rosette (mochi), `dish(x, k, c, M, R_, depth, ...)`
concave dish / lotus pad, returns its local frame (radar).
Renders: `../renders/wave2_themes.png` (2 rows x 4), `wave2_seeds.png`.

## Wave 3 (2026-11-30)
bronto, chopper, gridlock (Hacked 7), triad, imp, tinker, seraph, regal (Encrypted 8); all components T1. Seeds: bronto/chopper/
gridlock Cracked (T1), triad/imp/tinker/seraph/regal Hacked (T1). tinker seed uses Ring1 (cog ring in the XY plane).
No pbase changes; theme-local helpers: bronto `pinnate` (cycad frond), chopper `maple`/`samara`, gridlock `tiles` (clipped
hedge cube), triad `braid` (3-strand vine), imp `chili`/`flame`, tinker `sunflower`/`serrate`, seraph `feather`/`trumpet`,
regal `iris` (bearded iris with crown). Candidates to move into pbase if reused (feather -> pegasus, sunflower -> sunny).
Renders: `../renders/wave3_themes.png` (2 rows x 4), `wave3_seeds.png`.

## Wave 4 (2026-11-30)
cogsworth, pegasus, jingle, glacier, pulsar, majesty (Overflow 9), ember, mainframe (Root 10); all components T1. Seeds:
cogsworth/pegasus/jingle Encrypted (T1), glacier/pulsar/majesty/ember Overflow (T1), mainframe Root (T1).
Blooms made as big as the head envelope allows (tilted discs/cups r ~1.5-1.9, top <= 8.2).
pbase (backward compatible): `feather` + `trumpet` moved from seraph (seraph now uses the pbase copies); `feather` vanes
alternate thickness (no coplanar overlaps -> no black squares); `fan(..., dz=0)` new optional depth step per leaf;
new `petal_ring(x, c, M, n, r0, L, W, ...)` (ring of flat petals in a frame, per-petal offset, cup/reflex, tipk, rib) and
`bell(x, c, M, r, h, ...)` (bell / campanula). Theme-local helpers: cogsworth `dial`/`watch`, pegasus `wing`/`lily`,
jingle `holly`/`berries`, glacier `ice_frond`/`fiddle`, pulsar `orchid`/`orbit`, majesty `crown`/`protea`,
ember `flame`/`gloriosa`, mainframe `pad`/`rune_face`/`rune_cube`.
Renders: `../renders/wave4_themes.png` (2 rows x 4, dist 25 - plants are wider now), `wave4_seeds.png` (2 rows x 4).

## Wave 5 (2026-11-30)
nebula, gourd, magma (Root 10), jack, frosty, volt, floppy, shark (Zero-Day 11). Seeds: nebula/gourd/magma/jack Root,
frosty/volt Zero-Day, floppy/shark Encrypted (T1). Lead decision: Root/Zero-Day components get T2 detail ->
new optional `THEME['tierup'] = (min_rank, tier)` read by pbuild (here (10, 2): rank >= 10 builds at least T2; the
Encrypted seeds stay T1). All 8 themes export with 0 envelope warnings, parts <= ~3k tris.
pbase (additive): `lathe(x, k, c, prof, n, M, lobes, dent, kinds, rot, fine)` solid of revolution - lobes = pumpkin /
gourd / cactus ribs, no lobes = colour bands per section (use it for real round fruits instead of cubes);
`SPHERE` + `puff(x, k, c, r, ry, n, kinds)` round lathe ball (no axis-aligned faces -> neighbouring puffs never
fight); `lobed_leaf(x, k, base, M, L, W, lobes, spread, ...)` palmate squash / pumpkin leaf.
Theme-local helpers: gourd `blossom`/`curl`/BOTTLE profile, magma `drip`/`column`/`spines`, jack `pumpkin`/`face`/
`lantern`, frosty `flake`/`pad`/`cone`, volt `bolt`/`zig`/`helix`, floppy `heart`, shark `tooth_leaf`/`fin`.
Candidates for pbase if reused: `heart` (woofer/jumbo ears), `pumpkin`, `pad` (bonsai -> ronin), `bolt` (storm/zapper).
Renders: `../renders/wave5_themes.png` (2 rows x 4, yaw 20, dist 28, spacing 7.3), `wave5_seeds.png` (2 rows x 4).

## Wave 6 (2026-11-30)
hardhat (Zero-Day 11), robo, rocket, woofer, slam, sundae, plunder (Kernel 12), knight (Exploit 13). Seeds: hardhat Encrypted
(T1), robo/rocket Overflow (T1), woofer/slam/sundae/plunder Root, knight Zero-Day (T2 via `tierup` (10, 2), set on all 8).
All 8 themes export with 0 envelope warnings; parts <= ~3.6k tris (slam bloom 3.8k = hero crown).
pbase (additive, wave 6 block at the end): `heart` (+ `_hs`) copied from floppy (floppy keeps its own copy), `oak_leaf`
(pinnately lobed leaf, lobes thinner than the midrib -> no coplanar faces), `palm_frond` (arched pinnate frond, leaflets
alternate thickness), `HELMET` + `helmet_dome` (hard-hat / helmet dome with brim, front peak, ridge).
Theme-local helpers: hardhat `acorn`, robo `bolt_bean`/`pod` (open bean-pod boat)/`coil`/`iron_leaf`, rocket `floret`/
`spike`/`rocket_bud`, woofer `puppy`/`bone`/`paw`, slam `bball`/`blossom`/`citrus_leaf`, sundae `cone`/`scoop`/`cherry`/
`cone_flower`/`mint_leaf`, plunder `coconut`/`coin`/`tricorne`, knight `helm_thistle`/`spiny_leaf`/`shield`/`pennant`.
Candidates for pbase if reused: `coil` (vine tendrils), `spiny_leaf` (cactus/thistle), `coin` (jewel/ranger), `puppy` (animal
faces), `floret` (larkspur/clover). Seed rings with two colours: alternate Ring1/Ring2 segments (hardhat hazard ring).
Renders: `../renders/wave6_themes.png` (rows `_w6_row1/2`, yaw 20, dist 28, spacing 7.3, stacked with numpy),
`wave6_seeds.png` (rows `_w6_s1/2`, yaw 12, dist 12.5 - the default seed framing crops the right-most seed at yaw 20).

## Wave 7 (2026-11-30)
ranger, beaker, turbo, storm, tropic (Exploit 13), rooster, pixel, fennec (Blackhat 14); components T2, Blackhat themes get extra
glow + floating bits. Seeds: ranger..tropic Zero-Day (T2 via `tierup` (10, 2), set on all 8), rooster/pixel/fennec Kernel (T2).
All 8 export with 0 envelope warnings; parts <= ~3.2k tris (fennec seed 3.5k).
No pbase changes. Theme-local helpers: ranger `limb` (ribbed saguaro arm along a polyline)/`pad` (prickly-pear slab)/`tuna`/
`cactus_flower`, beaker `pitcher` (potion-flask pitcher, lid, bubbles), turbo `vane`/`pinwheel`/`seed_pod`, storm `bolt`/`cloud`/
`drop` (teardrop lathe), tropic `hibiscus`/`mango`, rooster `comb` (celosia crest fan)/`plume`, pixel `vox` (row-run merged
voxel art)/`grid`/`outline`/`vsph`/`heart`/`pix_leaf`, fennec `ear` (big ear leaf)/`face`/`tail`.
Candidates for pbase if reused: `bolt` (zapper), `drop` (diver), `vox` (arcade/invader), `ear` (bunny/jumbo), `comb`, `pad` (cactus).
Renders: `../renders/wave7_themes.png` (rows `_w7_row1/2`, yaw 20, dist 25, spacing 7.3, cam_h 5), `wave7_seeds.png`
(rows `_w7_s1/2`, yaw 12, dist 12.5).

## Wave 8 (2026-11-30)
arcade, pylon, servo (Blackhat 14), saucer, vinyl, striker, donut, skipper (Overmind 15); components T2 + extra glow / floating bits
(`tierup` (10, 2) on all 8). Seeds: arcade..donut Kernel (T2), skipper Exploit (T2). All 8 export with 0 envelope warnings; parts
<= ~3.4k tris (striker bloom 3.8k, donut bloom 3.4k = hero blooms).
pbase (additive, wave 8 block at the end): `torus(x, k, c, R0, r, M, n, m, kinds, top)` (donut / wheel rim / lifebuoy; top=True =
icing half-tube), `disc(x, k, c, M, R_, th, grooves, label, hole)` (record / flat pad with raised groove rings).
Theme-local helpers: arcade `button`/`joystick`/`coin`, pylon `cone_tulip` (6-lobed cone cup + reflective bands), servo `jaw`
(pincer-claw flytrap trap: two strip lobes, crimson inner layer, interlocking cilia, hooked tips), saucer `cap` (UFO lens cap with
rim lights, dome windows, gills, optional beam cage), vinyl `pad` (notched record pad)/`note` (eighth-note berry)/`lily`, striker
`ball` (icosahedral soccer allium: 12 black pentagon + 20 white florets)/`allium`, donut `donut`/`sprinkles`/`fat_leaf`, skipper
`wheel` (ship-wheel lily pad)/`lilypad`/`bud` (lily bud with lifebuoy band)/`lily`.
Candidates for pbase if reused: `jaw` (rex/hydra flytraps), `ball` ICO layout (any studded sphere), `sprinkles` (sundae/popcorn),
`note`, `cap` (invader). Renders: `../renders/wave8_themes.png` (rows `_w8_row1/2`, yaw 20, dist 27, spacing 7.0, cam_h 5),
`wave8_seeds.png` (rows `_w8_s1/2`, yaw 12, dist 12.5).

## Wave 9 (2026-11-30)
rampart (Overmind 15), cactus, isotope, checker, rainbow, surf, moo (Fatal Error 16), invader (Kill Switch 17); components T2 +
strong glow / floating bits (`tierup` (10, 2) on all 8, seeds Exploit -> T2). All 8 export with 0 envelope warnings; parts <= ~3.3k
tris (rampart/cactus bloom 3.8k, cactus frond 3.5k, invader vines 3.7k).
pbuild (backward compatible, additive): parts.json now carries `pivots` {legs, arms, shoulders, wings} and items[id]['pivot']
{L, R} = plant hinge points in the SAME raw units/axes as robot `studio_lua.PIVOT` / AssembleModule PIVOT (game studs / 1.6).
Robot PIVOT puts arms at x 0.95 / shoulders at x 1.0 = middle of a plant leaf / fruit; plant pivots = LEAF_ROOT (0.125, 3.375, 0),
FRUIT_ROOT (0.125, 3.719, 0), vine_root knot (0.41, 3.59, -0.6), pot = robot hip (0.4, 1.8, 0). The Studio Assemble step must
read DATA.pivots[slot] (fallback = its robot PIVOT) to place PivotL / PivotR. All 75 out/ themes re-exported with the field.
No pbase changes. Theme-local helpers: rampart `merlons`/`ivy`/`turret`, cactus `tuft`/`limb` (ribbed lobed limb along a curve)/
`flower`/`pitaya`, isotope `trefoil`/`badge`/`pod`/`drip`/`trefoil_leaf`, checker `checker_sheet` (checker grid sheet, alternating
cell thickness = no fights)/`tulip`, rainbow `arch`/`cloud`/`prism`/`ribbon_leaf`, surf `board` (surfboard blade)/`kelp_blade`/`float_`,
moo `spots`/`leaf_spots`/`umbel`/`pod`/`floss`, invader `maw` (hinged domed jaws + fangs)/`eyeball`/`tentacle`/`egg`.
Candidates for pbase if reused: `maw` (rex/hydra/kraken), `eyeball` (toon/hoot), `tentacle` (kraken), `checker_sheet` (wasd),
`limb` (geode/trike), `umbel` (berry), `cloud` (storm/sparkle). Renders: `../renders/wave9_themes.png` (rows `_w9_row1/2`, yaw 20,
dist 27, spacing 7.0, cam_h 5), `wave9_seeds.png` (rows `_w9_s1/2`, yaw 12, dist 12.5).

## Wave 10 (2026-11-30)
elk (Kill Switch 17, T2 via `tierup` (10, 2)), kraken, drake, unicorn (Firmware 18, pushed to T3 via `tierup` (18, 3)), burger, hoot,
sunny, trike (Segfault 19, T3 native). Seeds: elk Exploit (T2), kraken/drake/unicorn Blackhat (T2), burger/hoot/sunny/trike Segfault
(T3). All 8 export with 0 envelope warnings; parts <= ~3.1k tris, blooms <= 4.8k (drake 4.8k, elk 4.5k), seeds <= 3k.
pbase (wave 10 block at the end, additive): `eyeball` + `tentacle` (copied from invader; tentacle gains `side`/`tipk`), `horn(x, k, pts,
r0, r1, n, seg, twist, bands, bk)` tapering horn / antler tine / spiral unicorn horn along a curve, `orbit(x, c, r, n, M, kinds, size,
shard)` evenly spaced T3 orbit ring of bits (clean alternative to random `motes`).
pbase FIX: `pot()` T3 floating bits now stand on the rim inside the legs envelope (were at rt+0.18 / RIM_Y+0.4 -> xmax/ymax warnings
for every T3 pot). Only kunai used T3 pots before; its existing export is unchanged until it is rebuilt.
Theme-local helpers: elk `maple` (lobed_leaf wrapper)/`antler`/`drop`, kraken `clam`, drake `dragon_head` (snapdragon floret = dragon
head, scale via x.sub(sc))/`wing` (bat wing: finger horns + membrane panels), unicorn `ribbon` (twisting ribbon)/`uhorn`, burger
`ruffle` (ruffled lettuce leaf: alternately tilted slats)/`tomato_slice`, hoot `petal` (flattened puff via a non-uniform scale in M)/
`owl_eye`/`owlet`/`mini_pansy`, sunny `sunflower` (petal rings with longer side petals + smiling disc face)/`sunberry`, trike `frill`
(frill shield fan with scalloped rim spikes)/`fiddle` (cycad fiddlehead).
Candidates for pbase if reused: `wing` (batty/drone), `ruffle` (taco/carrot), `frill`, `petal` (toon/sparkle), `sunflower` (toon), `ribbon`.
Renders: `../renders/wave10_themes.png` (rows `_w10_row1/2`, yaw 8, dist 25.5, spacing 7.0, cam_h 4.6 - yaw 20 crops the right plant
at closer distances), `wave10_seeds.png` (rows `_w10_s1/2`, yaw 12, dist 12.5).

## Wave 11 (2026-11-30)
clicky, fries, waddle, nutty, buzz, diver, spots (Segfault 19, T3 native), rex (Bluescreen 20, T3); seeds same rarity (T3). All 8
export with 0 envelope warnings; parts <= ~3.4k tris (clicky vines 3.2k), blooms <= 4.45k (nutty 4.4k, rex 4.4k), seeds <= 3.4k.
No pbase / pbuild / ppreview changes. Theme-local helpers: clicky `ear` (round disc + pink inner disc: mouse ear / round leaf)/`mouse`
(mouse pod), fries `fry`/`burst` (fan of fry sticks from a ring)/`star_flower`/`carton`, waddle `calla` (funnel spathe + spadix)/
`penguin` (penguin bud), nutty `acorn`/`hazelnut` + stepped tier canopy (cyl tiers + tufts: wide crowns that respect |x| <= 1.3 below
y 7), buzz `bee`/`floret`/`monarda` (shaggy bee-balm head)/`comb` (hex honeycomb cells), diver `coral` (recursive branching coral)/
`porthole`/`helmet`/`lattice` (gorgonian sea-fan grid), spots `patches_top`/`side_patches` (giraffe patches on discs / cylinders,
sunk 0.02 -> no coplanar faces)/`pom`/`ossicone`/`pod` (twisted acacia pod), rex `lobe`/`trap` (T-rex flytrap: shell + crimson inner,
teeth + cilia, eyes on the upper lobe).
Candidates for pbase if reused: `bee` (any insect accent), `coral` (geode/jewel branching), `lattice`, `comb` (hexa), `trap` (hydra),
`burst` (popcorn), `calla`, `side_patches` (moo/cow patterns).
Note: ppreview.show() needs an IMAGE_EDITOR area - in a fresh file convert the 3D view first (area.type = 'IMAGE_EDITOR').
Renders: `../renders/wave11_themes.png` (rows `_w11_row1/2`, yaw 8, dist 25.5, spacing 7.0, cam_h 4.6), `wave11_seeds.png`
(rows `_w11_s1/2`, yaw 12, dist 12.5).

## Wave 12 (2026-11-30)
jumbo, batty, wasd, sub, widow, zapper, drone, jewel (Bluescreen 20, T3 native); seeds Bluescreen (T3). All 8 export with 0 envelope
warnings; parts <= ~3.4k tris (wasd vines 3.4k), blooms <= 4.45k (widow 4.4k = web halo + 8 stamen legs), seeds <= 3.1k.
No pbase / pbuild / ppreview changes. Theme-local helpers: jumbo `ear` (heart-leaf ear + pink inner heart)/`wrinkles`/`peanut`,
batty `bat_wing` (scalloped bat wing, membrane mid at 0.42)/`bat_face`, wasd `glyph` (5x5 pixel letters, row runs merged)/`keycap`/
`leaflet` (clover leaflet: heart with the notch OUT)/`trefoil`/`pom`, sub `ribbon` (wavy kelp blade along a curve)/`lens` (periscope
lens), widow `hourglass`/`legs_ring` (spider-leg stamens)/`web` (spoke + ring web, separate rx above/below the centre so the head
envelope |x| <= 1.3 below y 7 holds)/`mini_lily`, zapper `zig` (zigzag spark)/`coil` (winding around a lathe profile)/`helix` (tendril
coiling around a curve)/`plasma`, drone `dwing` (veined dragonfly wing)/`rotor` (n-blade rotor seed), jewel `brilliant` (brilliant-cut
gem + gold prongs)/`gem` (bipyramid jewel).
Candidates for pbase if reused: `ribbon` (any kelp/ribbon leaf), `web`, `zig` (storm/volt), `brilliant`/`gem` (crowns, jewels),
`leaflet` (clover/oxalis), `dwing` (insect wings), `glyph` (any lettering).
Renders: `../renders/wave12_themes.png` (rows `_w12_row1/2`, yaw 8, dist 25.5, spacing 7.0, cam_h 4.6), `wave12_seeds.png`
(rows `_w12_s1/2`, yaw 12, dist 12.5). Working file `../renders/wave12_work.blend`.

## Wave 13 (2026-11-30)
twister (Bluescreen 20), reactor, geode, hydra (Bricked 21), carrot, melon, corny, berry (Corrupted 22), taco (Meltdown 23); all T3
native, seeds same rarity (T3). All 9 export with 0 envelope warnings; parts <= ~2.9k tris (corny fruits 2.85k, carrot frond 2.7k),
blooms <= 4.25k (hydra 4.2k, berry 3.8k, twister 3.7k), seeds <= 3.1k.
ppreview (backward compatible): `render(..., tgt_h=None)` optional camera target height in Blender units (default 2.6 / 1.0 seeds);
tgt_h 3.0 + cam_h 4.8 + dist 18 frames 3 plants per row incl. the tops at 1800x1000.
No pbase / pbuild changes. Theme-local helpers: twister `spiral`/`funnel` (blades along a rising spiral)/`whirl` (spinning-top pod),
stacked wobbling `x.ring` bands = tornado funnel; reactor `seedpod` (lotus pod, glowing seed holes)/`bud` (closed lotus bud); geode
`cluster` (hex crystal cluster from direction list)/`fan_dirs`; hydra `lobe`/`trap` (copied from rex + `M` frame, `big`/`eyes` detail
levels)/`eye` (cheap eye ~220 tris; pbase `eyeball` ~530 tris - mind it when a part has many eyes)/`neck_`; carrot `carrot` (taproot
lathe + groove rings)/`tuft`/`umbel` (carrot-flower umbel); melon `wedge` (watermelon wedge: flesh, pale + dark rind arc, seeds)/`melon`
(striped lathe ball)/`flower`; corny `cob` (kernel rows = lobes with rainbow kinds + groove rings)/`husk` (peeled husk leaf); berry
`drupes` (raspberry / blackberry drupelets as cheap `x.ball`)/`blueberry`/`blossom`/`calyx`/`thorns`; taco `shell` (U-folded taco
shell with lettuce / tomato / cheese filling, `hy` = standing tacos)/`tomato` (salsa bud)/`chili`.
Budget note: `puff` = 6 hulls (~4n tris each) -> ~190 tris at n=8; for many small balls use `x.ball(n=5)` (~40 tris).
Candidates for pbase if reused: `cluster` (jewel/any crystals), `wedge` (fruit slices), `shell` (taco/ramen), `drupes` (pineapple
eyes?), `carrot` (radish/root crops), `cob` (popcorn).
Renders: `../renders/wave13_themes.png` (rows `_w13_row1..3`, 3 per row, yaw 8, dist 18, cam_h 4.8, tgt_h 3.0, spacing 7.0, 1800x1000
each), `wave13_seeds.png` (rows `_w13_s1` 5 seeds / `_w13_s2` 4 seeds, yaw 12, dist 14.5). Working file `../renders/wave13_work.blend`.

## Wave 14 (2026-11-30) - last themes
pineapple, sushi, popcorn, ramen (Meltdown 23), toon, sparkle, clap (Core Dump 24), ronin, kaboom (Blackout 25 - with kunai the
Blackout trio: dark body + ONE accent (kunai red / ronin gold / kaboom orange) + white / neon highlights); all T3 native, seeds same
rarity (T3). All 9 export with 0 envelope warnings; parts <= ~2.9k tris (popcorn vines 2.1k, ronin fruits 2.7k, toon vines 2.6k),
blooms <= 4.55k (toon 4.55k, popcorn 4.3k), seeds <= 3.3k (popcorn).
No pbase / pbuild / ppreview changes. Theme-local helpers: pineapple `pine` (lathe fruit + diamond eye studs + two-tier crown)/`bract_star`
(guzmania bracts); sushi `onigiri` (rounded-triangle hull + nori wrap)/`nigiri`/`kelp` (wavy ribbon)/`maki`; popcorn `pop` (popped kernel:
ball + 5 lumps, ~240 tris)/`kernel`/`cob`; ramen `naruto` (fishcake disc + spiral strip)/`egg_half` (front-facing cut egg)/`noodle`
(wavy tube)/`gyoza`; toon `toon_eye` (oval eye with ink rim + Eyes glint)/`daisy`/`toon_leaf` (leaf with ink outline back)/`googly`;
sparkle `bow` (ribbon bow: loop rims + filled back + V-cut tails + gem knot)/`gem` (bipyramid)/`sparkle` (4-point star)/`fwing`
(flat fan-hull fairy wing); clap `palm` (palm petal: oval + 4 finger lobes + thumb)/`castanet`; ronin `kasa` (stepped cone hat + gold
ribs/rim/knob)/`pad` (cloud-pruned pine pad)/`pinecone`; kaboom `bomb` (bomb-berry: shine, calyx cap, curly fuse, spark)/`spark`/`burst`
(cartoon explosion fan, `lo` shortens the lower spikes so |x| <= 1.3 below y 7 holds).
Candidates for pbase if reused: `bow` (gifts/crates), `kasa` (any cone hat / umbrella), `burst` (any comic impact), `pop` (cloud/puff
clusters), `naruto`, `pine` (any studded fruit).
Renders: `../renders/wave14_themes.png` (rows `_w14_row1..3`, 3 per row, yaw 8, dist 18, cam_h 4.8, tgt_h 3.0, 1800x1000 each),
`wave14_seeds.png` (rows `_w14_s1` 5 seeds / `_w14_s2` 4 seeds, yaw 12, dist 14.5, 1800x800). Working file `../renders/wave14_work.blend`.
Theme sets in out/: 117 of 117 (all manifest set themes present).

## Generic parts (2026-11-30) - the 92 non-themed ids (gpu/motherboard/cpu/ram/storage/psu/cooling, Common..Legendary)
`pgen.py` (shapes + rarity palettes), `pgen_build.py` (`pgen_build.main()` -> `../out/generic_<slot>/generic_<slot>.fbx`,
`.blend`, `parts.json`, one FBX per robot slot like the robot std1v2/std2v2 line), `pgen_preview.py` (`contact(png)`, `mix(png, plants)`).
Object names / kinds / L-R pairs / pivots exactly as the theme export; parts.json items also carry `format`, `style`, `colors`
(rarity family palette for Body..Body4/Dark - Body is NOT the runtime tint) and `glow`.
Rules: whole part colour = rarity family (Common sage + stone pot, Uncommon green, Rare blue, Epic purple/magenta, Legendary
gold/orange); every format suffix = its own shape (`pgen.FN`); detail grows with rank, glow only Epic (chassis T1) / Legendary (T2).
Suffix -> shape: pot std clay pot+saucer, compact bowl on feet, dual two-tier pot, blower wicker basket; stem std node stalk,
compact segmented succulent, extended woody trunk, mini braided twin stalks; bloom std daisy, apu tulip, oem bell cluster,
pga star flower; leaves std oval leaf, low round flat leaves, sodimm fern leaf, tall sword blades; fruits card berry cluster,
ext cherry pair, hdd apple, m2 pea pod, ssd grape bunch; frond std palm fan, modular fern fronds, sfx heart shield leaf,
short grass tuft; vines stock curly tendril, low weeping strands, passive ivy arc, aio morning-glory flowers, tower climber on stake.
All 92 export with 0 envelope warnings, <= 2.3k tris per item. Renders `../renders/generic_parts.png`, `generic_mix.png`,
working file `../renders/generic_work.blend`. Generic SEEDS: see "Seeds for non-set cases" below.

## Seeds for non-set cases (2026-12-01) - 47 seeds: 22 generic + 13 case-only + 12 new top crates
`pseed.py` (helpers `ring_xy` / `ring_dots` / `eyes` / `onb` / `half_shell` / `stitches`, `GEN` 22 generic + `SPEC` 13 special
with palettes), `pseed_top.py` (`TOP` 12 + `crown`), `pseed_build.py` (`main(['generic', 'special', 'top'])`,
`contact(group, png, cols)`). Output `../out/seeds_<group>/seeds_<group>.fbx`, `.blend`, `parts.json`.
Format = theme seed export: object names `<itemId>_<Kind>` (Body2..4 -> Paint2_Body..), authored at display size around the
origin, shrunk x SEED_FIT into SEED_SOCKET by the build (same as theme core). parts.json = theme fields + per item `colors`
(Body..Body4, Dark, Ring1, Ring2 - fixed paints, not the runtime tint), `glow`, `style`, `themeKind`, `inManifest`.
Ring1/Ring2 spin around Z; every ring kind is built centred on its own bbox centre (cipher Ring1 = the front combination
dial, centred on the dial; turbine / coolant Ring1 = blades behind the seed).
- generic (case_common_* .. case_legendary_*): whole seed = rarity family (pgen.FAM: Common sage/cream, Uncommon green, Rare blue,
  Epic purple/magenta, Legendary gold/orange); Body = F, Body2 = P, Body3 = F3, Body4 = P2, Dark = soil, Ring1 = F2, Ring2 = C.
  Shapes: archivist scroll, deskline striped sunflower seed, ledger flat pumpkin seed + page lines, relay peanut, vault chestnut
  with lock; airbox maple samara, metro open pea pod, office green coffee bean, station sprouting kidney bean + antenna,
  vector grain-arrow; grid lotus pod, razor bladed almond, rift split walnut, shield heater shield, turbine helicopter seed;
  cascade drop tiers, fracture geode, halo winged seed + halo, prism gem; eclipse sun + moon disc, sanctum lotus-cradled seed
  + crown, solstice sun face. Rings from Rare (Ring1), Legendary Ring1 + Ring2; Glow only Epic / Legendary. <= 3.5k tris.
- special (13 case-only, rarity from manifest): Halloween bolts Frankenstein bean, bones skull seed (crossbones Ring1),
  boo ghost, candy candy-corn with fangs, treat wrapped sweet, wisp will-o'-wisp; Tower breach key, cipher padlock nut (dial
  ring), clutch controller pod with button-buds, furnace ember seed (heatsink fin ring), hash pickaxe seed with # engraving,
  omen eye seed (rune ring), patch stitched patchwork seed with plug tip. All have Ring1 (+ Ring2 bits). <= 3.2k tris.
- top (12 NEW ids, not in manifest.json yet - add them as case items): waffle, beetle (Bootloop 26), fiber, bigtop (Burnout 27),
  toast, hornet (Data Loss 28), jester, angler (Wipeout 29), coolant (Shutdown 30), griffin, mecha, chimera (Flatline 31).
  Rarity/tint from manifest `rarities`; every one has Ring1 + Ring2, big Glow, floating crown / orbit bits. <= 5.1k tris.
All 47 export with 0 envelope warnings. Renders `../renders/seeds_generic.png`, `seeds_special.png`, `seeds_top.png`
(dark backdrop, yaw 18, ortho); working file `../renders/seeds_work.blend`.
