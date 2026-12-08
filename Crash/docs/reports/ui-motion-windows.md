# UI: premium motion + Case Shop declutter + Shop / x2 Cash / Daily / Rewards / Settings

Date: 2026-11-01. UI agent. No commits, no uploads, Experience Settings not touched. Only `src/client/ui/**` was edited; screenshots and the reference sheet were added under `docs/`.
- Motion spec: `docs/reports/ui-motion-spec.md`.
- Reference sheet: `docs/references/ui_motion_refs.jpg`.

## Screenshots (`docs/reports/screens/ui-motion-windows/`)
These are Edit-mode previews (about 1073×641, a scaled 16:9 view) with demo data. The catalogue is shown as "configured", so prices show; in the live game every buy button says SOON until the product ids are set.
1. `01_shop.jpg`: Shop, Featured tab.
   - Golden Trophy hero: live 3D case, mutation odds, LUCKY bar, and x1/x3/x10 at 99/249/799.
   - Starter Pack (49) with a live 48 h timer.
   - 2x Cash pass (299) and the x2 Cash 15 min boost (3 R$).
2. `02_daily.jpg`: Daily 7-day streak.
   - Days 1–2 are claimed and day 3 is ready (gold ring, lifted).
   - Day 7 is the wide Golden Trophy tile.
   - Main action: CLAIM DAY 3 (heartbeat + shine).
3. `03_case_shop_declutter.jpg`: Case Shop after the declutter. The Garage Vault card is in hover, showing its odds panel.
4. `04_shop_open_strip.jpg`: the animation proof, 4 frames of the Shop opening (t = 0.07 / 0.17 / 0.27 / 0.9 s), captured with `Motion.freezeAt`.

The container copy of all of these, plus Rewards and Settings, is in the scratchpad (`ui_motion_windows/`).

## 1. Motion (Daniil: "looks cheap")
What was wrong and the rules are in the spec. Changed everywhere:
- **New `v2/Motion.luau`:**
  - keyframed tweens with named curves;
  - `usePress` (hover lift + shadow, squash 0.9, jelly release);
  - `useAppear` (staggered pop);
  - `ClosingContext` for exit animations;
  - camera blur behind windows;
  - idle helpers: shine (fast sweep, then rest), heartbeat, wiggle, hop, spin, twinkle.
- **`useSpring` is now a shim over these tweens.** Index, RarePull banner, depth bar and case reveal keep their code but no longer use free springs.
- **HUD menu buttons:**
  - the constant bob on all 8 icons is gone;
  - hover = lift 3, scale 1.06, icon tilt, gold rim, deeper contact shadow;
  - press = squash + drop + jelly;
  - badged buttons wiggle every 4.2 s, and their badges hop and pop in.
- **x2 offer:** a heartbeat synced with a fast shine sweep (it was a linear crawl); press jelly; a live countdown when the boost is active; the price comes from the catalogue (3 R$).
- **Top bar:**
  - the number counts over 0.6 s (outQuart);
  - the pill punches 1.16 → 0.98 → 1;
  - a "+$X" pops and rises under the cash pill;
  - the "+" has press motion and opens the Shop on the Cash tab.
- **Windows (`WindowFrame`):**
  - open: dim + blur, the window rises 28 units, scale 0.62 → 1.035 → 1;
  - the title icon pops and spins in, and the title stamps in;
  - children stagger in from 0.1 s;
  - close: wind-up + ease-in shrink, through the new `AppV2.WindowPresence`;
  - the close X has press motion;
  - sparkles twinkle instead of pulsing.
- **Case Shop cards:**
  - staggered pop with a −6° landing;
  - hover = 1.05 + tilt + brighter rays + faster spin (outBackSoft);
  - the model no longer bobs;
  - the lock wiggles;
  - the focus ring uses a heartbeat.
- **LUCKY bar:** the fill grows to its new value; "ready" = heartbeat.
- **Need-a-ride:** the padlock slams in, then rattles; GET has heartbeat + shine.
- **Rebirth, reveal and banners:** same treatment. Reveal tags (UPGRADE! / NEW! / LUCKY!) now stamp in.
- **Cash register sign:** "+$X" rises over 0.9 s, and the sign punches.
- **Index:** through the shim (tab press / select).

## 2. Fixes
- **Case Shop declutter:**
  - the odds chip column is gone from the card face, so the case model is centred and nothing covers it;
  - the odds open as a panel on hover (PC) or a tap on the card (touch);
  - the Golden Trophy card keeps its odds visible (paid random item);
  - the rarity tag and the LUCKY pill have measured widths with a clear gap;
  - LUCKY is hidden on rebirth-locked cards;
  - the case now stands on the name line (the dark band starts below the name).
- **Bones pill:** shows `state.bonesTotal`.
- **Need-a-ride:**
  - full screen only when `result.firstBlockAtGate == true`;
  - otherwise a compact bottom strip (padlock, NEED A/AN <RARITY> RIDE!, depth + cash, GET, AGAIN);
  - the strip slides up and out.
- **Previews:**
  - New `v2/Models.luau`. In Play it uses the coder's `client/state/Previews` (async, from `useEffect`); Edit preview falls back to `ServerStorage`.
  - `CaseModelView` (Case Shop, Shop hero) and `VehicleView` (Index, reveal) use it.
  - `_CaseLineup` / `_VehicleRoster` are no longer used by the UI.

## 3. New windows (on the coder's real state, coder-monetization.md §4)
- **Shop.** 5 tabs: Featured / Passes / Cash / Boosts / Style.
  - Items come from `state.shopCatalog`, enabled items only.
  - Name, text and price come from the catalogue. The short card lines, icons and colours come from `v2/Catalog`.
  - Ownership, timers, cash amounts and pack windows come from `state.shop`.
  - Buying calls `actions.buy(key)`. Owned passes show OWNED.
  - Cosmetics show EQUIP / EQUIPPED (`equipCosmetic`). The Style tab is empty for now, because all cosmetics are disabled until their VFX exist; it shows "NEW STYLES COMING SOON!".
  - **Items with `configured = false` show a disabled SOON button.** Pressing it still calls `buy`, and the server answers `notice.product_not_configured`, which now has text.
- **x2 Cash popup** (HUD button). A compact panel on the right, with a status line ("ACTIVE 12:41" / "x4 WITH YOUR PASS!" / "DOUBLE ALL CASH!").
  - Rows: 15 MIN 3 R$ (main) and FOREVER 2x Cash pass 299 (OWNED when owned).
  - The 60 MIN row is hidden because it is disabled in the config.
- **Daily** (`state.daily`).
  - Tiles show exactly what `days[i]` gives. Day 7 of the first cycle is the Golden Trophy.
  - CLAIM calls `claimDaily()`; claiming plays a burst, an icon reveal and a CLAIMED stamp with a shake.
  - When nothing is claimable: the countdown to `nextResetAt`.
  - HUD badge "!" when claimable.
- **Rewards.**
  - Tabs: GIFTS / QUESTS (SOON).
  - 8 gift tiles. Live time = `seconds + (now − at)`. Each tile shows a timer, a CLAIM button (`claimGift(i)`) or CLAIMED.
  - Group strip: `claimGroup()`. It shows a disabled SOON button while `groupId == 0`.
  - HUD badge = number of ready gifts.
- **Settings.** The 13 coder keys.
  - Sliders: Music, SoundEffects.
  - Segments: CameraShake (Auto/Off/Low/Full), LowGraphics (Auto/On/Off), UIScale (80–120), ServerAnnouncements (All/Mine/Off), Language (Auto/EN/RU).
  - Toggles: the 5 booleans.
  - Restore calls `restorePurchases()`. Changes call `setSetting`.
  - The UI applies UIScale to itself.
- **"YOU GOT!" popup** (`state.lastGrant`). Reward tiles pop with a burst, holds 2.6 s.
- **Server boost banner** (`state.serverBoost`): "<NAME> GAVE EVERYONE x2 CASH!" ribbon with a shine.
- **COMING SOON is removed** for Shop, Daily, Rewards, Settings and x2 Cash. `SoonToast` is unused now; the file is still there.
- **Strings:** English and Russian text for all the new `notice.*` keys.

## Checks
- `stylua` passes. `selene src/client/ui` shows only the 2 known dev-only errors (`_G` in DevImageLoader, `Content`). `rojo build` passes.
- **Edit preview:** HUD, Shop, x2 popup, Daily, Rewards, Settings and Case Shop. Layout fits at 16:9.
- **Play run 1** (real state; painted images are blank because they are not uploaded yet):
  - DAILY opened with the "!" badge;
  - CLAIM DAY 1 worked: the server gave $360, the tile was stamped CLAIMED, the YOU GOT popup and the notice showed, and the top bar ticked to $360;
  - the backdrop closed the window;
  - SHOP opened with the real catalogue: every button showed SOON (ids are 0), the Starter Pack timer was live, and the Golden Trophy 3D model came from CasePreviews;
  - no script errors from the UI.
- **Not tested live:**
  - the compact Need-a-ride strip in a real blocked run;
  - the server boost banner;
  - 4:3 and 21:9 for the new windows. They use the same WindowFrame fit rule as the Case Shop.

## Needs from the coder
1. **Golden Trophy price in `state.caseShop`.** The Case Shop still shows the old 199 from `Balance` (robuxPrice); §29 says 99. The Shop hero uses the catalogue's 99/249/799.
2. **Product / pass ids** in `Monetization` (all 0 now, so every button shows SOON), and `Group.GroupId`.
3. **Open Now** (`openNow(slot)`, credits, VIP free open) is not in any V2 screen yet. It belongs to the garage case card (prototype Garage). Tell me if the UI should build it next.
4. **Optional:** a `shop.boostMult`-based HUD label ("x4") once the rule is final. The popup already says "x4 WITH YOUR PASS!" when the pass is owned.

## Questions for Daniil
1. **Case Shop odds:** they now open on hover / tap, so the card is clean. Is that OK, or do you want them always visible?
2. **Shop Featured row:** after the pack it shows the 2x Cash pass and the x2 15 min boost (VIP and Cash XL fill in when there is no pack). Is this the right set?
3. **Painted icons:** passes, boosts and gifts reuse the existing icons with big outlined labels (VIP, x3, +2, 15m). Should we order dedicated painted icons? Needed: VIP crown, Auto Collect, Fast Unpack, Garage Wing, Offline moon, server boost, one per cosmetic category, and a gift box per tier.
4. **Cosmetics** are all disabled in the config, so the Style tab shows "coming soon". Hide the tab until the VFX exist?

## Workflow notes
- Rojo was connected the whole time. Studio sources were checked against the files.
- The preview was unmounted and the blur effect removed before Play.
- `ReplicatedStorage.UIStyleV2` is still true.
- **Daniil: Ctrl+S in Studio** if anything shows as unsaved.
