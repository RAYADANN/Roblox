# Asset access audit — group place "Make a Robot"

Date: 2026-11-30. Place 115601608637590, universe 10779963712, owner group J-inx Games (435795083).

## Method
- Edit-mode scan of every content property (MeshPart/SpecialMesh mesh+texture, SurfaceAppearance maps, Decal/Texture, all Gui images, Sound, Animation, Sky, Particle/Beam/Trail, MaterialVariant) in Workspace, ReplicatedStorage, ServerStorage, StarterGui, StarterPlayer, Lighting, SoundService, ReplicatedFirst, MaterialService. Also every `rbxassetid://` and every 9-15 digit number in script sources.
- Result: **11,909 unique ids**: 10,855 meshes, 411 images, 44 sounds, 27 animations, 533 numbers found only in scripts. Most script numbers are not assets: prices, values, product ids.
- A Play test (client and server): the client preloaded every live mesh, sound, animation and SurfaceAppearance instance. ServerStorage templates were cloned in for the test only, backups excluded. Images and script numbers were preloaded as content strings. The final state was read with `ContentProvider:GetAssetFetchStatus`, and the reasons came from the client and server Output (LogService).
- Creators were checked with `MarketplaceService:GetProductInfo`.

## Result
- Success: **11,694** of the 11,870 ids that were probed.
- Real permission failures in LIVE content: **28 meshes**, all "User is not authorized / experience doesn't have access permission".
- Permission failures only in BACKUP folders (harmless): 13 sounds.
- Other failures are not real problems. They are probe artefacts or numbers that are not assets:
  - "Asset type does not match" and "not trusted for this place": a non-image id was probed as an image. These ids load fine as meshes or sounds (rechecked server-side with CreateMeshPartAsync and Sound preload).
  - 45 "not found": mostly round numbers such as 43900000000 from game data (prices and values). 11 real-looking ids come from `Shared.Data.Climat`. They are probably not asset ids either (sky/settings numbers). Check if a weather preset looks wrong.
  - 3 "not approved": 1188813450 and 3259949381 are `value =` numbers in `Shared.Data.Items`; 3235211913 is in DevCommandService (a user id). None of them are assets.
  - 1 archived: 13980004222, a particle texture in `ServerStorage.BYPC_Retire` (retired, not used).
- Images uploaded by the personal account (user 7814861363) **load fine** in the group universe. Images are not permission-gated. This covers the HUD icons 76468592338547, 95968820723212, 136866368972246, 119119577289773 and 89447141071175, and the trait/bay icons 82034040545723, 109124651398904 and 140073815827705. All of them are Success, creator User/7814861363.
- Most personal-account meshes (for example RobotModels legs, gpu_bunny, gpu_shark, gpu_kraken) also load fine. Only the 28 below have no access yet.
- The 44 sounds in live content load, including the PSE/APM library SFX. The new music 1840383905 ("Happy Shoppers", APMOfficial) is public.
- Animations: all 27 are Roblox default Animate ids inside a retired rig. No problem.

## Failing assets (live)
| id | type | where (ReplicatedStorage.RobotModels…) | creator | fix |
|---|---|---|---|---|
| 92723444614728 | Mesh | cpu.cpu_unicorn.cpu_unicorn_Glow | User 7814861363 (personal) | grant to universe |
| 90710032385677 | Mesh | cooling.cooling_unicorn…WingL_Paint4_Body | User 7814861363 | grant |
| 100523612563104 | Mesh | cooling.cooling_unicorn…WingL_Paint3_Body | User 7814861363 | grant |
| 138069187284323 | Mesh | gpu.gpu_volt.gpu_volt_LegL_Dark | User 7814861363 | grant |
| 111755746379070 | Mesh | gpu.gpu_volt.gpu_volt_LegR_Dark | User 7814861363 | grant |
| 75126831477396 | Mesh | ram.ram_magma…ArmL_Paint4_Body | User 7814861363 | grant |
| 72571750851578 | Mesh | cpu.cpu_twister…Paint2_Body | User 7814861363 | grant |
| 129920641877781 | Mesh | cpu.cpu_twister…Eyes | User 7814861363 | grant |
| 98061235563699 | Mesh | motherboard.motherboard_twister…Dark | User 7814861363 | grant |
| 121786121756422 | Mesh | cooling.cooling_twister…WingR_Body | User 7814861363 | grant |
| 76891831055329 | Mesh | storage.storage_twister…PadR_Glow | User 7814861363 | grant |
| 112699562854100 | Mesh | ram.ram_twister…ArmL_Paint3_Body | User 7814861363 | grant |
| 76162506874885 | Mesh | storage.storage_volt…PadL_Dark | User 7814861363 | grant |
| 116779617155264 | Mesh | storage.storage_volt…PadR_Paint4_Body | User 7814861363 | grant |
| 129388360035720 | Mesh | psu.psu_volt…Glow | User 7814861363 | grant |
| 124769759782445 | Mesh | storage.storage_cocoa…PadR_Glow | User 7814861363 | grant |
| 82988372708630 | Mesh | case.case_kaboom…Paint3_Body | User 7814861363 | grant |
| 107191846103408 | Mesh | gpu.gpu_vinyl…LegL_Dark | User 7814861363 | grant |
| 82850413566251 | Mesh | gpu.gpu_vinyl…LegR_Dark | User 7814861363 | grant |
| 88597833620854 | Mesh | cpu.cpu_vinyl…Paint3_Body | User 7814861363 | grant |
| 126661841005305 | Mesh | ram.ram_wasd…ArmL_Paint3_Body | User 7814861363 | grant |
| 77639008909535 | Mesh | ram.ram_wasd…ArmR_Body | User 7814861363 | grant |
| 134751246372359 | Mesh | gpu.gpu_wasd…LegR_Body | User 7814861363 | grant |
| 73929149905852 | Mesh | case.case_wasd…Dark | User 7814861363 | grant |
| 86132337011299 | Mesh | cooling.cooling_wasd…WingR_Glow | User 7814861363 | grant |
| 90016484158943 | Mesh | storage.storage_wasd…PadL_Body | User 7814861363 | grant |
| 102196848516510 | Mesh | cooling.cooling_jumbo…WingL_Body | User 7814861363 | grant |
| 94494007570517 | Mesh | gpu.gpu_kunai…LegR_Paint3_Body | User 7814861363 | grant |

Affected robots: unicorn, volt, magma, twister, cocoa, kaboom, vinyl, wasd, jumbo, kunai. One or a few parts of each are invisible or have no collision.

Backup-only (no fix needed): sounds 138028453418542, 110008618900831, 139256414109313, 70924823952391, 89065406079120, 102736031177952, 84513934245239, 128594149015980, 75640169163391, 108615090948117, 128244894987994, 100943348350217, 104175914310952. They are the old keyboard and wall SFX in `ServerStorage.BYPC_RobotPilotBackup`. They still show "not authorized" in the server Output at every Play. You can delete those backups to stop the warnings.

## Fix proposal (fastest first)
1. **Studio Output "Click to share access" (≈1 min).** In Studio, open this group place logged in as the personal account (7814861363) and press Play. Output prints "The experience doesn't have access permission to use asset id … Click to share access". Click it: Studio offers to grant the experience access to all listed assets in one dialog. The account owns all 28 meshes, so this works.
2. Alternative: Creator Hub → Creations → Development Items → Meshes → each id → Permissions → add experience 10779963712. This is per asset and slow for 28.
3. Long-term: upload new meshes as the group (Asset Manager "upload as group", or the Open Cloud key of group 435795083). Then every group experience can use them without grants.
4. No action is needed for images, sounds, animations or icons.

## Caveats
- Probing content strings as images gives false "type mismatch / not trusted" results for meshes and sounds. Those ids were rechecked with real instances and all loaded.
- Only content reachable in the Edit DataModel was scanned. Ids built at runtime from strings or concatenation were not.
