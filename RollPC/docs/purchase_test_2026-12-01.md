# Make a Robot: purchase test, 2026-12-01

Place 115601608637590 (universe 10779963712, group 435795083). One Studio Play session (server + client), player MuraMitchiRAYA (fresh Studio profile: 500 coins, 0 robots). No real purchases, no code edits, place not saved.

**Result: 20/20 developer products PASS, 6/6 game passes PASS, All Gamepasses Bundle PASS, shop UI PASS. 0 failures.**

## Method
- `MarketplaceService.ProcessReceipt` can't be read and can't be faked through `Signal*` (needs RobloxScript). So the live `ProduitsService` module was cloned **inside the Play session only** with one extra line that exports `traiterRecu` (the real ProcessReceipt function). The clone requires the live services (DataService, GamepassService, PassGiftService, LuckyBlockPurchaseService, FuseService), so every receipt ran through the game's own code: `Produits.CleDe` -> `accorder` -> `DataService.GrantProduct` -> `Save` -> `rafraichirInventaire`/`publier`, and gift ids -> `PassGifts.CleDe` -> `PassGiftService.TraiterRecu`.
- Fake receipt: `{PlayerId, ProductId=<new id>, PurchaseId="test_<key>_<n>", CurrencySpent=price, CurrencyType=Robux, PlaceIdWherePurchased}`.
- Game passes: `UserOwnsGamePassAsync` can't be faked, so ownership went through `GamepassService.SetForTest` (the same internal `accorder` that the `PromptGamePassPurchaseFinished` handler calls in Studio). Effects were read from the consumers: `RevenuService.GetMultiplier`, `GamepassService.VipMultiplier`, `UpgradeService.GetStat(OfflineEarnings.STAT_PLAFOND_HEURES)`, `GamepassService.Owns` (used by StandPadService, CrateAutoRoll, AssemblyService), and the `Pass_<key>` attribute.
- Prices and on-sale state come from `GetProductInfo` (server) for all 26 ids. They all match the table in `monetization_ids.md`. Game pass creator = 435795083.
- Afterwards the test profile was restored to the snapshot taken before the test (achats, coins, robots, kits, lucky/fuse credits, indexes, stand, tutorial step) and saved. Pass ownership was reset to the Studio default (SkipBuild only).

## Developer products (ProcessReceipt)

| item | id | price | result | evidence (before -> after) |
|---|---|---|---|---|
| StarterPack | 3737767856 | 199 | PASS PurchaseGranted | starter false->true; robots 0->1 (`starter_test_starter_1`, Epic Prism); overclock_kit nil->2; AutoCollect owned false->true. Replaying the same PurchaseId gave PurchaseGranted with no second grant |
| BoostArgent (2x 15 min) | 3737767755 | 19 | PASS PurchaseGranted | boosts.argent none->now+15 min; income multiplier 1->2; rate 393->786/s |
| BoostArgent1h | 3737767796 | 49 | PASS PurchaseGranted | argent end +3600 s (extended 1796129888->1796133488) |
| ServerMoney | 3737767809 | 159 | PASS PurchaseGranted | serveurArgent[receipt]=now+10 min; RS.RobuxServerMoneyUntil set; multiplier 2->4 |
| ServerLuck | 3737767817 | 199 | PASS PurchaseGranted | serveur[receipt]=now+10 min; RS.RobuxServerLuckUntil set; CrateLuck 1->2 |
| SmallCash | 3737767827 | 29 | PASS PurchaseGranted | coins 10,110->2,844,684 (rate 1573 x 1800 s = 2,831,400 + passive income) |
| MediumCash | 3737767846 | 99 | PASS PurchaseGranted | coins +11,328,803 (1573 x 7200 = 11,325,600) |
| BigCash | 3737767851 | 299 | PASS PurchaseGranted | coins +45,307,193 (1573 x 28800 = 45,302,400) |
| BuilderPack | 3737767869 | 149 | PASS PurchaseGranted | builder false->true; VIP owned false->true; argent boost +1 h; overclock_kit 2->5; multiplier 4->4.8 |
| LuckyBlockOpen | 3737767881 | 9 | PASS PurchaseGranted | luckyBlocks.skips.petit 0->1 |
| LuckyBlockOpenEpic | 3737767895 | 19 | PASS PurchaseGranted | skips.moyen 0->1 |
| LuckyBlockOpenLegendary | 3737767900 | 39 | PASS PurchaseGranted | skips.grand 0->1 |
| FuseSkip | 3737767906 | 39 | PASS PurchaseGranted | fuse.skips 0->1 |
| AllGamepassesBundle | 3737767873 | 799 | PASS PurchaseGranted | all 6 passes first removed (and cadeaux/builder/starter cleared for the test), owns all false -> all 6 true; allGamepasses true; attribute RobuxAllGamepassesOwned true. A 2nd bundle receipt -> PurchaseGranted (AlreadyGranted, no double bonus) |
| Gift: 2x Money | 3737767913 | 199 | PASS PurchaseGranted | cadeaux +DoubleMoney; DoubleMoney owned false->true; log "offre DoubleMoney ... reçoit DoubleMoney" |
| Gift: Auto Collect | 3737767918 | 99 | PASS PurchaseGranted | cadeaux +AutoCollect (pass already owned from Starter) |
| Gift: Offline+ | 3737767921 | 149 | PASS PurchaseGranted | cadeaux +OfflinePlus; OfflinePlus owned false->true |
| Gift: Skip Build | 3737767928 | 149 | PASS PurchaseGranted | cadeaux +SkipBuild (owned by Studio default) |
| Gift: Auto Buy | 3737767930 | 349 | PASS PurchaseGranted | cadeaux +AutoBuy; AutoBuy owned false->true |
| Gift: VIP | 3737767934 | 149 | PASS PurchaseGranted | cadeaux +VIP (already owned via Builder Pack) |

Gifts were tested with the buyer as recipient (no `attente`, one player in the session). The path to another player (`achats.attente.pour`) was not exercised; it needs 2 players.

Negative check: old ids 3714297489 (old BoostArgent) and 3720681910 (old gift DoubleMoney) -> NotProcessedYet (not recognised, nothing granted).

## Game passes

`Gamepasses.IDS`: all non-zero except DoubleLuck=0 (by design). `GamepassService.verifier` reads `Gamepasses.IDS` (the new ids). `PromptGamePassPurchaseFinished` matches on the same table.

| item | id | price | result | evidence (off -> on) |
|---|---|---|---|---|
| AutoCollect | 2099006485 | 99 | PASS | Owns false->true, Pass_AutoCollect true (read by StandPadService) |
| DoubleMoney | 2099444512 | 199 | PASS | RevenuService multiplier 1->2 |
| AutoBuy | 2101933671 | 349 | PASS | Owns true (AutoRoll.PASS_AUTO_BUY = "AutoBuy", read by CrateAutoRoll/CratePurchaseService) |
| OfflinePlus | 2100476326 | 149 | PASS | offline cap stat 6 h -> 18 h (+12) |
| SkipBuild | 2101867747 | 149 | PASS | Owns true (Assembly.SKIP_PASS = "SkipBuild"); Studio grants it by default (STUDIO_ACCORDES) |
| VIP | 2099612425 | 149 | PASS | multiplier 1->1.2, VipMultiplier 1->1.2 |
| DoubleLuck | 0 | off sale | n/a (by design) | hidden, no card |

## Shop UI (client, BoutiqueController.Montrer)

| card | shown | expected |
|---|---|---|
| Featured: Starter Pack | 199 | 199 |
| 2x Money | 199 | 199 |
| Auto Collect | 99 | 99 |
| VIP | 149 | 149 |
| Offline+ | 149 | 149 |
| Auto Buy | 349 | 349 |
| Skip Build | OWNED | Studio-granted, correct |
| 2x Money 15 min | 19 | 19 |
| 2x Money 1 h | 49 | 49 |
| Server 2x Money | 159 | 159 |
| Small / Medium / Big Cash | 29 / 99 / 299 | same |
| All Gamepasses Bundle | 799 | 799 |
| Builder Pack | 149 | 149 |
| Starter Pack | 199 | 199 |

No card had a blank, "...", "TEST" or error label. No hidden cards. Off-sale items (DoubleLuck, BoostLuck, PotionLuckx2/x3) have no card. Each pass card has a gift button. Note: Server Luck, the Lucky Block skips and Fuse Skip are not shop cards by design (`Produits.SECTIONS`). They are sold from their own UIs, which were not opened.

## Console
No errors from the purchase path (ProduitsService, PassGiftService, GamepassService, DataService). Messages not related to purchases: "EditableImage is not accessible" plus "[MythicVFX] Écriture indisponible" (Security -> Allow Mesh/Image APIs is off), `rbxassetid://203785492 failed: Asset type does not match` (x6), and many TraductionAudit/Traduction missing-key notices.

## Side effects
- The Studio profile (store PlayerProfile_v2_StudioKAN406) was restored to its pre-test snapshot and saved. Two leftovers can't be undone from the snapshot: the weekly mission counter (`missions.semaine.progres.recoltes`) and analytics playtime advanced a little.
- The PassGifts_v1_Studio queue was drained by the game itself (gifts delivered, then removed).
