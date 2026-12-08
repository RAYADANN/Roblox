# Backlog

## Зафиксированные решения (экономика 2h) — в коде

- **Pen start = 7** (`Constants.PEN_*` + `PenUpgradeDatabase`). Апгрейды до 15 soft launch; 16–18 позже.
- **Egg grow = SAE zone×rarity** (`EggGrowDatabase`); hero rolls at plant so timer matches hatch. FTUE first egg still 5s.
- **Trails (×1.5…×20 за монеты) — BACKLOG**, не soft launch.
- Животных за монеты не продаём (idle $/s с загона).
- **Robux (Collapse only):** 3 cash; Speed packs; Speed×2 = 3 R$; Money×2 (`MoneyX2`) & Grow×2 (`GrowX2`) = 49 (sale 10); VIP 199; Skip Rewards 119; Offline×2 49; Skip Egg Grow 25; treadmill skip 2..15. Нет Lucky*/MegaPack/RobStands.

## Зафиксировано: plot layout + streaming

- Игровая линия = `Workspace.Base1..Base4` (маркер `EggPlace` / `Upgrade`). Код — `BaseLayout`.
- **4 Zones (по одной на линию)** — осознанный выбор; NestNew + 2 brainrot/зону + StreamingEnabled.
- Runtime: `PlantedEggs` / `HatchedHeroes` под своим Base.
- Studio: `Workspace.StreamingEnabled = true`. В Properties вручную: ModelStreamingBehavior=Improved, StreamOutBehavior=Opportunistic, StreamingMinRadius=64, StreamingTargetRadius=1024, StreamingIntegrityMode=PauseOutsideLoadedArea (скрипт эти поля не пишет).

## Очередь

- ~~Multi-base claim~~ wired (`BaseClaimManager`). Debug: steal collapses same zone on all lanes.
- Creator Hub: VIP GamePass (199 R$) ещё не создан — `ProductIds.VIP = 0`
- Steal-an-Egg: movement-step Speed Power; Slow Mode UI
- **Trails shop** (×1.5…×20, equip one, множит +N/step на treadmill) — после soft launch
- StealEgg через Zap funct (intent с клиента) вместо прямого Prompt→Manager
- Index card art for Epic / Legendary (сейчас fallback на старые golden/galaxy)
- ~~Рюкзак + unequip/equip~~ (`HeroBagManager` + Roblox Backpack Tools + Equip Best)
- World Upgrade / UpgradePen — wired (UpgradePen=pen slots, Upgrade=treadmill)
- Collapse-specific HUD overlays (таймер коллапса warn, soft speed warning)
- ~~Zones refresh HUD + lock gate + nest refill~~ (`ZoneRefreshManager`)
- ~~Egg → backpack on safe zone~~ (`EggGardenManager` bag Tool)
- Подключить starter VfxEngine / FxKit для collapse dust
- Тюнинг весов hatch-мутаций (`HatchMutationDatabase`) после плейтеста
- Анимации walk/run для brainrots
- Тюнинг PathHazard (частота/gap) после плейтеста zone speeds
- Тюнинг ZoneConfig RecommendedSpeedPower / FrontToRecommendedWalkRatio после плейтеста
- UI-предупреждение «ниже рекомендованного power» при стиле (не блок)
- Env-декор под биомы (Frost лёд, Canyon скалы, Inferno лава, Void кристаллы) — layout гнёзд уже 3/зону
- Вернуть героев из `BrainrotGroups.Later` + веса дропа по rarity
- Выращивание яиц: награды / коллекция после хэтча
- Несколько слотов / лимит посаженных яиц на игрока
- HUD Upgrades icon (убран с дока: слева Shop / Index, справа Rewards / Inventory)
