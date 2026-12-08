# Отчёт: экономика v1 по образцу RA (economy, 30.11)

Полная таблица — в `docs/economy_v1.md`.

## Сделано

### Ножи
- Все 8 ножей стали Common. Покупаются за монеты: Tactical 300, Hunter 500, Tanto 750, Fang 1,000, Twin Fang 1,250, Royal Stiletto 1,500, Dragon 2,000.
- Kunai бесплатный.
- Dragon больше не ивентовый, ничего от этого не сломалось.
- Ножи не выпадают из кейсов.

### Кейсы
- В кейсах только скины ножей: `CasesConfig.PoolKinds = { "Skin" }`.
- Kill FX продаются за монеты или гемы, как в RA. Petals тоже перенесён в магазин.
- Цены, шансы и pity как в RA: Rookie 1,200, Crown 4,000, Nebula 9,000, Ronin 20,000 монет; Mythic 0.5 / 2 / 5 / 10 %.

### Редкости 62 скинов
Распределял по замерам моделей (детали, Neon, анимации) и сетке скриншотов.

| Редкость | Всего | Из них в кейсах |
|---|---|---|
| Mythic | 14 | 8 |
| Legendary | 8 | 5 |
| Epic | 13 | 13 |
| Rare | 15 | 15 |
| Common | 12 | 12 |

Пометок «ВРЕМЕННО» больше нет.

### Robux-скины
По решению Daniil только за Robux продаются 8 скинов: `EconomyConfig.RobuxSkins`.
- Mythic по R$199: Toxic, Spider Queen, Christmas Tree, Jingle Bells, Sakura.
- Legendary по R$79: Unicorn, Ripper, Whirlwind.

Где их купить:
- витрины лобби — список `EconomyConfig.LobbyStands`: эти 8 скинов, затем `case:Ronin` и `case:Nebula`;
- Shop → Limited: каждые 10 минут показываются 3 скина из этих 8.

Витрины теперь берут цену и способ продажи только из конфига экономики, атрибут PriceKind больше не решает.

### Battle Pass
- Финал — Mythic Kunai Galaxy, PASS ONLY: его нет в кейсах и на витринах.
- Скины трека идут по возрастанию редкости, от Common до Legendary.

### Наборы
Обновлены составы и цены как в RA: Winter R$399, Night R$299, Storm R$99, Frost R$79, Spooky R$79.

### Монеты за место в матче
Добавлено +50 / +30 / +15 за 1–3 место (`MatchConfig.PlaceCoins`). В RA за 1-е место дают +50, у нас этого не было.

## Проверка в Play (2 коротких захода, 0 новых ошибок)
- **Кейсы:** открыто 6 Rookie и 33 Ronin. Выпадают только скины: ни одного ножа, Robux-скина или Galaxy.
- **Покупка ножа:** Tactical купился за монеты, списано 300.
- **Витрины:** `stand:Dragon@Toxic` и `set:Starlight` прошли через PurchaseServer (тестовая выдача в Studio).
- **Battle Pass:** финал (тир 50) забран, ошибок нет.
- **Цены на витринах:** у всех 10 позиций LobbyStands цены верные.

Экран Loadout и магазин глазами не смотрел. Данные проверял в Server.

## Блокер релиза
Robux-продукты не созданы. Open Cloud отказал: не выданы права `developer-product:write` и `game-pass:write`.

Нужно от Daniil одно из двух:
- включить эти права в Studio → Assistant Settings → MCP Permissions, и агент сам создаст 2 Game Pass и 28 Developer Products по таблице §8;
- либо создать их вручную в Creator Hub и прислать id.

Пока все id = 0, в опубликованной игре покупки за Robux не работают. Иконок у продуктов пока нет.

## Вопросы к Daniil
1. Galaxy — Mythic и финал пасса (как Galaxy в RA)?
2. Sugar Rush, Frost Demon и Boo — Legendary? Если сделать их Mythic, Mythic станет 17.
3. Монеты за место 50 / 30 / 15 — ок?
4. Названия наборов: Winter, Night, Storm, Frost, Spooky — ок?

## Нужно от других
- **coder-lb.** В `LobbyStands.luau` поддержать:
  - ключи `case:<id>` (`info.kind = "Case"`, priceKind `"Case"`, открыть Cases);
  - priceKind `"None"` для Galaxy, если он останется на витрине. Лучше убрать его с витрины.
- **Строитель.** Расставить Stand_1..N по `EconomyConfig.LobbyStands`. Сейчас на витринах стоят Galaxy (теперь он из пасса) и скины за монеты или гемы.

## Файлы
- `src/shared/config/{LoadoutConfig,CasesConfig,ShopConfig,EconomyConfig,PassConfig,MatchConfig}.luau`;
- `src/shared/lobbyhub/StandLogic.luau`;
- `src/server/economy/Catalog.luau`: пул Limited, продукты скинов, чеки без намерения покупки;
- `src/server/init.server.luau`: монеты за место;
- копии до правок: `tools/economy/_old_*`;
- сетка скинов: `docs/reports/economy_v1/skins_grid_*.jpg`.
