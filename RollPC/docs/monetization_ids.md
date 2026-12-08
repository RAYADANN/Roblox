# Make a Robot: monetization IDs

Universe 10779963712 (place 115601608637590), owned by group 435795083 (J-inx Games). Checked through Open Cloud on 2026-11-30.

**Status (2026-11-30, third pass): products DONE, 6 game passes DONE (on sale, Open Cloud game-pass:write), ids in `Gamepasses.IDS`. Icons replaced 2026-11-30 with the in-game shop icon art (owner request); "icon asset id" = new store icon, source shop icon id in brackets. Substitutions: FuseSkip uses the SkipBuild icon, 3 LuckyBlockOpen* use the core box icon (no own shop icon). DoubleLuck stays 0.**
- Created on sale under group 435795083 (Open Cloud `developer-product:write`): 14 products + 6 gift products, same prices. Icons: none yet (Roblox default placeholder), to be uploaded later with PATCH.
- Game passes: created 2026-11-30 (see table). Backup: `ServerStorage.BYPC_RobotPilotBackup.ReplicatedStorage__Shared__Data__Gamepasses__prePasses`.
- Off-sale items (DoubleLuck, BoostLuck, PotionLuckx2/x3) were not created (owner decision): 0 in code.
- `Gamepasses.OFFERTS` is now empty (owner decision).
- Backups: `ServerStorage.BYPC_RobotPilotBackup.ReplicatedStorage__Shared__Data__{Gamepasses,Produits,PassGifts}__preMonetization`.
Old IDs below are history only: they are no longer in live code (only in ServerStorage backups).
All old IDs (previous owner's group 1075921767) are still in the code. They are only in 3 modules:
`ReplicatedStorage.Shared.Data.Gamepasses` (IDS), `.Produits` (IDS_CREES), `.PassGifts` (PRODUITS). Every service reads them from there.
Prices are not hard-coded. The shop reads them at runtime with GetProductInfo, so a new ID must have the same price.
Old prices, names and descriptions below were read with MarketplaceService:GetProductInfo on the old IDs.

| type | grants (code key) | price R$ | old id | new id | new name | new description | needs icon | icon file | icon asset id |
|---|---|---|---|---|---|---|---|---|---|
| gamepass | SkipBuild: finish a build instantly | 149 | 1992524357 | 2101867747 | Skip Build | Finish any robot build instantly at the workbench. | yes | `renders/icons_shop/82470571027849.png`| 119874860478249 (shop icon src 82470571027849)|
| gamepass | DoubleMoney: 2x stand income, online and offline | 199 | 1992074382 | 2099444512 | 2x Money | Double the income of every robot on your stands, online and offline! | yes | `renders/icons_shop/110263973435102.png`| 140024221397705 (shop icon src 110263973435102)|
| gamepass | AutoCollect: pad cash goes straight to balance | 99 | 1988378585 | 2099006485 | Auto Collect | Your stands' cash goes straight to your balance. No need to walk on the pads. | yes | `renders/icons_shop/117370886984939.png`| 71090138667494 (shop icon src 117370886984939)|
| gamepass | AutoBuy: auto-roller buys the selected cores | 349 | 2006541584 | 2101933671 | Auto Buy | Automatically buys the cores you select while auto rolling. | yes | `renders/icons_shop/107563177588901.png`| 119500696908082 (shop icon src 107563177588901)|
| gamepass | OfflinePlus: +12h offline cap | 149 | 1992998333 | 2100476326 | Offline+ | Earn for 12 more hours while you're away. | yes | `renders/icons_shop/119406814931420.png`| 105907454186840 (shop icon src 119406814931420)|
| gamepass | VIP: 1.2x money/roll speed/damage + tag | 149 | 2030504254 | 2099612425 | VIP | 1.2x Money, 1.2x Roll Speed, 1.2x Damage and a VIP chat tag. | yes | `renders/icons_shop/88985377976039.png`| 103937966180970 (shop icon src 88985377976039)|
| gamepass | DoubleLuck: 2x luck | off sale | 1991954563 | 0 (do not create) | - | - | - | - | - |
| product | BoostArgent: 2x money 15 min | 19 | 3714297489 | 3737767755 | 2x Money (15 min) | Double your robot income for 15 minutes. | yes | `renders/icons_shop/110263973435102.png`| 126348179432819 (shop icon src 110263973435102)|
| product | BoostArgent1h: 2x money 1 h | 49 | 3718215734 | 3737767796 | 2x Money (1 hour) | Double your robot income for 1 hour. | yes | `renders/icons_shop/106632465432877.png`| 83342199557390 (shop icon src 106632465432877)|
| product | ServerMoney: 2x money for the server, 10 min | 159 | 3718215887 | 3737767809 | Server 2x Money | 2x income for everyone in the server for 10 minutes. | yes | `renders/icons_shop/85934524892150.png`| 136612974424352 (shop icon src 85934524892150)|
| product | ServerLuck: 2x luck for the server, 10 min | 199 | 3714296559 | 3737767817 | Server 2x Luck | 2x luck for everyone in the server for 10 minutes. | yes | `renders/icons_shop/100194276202047.png`| 90774797924112 (shop icon src 100194276202047)|
| product | SmallCash: 30 min of income | 29 | 3714296335 | 3737767827 | Small Cash | Get 30 minutes of your current income instantly. | yes | `renders/icons_shop/125563598198635.png`| 109669611152772 (shop icon src 125563598198635)|
| product | MediumCash: 2 h of income | 99 | 3714296380 | 3737767846 | Medium Cash | Get 2 hours of your current income instantly. | yes | `renders/icons_shop/126322252485518.png`| 92888292673874 (shop icon src 126322252485518)|
| product | BigCash: 8 h of income | 299 | 3714296405 | 3737767851 | Big Cash | Get 8 hours of your current income instantly. | yes | `renders/icons_shop/115002725728384.png`| 72420077741223 (shop icon src 115002725728384)|
| product | StarterPack: epic robot + Auto Collect + 2 Turbo Kits, once | 199 | 3714296595 | 3737767856 | Starter Pack | A fully built Epic Prism Robot, Auto Collect forever and 2 Turbo Kits. Once only. | yes | `renders/icons_shop/70774365039475.png`| 99901862572334 (shop icon src 70774365039475)|
| product | BuilderPack: VIP + 2x money 1 h + 3 Turbo Kits, once | 149 | 3718202315 | 3737767869 | Builder Pack | VIP forever, 2x Money for 1 hour and 3 Turbo Kits. Once only. | yes | `renders/icons_shop/136119683696009.png`| 120749401923110 (shop icon src 136119683696009)|
| product | AllGamepassesBundle: all 6 pass perks | 799 | 3721183716 | 3737767873 | All Gamepasses Bundle | Unlock all 6 gamepass perks forever at a discount. | yes | `renders/icons_shop/88985377976039.png`| 73329165422732 (shop icon src 88985377976039)|
| product | LuckyBlockOpen: open a lucky block now | 9 | 3721192896 | 3737767881 | Open Lucky Block Now | Skip the wait and open your Lucky Block instantly. | yes | `renders/icons_shop/116269753345237.png`| 122745654650601 (shop icon src 116269753345237)|
| product | LuckyBlockOpenEpic | 19 | 3721193020 | 3737767895 | Open Epic Lucky Block Now | Skip the wait and open your Epic Lucky Block instantly. | yes | `renders/icons_shop/116269753345237.png`| 94002164681888 (shop icon src 116269753345237)|
| product | LuckyBlockOpenLegendary | 39 | 3721193214 | 3737767900 | Open Legendary Lucky Block Now | Skip the wait and open your Legendary Lucky Block instantly. | yes | `renders/icons_shop/116269753345237.png`| 100676814243549 (shop icon src 116269753345237)|
| product | FuseSkip: skip fuse wait (result unchanged) | 39 | 3722337470 | 3737767906 | Skip Fuse Time | Finish your robot fusion instantly. The result stays the same. | yes | `renders/icons_shop/82470571027849.png`| 82563965078240 (shop icon src 82470571027849)|
| product | BoostLuck: 2x luck 15 min | off sale | 3714297511 | 0 (do not create) | - | - | - | - | - |
| product | PotionLuckx2 | off sale | 3714296430 | 0 (do not create) | - | - | - | - | - |
| product | PotionLuckx3 | off sale | 3714296484 | 0 (do not create) | - | - | - | - | - |
| gift product | gift DoubleMoney pass | 199 | 3720681910 | 3737767913 | Gift: 2x Money | Gift the 2x Money gamepass to another player. | yes | `renders/icons_shop/110263973435102.png`| 111732543714250 (shop icon src 110263973435102)|
| gift product | gift AutoCollect pass | 99 | 3720681840 | 3737767918 | Gift: Auto Collect | Gift the Auto Collect gamepass to another player. | yes | `renders/icons_shop/117370886984939.png`| 82097720492465 (shop icon src 117370886984939)|
| gift product | gift OfflinePlus pass | 149 | 3720681769 | 3737767921 | Gift: Offline+ | Gift the Offline+ gamepass to another player. | yes | `renders/icons_shop/119406814931420.png`| 138924009825180 (shop icon src 119406814931420)|
| gift product | gift SkipBuild pass | 149 | 3720681713 | 3737767928 | Gift: Skip Build | Gift the Skip Build gamepass to another player. | yes | `renders/icons_shop/82470571027849.png`| 95768764702558 (shop icon src 82470571027849)|
| gift product | gift AutoBuy pass | 349 | 3720681625 | 3737767930 | Gift: Auto Buy | Gift the Auto Buy gamepass to another player. | yes | `renders/icons_shop/107563177588901.png`| 96682185524984 (shop icon src 107563177588901)|
| gift product | gift VIP pass | 149 | 3720681520 | 3737767934 | Gift: VIP | Gift the VIP gamepass to another player. | yes | `renders/icons_shop/88985377976039.png`| 123106262589330 (shop icon src 88985377976039)|

Off-sale items (DoubleLuck pass, BoostLuck, PotionLuckx2/x3) were already off sale under the previous owner and have no price. Plan: set them to 0 ("not created", hidden in code) instead of making permanent items nobody sells. This needs the owner's confirmation.

Other leftovers:
- `Gamepasses.OFFERTS` gives free passes to 4 UserIds of the previous owner's people (2989237490, 2826217387, 136174442, 170715659). This should probably be cleared.
- Old backups in ServerStorage (`BYPC_RobotPilotBackup.*__preText/__preTheme2`) still contain old IDs. They are inert and are not run.
