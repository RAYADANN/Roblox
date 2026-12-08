# BladeArena — экономика v1 (economy, 30.11.2026)

Образец — Revolver Arena (RA): экраны `docs/references/ui/ra_full/` (02, 03, 10, 14–19) и `RA_UI_SPEC.md` (B3, B5, B7, E1–E8).
Всё ниже уже стоит в конфигах. Баланс меняется только в конфигах, код трогать не нужно.

> **Аудит 30.11 (econ-audit):** что из этого взято из RA точно, что по аналогии и что придумано — `docs/reports/economy_audit.md`. После аудита изменены: кривая XP (как RA), Daily «Eliminate 35», FREE-тиры пасса, Ranked FREE 600 Elo, 2× Coins R$299, VIP R$249, Case Stack R$549, Starter R$39, Night Set SAVE 24 %. Цифры ниже в §5–9 местами устарели — верны конфиги и аудит.

Где что лежит:
- `src/shared/config/LoadoutConfig.luau` — ножи, скины, Kill FX: цены, редкости, источники;
- `CasesConfig.luau` — кейсы;
- `ShopConfig.luau` — магазин;
- `EconomyConfig.luau` — Robux-товары, Robux-скины, витрины лобби;
- `PassConfig.luau` — Battle Pass;
- `MatchConfig.luau` — монеты за матч.

Пометки: [Утверждено] — решение Daniil; [Предложение] — решение economy, ждёт «да» Daniil.

## 1. Валюты и откуда что берётся

| Что | Как получить | Пометка |
|---|---|---|
| Монеты | убийства, хедшоты, место в матче, квесты, уровни, пасс, дубликаты | — |
| Гемы | Robux (пакеты), пасс, Ranked Pass. 1 гем ≈ 100 монет | — |
| Базовые ножи | покупка в Loadout за монеты или гемы | [Утверждено] |
| Скины ножей | кейсы | [Утверждено] |
| Robux-скины (8 шт.) | только за Robux: витрины лобби и Shop → Limited | [Утверждено] |
| Финал пасса | только Battle Pass, тир 50 | — |
| Kill FX | Loadout, за монеты или гемы. В кейсах их нет, как в RA | — |

## 2. Базовые ножи [Утверждено: все Common, только форма]

Ножи не выпадают из кейсов. Если из кейса выпал скин на нож, которого у игрока нет, нож откроется вместе со скином (`GrantKnifeWithSkin = true`).

| Нож | Редкость | Монеты | Гемы |
|---|---|---|---|
| Kunai | Common | бесплатно (по умолчанию) | — |
| Tactical | Common | 300 | 3 |
| Hunter | Common | 500 | 5 |
| Tanto | Common | 750 | 8 |
| Fang | Common | 1,000 | 10 |
| Twin Fang | Common | 1,250 | 13 |
| Royal Stiletto | Common | 1,500 | 15 |
| Dragon | Common | 2,000 | 20 |

Все 7 ножей стоят 7,300 монет. Средний игрок набирает их примерно за 2 дня по 1 часу.

Dragon больше не ивентовый (был «Unobtainable event»). Ничего не сломалось: его скины теперь тоже падают из кейсов. Ивентовые пометки остались только у Kill FX Void.

## 3. Скины: редкость по «вау-эффекту»

### Как оценивал

Данные сняты в Studio по каждой модели `Assets.KnifeSkins`: сколько деталей, сколько Neon-деталей, сколько деталей с атрибутом `Anim` (KnifeSkinAnim). Дополнительно сделана сетка скриншотов: `docs/reports/economy_v1/skins_grid_1.jpg`, `skins_grid_2.jpg`, `skins_grid_zoom.jpg`.

Правила:
- **Mythic** — список Daniil от 24.11;
- **Legendary** — у скина есть одобренный эффект в игре (v5 или зонный) или это masterpiece-модель;
- **Epic** — 10 и больше деталей, 6 и больше анимаций или богатый Neon;
- **Rare** — 7–9 деталей, 3–5 анимаций;
- **Common** — простая форма: 4–6 деталей, 0–2 анимации, а также перекраски.

### Пирамида (62 скина)

| Редкость | Всего | В кейсах | Только за Robux | Только из пасса |
|---|---|---|---|---|
| Mythic | 14 | 8 | 5 | 1 (Galaxy) |
| Legendary | 8 | 5 | 3 | — |
| Epic | 13 | 13 | — | — |
| Rare | 15 | 15 | — | — |
| Common | 12 | 12 | — | — |

Кейсы получили RA-пирамиду: 12 / 15 / 13 / 5 / 8.

### Скин → редкость → почему

| Нож | Скин | Редкость | Источник | Почему |
|---|---|---|---|---|
| Kunai | Oni | Mythic | кейс | решение Daniil (24.11) |
| Kunai | Void | Mythic | кейс | решение Daniil |
| Kunai | Galaxy | Mythic | **PASS ONLY, тир 50** | v5-эффект «галактика»; финал пасса, как у RA «Galaxy · PASS ONLY» [Предложение] |
| Kunai | Whirlwind | Legendary | **Robux R$79** | v5-эффект, 12 деталей, 9 анимаций |
| Kunai | Grave | Legendary | кейс | v5-эффект в игре |
| Kunai | Kitsune | Epic | кейс | 9 деталей, 6 анимаций |
| Kunai | Cotton Candy | Epic | кейс | 10 деталей, 6 Neon, 7 анимаций |
| Kunai | Holiday Lights | Epic | кейс | 11 деталей, 7 Neon, гирлянда (Chase) |
| Kunai | Gingerbread | Rare | кейс | 7 деталей, бегущие огни |
| Kunai | Mecha / Abyss / Celestial | Common | кейс | 4 детали, без анимаций, отличаются только текстурой |
| Tactical | Mummy | Mythic | кейс | решение Daniil |
| Tactical | Ripper | Legendary | **Robux R$79** | masterpiece «бензопила»: 13 деталей, 7 Neon, бегущая цепь |
| Tactical | Robo Claw | Epic | кейс | 12 деталей, 5 Neon, 8 анимаций |
| Tactical | Kraken | Epic | кейс | 10 деталей, 7 анимаций |
| Hunter | Vampire / Antler / Honeyhunter | Mythic | кейс | решение Daniil |
| Hunter | Eye Monster | Epic | кейс | 12 деталей, 5 Neon, 8 анимаций |
| Hunter | UFO | Epic | кейс | 10 деталей, 6 анимаций |
| Hunter | Corsair / Snow Globe | Rare | кейс | 8 деталей, 4 анимации |
| Hunter | Outlaw / Mammoth / Champion | Common | кейс | 6–7 деталей, 1–3 анимации, простая форма |
| Tanto | Christmas Tree | Mythic | **Robux R$199** | решение Daniil; T2 «Зажжение ёлки» |
| Fang | Spider Queen | Mythic | **Robux R$199** | решение Daniil; эффект S2 |
| Fang | Sweet Teddy | Mythic | кейс | решение Daniil; эффект T1 |
| Fang | Rift | Epic | кейс | masterpiece-модель, 6 анимаций; эффект снят (Daniil 24.11) |
| Fang | Medusa | Epic | кейс | 11 деталей, 5 Neon, 7 анимаций |
| Fang | Legion / Candy Cane / Sunset / Pumpkin King | Rare | кейс | 6–7 деталей, 2–4 анимации |
| Twin Fang | Fire & Ice | Epic | кейс | 13 деталей, 9 анимаций |
| Twin Fang | Bat Wings | Epic | кейс | 11 деталей, 8 анимаций (крылья) |
| Twin Fang | Sun & Moon / Ocean Wave | Rare | кейс | 7–8 деталей, 3–5 анимаций |
| Twin Fang | Amethyst Frost / Rose Opal / Aurora / Black Opal | Common | кейс | перекраски Rainbow Crystal: 6 деталей, эффект v6 выключен |
| Twin Fang | Plasma Staff | Common | кейс | 6 деталей, 2 анимации |
| Royal Stiletto | Gargoyle | Mythic | кейс | решение Daniil |
| Royal Stiletto | Unicorn | Legendary | **Robux R$79** | v5-эффект в игре |
| Royal Stiletto | Chandelier | Legendary | кейс | masterpiece «люстра» |
| Royal Stiletto | Phoenix Feather | Epic | кейс | 10 деталей, 6 анимаций |
| Royal Stiletto | Ice Queen / Cupid / Wishing Star / Poison Apple | Rare | кейс | 7–9 деталей, 3–5 анимаций |
| Dragon | Toxic / Sakura / Jingle Bells | Mythic | **Robux R$199** | решение Daniil; эффекты X2 / S2 / J2 |
| Dragon | Sugar Rush / Frost Demon / Boo | Legendary | кейс | одобренные зонные эффекты 4n / F1 / B2 [Предложение: Legendary, не Mythic — иначе Mythic станет слишком много] |
| Dragon | Firework | Epic | кейс | 15 деталей, 13 Neon, 11 анимаций — самая богатая модель без эффекта |
| Dragon | Neon Jellyfish / Zombie Hand | Rare | кейс | 7–9 деталей, 4–5 анимаций |
| Dragon | Surprise | Common | кейс | 6 деталей, 2 анимации |

У 5 Mythic из кейсов эффектов пока нет (Oni, Void, Mummy, Honeyhunter, Gargoyle): их эффекты переделываются. У Sweet Teddy, Vampire и Antler эффекты есть.

## 4. Robux-скины и витрины лобби [Утверждено: на витринах только Robux-скины]

- Список скинов: `EconomyConfig.RobuxSkins`, 8 штук. Это 5 Mythic по R$199 и 3 Legendary по R$79, цены как в RA Limited.
- Эти скины не выпадают из кейсов, их не дают пасс и Limited-ротация за монеты. У каждого скина свой Developer Product: `DevProducts.Skin_<Нож>_<Скин>`.
- Где продаются:
  - витрины лобби, предложение `stand:<id>`;
  - Shop → Limited, предложение `limited:<id>`: каждые 10 минут показываются 3 скина из этих 8.

  Оба предложения продают один и тот же продукт. Если чек пришёл без намерения покупки, игрок всё равно получает скин.
- **Что стоит на витринах: `EconomyConfig.LobbyStands`.** Это список по порядку Stand_1, Stand_2, …:

| # | Предмет | Цена |
|---|---|---|
| 1 | Dragon@Toxic | R$199 |
| 2 | Fang@SpiderQueen | R$199 |
| 3 | Tanto@ChristmasTree | R$199 |
| 4 | Dragon@JingleBells | R$199 |
| 5 | Dragon@Sakura | R$199 |
| 6 | RoyalStiletto@Unicorn | R$79 |
| 7 | Tactical@Ripper | R$79 |
| 8 | Kunai@Whirlwind | R$79 |
| 9 | case:Ronin | 20,000 монет или 200 гемов (кнопка открывает Cases) |
| 10 | case:Nebula | 9,000 монет или 90 гемов (кнопка открывает Cases) |

- `StandLogic.info` берёт способ продажи только из конфига экономики. Атрибут PriceKind витрины больше не решает. `case:<id>` возвращает `kind = "Case"`.

## 5. Кейсы (как в RA) [Утверждено: только скины]

В кейсах только скины: `CasesConfig.PoolKinds = { "Skin" }`. Ножей, Kill FX, Robux-скинов и Galaxy там нет. Внутри одной редкости все скины выпадают с равным шансом.

| Кейс (RA) | Монеты | Гемы | Common | Rare | Epic | Legendary | Mythic | Pity (Legendary+) |
|---|---|---|---|---|---|---|---|---|
| Rookie (Daily) | 1,200 | 12 | 40 % | 40 % | 15 % | 4.5 % | 0.5 % | гарантия на 30-м |
| Crown (Royal) | 4,000 | 40 | — | 45 % | 35 % | 18 % | 2 % | на 10-м |
| Nebula (Holo) | 9,000 | 90 | — | — | 45 % | 50 % | 5 % | на 4-м |
| Ronin (Shogun) | 20,000 | 200 | — | — | 30 % | 60 % | 10 % | на 3-м |

- Шанс конкретного Mythic: Rookie 0.06 %, Ronin 1.25 % (в кейсах 8 Mythic).
- Дубликат превращается в монеты: Common 150, Rare 400, Epic 800, Legendary 1,500, Mythic 4,000. Это возврат примерно 36 % цены Rookie и 20 % цены Crown.
- **Daily Case:** бесплатный Rookie за 5 Daily-квестов в день, как в RA.
- **Где ещё дают кейсы:**
  - Playtime: 15 и 50 минут — по Rookie;
  - Weekly: всё выполнено — Crown;
  - Monthly: всё выполнено — Nebula;
  - рулетка уровня: 24 %;
  - пасс;
  - Starter Pack.

## 6. Kill FX (Loadout, монеты или гемы; в кейсах их нет)

| Kill FX | Редкость | Цена |
|---|---|---|
| Default | Common | бесплатно |
| Midas, Derez, Petals | Legendary | 6,000 монет или 60 гемов (RA) |
| Prism | Mythic | 12,000 монет или 120 гемов (RA) |
| Void | Mythic | ивент, недоступен |

Petals раньше выпадал из Daily Case. Теперь он продаётся в магазине.

## 7. Доход монет

| Источник | Монет | Где задаётся |
|---|---|---|
| Убийство | +10 | MatchConfig.KillCoins |
| Хедшот | +5 сверху (всего 15) | CombatConfig.HeadshotCoins |
| Место в матче: 1 / 2 / 3 | +50 / +30 / +15 | **новое**: MatchConfig.PlaceCoins, источник «Win» (×2 с 2× Coins) |
| Daily-квест | 60–120 | QuestConfig |
| Weekly-квест | 400–600, всё выполнено — Crown | QuestConfig |
| Monthly-квест | 1,500–2,000, всё выполнено — Nebula | QuestConfig |
| Playtime: 5 / 10 / 30 / 45 мин | 25 / 50 / 100 / 150 (+ Rookie на 15 и 50 мин) | QuestConfig |
| Уровень (рулетка) | 150–1,000, в среднем ≈ 236; кейс с шансом 24 % | LevelConfig |
| Пасс FREE | 50–200 за тир + Rookie каждые 5 тиров | PassConfig |

### Расчёт: сколько играть до цели

Допущения для среднего игрока:
- матч FFA длится 5 минут, вместе с голосованием и итогами около 6 минут, то есть 10 матчей в час;
- за матч 10 убийств, 2 хедшота, в среднем 12 монет за место. Итого ≈ 122 монеты за матч;
- сильный игрок (20 убийств, 6 хедшотов, 1-е место) получает ≈ 280 за матч.

| Цель | Как быстро | Комментарий |
|---|---|---|
| Первый кейс | 15 минут (2–3 матча) | Rookie за Playtime; раньше, если повезёт в рулетке уровня. Только за монеты матчей — ≈ 10 матчей |
| Первый нож за монеты (Tactical 300) | 3 матча | — |
| Все 7 ножей (7,300) | ≈ 2 дня по 1 часу | — |
| Первый час игры | ≈ 3,900 монет + ≈ 5 кейсов | 1,220 за матчи, 450 за Daily-квесты, 325 за Playtime, ≈ 1,900 за 8 уровней; кейсы: Daily, 2 Playtime, ≈ 2 за уровни. Шанс Legendary+ уже в первый час ≈ 23 % |
| Обычный день (1 ч, ~уровень 20) | ≈ 2,800 монет + ≈ 3.3 Rookie | недельные и месячные квесты добавляют ≈ 600 в день, раз в неделю Crown, раз в месяц Nebula |
| Первый Legendary | 3–5 дней | на бесплатных Rookie в среднем ≈ 16 кейсов (5 % с гарантией на 30-м); Crown за монеты — ≈ 4.5 штуки, 18k монет |
| Mythic из кейсов | ≈ 1 месяц ежедневной игры | Rookie 0.5 % (≈ 200 кейсов), Nebula 5 % (≈ 180k монет), Ronin 10 % (≈ 200k монет). Вместе ≈ 30 дней. Конкретный Mythic — в 8 раз дольше: это редкость, как в RA |
| Конкретный Mythic сразу | Robux | 5 Robux-Mythic по R$199 или Night Set (Vampire + Gargoyle) за R$299 |

## 8. Robux-товары (цены как в RA)

Все id сейчас равны 0. Почему продукты не созданы — в §10.

### Game Passes

| Ключ | Что даёт | R$ | id |
|---|---|---|---|
| DoubleCoins | ×2 монет за убийства, победы, квесты и Daily | 249 | 0 |
| VIP | +10 % гемов к пакетам, тег в чате, значок в таблице | 199 | 0 |

### Developer Products

| Ключ | Что даёт | R$ | id |
|---|---|---|---|
| GemPouch / GemStack / GemPile / GemSack / GemChest / GemVault / GemHoard | 25 / 130 / 220 / 500 / 800 / 2,000 / 5,000 гемов | 25 / 119 / 199 / 399 / 599 / 1,299 / 2,999 | 0 |
| Skin_Dragon_Toxic, Skin_Fang_SpiderQueen, Skin_Tanto_ChristmasTree, Skin_Dragon_JingleBells, Skin_Dragon_Sakura | Mythic Robux-скин | 199 каждый | 0 |
| Skin_RoyalStiletto_Unicorn, Skin_Tactical_Ripper, Skin_Kunai_Whirlwind | Legendary Robux-скин | 79 каждый | 0 |
| SetStarlight «Winter Set» | Christmas Tree + Jingle Bells + Nebula | 399 | 0 |
| SetShadow «Night Set» | Vampire + Gargoyle (−25 %) | 299 | 0 |
| SetStorm «Storm Set» | Whirlwind + Ripper (−37 %) | 99 | 0 |
| SetOpal «Frost Set» | Frost Demon + Ice Queen + 1,000 монет | 79 | 0 |
| SetCrystal «Spooky Set» | Boo + Pumpkin King | 79 | 0 |
| BundleCaseStack | 3 Nebula + 2 Ronin | 499 | 0 |
| BundleStarter | 5,000 монет + 50 гемов + 3 Rookie, один раз | 49 | 0 |
| BattlePass / BattlePassTier1 / BattlePassTier10 | Premium сезона / +1 тир / +10 тиров | 399 / 29 / 199 | 0 |
| RankedPass | Ranked Pass сезона | 399 | 0 |
| GiftDoubleCoins / GiftVIP | подарить пасс другу | 249 / 199 | 0 |

Названия наборов — [Предложение].

LimitedMythic, LimitedLegendary и LimitedEpic оставлены в конфиге как запасные. Создавать их не нужно.

**Итого нужно создать:** 2 Game Pass + 28 Developer Products:
- 7 пакетов гемов;
- 8 Robux-скинов;
- 5 наборов;
- 2 бандла;
- 4 продукта пасса (Battle Pass ×3, Ranked Pass ×1);
- 2 подарка пассов.

## 9. Battle Pass

- Premium стоит R$399, +1 тир — R$29, +10 тиров — R$199 (RA). XP: +30 за матч, +80 за победу, +120 за задание. 50 тиров по 1,000 XP.
- **Финал, тир 50: Mythic Kunai «Galaxy» — PASS ONLY.** Скин уже есть и одобрен, у него v5-эффект «галактика». Это прямой аналог RA «MYTHIC KARAMBIT · PASS ONLY · Galaxy». В кейсы, Limited и на витрины он не попадает (`source = Unobtainable`, «Battle Pass Season 1 · Tier 50 reward»). [Предложение]
- Скины трека PASS идут по возрастанию редкости и есть также в кейсах:

| Тир | Скин | Редкость |
|---|---|---|
| 1 | Mecha | Common |
| 7 | Aurora | Common |
| 10 | Corsair | Rare |
| 15 | Legion | Rare |
| 20 | Kitsune | Epic |
| 25 | Medusa | Epic |
| 30 | Fire & Ice | Epic |
| 35 | UFO | Epic |
| 40 | Grave | Legendary |
| 45 | Chandelier | Legendary |

  Раньше на тире 20 стоял Mythic Oni, это обесценивало Mythic.

## 10. Что нужно от Daniil, чтобы продукты заработали

Open Cloud сейчас отвечает: `Scope 'developer-product:write' has not been granted` и `Scope 'game-pass:write' has not been granted`. Права на чтение есть, проверено: продуктов и пассов в universe 10777862245 пока 0.

Сделать:
1. Studio → Assistant Settings → MCP Permissions: включить `developer-product:write` и `game-pass:write`. Также `developer-product:read` и `game-pass:read`, они уже работают.
2. Агент создаст 28 продуктов и 2 пасса по таблице §8. Эндпоинты:
   - `POST /developer-products/v2/universes/10777862245/developer-products`;
   - `POST /game-passes/v1/universes/10777862245/game-passes`.

   Запрос multipart: `name`, `description`, `price`, `isForSale`. После этого агент пропишет id в `EconomyConfig.DevProducts` и `EconomyConfig.GamePasses`.

Вместо шагов 1–2 можно создать всё вручную в Creator Hub → Monetization и прислать id.

Иконки пока не сделаны: продукты создаются без них. Позже — наши рендеры (Blender, кейсы и скины).

Пока id = 0, в Studio покупки выдаются сразу (StudioFakePurchases). В опубликованной игре покупка за Robux вернёт «notConfigured», а витрины покажут «Coming soon». **Без шага 1 или 2 выпускать игру с Robux нельзя.**
