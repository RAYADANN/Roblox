# UI v4: этап 7, Battle Pass — бэкенд и окно (bpass, 22.11)

Источник: `RA_UI_SPEC.md` B5 / E6, скрин `ra_full/10_battlepass.png`, `docs/ui_plan.md`, `eco_stage5_backend.md`.
Studio: только «Blade Arena». Лок `bpass 21:39 мск` взят после того, как ui-shop освободил свой (свой лок ui-shop не перезаписывал и чужой Play не останавливал), снят в 21:48. Place не сохранял, ничего не удалял. Файлы ui-shop / tasks / ranked не трогал. Общие файлы перед правкой перечитаны с диска, правки точечные.

## 1. Бэкенд
- **Сезон 1** (`PassConfig.Season`): имя «Season 1 · Cold Steel» — предложение, конец 2027-01-01 00:00 UTC, таймер «Season ends in». 50 тиров, 1000 Pass XP за тир. Тир 1 открыт сразу, как в RA. Потолок — 49 000 XP.
- **XP:** матч 30, победа (1-е место) 80, задание 120 (RA: «+80 a win · +120 a task»).
  - Матчи и победы берутся из `MatchServer.Ended`.
  - Задания: сам их не считаю. PassServer слушает `QuestServer.Claimed`, если сигнал есть. Пока его нет, слушает XP-событие уровней с причиной `"quest"` (обёртка `LevelServer.addXp` внутри PassServer, файлы tasks не тронуты). **Просьба к tasks** (записана в контракт): добавить `QuestServer.Claimed:Fire(player, kind, id)`, тогда запасной путь отключится сам.
- **Дорожки** (`PassConfig.Track`, всё в данных):
  - FREE: монеты 50–200 и Daily Case (Rookie) каждые 5 тиров, тир 50 — Crown.
  - PASS: 9 одобренных скинов (Epic/Legendary), кейсы Rookie/Crown/Nebula/Ronin, монеты 150–600, гемы 10–50.
  - Финал (тир 50, PASS ONLY) — **заглушка `Kunai@Galaxy`** (`PassConfig.Finale.stub = true`): одобренный Legendary, сейчас он продаётся и в Loadout.
- **Покупки за Robux** (Developer Products, id = 0 — плейсхолдеры в `EconomyConfig.DevProducts`):
  - пасс `BattlePass` R$ 399;
  - `+1 TIER` R$ 29, `+10 TIERS` R$ 199 (SAVE 31 % считается из цен).
  - Пасс сделан продуктом, а не Game Pass, потому что он сезонный и дарится. Подарок — тот же продукт с `giftTo`, через GiftPicker магазина.
  - Покупка идёт через существующий PurchaseServer: идемпотентный чек, подарки, оффлайн-доставка и Studio-фейк уже работают. Для этого в `Catalog` добавлен общий хук `Catalog.registerKind(kind, …)`; ranked может так же подключить `rp:`.
- **CLAIM:** проверка и выдача в одном `mutate` (`PassLogic.claim` + `ShopLogic.grant`). Дубликат скина превращается в монеты, как в кейсах.
- **Задним числом:** после покупки пасса PASS-награды уже открытых тиров становятся CLAIM. Текст витрины: «Buy now and claim the N you already earned».
- **Сеть:** `PassRequest`, `PassClaim`, `PassSync`, `PassEvent`. Zap 0.6.29 перегенерирован в облачном контейнере. Перед этим проверил, что старая схема даёт тот же код: разница только в порядке типов.
- **Тесты Lune:** `tests/PassLogic.test.luau` — **7/7**.

## 2. Окно (по RA 10, design px = px кадра RA 1009)
- Каркас PageFrame: заголовок «Battle Pass» + подзаголовок с именем сезона, валюта, док. Справа сверху «Season ends in ⏰ 39d 02h».
- **Слева — витрина 440×709:**
  - лучи и свечение цвета редкости финала;
  - **настоящая 3D-модель** финального скина (KnifeViewport), искры;
  - чип «TIER 50 · FINALE», радужный разделитель, «LEGENDARY KUNAI · PASS ONLY», «Galaxy», описание;
  - **GET PASS** (жёлтая, R$ 399 в тёмной таблетке) + синий **подарок**. С пассом кнопка становится «PASS ACTIVE».
- **Сверху:** жёлтый билет «TIER N» 101×72, «Pass XP · +80 a win · +120 a task», полоса 408×26 «446 / 1,000 XP», «+10 TIERS ⊙199» с наклонным «SAVE 31%» и «+1 TIER ⊙29». На последнем тире кнопки выключены.
- **Лента:**
  - ряд PASS: метка ARENA PASS (корона, замок или галочка) и карточки 150×232: арт по редкости, скины — 3D-нож, замок в тёмном кружке;
  - номера 150×55: пройден — зелёный с белой рамкой, следующий — заливка и «44%», дальше — тёмные;
  - ряд FREE: метка FREE и карточки 150×190;
  - доступная награда — зелёная рамка со свечением и кнопка **CLAIM**; забранная — затемнена, с галочкой.
- **Снизу — мини-карта сезона:**
  - «SEASON», [Q], рамка видимой страницы, линия прогресса, ромбы-вехи каждые 5 тиров цветом редкости PASS-награды, большой красный ромб финала, [E];
  - клик по ромбу переводит туда ленту, Q/E и клик по клавишам листают страницу, колесо мыши — по одному тиру.
- **Анимации (Motion кита):**
  - лента едет пружиной `slide`, вместе с ней рамка на мини-карте;
  - XP докручивается: полоса, номер билета и заливки номеров; при переходе тира полоса заполняется и начинается заново;
  - Claim: карточка подпрыгивает (pop), монеты и гемы вылетают веером к валютной плашке, кейс или скин поднимается и гаснет (`PassFly`), звук;
  - блоки окна появляются лесенкой (Appear).
- **Адаптивность (один UI):** видимых тиров 7…4 по ширине холста, затем UIScale тела. На 16:9 — 7 тиров при масштабе 1.
- **Бейдж дока Pass** = число наград, готовых к CLAIM. Заглушка `StubBadges.Pass` снята.
- **Ромбы:** по правилу «не рисовать кодом» сделал 3D-ромб в Blender (`tools/blender/ui_icons/i_diamond.py` → `assets/ui/icons/ic_diamond.png`, белый, красится ImageColor3). **Не загружен:** способ загрузки (Open Cloud) мне не известен. После загрузки нужно вписать id в `PassData` (`DIAMOND_ID`). Пока на месте ромбов стоит 3D-гем кита.

## 3. Проверка (Play, 3 короткие сессии ≤ 30 с работы, 21:39–21:48)
- Первая сессия: сервер не загрузился из-за чужой ошибки — у ranked ещё не было `match/MatchMode`. Через 2 минуты файл появился, дальше всё работало.
- **Тест-хук** `ServerScriptService.PassDev`:
  - `xp 2500` → тир 3;
  - `claim 1 free` → ok, повтор → отказ, `claim 2 prem` без пасса → отказ, `claim 4` (закрыт) → отказ;
  - `buy bp:Premium` → premium, тиры 1–3 PASS стали claimable, повторная покупка → owned;
  - `claim 1 prem` → скин Fang@Rift в инвентаре; `claim 2 prem` → +150 монет; `buy bp:Tier10` → 2500 → 12500 XP (тир 13).
- **XP за задание:** `QuestDev claim daily d_streak` → Pass XP 12500 → 12620 (+120), в логе `[Pass] +120 XP (quest)`.
- **Клиент:** `PassSync` дошёл, бейдж дока Pass = 23, затем 1 (совпадает с сервером). Окно смонтировано с живыми данными: CLAIM по `prem:3` → событие `claimed`, карточка обновилась, вылетело 7 монет. Билет показывает «TIER 13».
- **Ошибки моего кода: 0.** В логе только чужое: `RankedClient:61 attempt to call a nil value` (ranked, в работе), TexturePack, DataStore в Studio. Предупреждения `[ZAP] events in queue` — артефакт моего теста: из консоли поднималась вторая копия NetClient. В игре их нет.
- **Глазами не проверено:** экран ПК заблокирован, Studio не рисует кадр (ViewportSize 1×1). Анимации Appear/Flipper в таком режиме не шагают, поэтому скриншотов и раскадровок нет. Размеры выставлены по px RA (кадр 1009): карточки 150×232/190, шаг 161, номера 150×55, витрина 440×709, кнопки 238×60 / 216×60, полоса 408×26. По дереву в Play размер карточки = 150 design px.

## 4. Файлы
- Новые:
  - `src/shared/config/PassConfig.luau`, `src/shared/pass/PassLogic.luau`;
  - `src/server/pass/PassServer.luau`, `src/server/pass/PassDev.luau`;
  - `src/client/pass/PassClient.luau`, `src/client/PassBoot.client.luau`;
  - `src/client/ui/ra/pass/{PassData,PassParts,PassPromo,PassPage,PassFly}.luau`;
  - `tests/PassLogic.test.luau`, `tools/blender/ui_icons/i_diamond.py`, `assets/ui/icons/ic_diamond.png`.
- Точечные правки общих файлов:
  - `net.zap` + NetServer/NetClient (перегенерированы);
  - `server/init.server.luau` (запуск PassServer/PassDev);
  - `server/economy/Catalog.luau` (`registerKind`);
  - `shared/config/EconomyConfig.luau` (3 продукта);
  - `shared/types/PlayerData.luau` (`bpass`);
  - `ui/ra/lobby/LobbyRoot.luau` (страница Pass + бейдж);
  - `tests/init.luau`;
  - `docs/contracts.md` (раздел «Battle Pass»).

## 5. Решения за Daniil
1. Финальный эксклюзив PASS ONLY: сейчас заглушка Kunai@Galaxy, нужен свой скин.
2. Имя сезона, состав наград, суммы, XP (30 / 80 / 120). Давать ли XP за вехи Playtime: сейчас каждая забранная награда заданий даёт +120.
3. Цены: пасс 399, тир 29, 10 тиров 199. Нужно создать продукты в Creator Hub и вписать id.
4. Загрузить иконку ромба `ic_diamond.png` (или разрешить мне, если есть способ).
