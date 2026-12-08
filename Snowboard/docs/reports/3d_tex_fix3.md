# 3d-tex-fix3 — «у некоторых досок не прогружаются текстуры» (16.11, place Snowboard Universe 120871643737262, группа J_inx Games)

## Итог
- **В Studio Play все текстуры досок и экипировки загружаются и видны.** Клиент, PreloadAsync по ИНСТАНСАМ (288 MeshPart: Assets.Boards/BoardParts/Gear, Lobby, VfxShowcase): **TextureID 96/96 Success, MeshId 288/288 Success** — и до, и после правки. Кадры: доски DailyLegend/Rookie/Sunset/Pine, деки Pine_Camo/Sunset_Splash/Comet_Synthwave/Glacier_Tiger/Comet_Pixel и 4 шарфа в лобби — все цветные; окно BOARDS — превью цветные.
- **Строка «No asset content representation found while do_not_fallback_to_baseline» — не поломка.** Это первый запрос клиента к *дополнительному* (сжатому/оптимизированному) варианту картинки, которого у Roblox ещё нет; клиент тут же берёт оригинал (baseline) → Success и картинка видна. Доказательство: 12 картинок, перезалитых сегодня **от группы**, в первом же Play дали ровно ту же строку для каждого id и при этом Success и видны. Строка появляется для id, которых ещё нет в локальном кеше Studio (поэтому список «плавает» от сессии к сессии).
- **Приватность ассетов (гипотеза б) — не причина в Studio Play.** Все наши меши/картинки от user 7814861363 (сотни id) грузятся в опыте группы (universe 10776590626). В Output нет ни одной ошибки прав (у Asset Privacy своя кликабельная ошибка). Ограничение: включена ли у аккаунта 7814861363 опция «Asset Privacy» (Restricted при создании), через наш Open Cloud проверить нельзя — scope `asset-permissions:write` / asset-delivery не выданы. По документации ассеты, созданные до включения опции, Open Use; свои ассеты всегда доступны в своих играх, а игра группы — не «своя» игра пользователя.
- **Decal вместо Image (а) — нет:** все проблемные id = `assetType Image`, Approved, Active, creator user 7814861363 (как и рабочие, залитые в ту же минуту: Scarf_Candy 76929213819983 ✗ и Deck_Comet_Pixel 107119521074748 ✓ — метаданные одинаковые).
- **203785492 «Asset type does not match»** — не наш: в place и src ссылок нет (проверены все строковые свойства, атрибуты и Source скриптов), запрос шлёт сама Studio (вывод lead-log 10.11 подтверждён).
- **Ложные Failure в Edit:** в Edit-сессии 80 id мешей досок = Failure с «Asset type does not match» — это кеш от проверки лида строкой MeshId через PreloadAsync (меш запрошен как картинка). В Play те же меши Success. Edit-статусы этой сессии Studio не использовать.
- **PreloadAsync-счётчик `[Loading] failed assets: 109`** — это пустые ContentId `""` (109 колбэков с пустым id), а не реальные ассеты.

## Что сделано (профилактика: перенос под группу)
12 картинок из списка лида перезалиты через Open Cloud **от группы 435795083** (исходники + 1 пиксель (0,0) R+1, чтобы не сработала дедупликация): `assets/models/fix3/*.png`. Все Approved, Active.

| Что | старый id (user) | новый id (группа) |
|---|---|---|
| DailyLegend_Board | 113585074065025 | 101737826182609 |
| Rookie_Board | 112106039421595 | 121361482496383 |
| Sunset_Board | 92074545269164 | 100588965972408 |
| Pine_Board | 122693562169537 | 114595542295675 |
| Gear.Neck.Scarf_Candy | 76929213819983 | 113514022518721 |
| Gear.Neck.Scarf_Aurora | 119777834279824 | 131750386026293 |
| Gear.Neck.Buff_Pine | 139414039071857 | 102500629945518 |
| Gear.Neck.Scarf_Hero | 124908349413795 | 128013461115779 |
| Deck_Pine_Camo | 92606888672390 | 137217445623672 |
| Deck_Sunset_Splash | 74798890096082 | 116921858645090 |
| Deck_Comet_Synthwave | 74619753513713 | 117161689828907 |
| Deck_Glacier_Tiger | 96290274651015 | 99969887512827 |

Замены в place (Edit): 20 TextureID (ReplicatedStorage.Assets 12, ServerStorage._Snapshots 8) + атрибут `TextureId` у 4 моделей BoardParts.Deck_*. В Lobby/VfxShowcase/src старых id нет. Повторный Play: 96/96 текстур Success, кадры цветные.

## Таблица (Play-клиент, после замены)
Все доски Assets.Boards (30+), BoardParts (Deck_*/Binding_*), Gear (Helmets/Goggles/Neck/Backpacks/Gloves), витрины Lobby: TextureID = Success, MeshId = Success. Не-Success: 0.

## Если Daniil всё равно видит серые доски
1. Где именно (Studio Play или опубликованная игра / телефон) и какая доска — нужен скрин.
2. В опубликованной игре: Creator Hub → игра Snowboard Universe → Configurations → **Permissions** — проверить, нет ли там просьбы дать доступ к ассетам; и аккаунт → Settings → Advanced → **Asset Privacy**: если «restrict assets on creation» включён — все наши ассеты после включения Restricted и в игре группы на живых серверах не покажутся (в Studio при этом грузятся). Тогда: либо выдать вселенной 10776590626 доступ (Permissions → Enter asset IDs, массово — Asset Manager), либо дать агенту scope `asset-permissions:write` в Assistant → MCP Permissions (одним PATCH-запросом выдадим), либо перезалить всё от группы.
3. Перезапустить Studio (сбои сети SslConnectFail уже бывали, Failure кешируется на сессию).

## Иконки товаров (вопрос лида)
Моя диагностика **не подтверждает**, что ассеты пользователя не работают в опыте группы — в игре они грузятся. Почему иконка (97226023996045, user 7814861363) не видна у товара группы в Creator Hub, отсюда проверить нельзя. Вероятно, это отдельное правило Creator Hub/Asset Privacy для иконок товаров группы; проверка — Daniil открывает иконку в Creator Hub → Permissions (Restricted/Open Use). Если Restricted — иконки надо перезалить от группы (или Open Use). Иконки не трогал.

## Studio
2 Play (~1.5 мин + ~1 мин; временный клиентский `__TexFix3Shot` удалён, UiDevWindow только в Play); RideDevAutoStart/Armed/SkipLoading = nil; Shared не трогал; Place НЕ сохранён (Daniil сохранит — в place заменены id).
