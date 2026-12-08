# Make a Robot - smoke test 2026-11-29

Tester run: 1 Play session (~25 min), Studio "Make a Robot" (place 71313995536535), player MuraMitchiRAYA. No game code or instances edited. Dev state changed in the test session only (coins, gear, DataCenter unlock) - Play stopped, nothing saved by the tester.
Method note: the Studio mouse tool was flaky (clicks often lost, screenshots started timing out after ~minute 15), so many systems were driven through remotes / prompt:InputHold and checked by GUI state and text instead of screenshots.

## Results

| # | System | Result | Notes |
|---|---|---|---|
| 1 | Lever roll, rare reveal | PASS | Prompt BYPC_LeverPrompt_manuel fired; jackpot cinematic "LUCKY! Razor Core, 1 in 160, RARE" rendered. |
| 1 | Bench assembly (7 parts), robot to stand, labels | PASS | Bought core, WorkbenchPrompt -> ROLL; 7 rarity pips, part names ("Scout Torso - Rare"), assembly animation ran, robot added to hotbar, placed on Stand_04 (label "Razor Robot / Rare / 140$/s / $500 Lvl 1>2"). Stand labels and income correct. |
| 2 | Shop window | PASS | Opens, robot-themed (Featured/Passes/Boosts/Coins/Packs). |
| 2 | Inventory/Bag | PASS | Tabs Robots/Items/Cores/Gear, 11/500 Robots, "ON STAND" tags. |
| 2 | Rebirth/Prestige | PARTIAL | Content correct ("Rebirth #2, Cash x1.5>x2, Luck, Tower Damage, Base +1 Stand, Cost 1M$, You keep: Upgrade Tree, Robots, Stands, Floors and the Index"). Window did not visibly open from the HUD click (only tooltip) - click tool unreliable, not confirmed as a bug. |
| 2 | Upgrade tree (ArbreAmeliorations) | PARTIAL | GUI built: 700 texts, 2611 images, 629 with empty Image (likely decorative frames - check). Window open not visually verified. |
| 3 | Tower list | PASS | Opens from HUD "Tower" button: Proving Grounds (Weekly), Reactor Titan, Scrapyard, Foundry, Drill Mine, Smelter, Robot Graveyard, Endless Assembly Line. |
| 3 | Reactor Titan portal (Fx_Portal) | NOT TESTED / OBSERVATION | Walking into Workspace.BYPC_Mainframe.Titan.Fx_Portal did NOT open the tower UI; no prompt/touch handler found by grep for "Fx_Portal". Tower opens only from the HUD button. Check if the portal is meant to be interactive. |
| 3 | Duel start | PASS | Reactor Titan panel: team card "Rift Robot" renders (viewport robot), enemy "Hot Bolt / Overheaters, Weak to Wings". Fight started: defense scene "Floor 21, wave 4/4", robot card and enemy icons rendered. Server DonjonFight(cyber, {pc}) returned vainqueur=pc, etage 24, no errors. Enemy side in the pre-fight panel shows name/power only (no robot card) - by design? |
| 4 | Bot battle | PASS | BattlesOpen/Find/Fight: opponents Error Bot / Rusty Revenge / Rogue AI / Tin Tornado / Iron Fang; BYPC_BattlesDuel visible with 2 ViewportFrames (both robots), "VICTORY! +11 Rating", team + enemy cards, specialties TRSO/HEAD/ARMS/SHLD/RCTR. |
| 5 | Outbreak (Rogue Bots) | PASS | Natural event "Rogue bot attack at the Reactor Titan - Wire Creepers", family id "rootkit" (internal). Boss (legged bot) rendered at (-194, 36, 77), 8 minions flying around the titan, HP bar 2.6K/2.6K, "Click the rogue bot! Minions give 5x damage." No errors. Position relative to the titan chest not verified exactly (boss z=77, titan z=48). Ended "escaped the Reactor Titan" normally. OutbreakForcer not needed. |
| 6 | Events Turbo / Neon / Short Circuit | PASS | EventService.Forcer glitched/overclock/rgb: announcements "Short Circuit x4", "Turbo x1.5", "Neon x1.75"; BYPC_Evenement list robot-themed. No errors. |
| 7 | Fuse Forge | PARTIAL | 3 docks with prompt "INSERT ROBOT / FUSE FORGE" exist and triggered without error; no fuse UI appeared and docks have no robot models (nothing inserted). Insert flow (FuseDemande) NOT TESTED. |
| 8 | Charging Bay | PASS | Terminal prompt "Open / Charging Bay" opens GUI (PODS/TREE, BAY 1-8, "Put spare robots in charging pods..."). Locked at start ("You need 1Ud coins"); after /coins 5Ud + DataCenterAction "unlock": [DataCenter] opens, BYPC_DataCenterOpen=true. Building has 67 Neon parts, no Light instances (glow = neon only). Visual lighting not seen (screenshots down). |
| 9 | Gear on avatar | PASS | /gear all + EquipmentEquip: 7 slots worn (portes), server character got 7 models BYPC_Equipement_{taille,torse,bras,tete,cou,dos,pieds}. Not seen visually. |
| 10 | Daily rewards / Index / Rewards / Repeatable / Achievements / Merchant / Settings | PASS (content only) | GUIs populated with robot-theme text ("Jack Core", "Prism Core", "Overdrive Luck+", Merchant "TURBO"). Index has 11 empty-Image elements, Rewards 1. |

Totals: PASS 11, PARTIAL 4 (Rebirth open, Upgrade tree open, Fuse, tower portal), FAIL 0 hard failures, NOT TESTED: Fuse insert flow, Short Circuit/Neon visual effects (no screenshots).

## Console
Errors from game code: NONE seen in the read console segments (Studio returns a truncated tail; the very start of the log, incl. the TraitController timeout, was cut off - not re-observed).
Noise / warnings observed:
- Asset not authorized (sounds): 124329811110826, 101604039405193, 138028453418542, 104175914310952, 110008618900831, 100943348350217, 128594149015980, 70924823952391, 139256414109313, 102736031177952, 136211699174774, 108615090948117, 128244894987994, 75640169163391, 84513934245239, 89065406079120 ("[Chargement] 13 echec(s)").
- EditableImage not accessible / [MythicVFX] Ecriture indisponible: mist, spark, streak, hole, holeDetail.
- NEW (not in the known list): "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type" x6 right after Shop assets load (likely an image id used as a Sound/Mesh or the reverse; a Roblox default asset). Source script not identified.
- Missing translation keys logged as "[Traduction] ... absente de la table du jeu" (shown in English, harmless): CaseIndex.Progress, Quest.Progress, Item.CountAfter, Fuse.Board.Odds, IndexBonus.Current/Next, FriendBoost.Label, Leaderboard.UpdatesIn, Outbreak.WeakTo/YourPower, Variant.Name.One, Rebirth.Gauge.Detail/Bonus, Tower.Defense.WeakTo/Wave/Incoming, Battles.* (Tickets, League.EndsIn, League.Best, Opponent.Power, Chance, Screen.Win, Tickets.Next, Result.Rating/Bonus/Coins), DataCenter.Unlock.Title/Button, DataCenter.Rack.Buy.
- TraductionAudit "non traduit" lines are informational (English game).
- The only "error" in the log is my own execute_luau tool call ("AssistantCommand:3 invalid argument #2 to 'insert'") - not the game.

## Visible PC / virus leftovers
Player-visible:
1. "Deskline" naming (robot tier): "Deskline Robot", "Big Deskline Robot" (Inventory BYPC_Sac GrillePCs Case_7/Case_9, tower team list, hotbar), crate/core "Deskline Core" (Workspace.BYPC_BestPcEver.Ancre.Panneau.Frame.L4), "BEST ROLL - Big Deskline Core" (Workspace.BuildYourPC_Map.Plots.Plot_01.Hangar_01_Floor_00_Front_Beam.BYPC_BestRoll.Titre). Desk-line = PC product line wording.
2. Specialty "Reactor" etc are robot-themed - OK. Stand sign top-left "ROBOT BATTLES" OK.
Admin-only (BYPC_Admin panel, visible to owner/admin only):
3. BYPC_Admin.Carte.Corps.Contenu.Rangee_cash.Description "Multiplies the income per second of displayed PCs, server-wide."
4. ...Rangee_luck.Description "Multiplies the case and part luck of every player, server-wide."
5. ...Rangee_evenement.Description "overclock, rgb, cryo, quantum, prototype, glitched, golden, spooky or admin" (internal event ids; player UI shows Turbo/Neon/Short Circuit).
Internal ids (not player-visible, fine): outbreak family "rootkit", gear ids firewall_visor, hacker_hoodie, katana_exe, rgb_wristbands, cold_wallet_belt, zd_* (display names already reskinned, e.g. HackerHoodie = "Mechanic Vest"); GUI instance names GrillePCs, BYPC_*; event ids overclock/rgb/glitched; script comments "PC Battles".
No "virus", "malware", "CPU/GPU/RAM", "motherboard", "Windows" strings found in any PlayerGui/Workspace text.

## Other
- Welcome-back popup ("Welcome back! +5.6M$") blocks the screen on join; normal.
- Outbreak HUD card overlaps the top HUD buttons (MARKET/UP) while active (cosmetic, seen at 1243x619).
- Rebirth gauge tooltip "Rebirth 2: 1B$ / 1M$ Next: x2 Cash, x1.5 Luck" shows cost 1B$ in tooltip but panel says Cost 1M$ (possible inconsistency, unverified).

## Fix pass (place version 144)
1. Deskline -> Mechline: added DESKLINE = "Mechline" to RobotNames.MARQUES and Crates MARQUES_RENOMMEES (display only; ids unchanged). BestPcEver.TITRE already "BEST ROBOT EVER"; BEST ROLL sign has no PC wording.
2. AdminPanelView: "displayed PCs" -> "displayed robots", "case and part luck" -> "core and part luck".
3. Rebirth cost: tooltip (UpgradeTreePrestige.LigneFiche) and panel (PrestigeController) both print the server state's cout = Prestige.Cout(count, remise), the same value PrestigeService charges. Rebirth #2 (count 1) = 1M. No code mismatch found, 1B not reproducible (no 1B tier exists; tiers 100K, 1M, 50M, 15B). No change made.
4. rbxassetid://203785492 (and 5 other ids 117605308425794, 101459819670864, 137459642791053, 70970125277216, 85298044799498): not present in any script or instance property/attribute (full scan). Not from reskin data; likely loaded at runtime (avatar/catalog items). Not fixed.
5. Tower circle: pivot (-194.64, 13.72, 48.25), effective radius 7.5 x 2.84 = 21.3 studs (attribute Rayon=30 unused). Portal Fx_Portal (-194.63, 17.62, 58.81) is 10.6 studs from axis; standing in front (z 60-68) is 11.7-19.7 studs, inside. Position OK, not moved. Headless Play could not confirm opening (DonjonController.Ouvrir returned false, tweens not stepping), needs manual check.
Backups: ServerStorage.BYPC_RobotPilotBackup.*__preSmoke
