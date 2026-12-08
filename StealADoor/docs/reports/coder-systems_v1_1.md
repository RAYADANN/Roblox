# coder-systems v1.1 — скорость Steal An Egg + решения Daniil (GDD §15)
17.11.2026 · coder-systems. Проверка: luau-lsp strict — 0 ошибок; Zap перегенерирован; Play не запускался. Перед заливкой убедился, что мои файлы после v1 никто не менял. Файлы coder-core (Doors/Run/DoorConfig/WorldConfig) не трогал. Отступы — табы, stylua не запускал. Снапшот: `docs/snapshots/coder-systems_v1/after_v1_1.tgz`.

## Что изменено
- **SpeedConfig** переписан: стат Speed (f64, 0 → 1e15), `SpeedConfig.WalkSpeedFromStat(stat) = 20 + 9·log10(1+stat)` — единственная формула перевода стата в WalkSpeed (0 → 20, 5K → 53, 100K → 65, 2.5M → 78, 100M → 92, 1B → 101). Здесь же уровни дорожки, 10 трейлов и награда за группу.
- **Дорожка** (тег `Treadmill`): прирост/с = уровень дорожки × трейл × x2 pass. Дорожка внутри модели базы работает только у владельца этой базы, дорожка вне баз — у всех (атрибут `Rate` больше не нужен, `MinRebirths` остался).
- **Уровни дорожки** за Cash: прирост 5 × 1.6^(L−1)/с, цена уровня L = 150 × 2.5^(L−2), максимум 25 уровней.
- **Trails** за Cash, экипирован один, купленный надевается сразу: Spark x1.5 $500 · Breeze x2 $3K · Comet x2.5 $15K · Flame x3 $60K · Frost x4 $250K · Storm x5 $1M · Galaxy x6.5 $10M · Rainbow x8 $100M · Celestial x10 $10B · Divine x14 $300T. Атрибут игрока `Trail` (Id) — для эффекта vfx.
- **Speed Shop** (MonetizationConfig, Id = 0 — заглушки): Speed.150K / 1M / 10M / 100M / 1B, ориентир 49 / 129 / 349 / 899 / 1999 R$. Покупка — через тот же `RobuxPurchase{key}`.
- **Группа J-inx Games** (435795083): +10K Speed один раз. Проверка при входе и по кнопке (`ClaimGroupReward`).
- **x2 Speed pass** = двойной прирост на дорожке.
- **Данные v2**: Speed (стат), TreadmillLevel, Trails, Trail, GroupReward. У старых профилей Speed из v1 обнуляется (это была WalkSpeed, а не стат).
- **net.zap**: PlayerDataSync — `speed` f64, `walkSpeed`, `treadmillLevel`, `speedRate`, `trail`, `trails`, `groupReward` (поле `worldSpeed` удалено); SpeedTrain — f64. Новые события: UpgradeTreadmill, BuyTrail{id}, EquipTrail{id}, ClaimGroupReward. **[core] `recSpeed` в ConveyorDoor и RunState теперь f64 (стат), а не u16** — coder-core должен учесть.
- **Клиент Systems**: добавлены UpgradeTreadmill(), BuyTrail(id), EquipTrail(id), ClaimGroupReward(); покупка паков — `Buy("Speed.1M")`.
- Решения Daniil, которые уже совпадали с v1: продажа питомцев оставлена; бита бьёт любого игрока в лобби (с вора предмет выпадает, лежачего не бьёт); кнопка защиты без перезарядки — нажать можно сразу, как кончилась текущая защита.

## API (обновлено)
- `SpeedService.GetSpeedStat(player)` — стат; `SpeedService.GetWorldSpeed(player)` — WalkSpeed в мирах (= `WalkSpeedFromStat(стат)`); `SpeedService.AddSpeed(player, n)`; `SpeedService.Refresh(player)`.
- Хранитель (coder-core): `SpeedConfig.WalkSpeedFromStat(recSpeed)` ± разброс мира.
- Атрибут игрока `Speed` = стат (не WalkSpeed) — поправить строку в contracts.md.

## Темп (оценка, тюнит Daniil)
Ранний доход $1–10/с. Дорожка 3-го уровня + Spark дают ~19/с, Rare (5K) — ~4–5 мин на дорожке, то есть за первые 10–15 мин игры. Около 30-й минуты: уровень 6 (~52/с) × Comet x2.5 ≈ 130/с, Epic (100K) — ~13 мин на дорожке, около 1 ч игры. Уровень 10 (~344/с) × Frost x4 ≈ 1.4K/с, Legendary (2.5M) — ~30 мин на дорожке, это несколько часов игры. Уровень 15 (~3.6K/с) × Galaxy x6.5 ≈ 23K/с, Mythic (100M) — ~70 мин на дорожке плюс трейл за $10M: долгая цель или Robux.

## Открытые вопросы
1. Цены паков Speed Shop в Robux и их размеры — нужно решение Daniil.
2. Есть ли в лобби общая дорожка помимо дорожек у баз? Код поддерживает оба варианта (общая — дорожка вне моделей баз).
