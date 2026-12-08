# Make a Robot - replacement sound candidates (not wired in)

Location in Studio: SoundService.ReviewSounds_Robot/<slot>/<A|B|C>. Each Sound has a "Note" attribute (source + why) and an "AssetId" attribute.
All 27 candidates loaded in this place (TimeLength > 0). Chosen by name, length and description only: the agent cannot hear audio, so the owner's ears decide.

How to preview in Studio (Edit mode): select a Sound in Explorer, then click the Play button in the Properties window header (or the Play button in the Sound's Properties panel). Stop with the same button. PlaybackSpeed is already set per slot (head 1.12, torso 0.95, legs 0.88, shoulders 1.05, others 1.0) so the snaps sound like a pitched set.

| slot | cand | asset id | name / creator | length (s) | note |
|---|---|---|---|---|---|
| RollTick | A (rec) | 119354387183704 | UI - Hover 1 / SodaBreadle | 0.08 | tiniest, least fatiguing |
| RollTick | B | 98962075258183 | Turning pages soft ui hover tick / Jahinzo | 0.12 | soft, paper-like |
| RollTick | C | 139800881181209 | ui-simple-button-hover / AmbientSorcery | 0.13 | simple hover tick |
| RevealPop | A (rec) | 138141619924726 | 182-S_bubble_pop / Funny1Varentain | 0.59 | clean bubble pop |
| RevealPop | B | 137273815815490 | bubble-pop-100784 / ConfigService | 0.67 | bubbly pop |
| RevealPop | C | 9126073001 | Synth Sparkle Tone High Pitch Bell Tone Ding / ProSoundEffects | 1.16 | sparkle chime, magical |
| Head | A (rec) | 114782931135220 | Smaltra UI click / Porevoz | 0.48 | clean UI click |
| Head | B | 111258886624386 | item_equipped_click / gdaget | 0.05 | very short equip click |
| Head | C | 12222140 | snap.wav / Roblox | 0.26 | official Roblox snap |
| Torso | A (rec) | 92828025705705 | Smaltra UI click / Porevoz Games | 0.48 | same kit as Head, different file |
| Torso | B | 18950762637 | Plastic Clicking SFX / t1m8u | 0.06 | soft plastic click |
| Torso | C | 103435476041174 | Old Roblox Retro Snap / im_underyourebed | 0.26 | retro snap |
| Arms | A (rec) | 121334193824795 | ui_click / ACMIRZA | 0.48 | UI click |
| Arms | B | 100422583227828 | GenericClick / Pho3nixWraith99 | 0.34 | generic click |
| Arms | C | 104851833818032 | button_press / KKYOO1 | 0.30 | soft button press |
| Legs | A (rec) | 108974590301607 | UIClick / AvidCoastREAL | 0.48 | UI click, played at 0.88 speed (lower) |
| Legs | B | 111442878887237 | Steam Keyboard Click Sound / dewu4gamekings | 0.58 | keyboard-style click |
| Legs | C | 97888860091477 | Ztudio klickv82sddsa / GZtudio | 0.49 | click |
| Shoulders | A (rec) | 10066931761 | RBLX UI Hover 01 / Roblox | 0.20 | official soft UI tick |
| Shoulders | B | 10066942189 | RBLX UI Hover 03 / Roblox | 0.17 | official soft UI tick |
| Shoulders | C | 139295675611093 | ui_hover / Arkorovex13 | 0.21 | soft hover blip |
| Reactor | A (rec) | 18613451236 | Power-Up Mushroom Sound / pinearoll | 1.01 | cartoony power-up chirp |
| Reactor | B | 114672007947933 | Power up sound / EVO_DEVB | 1.24 | power-up tail |
| Reactor | C | 9126073001 | Synth Sparkle Tone High Pitch Bell / ProSoundEffects | 1.16 | sparkly chime tail |
| Wings | A (rec) | 75958858190902 | Joy_Whoosh / DatOneNinjaRick | 0.40 | light whoosh |
| Wings | B | 127438224839678 | zapsplat cartoon whoosh whip away / PapaGame1990 | 0.33 | cartoon whoosh |
| Wings | C | 137081214744553 | whoosh / kallimarii | 0.79 | longer whoosh |

Recommended picks: the A candidate in every slot (marked rec). Caveats: many Creator Store files are user uploads of unknown quality (possible leading silence, loudness); the Smaltra clicks (0.48 s) may have a tail, so trim with TimePosition/ a short Stop if needed. Search for "whoosh/pop" with the duration filter returned nothing, so lengths were checked after loading.
