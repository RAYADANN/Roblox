# Coder: monetization and rewards (server side)

Sources: `docs/monetization-v1.md`, with the overrides in contracts §29. No commits. No real products were created and nothing was published: every id is `0` (placeholder).

## 1. What was built
1. **Config** `src/shared/config/Monetization.luau` (the only place for ids, prices and effects):
   - 6 game passes, 17 developer products and 26 cosmetics. Each has an `id` (0 = not created yet), price, name, description, `enabled`, `tab` and `order`.
   - Pass effects (`PassEffects`), boost multipliers, N mapping (`NextGateCase`), Daily (7 days), Playtime Gifts (8), Group, and Settings (12 keys plus the Restore button).
   - Cash packs are fractions of N: S 0.3 / M 1 / L 2.2 / XL 4.8.
2. **Purchases** (`src/server/monet/MarketService.luau`):
   - `ProcessReceipt` uses a purchase ledger stored in the profile (`shop.ledger`, last 100 PurchaseIds).
     - Already in the ledger: nothing is granted.
     - New: the grant runs without yielding and the id goes into the ledger in the same step.
     - `PurchaseGranted` is returned only after the save containing that id reaches the DataStore (ProfileStore `OnAfterSave` / `LastSavedData`, waits up to 60 s). Otherwise it returns `NotProcessedYet`, so Roblox retries and the ledger blocks a second grant.
     - If the player has left, or the profile is still loading (waits up to 15 s), it returns `NotProcessedYet`.
   - Game passes:
     - `UserOwnsGamePassAsync` is checked on join (3 retries). The result is cached in the profile, and a cache entry is never removed because of an API error.
     - `PromptGamePassPurchaseFinished` is handled.
     - "Restore Purchases" re-checks every pass.
   - Purchase prompts are opened by the server after it validates the request: disabled, already owned, pack window closed, or id = 0 (`notice.product_not_configured`).
3. **Grants** (`Grants.luau`). The cash register is always settled before any multiplier changes.
   - **Golden Trophy ×1/×3/×10** goes into the normal case flow (slot, then queue, then inventory).
   - **Open Now** (`OpenNow5/15/45/90` = 9/19/39/69 R$) is priced by the time left on the case. The order of checks is:
     1. VIP free open (once per UTC day, up to 15 min left).
     2. A saved credit.
     3. Purchase. The purchase applies to the slot the player tapped. If that case can no longer use it, it applies to the case with the most time left that fits. If no case fits, it is stored as a credit.
   - **x2 Cash 15 min (3 R$)**: time stacks. It only ticks while the player is online: on leave it is saved as `x2Remaining`, on join it resumes. Offline it does not burn.
   - **Server x2 (99 R$)**: applies to the whole server and its time stacks. It triggers the `ServerBoost` announcement and sets the workspace attribute `ServerX2EndsAt` (for the golden sky). It is not saved: a new server starts without it.
   - **Cash packs** pay a fraction of N, where N is the price of the next gate's case (Toolbox 1,200 → Vault 6,000 → Nitro 35,000 → Crystal Core 200,000 → Dragon Egg 1.5M).
   - **Starter Pack (49)**: once per player, visible for 48 h after first join. Gives a Toolbox opened instantly, x2 30 min, 1N cash and Rookie Trail.
   - **Pro Pack (149)**: once per player, visible for 72 h after Rebirth 1. Gives a Golden Trophy, x2 60 min, 2N cash and Pro Crash.
   - **VIP**: +15% to all cash, player attribute `VIP` (golden `[VIP]` chat tag is done in `src/client/fx/ChatTags.luau`), and 1 free Open Now per day.
   - **Auto Collect**: the register empties itself every 10 s with no toast.
   - **3x Faster Unpack**: case timers ×1/3, including cases already running.
   - **+2 Garage Slots**: total slots go from 12 to 14 (see §4 for slots).
   - **2x Offline**: offline income 50% instead of 25%, cap 12 h instead of 8.
   - **Cosmetics**: ownership plus the equipped id per category. They are written to player attributes `EquippedTrail` / `EquippedCrashFx` / `EquippedSkin` / `EquippedGateFx` for VFX. Bundles grant their items.
4. **Multipliers** (§29, everything multiplies): pass 2x (×2) × VIP (×1.15) × personal x2 × server x2, maximum ×9.2, then also × rebirth × Index.
   - **Runs**: the multiplier is fixed at run start (`SessionStore.runMult`).
   - **Garage**: the register integrates income over time (`MonetLogic.integrateTemp`), so a boost ending between two settles is counted exactly. A server loop syncs the client at the moment a boost ends.
   - **Offline**: uses the permanent multipliers only (pass 2x, VIP). Temporary x2 boosts do not apply.
5. **Rewards** (`RewardsService.luau`):
   - **Daily**: UTC day; a missed day resets the streak to day 1. Rewards in fractions of N:
     - Day 1: 0.3N
     - Day 2: x2 15 min
     - Day 3: 0.6N
     - Day 4: a case of the player's own top rarity. Never Golden Trophy, and never a case still locked by rebirth.
     - Day 5: 1N + an Open Now credit (≤15 min)
     - Day 6: x2 30 min + Daily Spark (first cycle only)
     - Day 7: Golden Trophy in the first cycle only; later cycles give 2N + x2 60 min.
   - **Playtime Gifts**: 8 gifts at 3/6/10/15/20/30/45/60 min, each claimed by the player. Rewards in the config are a coder [Proposal].
   - **Group**: fresh membership check through `GroupService:GetGroupsAsync`. Reward is x2 30 min + Crew Trail, once per player. `GroupId = 0` → `notice.group_not_configured`.
   - **Settings**: 12 keys, validated by the server (range, step, allowed values) and stored as overrides only.
6. **Hooks into existing systems**:
   - `buyCase("GoldenTrophy")` opens the GoldenTrophy1 purchase prompt.
   - `skipCaseRobux(slot)` now runs Open Now.
   - Rebirth 1 starts the Pro Pack window.
   - Golden Trophy price in `Balance` changed from 199 to 99.

## 2. Files
New:
- `src/shared/config/Monetization.luau`
- `src/shared/logic/MonetLogic.luau`, `src/shared/logic/RewardsLogic.luau`
- `src/server/monet/{BoostState,ShopSync,Grants,MarketService,RewardsService,MonetService}.luau`
- `src/client/state/{MonetState,MonetBridge}.luau`, `src/client/fx/ChatTags.luau`
- `tests/Monet.test.luau`, `tests/Rewards.test.luau`

Changed:
- `net.zap` (+ generated `NetServer`/`NetClient`)
- `Balance.luau` (`Garage.TotalSlots = 14`, VipMult no longer used, GoldenTrophy robuxPrice 99)
- `GarageLogic.luau` (`isOpen`, `lastOpen`, `bonusSlots`), `ProgressLogic.offlineEarnings` (rate/max params)
- `PlayerData.luau` (`shop`, `bonusSlots`, 14 slots; old saves get these with no version bump), `DataService.profile`, `SessionStore.luau` (multipliers, income integral, slots view)
- `GarageService` (`unpackFor(data)`, quiet `addCase`, open-slot checks), `GarageDisplay` (14 slots, a missing Slot_13/14 part is skipped), `ProgressService` (offline params, quiet collect, rebirth1At)
- `EconomyRouter`, `RunManager` (runMult), `init.server.luau`, `DevHooks` (`"shop"`)
- `ClientStore`, `StateBridge`, `ClientActions`, `boot.client.luau`, `tests/Progress.test.luau` (VIP moved to Monetization)

## 3. Checks
- **lune 90/90.** New tests cover:
  - Ledger idempotency (5 calls with the same id → 1 grant) and the FIFO cap.
  - Boost stacking; x2 freezes offline and resumes on join.
  - Multiplier product ×9.2; exact register integral when a boost ends mid-interval.
  - N per zone; XL pack is smaller than the case two gates ahead; Open Now tiers and credits; own-rarity case.
  - Pack windows; repair of broken saves; +2 slots open only slots 13–14.
  - Daily: 7 days, once per UTC day, reset after a miss, Golden Trophy only in the first cycle, cash per cycle < XL.
  - Gifts: count only online time, new UTC day resets, per-session mode.
  - Settings validation.
- selene: 0 errors in my files. luau-lsp: 0 errors in my files. stylua and `rojo build`: ok.
- **Studio, 1 Play run.** Purchases were simulated through `DbgHooks "shop" → devGrant`, which uses the same `grantReceipt` path as ProcessReceipt. Studio's real test-purchase prompt is impossible while ids are 0.
  - CashPackM with PurchaseId T1, sent twice: coins 0 → 1,200 → 1,200 (log: "уже выдана — повтор пропущен").
  - 2× x2 15 min: 1,800 s remaining.
  - +2 Slots: slots 13–14 opened; StateSync showed 7–12 as `Empty` + `locked`, `maxSlots` 14.
  - Golden Trophy ×3: 3 cases in the garage.
  - Daily: day 1 = +360 (0.3 × 1,200); a second claim the same day was refused.
  - Gift 1 refused before 3 min.
  - Setting Music = 33 saved; the unknown key "Hack" was rejected.
  - Server x2 is active and income shows ×4: 2 $/s × Index 1.02 × 4 = 8.16.
  - The client received ShopSync: boostMult 4, cash packs 360 / 1,200 / 2,640 / 5,760, StarterPack window 48 h, ProPack 0, 8 gifts.
  - No errors or warnings from my code. ProfileStore in Studio without DataStore access confirms saves through its mock.
- **Not checked**:
  - A real Roblox purchase prompt (needs ids).
  - Real `UserOwnsGamePassAsync`.
  - The group check (needs a GroupId).
- Note: on my first stylua run I formatted all of `src/`, which includes `src/client/ui`. That is formatting only. Later runs covered only my folders.

## 4. State contract for the UI agent

### ClientStore (`src/client/state/ClientStore.luau`, types in `MonetState.luau`)
| Field | Content |
|---|---|
| `shopCatalog: {CatalogItem}` | Static, sorted by tab then order. Each item: `key, kind ("pass"/"product"/"cosmetic"), name, description, robux, tab (Featured/Passes/Cash/Boosts/Cosmetics/Hidden), enabled, configured, order, badge?, once, category?, source?, contents?`. Show only `enabled`. |
| `shop.loaded` | false until the first ShopSync |
| `shop.passes[key]` | owned passes (Pass2xCash, PassVIP, PassFastUnpack, PassGarageWing, PassAutoCollect, PassDoubleOffline) |
| `shop.cosmetics[id]`, `shop.equipped[category]` | ownership; equipped per category: Trail / CrashFx / Skin / GateFx (`""` = none) |
| `shop.x2EndsAt`, `shop.serverX2EndsAt`, `shop.serverX2By` | boost end times in server time (`workspace:GetServerTimeNow()`); 0 = none |
| `shop.permanentMult`, `shop.boostMult` | permanent = pass × VIP; boostMult = everything right now. The HUD can show "x4". |
| `shop.nextGateCase`, `shop.nextGateCash` | N |
| `shop.cashPacks[key]` | money amount for this player (CashPackS…XL) |
| `shop.packs[key]` | StarterPack / ProPack: end of the window (0 = do not show) |
| `shop.openNowCredits["5"/"15"/"45"/"90"]`, `shop.vipFreeOpenNow` | Open Now credits; VIP free open available today |
| `daily` | `{ day 1..7, streak, claimable, firstCycle, nextResetAt, days = {{RewardView}} ×7 }` |
| `gifts` | `{ seconds, at, resetAt, claimed {bool ×8}, list {{minutes, reward}} }`. Live time = `seconds + (GetServerTimeNow() − at)`. |
| `group` | `{ groupId, claimed, rewards }` |
| `settings[key]` | Music, SoundEffects (0–100); CameraShake (Auto/Off/Low/Full); LowGraphics (Auto/On/Off); HideOtherBodies, HideOthersEffects, SkipCaseCutscene, SlowMoOnGateSmash, DamageNumbers (bool); UIScale (80–120, step 10); ServerAnnouncements (All/MineOnly/Off); Language (Auto/English/Russian) |
| `lastGrant` | `{ id, key, source (Purchase/Daily/Gift/Group), rewards }` — for the "you got" popup. `id` increases with each grant. |
| `serverBoost` | `{ id, userId, playerName, minutes, endsAt }` — the "<Name> gave everyone x2 CASH!" announcement |
| `bonusSlots` | 0 or 2 |
| `slots[i].locked` | `Empty` slot that is not bought yet (only shown when slots 13–14 are open) |
| `maxSlots` | 12 + bonusSlots |

`RewardView = { kind: Cash|X2Cash|OwnCase|OpenNow|GoldenTrophy|Cosmetic|ServerX2Cash, amount, minutes, id? }`. For Cash, `amount` is already in money.

### ClientActions
- `buy(key)`
- `openNow(slot)` (same as `skipCaseRobux(slot)`)
- `claimDaily()`, `claimGift(index)`, `claimGroup()`
- `equipCosmetic(id)`, `unequipCosmetic(category)`
- `setSetting(key, value)` — updates locally right away, the server confirms
- `restorePurchases()`
- `buyCase("GoldenTrophy")` now opens the Robux purchase prompt.

### Notice keys (new)
| Area | Keys (value) |
|---|---|
| Purchase | `notice.product_not_configured`, `notice.product_disabled`, `notice.product_unknown`, `notice.already_owned`, `notice.pack_unavailable`, `notice.purchases_restored` (number found) |
| Open Now | `notice.open_now_used` (minutes), `notice.open_now_saved` (minutes), `notice.open_now_vip`, `notice.no_case_to_open` |
| Daily | `notice.daily_claimed` (day), `notice.daily_already` |
| Gifts | `notice.gift_claimed` (index), `notice.gift_not_ready`, `notice.gift_already`, `notice.gift_unknown` |
| Group | `notice.group_claimed`, `notice.group_already`, `notice.group_join_first`, `notice.group_not_configured`, `notice.group_check_failed` |
| Cosmetics | `notice.cosmetic_not_owned` |

### Net (zap)
- New events: `ShopSync` (S→C), `ShopAction` (C→S), `PurchaseGranted` (S→C), `ServerBoost` (S→all).
- `SlotContent.locked?`, `StateSync.bonusSlots`.

### Player and world attributes
- Player: `VIP`, `EquippedTrail`, `EquippedCrashFx`, `EquippedSkin`, `EquippedGateFx`.
- Workspace: `ServerX2EndsAt`.

### Studio (DbgHooks)
`DbgAction(player, "shop", { action = "devGrant", id = <key>, text = <PurchaseId> })` simulates a purchase; reusing the same `text` re-sends the same receipt. `{ action = "devResetShop" }` clears shop data.

## 5. Daniil must create these passes/products on create.roblox.com and paste the ids into `src/shared/config/Monetization.luau` (field `id`)
**Game passes** (Passes):
| key | Name | R$ | Description |
|---|---|---|---|
| Pass2xCash | 2x Cash | 299 | Double all cash forever: runs and garage income. |
| PassVIP | VIP | 199 | +15% cash, golden [VIP] tag, golden garage sign and 1 free Open Now (up to 15 min) every day. |
| PassFastUnpack | 3x Faster Unpack | 299 | All case unpack timers are 3 times shorter. |
| PassGarageWing | +2 Garage Slots | 199 | Opens 2 extra garage slots (13 and 14) in the VIP wing. |
| PassAutoCollect | Auto Collect | 49 | Your cash register empties itself every 10 seconds. |
| PassDoubleOffline | 2x Offline Earnings | 99 | Offline income 50% instead of 25%, up to 12 hours instead of 8. |

**Developer products** (Products):
| key | Name | R$ | Description |
|---|---|---|---|
| GoldenTrophy1 | Golden Trophy | 99 | 1 Golden Trophy case: Exclusive vehicle with a guaranteed Gold / Neon / Rainbow mutation. |
| GoldenTrophy3 | Golden Trophy x3 | 249 | 3 Golden Trophy cases. |
| GoldenTrophy10 | Golden Trophy x10 | 799 | 10 Golden Trophy cases. The LUCKY bar guarantees a Rainbow. |
| OpenNow5 / 15 / 45 / 90 | Open Now (5 / 15 / 45 / 90 min) | 9 / 19 / 39 / 69 | Open a case right now (up to N min left). |
| CashPackS / M / L / XL | Cash Pack S / M / L / XL | 29 / 99 / 199 / 399 | A pile/bag/case/vault of cash, scaled to your next gate. |
| StarterPack | Starter Pack | 49 | Toolbox case opened instantly + x2 Cash 30 min + cash + Rookie Trail. |
| ProPack | Pro Pack | 149 | Golden Trophy + x2 Cash 60 min + cash + Pro Crash effect. |
| Boost2xCash15 | x2 Cash 15 min | 3 | Double cash for 15 minutes. Time stacks and only runs while you play. |
| ServerCash15 | Server x2 Cash 15 min | 99 | Double cash for EVERYONE on the server for 15 minutes. |

Later, when the VFX are ready, set `enabled = true` and add ids for:
- Cosmetics: 7 trails, 5 crash effects, 5 skins, 4 gate effects (names and prices in `Monetization.Cosmetics`).
- Bundles: `BundleStarterStyle` 199, `BundleLegendStyle` 1499.

Also paste `Monetization.Group.GroupId` (the group id).

## 6. Open questions for Daniil
1. **x2 Cash 60 min**: at 3 R$ for 15 min, the old 149 R$ price for 60 min does not make sense. The product is turned off (`enabled = false`). Options: drop it, or price it about 9 R$.
2. **Playtime gifts**: I count playtime per UTC day, because counting per session lets players re-join to farm the 3-minute gift. Switching to per-session is one flag: `PlaytimeGifts.ResetPerSession = true`. The gift rewards themselves are my proposal.
3. Server x2 is lost if the server shuts down (the purchase is not refunded). This is a rare case and normal for top games.

## 7. Not done / for other agents
- **Not built**: server events (Golden Trampoline / Zero G / Junk Rain — no gameplay yet), Open All (price changes, can't be a fixed product), Gift purchases, Weekly Shop.
- **Requests**:
  - VFX: visuals for cosmetics, read from the `Equipped*` attributes; golden sky from `ServerX2EndsAt`.
  - UI: VIP garage sign from player attribute `VIP`; the windows read the fields in §4.
  - Builder: Slot_13/14 in every garage (code already reads them when present).
