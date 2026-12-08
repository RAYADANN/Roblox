# Asset permission audit — Make a Robot (2026-11-27)

Source: Studio output of owner's playtest (server + client) + `ContentProvider:GetAssetFetchStatus` scan of the client datamodel
(74k instances, 3068 assets loaded OK, 15 failed). Error text: "User is not authorized to access Asset" /
"The experience doesn't have access permission to use asset id ..." / "Failed to load sound ...".
All failing ids are **audio**. Probable cause: they belong to the original Roll A PC seller's account/group and were never
shared with this universe (10778848095). Nothing was changed.

| id | type | where used | what for in game | suggested action |
|---|---|---|---|---|
| 124329811110826 | Sound | `ReplicatedStorage.Shared.Data.CrateRoll` L146 `SON_ROULEMENT` (Sound created by script) | Tick of the core-roll reel, replayed on every silhouette during a roll (very frequent, spams output) | Highest priority. Ask seller to share, or replace with own/licensed tick SFX |
| 101604039405193 | Sound | `CrateRoll` L150 `SON_REVELATION`; instances `Workspace...Plot_xx...RollSlot_xx.CrateRevealPop` | "Pop" when a rolled core is revealed on the pad | High. Replace / get access |
| 100943348350217 | Sound | `SoundService.SFX.Keyboard.CherryBlue` | Mechanical switch click: RAM/arms slot in assembly (`Data.Assembly.SON_PAR_CATEGORIE`), fallback click in `Effects.AssemblyPresentation`, Fuse machine click (`FuseMachineController`) | Replace (assembly click set) |
| 110008618900831 | Sound | `SoundService.SFX.Keyboard.CherryBrown` | Assembly click for CPU/head slot | Replace |
| 104175914310952 | Sound | `SoundService.SFX.Keyboard.Topre` | Assembly click for motherboard/torso slot | Replace |
| 128594149015980 | Sound | `SoundService.SFX.Keyboard.Creamy` | Assembly click for storage/shoulders slot | Replace |
| 70924823952391 | Sound | `SoundService.SFX.Keyboard.BlackInk` | Assembly click for PSU/reactor slot | Replace |
| 138028453418542 | Sound | `SoundService.SFX.Keyboard.BoxNavy` | Assembly click for GPU/legs slot | Replace |
| 139256414109313 | Sound | `SoundService.SFX.Keyboard.Panda` | Assembly click for cooling/wings slot | Replace |
| 84513934245239 | Sound | `SoundService.SFX.Keyboard.CherryBlack` | Spare switch of the Keyboard group: not in the slot map, no client script names it (may be picked from the folder at random, e.g. UI clicks) | Replace or delete if unused |
| 89065406079120 | Sound | `SoundService.SFX.Keyboard.RedInk` | Spare switch of the Keyboard group (same as above) | Replace or delete if unused |
| 102736031177952 | Sound | `SoundService.SFX.Keyboard.BlueAlps` | Spare switch of the Keyboard group (same as above) | Replace or delete if unused |
| 75640169163391 | Sound | `SoundService.SFX.Keyboard.Alpaca` | Spare switch of the Keyboard group (same as above) | Replace or delete if unused |
| 108615090948117 | Sound | `SoundService.SFX.Keyboard.Turquoise` | Spare switch of the Keyboard group (same as above) | Replace or delete if unused |
| 128244894987994 | Sound | `SoundService.SFX.Proximity.WallMoving` | Ambient "wall moving" place sound (Proximity group, volume 0.07) | Low. Replace or delete |

Not a permission problem (ignore): `rbxthumb://type=AvatarHeadShot...` in Battles League avatar — thumbnail fetch failure for a test user.

Summary: 15 failing assets, all Sound. Top offenders by log spam: 124329811110826 (roll tick) and 101604039405193 (reveal pop),
then the 12 `SFX.Keyboard` switch clicks (whole assembly click set is unauthorized), then `WallMoving`.
Simplest fix: one replacement pack of ~10 own SFX (roll tick, reveal pop, 7 slot clicks, 1 ambient) — sound design is robots,
so "servo/clank" clicks would fit better than keyboard switches anyway.
