# Audio pass 2 (02.11.2026) - sound agent

Zone: `src/client/audio/**` + `SoundService.Game`. Nothing else touched, no commits.
All sounds are Creator Store, free for any experience: Pro Sound Effects (PSE), APM Music, Roblox official uploads. No brands, no random user uploads. stylua and selene on `src/client/audio`: 0/0/0. Play run: all new asset ids load (`IsLoaded`, `TimeLength > 0`), no `[Audio]` warnings in the console.
Earlier stage-1 table (bones, materials, car, combo, timing, UI keys): `docs/reports/audio-stage1.md`. This report adds only what is new.

## 1. New code
- `Catalog.luau`: 3 new SFX keys (`gate_shatter`, `water_jet`, `party_sting`), music table `hub`, `results`, `zone1..zone8` (the old `fall` key is gone).
- `Mixer.luau`: `setUserVolume(kind, 0..100)` (settings), `prefetchMusic(name)` (next zone is downloaded early), only hub/zone1/results are pre-warmed (8 long tracks would be heavy on phones), voice limit 16 on touch-only devices (24 elsewhere).
- `Director.luau`: music by zone with crossfade 1.8 s on `state.flight.zoneIndex`, Couch Rocket thrust (engine loop louder and higher while `ability_couch_rocket_start..hit/end`, 6 s safety).
- `StateSounds.luau` (new): UI and state sounds that nobody has to call by hand (see section 4).
- `init.luau`: handlers for every new id below.

## 2. Music (APM Music)
| Where | Track | asset id | vol |
|---|---|---|---|
| Lobby / garage / results screen | Game Lobby | 80257380636383 | 0.55 |
| Results jingle (4 s) | Mascot Party - Mnemonic1 | 9045119921 | 0.8 |
| Zone 1 Junkyard (also the ride on the cart) | Run For Your Life | 1842855160 | 0.7 |
| Zone 2 Forest | Sunny Sights | 1836352521 | 0.7 |
| Zone 3 Old Mine | Strange But True | 1839908728 | 0.7 |
| Zone 4 Crystal Caves | Magical Journey | 1839909401 | 0.7 |
| Zone 5 Lost City | Mysterious Traveler | 1843241677 | 0.7 |
| Zone 6 Ice Caves | Circadian (b 60) | 9043416517 | 0.75 |
| Zone 7 Magma | Race Machine | 9043277248 | 0.55 |
| Zone 8 Core | Kolos (b 60) | 9039798052 | 0.55 |
Intensity layering from stage 1 still works on every zone track: quieter on the ride (x0.6), x0.8..1.1 with body speed, x0.45 after the stop. Ducking on CRIT, gates, cutscene, big reveals. Tracks were picked from the APM descriptions, not by ear: Daniil should listen to zones 2-5 and 8 (see section 6).

## 3. Feedback id -> sound (new ids)
Keys come from `Catalog.Sounds`; asset ids of old keys are in audio-stage1.md.
| id | What plays | New assets |
|---|---|---|
| `gate_break` | glass shatter (x volume by strength) + whoosh + synth whomp + rising bell pair, music ducked 0.5 s | `gate_shatter`: PSE 9119913393 "Taillight Break 2", 9114592510 "Glass Breaks 7", 9114592567 "Glass Breaks 6" |
| `gate_block` | low "denied" buzz (`timing_miss` at 0.8 pitch) + thud + dull spring | none |
| `rare_pull` (server announcement) | quiet 3-bell chord, higher and louder with rarity, Rainbow adds a rising run, music ducked | none |
| `ability_ready` | pop + high bell | none |
| `ability_couch_rocket_start` | ignition zoom + whoosh + whomp, then engine thrust loop for the whole 3 s ride | none |
| `ability_couch_rocket_hit` | catapult: spring + whoosh + zoom + crash, thrust off | none |
| `ability_couch_rocket_end` | engine power-down, thrust off | none |
| `ability_second_chance_start` | wet squish + rubber grab + reversed whoosh | none |
| `ability_second_chance_hit` | fling: spring + slide whistle + whoosh | none |
| `ability_water_cannon_start` | water jet + whoosh | `water_jet`: PSE 9114438570 "Fire Hose Turned On Off 1", 9120604420 "Water Squirt Big Hose Squirts 4" |
| `ability_water_cannon_hit` | zoom + higher water jet | `water_jet` |
| `cs_prep` | reversed-whoosh build-up + low whomp, garage music ducked to 0.35 for 8 s | none |
| `cs_siren` | 4 alternating bell beeps (cartoon alarm) + soft buzz | none |
| `cs_tarp_pull` | whoosh + rubber/fabric flap | none |
| `cs_ladder_step` | metal knock + bell, note = major scale by step (Common..Mythic) | none |
| `cs_upgrade` | sting (pitch up with step) + zoom + whomp | none |
| `cs_launch` | zoom + whoosh x2 | none |
| `cs_impact` | boom + metal crash + punch, ducked 4 s | none |
| `cs_wall_break` | stone break x2 + stone layer + whomp | none |
| `cs_pillar` | magic transformation + reversed whoosh + sting by rarity | none |
| `cs_mutation` | Gold: 6 rising coin dings + register. Neon: high ring + electric swell. Rainbow: 10-note bell run + party sting | `party_sting`: APM 9043429563 "Funtime Festival (e)" |
| `cs_drive_out` | low zoom + rubber | none |
| `cs_reveal` / `case_reveal` | Common/Uncommon: sting + pop. Rare/Epic: sting + 3-note arpeggio. Legendary: + party sting + 4 notes + duck. Mythic/Exclusive/Secret: + the 6 s fanfare (`zone_unlock` asset), bigger duck | `party_sting` |
| `cs_confetti` | party sting + 3 pops | `party_sting` |
| `cs_skip` | quick whoosh, music restored | none |
| `cs_fast` | soft open + pop + whoosh (+ bell from Uncommon) | none |
| `case_open_world` | other players only (`own` skips): pop + sting, volume falls to zero at 140 studs from the camera | none |
| `purchase_success` | buy chime + pop + 4-bell arpeggio, short duck | none |
| `claim_reward` | pop + 3 bells + coin ding | none |
| `server_boost` | zoom + 4 bells + party sting | none |
| `notice_success` | soft confirm (`timing_good`) | none |

## 4. UI and state sounds (all automatic, `StateSounds.lua`)
- Every `GuiButton` in PlayerGui (existing and created later): click, hover (only if a mouse exists; 0.05 s cooldown). Buttons named `Dim` and `Close` are silent on click because the window sound covers them.
- Window open: a `Dim` button appears (WindowFrame root) -> `ui_open`. Window close: `Dim.Active` becomes false (start of the close animation) or it is destroyed -> `ui_close`. Windows already open at load are silent.
- Coins in Hub: spend -> `ui_buy` (0.3 s gap), income -> `coin_ding` (0.08 s gap, pitch by amount). In a run and in results the money has its own sounds (stage 1).
- Notices: `error` -> `ui_error`, `warn` -> softer `ui_error`, `success` -> `notice_success` (skipped for `cash_collected`, the register sound covers it, and right after a spend), `info` -> intentional silence.
- `lastGrant.source == "Purchase"` -> `purchase_success`, any other source (Daily, Gift, Group) -> `claim_reward`. `serverBoost` -> `server_boost`. Anything that already existed at load is not replayed.
- Settings: `settings.Music` -> group Music, `settings.SoundEffects` -> groups SFX, Voice, UI. Defaults 60 / 80 give the catalog volumes; 100 = 1.67x / 1.25x, 0 = mute. Verified in Play: Music 30, SoundEffects 40 -> groups 0.225 / 0.45 / 0.35.

## 5. Feedback ids in src and their status
Searched `Feedback.play` in all of `src/client`, including the dynamic `ability_<fx>_<phase>`. Every id has a sound except the explicit silences:
- Intentional silence: `ability_second_chance_end`, `ability_water_cannon_end` (the tail is covered by wind; a separate sound would only add noise). Both have empty handlers, so no warning is logged. Also notice kind `info`.
- The old warning `no sound for gate_break` is gone (`gate_break`, `gate_block`, `rare_pull` have sounds). Console in the last Play run: no `[Audio]` lines. An unknown id still logs one warning, by design.

## 6. For Daniil (by ear)
1. Zone music is chosen from APM titles/descriptions, not by listening. The ones I am least sure of: Sunny Sights (Forest), Mysterious Traveler (Lost City), Race Machine and Kolos (loud rock, set to 0.55). Replace by changing one `id` in `Catalog.Music`.
2. The Core fanfare is the 6 s `zone_unlock` track; if it is too long for Mythic reveals, tell me and I will use a shorter sting.
3. Library templates for the new keys were added in `SoundService.Game.Library` plus `SoundService.Game.MusicLibrary` (Edit mode). **Save the place (Ctrl+S)** or they are lost. Without them everything works from the Catalog. A template volume beats the Catalog one.
4. Not heard by ears, only verified by code and by what plays: my checks were `IsLoaded`, group volumes, which Sound objects are playing at the right volume.

## 7. Licences
Pro Sound Effects (ProSoundEffects) and APM Music (APMOfficial): libraries Roblox licenses for use in any experience. Other sounds: Roblox official account. No other authors.
