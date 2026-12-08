# Make a Robot — PC/computer leftovers audit + robot reskin proposal

Date: 2026-11-27. Read-only audit of Studio "Make a Robot" (placeId 71313995536535). Nothing in the place was changed.
Screenshots: `renders/audit/01_mainframe_tower.jpg`, `02_hub_overview.jpg`, `03_icon_sheet.png` (thumbnails of every icon id named below).

Rules for everyone who implements this:
- **Mechanics stay identical. Only names, texts, models, icons and effects change.**
- **Never rename ids** (mutation ids, tower ids `cyber/gaming/...`, trait ids, equipment ids, Compute track ids, Data Center slot keys). They are saved in player profiles. Change only the display text (`libelle`, `nom`, `lieu`, Textes `source`).
- Nearly all player-facing English lives in `ReplicatedStorage.Shared.Data.Textes` (key → English `source`). Tower texts are in `Data.DonjonThemes`. Virus names are in `Data.VirusFamilies`. Bot names are in `Data.BattleBots`.
- **Localization trap:** the game is auto-translated through a Creator Hub table. When the English source changes, the old translations stay for other languages until the table is re-exported (`tools/catalog/exporter_textes.luau` → CSV → Creator Hub). Plan one re-export at the end of the text pass.
- Internal names (`BYPC_*`, `BuildYourPC_Map`, `PCDisplayService`, the French code names) are invisible to players. **No action.**
- UI icons = **made by Daniil**. 3D models and decals = **made by us in Blender** (brick + studs style, like the robots).

---

## 0. Global choice: what replaces "VIRUS"? (decides about 60% of the items below)

"Virus" runs through the Outbreak, World Virus, all 8 towers, Virus Defense, Intrusions, tower power-ups and achievements. Choose ONE enemy theme and use it everywhere.

| Option | Enemy | Fits because | Risk |
|---|---|---|---|
| **A. Rogue Bots** (recommended) | Robots gone rogue: red visors, rusty plates, scrap armor. Boss = a rogue titan. | Same brick+studs style as our robots, so Blender can reuse the parts kit. Battles already calls bots "Rogue AI". It reads as "my robots vs bad robots". | Enemies look like player robots, so they need one clear marker (red visor + rust colour). |
| B. Rust Plague / Scrap Gremlins | Living rust and scrap goo creatures that eat metal (blobs, worms, swarms). | Very readable silhouettes. Maps 1:1 onto the current 7 family shapes (blob, worm, swarm). | More "monster" than "robot". Slime creatures are harder to build in brick style. |

The 7 virus families map like this (A / B):
- Botnet (swarm of nodes) → Drone Swarm / Rust Mites
- Cryptojacker (coin-hungry hex miner) → Scrap Miner Bot / Coin Rust
- Ransomware (padlock) → Clamp-Lock Bot / Rust Shackle
- Worm (segmented) → Cable Snake / Scrap Worm
- Spark Bug (lightning spike) → Spark Bot / Static Mite
- Heat Blob / Meltdown → Overheat Bot / Molten Slag
- Rootkit (tentacle roots) → Wire Creeper / Rust Roots

The verbs change with it: "purge / infect / patch" → "scrap / take over / repair".

---

## 1. Inventory and proposal, system by system

### 1.1 THE TOWER: Mainframe centrepiece + 8 towers (Donjon)  — the biggest item
**What it is:** A 60-stud server-rack tower with an evil pink grin, fans and LEDs, sitting in the centre of the hub island (screenshot 01/02). Its floor circle opens the Tower panel. Towers = pick robots and fight enemies floor by floor (card duel; Easy tower plays as "Virus Defense" tap). There are 8 towers, with boss wheels every 25 floors. The Outbreak boss also floats above its roof.
**PC-themed:**
- Model: `Workspace.BYPC_Mainframe` (meshes: Body 72803931379036, Screen 110965504204913, Face 92151820462214, Fan1_Rotor 87183262434220, Fan2_Rotor 134380654770688, Leds, Panels, Sign "MAINFRAME"…). In play it is replaced by a voxel version: `ServerScriptService.Server.Services.MainframeVoxels` with template `mainframe` from `Shared.Modules.VoxelGabarits`. The Halloween variant `mainframeHalloween` (`Data.HalloweenMaillages`) is seasonal and currently off.
- Rules and anchors: `Data.Mainframe` (scale ×4, circle radius, fans `Fan1_Rotor/Fan2_Rotor`, `ENSEIGNE_ICONE`). Client: `Controllers.MainframeController`, `MainframeVoxelsController`. `Data.CameraShots` has a shot orbiting the Mainframe.
- Icons (UI, Daniil): **Tower HUD button 80270331888289** (the mainframe grin). It is also used by `TopbarController`, `TowerInvite.ICONE`, `BattlesView.ICONE` and `TicketPerks`. **World sign icon 79603435231296** (server rack). Tower panel "place" icon 93386123928324 (a shield, neutral, can stay).
- Texts: tower names `lieu` in `Data.DonjonThemes`: The Mainframe (Easy), The Arena (Normal), The Darknet (Hard), The Mining Rig (Very Hard), The Heat Sink (Extreme), The Dead Sector (Nightmare), The Endless Grid (Infinite), Zero-Day Tower (Weekly). There are also ~190 enemy names + ~55 boss names (Bug, Worm, Trojan, Ransomware, Rootkit, Kernel Exploit, Lag Spike, Rage Quitter, Script Kiddie, Gas Fee, Rug Pull, Dead Fan, Thermal Throttle, Dead Pixel, Bad Sector, Rack Sentinel, Cooling Drone, Mainframe Mastermind, Data Center Sovereign, Day Zero Prime…). Textes keys: `Tower.Sector.*` ("New viruses: {family}"), `Tower.Defense.*`, `TowerGuide.*`, `Tower.Cache.Recovered` ("Missed Data Cache found!"), `TowerPatch.*` (power-ups are called "patches"), `Quest.Title.tour_*`. `Data.DonjonPatches` has "Virus Hunter", "Hit {Family} viruses 60% harder", "Viruses hurt your robots 25% less". Set names `Set.Name.*`: Mainframe Set, Darknet Set, Mining Bot Set, Heat Sink Set, Dead Sector Set, Endless Grid Set, Zero-Day Set.

**Proposal: centrepiece concepts (brick + studs, ~60 studs tall, keep the circle/entrance footprint and the Outbreak boss anchor above it). [Decision: Daniil]**
1. **The Sleeping Colossus** (recommended). A giant robot kneeling on one knee, head bowed, arms resting on a huge sword or wrench. The entry circle sits between its hands. The visor glows softly and pulses brighter when a tower is open; during the Outbreak it turns red (the rogue boss "hacks" it). It is the hero silhouette of the hub, reads in 3 seconds as "robot game", and gives a reason to climb ("wake the Colossus"). Animation: only the visor, chest core and small vents. Cheap and no rig needed.
2. **The Assembly Spire.** A stacked robot-factory tower: conveyor rings carrying robot parts, crane arms, and a giant spinning Energy Core on top. The sign reads "THE FOUNDRY". It ties into the core-rolling loop and has lots of motion (rings, cranes), but it reads less as a "character".
3. **The Reactor Titan.** The torso of a titan rising out of the ground, holding a cracked, glowing Energy Core in its open chest. Its arms are planted as pillars and the entrance is under its chest. It is the most dramatic look, and its chest core can show the active event colour. It is also the largest Blender build.
- With option A (Rogue Bots), the tower story is: "Rogue bots took over the Colossus/Foundry. Climb and clear them."

**Proposal: tower names (mechanics and order unchanged; give each tower one 2-line enemy list in Blender style):**
| id | now | Option 1 (places) | Option 2 (robot factions) |
|---|---|---|---|
| cyber (Easy) | The Mainframe | The Scrapyard | Rogue Drones |
| gaming (Normal) | The Arena | The Battle Pit | Arena Brawlers |
| hacking (Hard) | The Darknet | The Black Market Foundry | Smuggler Bots |
| crypto (Very Hard) | The Mining Rig | The Drill Mine | Miner Mechs |
| thermique (Extreme) | The Heat Sink | The Smelter | Magma Mechs |
| nightmare | The Dead Sector | The Robot Graveyard | Haunted Wrecks |
| infinite | The Endless Grid | The Endless Assembly Line | The Infinite Legion |
| zeroday (Weekly) | Zero-Day Tower | Prototype Lab (weekly) | Prototype X |
Enemy and boss names get rewritten per tower in the same style (e.g. Scrapyard: Rust Rat, Bolt Biter, Junk Drone… boss "Scrap King"). This is a text task for a cheap agent with a 4-line brief. `DonjonThemes` has a test that forbids enemy names matching rarity/mutation names, so keep that rule. "Data Cache" → "Supply Crate". "Patches" → "Upgrades/Mods" ("Repair Kit", "Bot Hunter").

### 1.2 EVENTS (server-wide mutation events) — seen by every player every 10 min
**What it is:** Every 10 min (2 min window) the server rolls a mutation. Spun cores/parts get it (×1.5…×8 value), the whole map changes weather (sky, particles), and a HUD pill shows the event. Files: `Data.Events` (MUTATIONS), `Data.Climat` (weather presets, 105 KB), `Controllers.ClimatController`, `Effects.Climat*`, `UI.EvenementController` (pill icons), `StarterGui.Main.Index.View_Mutations` (hand-made index entries).
**PC-themed:**
| id | display now | weather now | PC? | proposal (display only) |
|---|---|---|---|---|
| overclock | Overclock | burning sky, rising embers | yes (PC term) | **Overdrive** (keep fire) |
| rgb | RGB | pink-blue aurora, spotlights | yes (gamer RGB) | **Neon** / "Neon Rush" |
| cryo | Cryo | aurora, snow | no | keep |
| quantum | Quantum | nebula, ringed planet | no | keep |
| prototype | Prototype | blueprint grid, scan plane, wireframe cubes | robot-friendly | keep (it reads as a robot blueprint) |
| glitched | Glitched | **green terminal sky, falling 0101 code, tearing image** | **yes, strongest PC cue** | A: **Short Circuit**: dark storm sky, electric arcs between pylons, sparks, crackle. B: **EMP**: blue shock-wave rings sweep the map, flickering lights. Replace the "binaire" particle textures (Climat `binaire` 88756894, AurasMutation `binaire`/`pixels` 140492619011123 / 90619968286030) with spark/bolt textures (Blender/our own). |
| golden | Golden | gold coins | no | keep |
| spooky | Spooky (Blood Moon) | Halloween | no | seasonal, keep |
| admin | Admin | red sky, eclipse | no | keep |
- Event pill icons (UI, Daniil) in `EvenementController`: overclock 80597663516038 (flame, fine), rgb 130895370154051, cryo 96798503753746, quantum 128028505099623, prototype 122883003405136, glitched 114340517755599, golden 73267217559136, spooky 76975275145532, admin 102758361427951. Only the **glitched** icon needs changing if renamed. The others are generic.
- Text: `Event.PCMutated` already says "robot". Hand-made label `Main.Index.View_Mutations.Entries.Overclock.MutationName` = "Overclock" needs the same rename.

### 1.3 VIRUS OUTBREAK (hub boss fight) — every 30 min
**What it is:** A 60-second alert ("Virus outbreak at the Mainframe"), then a 150-second fight. A giant virus floats over the Mainframe with minions (5× damage). Players click or tap it, and rewards depend on hits. Files: `Data.Outbreak`, `Data.OutbreakPower`, `Data.VirusFamilies`, `Data.VirusSilhouettes` (boss built from up to 34 primitive Parts per family), server `OutbreakService/OutbreakBossModel/OutbreakRewards/OutbreakProfile/OutbreakAdmin/AdminOutbreakRelay`, client `Controllers.OutbreakController` (76 KB), `OutbreakAim`, `OutbreakGuide`, `UI.OutbreakHud` (pill icon drawn at runtime with EditableImage; fallback 114340517755599), `OutbreakBanner*`, `OutbreakMarkerView`, `OutbreakFocus`.
**PC-themed:** everything is named "virus", the boss is a primitive-part virus blob, and the texts are `Outbreak.*` (Alert, Title "Virus outbreak", "Virus purged!", "The virus escaped", chat lines).
**Proposal:**
- A: **Rogue Titan Attack**. A rogue mech boss (one per family, 7) drops onto the Colossus's shoulders and its minions are small drones. "Rogue attack at the Colossus!" / "Rogue titan scrapped!"
- B: **Rust Storm**. A rust colossus blob rains rust mites, and players "scrub" it.
- Assets: 7 boss models + 7 minion models in Blender (brick+studs), keeping `Outbreak.NOM_NOYAU` (core PrimaryPart), the ClickDetector, the `Famille` attribute and the `etendue` size limit, so the code stays untouched. The HUD pill icon becomes an image by Daniil instead of the EditableImage virus.

### 1.4 WORLD VIRUS (cross-server boss)
**What it is:** During the Outbreak, all servers share one HP bar. If 75% is beaten, every online player gets ×2 luck for 15 min. Files: `Data.WorldVirus`, `WorldVirusService`, `UI.WorldVirusBanner`, `Data.LuckDetail` ("World Virus" source label), Textes `WorldVirus.*`, `Luck.Source.worldvirus`.
**Proposal:** A: **World Boss: Omega Rogue** ("All servers scrapped Omega Rogue! ×2 luck for 15 min"). B: **Global Rust Core**. Text only, plus one banner icon (UI, Daniil; currently uses the luck clover 79771083025368, which is fine).

### 1.5 VIRUS DEFENSE (tower mini-game, Easy tower)
**What it is:** In the Easy tower, a floor is played as a tap-defense: viruses walk toward your robots and you tap or click to shoot. Each virus family is weak to one robot part. Files: `Data.VirusDefense`, `VirusDefenseSim`, `VirusDefensePlan`, `VirusDefenseService`, client `UI.VirusDefenseController/View/Sprites/Model/Fx/Input/Verdict`, `UI.VirusShapes` (**the 7 virus silhouettes are drawn in code with Frames + UICorner/UIGradient, which is exactly the "code-drawn vector" look Daniil rejects**), `UI.TowerGuideController`, `Data.TowerGuide`.
**Proposal:** **Bot Defense: "Tap the rogue drones before they reach your robots!"** Replace `VirusShapes` with 7 enemy images (UI icons, Daniil) plus a "hidden" (?) variant, a shield overlay and a boss crown. The coder swaps Frames for ImageLabels and keeps the same keys (`cluster, coin, flame, worm, lock, bolt, roots`). The same images feed the tower duel cards (`UI.DonjonDuelCartes`) and Intrusions.

### 1.6 DATA CENTER + COMPUTE (meta system) and INTRUSIONS (its mini-game)
**What it is:** Spare robots are "racked" in a building (8 racks × 4 slots) and make **Compute** (online/offline). Compute buys an upgrade tree (`Data.ComputeTracks`: Production, Core Luck, Stand Income, Tower Power, Offline Coins, Offline Hours, **Firewall**, Auto Overclock). **Intrusions:** every ~8 min an alert appears and you tap 8 viruses in 12 s for bonus Compute. "Firewall" auto-stops them. There is also a daily "sweep".
**PC-themed:** the building is a server room with rack bays, ceiling fans, a wall screen with a face and a console monitor (`ServerStorage.BYPC_DataCenterGabarit`, placed by `DataCenterModel`, animated by `Data.DataCenterDesign` + `Controllers.DataCenterAnim/DataCenterWorld`; fallback building in code). Icons: **74455797887899 (server rack, `DataCenter.ICONE_PUBLIEE`)**, 80597663516038 (flame, `DataCenter.ICONE`). Texts: `DataCenter.*`, `Compute.*`, `Intrusion.*` ("Intrusion! Defend your racks!"), `Mission.Perk.Compute/Intrusion/OfflineCompute`, `Quest.Title.dc_*` ("Install 8 robots in your racks", "Make 1M Compute"), `Seller` line "This robot is in a Data Center rack", `PC.Racked`, `TopbarTelephone` "Data Center", Changelog lines.
**Proposal [Decision: Daniil]:**
- A (recommended): **Charging Bay → currency "Power"** (⚡). Robots sit in charging pods (8 bays × 4 pods) and the pods glow by rarity. "Firewall" → **Shield Generator**. "Intrusions" → **Scrap Raid!**: "Raiders are attacking your pods!", tap 8 raider drones.
- B: **Robot Hangar → currency "Gears"**. Robots park on hangar lifts. Intrusions → "Hangar Break-in".
- Assets: new building in Blender (keep anchor names `Volet_1..6`, `Led_<bay>_<slot>`, `Fan_<bay>_a|b`, `Terminal`, `Enseigne` so `DataCenterWorld` keeps working; fans become turbines or coolers on the pods). The face screen can stay as a robot "foreman" face. 1–2 UI icons (Daniil).

### 1.7 ROBOT BATTLES / ARENA
**What it is:** Async PvP. Pick 4 robots, fight the ladder or weekly league, with tickets. A built arena on the east side of the hub has a big screen, a league board and a sign. Already titled "ROBOT BATTLES". Files: `Data.Battles/BattleDuel/BattleBots/BattleVerdict/Arena`, `ArenaService/ArenaBuild/ArenaFacade`, `Controllers.ArenaController/ArenaScreens`, `UI.Battles*`.
**PC-themed:** the arena is built in code as the "sister of the Data Center": dark shell, metal, a **server bay** (`ArenaBuild`). The 32 bot opponent names (`Data.BattleBots`) are all PC jokes: Byte Crusher, Kernel Panic, Blue Screen, Error 404, Stack Overflow, Fan Overdrive, Firewall X, Ping Spike, Lag Monster, Silicon Shark, Mega Hertz… The HUD/panel icon reuses the Tower grin icon 80270331888289. Economy labels say "PC Battles" (internal only).
**Proposal:** Rename bots to mech names (Iron Fang, Bolt Brawler, Crusher MK-II, Rust Baron, Titan Jr., Servo Shark…). Replace the server bay in `ArenaBuild` with a robot pit (pit walls, floodlights, repair crane, scoreboard). Give Battles its own icon (crossed robot fists; UI, Daniil).

### 1.8 FUSE MACHINE
**What it is:** Insert N robots, pull the lever, and get 1 robot worth their average ×1–×3 (reveal timer, Robux skip). Voxel machine with 3 docks, claws, a lever and an animated face screen (8 expressions). Files: `Data.Fuse`, `Data.FuseMachineMaillages` (37 mesh pieces), `Data.FuseMachineAnims`, `FuseService`, `Controllers.FuseMachineController`, `Effects.FuseMachineEffets`, `Modules.FuseMachineLecteur`.
**PC-themed:** the meshes include **RAM sticks (`ram1-3` + neon: 92862338807794, 115049714520938, 86868454223744)**, **side fans (`ventiloG/D`)**, a monitor-style screen face, and anim notes about a "PC". Texts are already "robot".
**Proposal:** **Fusion Forge**: the same layout, with RAM sticks replaced by energy-cell cylinders (glowing in core colours), fans replaced by pistons/exhaust stacks, and the screen face kept as a friendly robot face. Rebuild the 37 pieces in Blender with the **same piece names and pivots** so `FuseMachineAnims` plays unchanged.

### 1.9 EQUIPMENT / GEAR (tower drops, worn on the avatar)
**What it is:** 2 gear items per tower across 6 slots, giving Luck/Cash/Power boosts. They are voxel meshes worn on the player avatar, with set bonuses and a Gear Forge. Files: `Data.Equipment`, `Data.EquipementMaillages`, `Data.EquipementPieces`, `Data.Gear`, `Data.EquipmentForge`, `EquipmentService`, `EquipementPorte`, `GearVisibilityService`, `UI.SacGear/SacGearForge/SacGearEnsembles`, `Controllers.EquipementAnimController`.
**PC-themed (19 items):** Hacker Hoodie, Firewall Visor, RGB Wristbands, Liquid-Cooled Boots, Data Runners, Controller Chain, Controller Holster, Neck Headset, Katana.exe, Miner's Helmet, Cold Wallet Belt, Heatsink Gauntlets, Endless Coat, Singularity Wings, plus Zero-Day: Patch Gloves, Signal Boots, Cipher Vest, Null Visor, Source Cape. There are 8 set names (see 1.1).
**Proposal:** "Mech Pilot" gear in our style, one set per tower theme. Examples: Pilot Helmet, Servo Gauntlets, Jet Boots, Power-Cell Backpack, Antenna Headset, Wrench Holster, Rivet Belt, Arc Blade, Magma Gauntlets, Scrap Cape, Thruster Wings, Prototype Visor. That is 19 Blender wearables (same slot and attachment data) and 19 name changes.

### 1.10 MERCHANT (Overclock Kits) and AUTO OVERCLOCK
**What it is:** A coin shop NPC with potions plus **Overclock Kits I/II/III** (boost one robot's income for 30 min) and an "Auto Overclock" setting/upgrade. Files: `Data.Merchant`, `MerchantService/MerchantVendor`, `UI.MerchantController/View/Lot`, `OverclockService`, `UI.OverclockController`, `Modules.OverclockPlan`, `Data.Sac` ("Pick an Overclock Kit", "OVERCLOCK"), `Data.Reglages`, Textes `Overclock.*`, `Quest.Title.overclock_*`, `Data.Produits` (pack descriptions "…2 basic Overclock Kits"), DailyRewards hand-made label "x3 Overclock Kit III".
**Proposal:** A: **Turbo Kit / Auto Turbo**. B: **Overdrive Cell / Auto Overdrive**. If the "Overclock" event is renamed "Overdrive", use "Turbo Kit" so the two don't clash. The icon (flame 80597663516038) is fine. Developer-product descriptions on the Creator Hub need the same edit.

### 1.11 TRAITS (Trait Reroll NPC)
**What it is:** A robot can carry 1 trait (×1.05…×5). Files: `Data.Traits`, `TraitService`, `UI.TraitController`, `Effects.TraitCinematique*`.
**PC-themed:** names Cached, Tuned, Optimized, Modded. **Icons: "cached" 99599382803442 = a CPU chip; "golden/Optimized" 103552692600225 = a chip with a check mark.** These are UI icons for Daniil.
**Proposal:** Cached → **Reinforced**, Tuned → **Calibrated**, Optimized → keep, Modded → keep ("modded robot" works). New icons: armour plate, gauge dial.

### 1.12 RARITIES (part rarities)
Names are hacker-themed: Supercharged, Cracked, Hacked, Encrypted, Overflow, Root, Zero-Day, Kernel, Exploit, Blackhat, Overmind, Fatal Error, Kill Switch, Firmware, Segfault, Bluescreen, Bricked, Corrupted, Meltdown, Core Dump, Blackout, Bootloop, Burnout, Data Loss, Wipeout, Shutdown, Flatline.
Daniil already approved per-part rarity VFX built on these names ("Hacked arm shows Hacked effect"). **Recommendation: keep.** They read as "robot malfunction / power" words. Optional later: rename the most PC-specific ones only (Bluescreen → Overload, Segfault → Fracture, Data Loss → Power Loss, Kernel → Core). **[Decision: Daniil]**

### 1.13 ACHIEVEMENTS / TITLES, QUESTS, MISSIONS, CHANGELOG
- Titles (`Achievement.Title.*`): **Mainframe Breaker, Elite Hacker, Firmware Finder, Crypto Lord, Pro Gamer, Heat Master**, Zero-Day Champion/Elite/Hunter. → Colossus Breaker, Master Engineer, Firmware Finder (keep, matches rarity), Mine Lord, Arena Champion, Forge Master, Prototype Champion…
- `Achievement.Desc.Firmware` "Roll a Firmware core" (ok if rarities kept).
- Quests: `Quest.Title.tour_1` "Win a fight in the Tower (island center)" (ok), `dc_*` (see 1.6), `overclock_*` (see 1.10).
- `Data.Changelog` (shown in the "What's new" panel): lines mention Data Center, Compute, Intrusions, Virus Defense, Virus Outbreak, World Virus, Zero-Day Tower. Rewrite after the renames.
- `Data.TicketPerks` (Mission shop perks): "2x Compute", "2x Intrusion", "Offline Compute" plus the tower grin icon.

### 1.14 WHEEL, JACKPOT, LUCKY BLOCKS, CANDY / HALLOWEEN, BEST ROBOT EVER
- **Wheel (Lucky Spin):** `Workspace.wheel.BYPC_WheelRotor.Reward5.SurfaceGui.RewardName` still says **"PRISM CASE"** (static label; `Data.Wheel` already says "PRISM CORE"). XS fix.
- **Jackpot cinematic** (`Effects.Jackpot*`): generic (coins, spotlight, cosmic). OK.
- **Best Robot Ever** showcase: label already "BEST ROBOT EVER" and the display is robot-aware (`PCDisplayService`). OK.
- **Lucky Blocks / Candy / Blood Moon / Halloween shop** (`Data.LuckyBlocks`, `Candy`, `CandyShop`, `Saisons`, `HalloweenPCs`, `EventHalloween`, `ServerStorage.BYPC_EventHalloween`): seasonal content. The season ended 2026-11-01 and it is not PC-themed itself. The only PC piece is the **Halloween Mainframe decoration** (`mainframeHalloween` voxels), which disappears once the Mainframe is replaced. Low priority. Redo the seasonal decor for the new centrepiece before next Halloween.

### 1.15 OTHER PLACES
- **Loading / arrival cover logo = "ROLL A PC" (91522557820840)** in `Data.ArrivalCover.LOGO` and `ReplicatedFirst.ArrivalCoverPolicy`. Currently **disabled** (`ENABLED = false`), so it is not seen today. Replace it with a "MAKE A ROBOT" logo (Daniil) before anyone re-enables it.
- **Game icon and thumbnails on the Roblox page are not set** (the thumbnails API returns the default grey Roblox image). The store page is the very first thing players see, so Daniil needs to make an icon plus 2–3 thumbnails.
- Gamepass icons (VIP, 2x Money, 2x Luck, Auto Collect, Auto Buy, Offline+, Skip Build) are generic. OK. Check the gamepass and developer-product **names and descriptions** on the Creator Hub for "PC" (not visible from Studio).
- **Legacy PC part models** still sit in `ReplicatedStorage.Models` ("Carte graphique" gpu_*, "Processeur" cpu_*… ~3,000 instances). They are still referenced by `Catalog`, `Prechargement` (preload), `CrateFallback`, `LuckyBlockService`, `SanteModeles`, `Chargement`. Robots render through `RobotVisual` in ApercuPC, SacVue3D, Assembly, PCDisplayService. **Tester check:** make sure no viewport still shows a GPU/CPU: tower duel cards, Battles portraits, Trade previews, Fuse docks, Lucky Block reveal, Index. Once confirmed, stop preloading them (faster load).
- Upgrade tree: the `UpgradeLegacy` names (World-Class Hacker, Ransomware, Coder…) are retired (`UpgradeRetired`). Not shown, so no action unless the tester sees them.
- `Data.Mixage` has a "Keyboard" sound group (typing sounds?). The sound agent should check whether any keyboard-click SFX play (e.g. Data Center console) and swap them for servo or ratchet sounds.
- Leaderboards, roll consoles ("ROLL", "CORES", "ASSEMBLY STATION"), vendor signs (MERCHANT, SELL ROBOTS & CORES, TRAITS, TRADE, ACHIEVEMENTS, LUCKY SPIN): already clean.

---

## 2. Everything that needs a new image or model

### UI icons (Daniil makes them)
| # | asset id now | shows | used in | replace with |
|---|---|---|---|---|
| 1 | 80270331888289 | mainframe grin | HUD Tower button, Topbar, TowerInvite, BattlesView, TicketPerks | Tower icon matching the chosen centrepiece (Colossus head / spire) |
| 2 | 79603435231296 | server rack with grin | world sign above the Mainframe (`Data.Mainframe.ENSEIGNE_ICONE`) | same as #1 |
| 3 | 74455797887899 | server rack | Data Center icon (`DataCenter.ICONE_PUBLIEE`) | charging pod / hangar |
| 4 | — (new) | — | Battles currently borrows #1 | crossed robot fists |
| 5 | runtime EditableImage virus, fallback 114340517755599 | virus / "?" cube | Outbreak HUD pill | rogue boss head |
| 6–12 | code-drawn Frames (`UI.VirusShapes`) | 7 virus family silhouettes | tower duel cards, Virus Defense, Intrusions, sector swap card | 7 enemy family images (+ shield overlay, hidden "?", boss crown) |
| 13 | 114340517755599 | (glitched event) | event pill | Short Circuit / EMP icon (only if renamed) |
| 14 | 99599382803442 | CPU chip | trait "Cached" | armour plate |
| 15 | 103552692600225 | chip + check | trait "Optimized" | gauge / star bolt |
| 16 | 91522557820840 | "ROLL A PC" logo | arrival cover (disabled) | "MAKE A ROBOT" logo |
| 17 | — | default | game icon + thumbnails (Roblox page) | new key art |
| 18 | — | — | World Virus banner (optional) | world boss icon |

### 3D models / decals / textures (we build in Blender, brick + studs)
| # | what | where it lives | notes |
|---|---|---|---|
| M1 | Tower centrepiece (1 of 3 concepts) | replaces `BYPC_Mainframe` + `mainframe` voxel template | keep the circle, sign anchor and Outbreak boss height. Visor/core neon parts for event colours |
| M2 | 7 rogue bosses + 7 minions | `OutbreakBossModel` / `VirusSilhouettes` | keep core PrimaryPart, size limit, ClickDetector |
| M3 | Data Center → Charging Bay building | `ServerStorage.BYPC_DataCenterGabarit` | keep anchor names for LEDs, fans, shutters, terminal, sign |
| M4 | Fuse Forge (37 pieces, 8 face states) | `Data.FuseMachineMaillages` | same piece names and pivots. RAM → energy cells, fans → pistons |
| M5 | Arena robot pit (replace server bay) | `ArenaBuild` (code-built) | builder + coder |
| M6 | 19 gear wearables | `Data.EquipementMaillages` | same slots and attachments |
| M7 | Glitched-event particle textures (spark/bolt instead of 0101 and pixels) | `Data.Climat` (88756894), `Data.AurasMutation` (140492619011123, 90619968286030) | only if the event is renamed |
| M8 | Halloween decor for the new centrepiece | `mainframeHalloween` | before next Halloween |

---

## 3. Prioritised work list (what players see first)
Sizes: XS < 30 min · S ≈ 1–2 h · M ≈ half a day · L ≈ 1–2 days (one agent).

| P | item | who | size |
|---|---|---|---|
| 0 | **Decisions from Daniil:** enemy theme (A Rogue Bots / B Rust), centrepiece concept (1/2/3), Data Center name/currency (A/B), Glitched event (A/B), keep rarity names? | Daniil | — |
| 1 | Tower centrepiece model + hookup (M1) | builder (Blender) + coder | L + S |
| 1 | Tower HUD icon + world sign icon (#1, #2) | Daniil | S |
| 1 | Wheel label "PRISM CASE" → "PRISM CORE" | lead | XS |
| 1 | Event renames (Overclock→Overdrive, RGB→Neon, Glitched→Short Circuit) + Glitched weather/particles (M7) + Index label | VFX + cheap agent for texts | M |
| 2 | Outbreak + World Virus: texts (`Outbreak.*`, `WorldVirus.*`, chat lines) | cheap agent | S |
| 2 | 7 rogue bosses + 7 minions (M2) | 3D (Blender) | L |
| 2 | Tower texts: 8 tower names, ~245 enemy/boss names, sector/defense/guide texts, power-ups, set names, `VirusFamilies` names + descriptions | cheap agent (from one approved naming sheet) | M |
| 2 | Enemy family images (#6–12) + swap `VirusShapes` Frames → images in duel cards, Virus Defense, Intrusions | Daniil (icons) + coder | S + M |
| 3 | Data Center → Charging Bay: building (M3) + all `DataCenter.*`/`Compute.*`/`Intrusion.*`/quest/perk/seller texts + icon #3 | builder + cheap agent + Daniil | L + M + S |
| 3 | Fuse Forge rebuild (M4) | 3D (Blender) | L |
| 3 | Arena: robot pit (M5) + 32 bot names + Battles icon #4 | builder + coder + cheap agent + Daniil | M + S |
| 4 | Gear: 19 wearables (M6) + 19 names + 8 set names | 3D + cheap agent | L + S |
| 4 | Overclock Kit → Turbo Kit (texts, settings, quests, product descriptions on Creator Hub) | cheap agent + Daniil (Creator Hub) | S |
| 4 | Traits Cached/Tuned rename + icons #14, #15 | cheap agent + Daniil | XS + S |
| 4 | Achievement titles, TicketPerks, Changelog rewrite | cheap agent | S |
| 5 | Game icon + thumbnails (#17), loading logo (#16) | Daniil | M |
| 5 | Tester pass: no GPU/CPU visible in any viewport. Then drop legacy `ReplicatedStorage.Models` from preload | tester → coder | S + S |
| 5 | Localization re-export (Textes → CSV → Creator Hub) once all text work is done | coder + Daniil (upload) | S |
| 5 | Optional: rarity renames. Halloween decor for the new centrepiece (M8) | Daniil decides / 3D | S / M |

Rough total: ~7–9 agent-days of Blender work (M1–M6) and ~2 days of code and text. The centrepiece, the events and the Outbreak alone cover most of what a new player sees in the first 10 minutes.
