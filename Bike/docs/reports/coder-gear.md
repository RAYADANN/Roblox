# coder-gear (Bike, 14.11, 12:35–13:00 мск): экипировка велосипедиста в коде, Tutorial Lip, сторис

Снапшот src до правок: `docs/snapshots/coder-gear/src`. Place не сохранял.

## 1. CosmeticConfig — 38 вещей каталога 1:1
- Слоты Head 13 / Face 8 / Back 7 / Hands 4 / Neck 6 = `docs/gear_catalog.md`: Id, Name, Slot, Rarity, Source/Cash/Level/Case — как в строке «Было»; Set = "A" | "Fantasy". Комментарий `-- было <старый Id>` у каждой строки.
- Новые (без LegacyIds): Helmet_DHVolthorn (Epic, Shop 45 000, L25, Case Gear), Gloves_Volthorn (Rare, Shop 25 000, L15, Case Gear).
- VIP-вещь: Brace_Gold (было Scarf_Aurora). Витрина недели — экипировки там не было и нет.
- LegacyIds: +36 «старый → новый» той же позиции; цепочки досрочных черновых Id (BeaniePom, GogglesBasic …) перенаправлены сразу на новые Id (миграция DataService одношаговая).
- BundleConfig: Items наборов переведены на новые Id по позициям (Helmet_Enduro, Hydro_Pro, Mask_Skull, Helmet_DHGalaxy, Goggles_Plasma, Gloves_Claw, Wings_Dragon, Helmet_Dragon, Helmet_Crown, Jetpack_Twin) — иначе вещи наборов не выдавались бы. Комментарии ProductService/EconomyConfig: Scarf_Aurora → Brace_Gold.
- Пути: `Util/Gear.asset` = Assets.Gear.<GearFolder[Slot]>.<Id> (+ рекурсивный запасной поиск), перчатки — Folder → оба Accessory `_Left/_Right`; превью ui (`ui/util/Cosmetics.findGear`) — рекурсивный поиск. Код не менялся — проверено: все 38 найдены, у 4 перчаток есть Left/Right.
- Bindings (второй слот кастомизации велосипеда = колёса/покрышки, решение lead): записи остаются Approved = false; в LOCKER только тексты: вкладка «BINDINGS» → «WHEELS», имя слота «Bindings» → «Wheels» (`ui/windows/Locker/init.luau`). Id/ключи/сеть не трогал. Graphic — без изменений (Approved = false).

## 2. Tutorial.luau — Lip рамп v2
- Новые `pointOf`/`lipOf`: `Lip` ищется рекурсивно; Attachment → WorldPosition, BasePart → Position (старые рампы тоже работают). Ось кикера: Attachment `Entry` → Lip, иначе самая дальняя часть с тегом Ramp (по потомкам). Шаблоны вне workspace (ReplicatedStorage.Assets.Ramps) пропускаются.

## 3. Сторис (src/ui/stories, 22 файла)
- Только строки Id досок → велосипедов по роли/редкости/источнику: Pine→Dusty, Glacier→Frostbite, Sunset→Asphalt, Thunder→Thunderbolt, Rocket→StealthCarbon, Phoenix→NeonRush, IceBlade→Mudzilla, Hover→Hoverbike, Aurora→GoldenAurora (VIP), Comet→RocketRider (Robux 449), Community→CrewRider; наборы в Shop_Owned: IceRider/Comet → MudRider/Rocket. Старых Id экипировки в сторис не было.

## Проверка (Studio)
- Edit: CosmeticConfig/BundleConfig/Tutorial/Locker компилируются; require: 38 вещей райдера, 0 без ассета, 0 битых Id в наборах и LegacyIds.
- GearDummy_A: сняты прежние вещи, `Gear.Apply` надел Helmet_DHVolthorn + Mask_Oni + Brace_Mecha + Jetpack_Twin + Gloves_Volthorn (L/R) — без ошибок, все Attachment совпали (Δ 0.00; в Edit сварил WeldConstraint вручную, как import). Изменение не сохранено.
- 1 Play (~20 с): Gear.Apply на персонаже игрока (Viking, Plasma, Flame Bandana, Dragon Wings, Claw L/R) — все 6 аксессуаров на AccessoryRigidConstraint, Δ 0.00. Консоль: ошибок наших скриптов нет; шум — сеть Studio (could not fetch / SslConnectFail), DataStore HTTP 500 (profilestore critical state). `[Tutorial] off`.
- Скриншоты не снимал.
