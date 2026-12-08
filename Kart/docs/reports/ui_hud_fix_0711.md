# Отчёт ui-hud2 — правки Daniil по HUD, 07.11 (вечер)

## Итог
1. **В бою только боевое.** Слой лобби (плитки, офферы, BUCKS, уровень, PLAY) показывается только когда игрок в лобби: атрибут игрока `InLobby = true` (флоу coder'а, `Lobby.SetInLobby`), dev-`LobbyPreview`, или `MatchPhase = "Lobby"` без моего карта. `InLobby = false` или мой карт в матче → только таймер, портреты, килфид, HP, слот скилла, KING и слова по центру (`useMatch.luau`). Счётчик денег и всплывашки «+N» в бою удалены (`Vitals.luau`).
2. **HP-полоса** — новый `hud/HpBar.luau`, три варианта. Общее у всех:
   - толстая скруглённая полоса с тёмной обводкой;
   - заливка от зелёного через жёлтый к красному, тень сверху вниз, блик-полоса, пробегающий shine;
   - **белый хвост урона** с задержкой 0,4 с;
   - красная вспышка и тряска при уроне, «поп» при лечении;
   - синяя обводка при щите, мигание при неуязвимости;
   - крупное число HP;
   - пилюля LV.1/LV.2/KING над левым краем полосы.

   Варианты:
   - **A «Segments»** — сплошная полоса 380×38, тонкие деления по 10 HP, число по центру.
   - **B «Badge»** — круглый значок с белым крестом (цвет = цвет HP), из него полоса 330×30, число внутри слева. Похоже на RIVALS/Arsenal. **Стоит по умолчанию** (`HudStyle.HpVariant = "B"`).
   - **C «Chunks»** — 10 отдельных блоков с толстыми зазорами, крупное число справа.

   Стори: `HP_A`, `HP_B`, `HP_C`, `HP_Variants` (все три сразу, HP гуляет по циклу: урон, щит, неуязвимость, лечение). **Daniil: выбери A/B/C.** Меняется одной строкой в HudStyle.
3. **Валюта BUCKS** — подробно в разделе ниже.
4. **Аватары у всех участников.**
   - Игроки — AvatarHeadShot (rbxthumb, как было).
   - Боты — свой «аватар» без чужих аккаунтов. Сервер, `BotService/Persona.luau`:
     - правдоподобный ник (`xXPandaXx`, `ItsMia76`, `mango_slime39`…) → атрибут `DisplayName`;
     - случайный HumanoidDescription: тон кожи + бесплатные вещи от Roblox — 20 причёсок, 12 рубашек, 7 штанов, иногда кепка или очки. Все id проверены в Studio через `AvatarEditorService:SearchCatalog` (создатель Roblox, цена 0);
     - модель строится один раз через `Players:CreateHumanoidModelFromDescription` и обрезается до головы, торса и плеч с аксессуарами и одеждой → `ReplicatedStorage.BotFaces.F<n>`; у карта атрибут `BotFace = "F<n>"`;
     - персона живёт один матч (на респ та же) и очищается на `MatchPhase = Lobby`;
     - подключение — 3 строки в `BotService/init.luau`.
   - Клиент: `hud/BotFace.luau` готовит модель один раз на id (кэш), каждый портрет получает клон во ViewportFrame (`hud/Avatar.luau`). Пока модель не пришла, показывается буква. Работает в портретах лобби, боя и на подиуме.
   - **В Play проверено:** 8 ботов с никами и лицами (скриншот лобби).

## BUCKS — что переименовано
- **Отображение:**
  - окно «BUCKS SHOP»;
  - тексты «bucks» в окнах, наградах, подиуме («+N bucks banked»);
  - иконки: купюра `rbxassetid://139435282900609` — в цене PriceButton и в балансе магазина; пачка `rbxassetid://138510376717252` — в наградах дня, в оффере лобби и в 3 карточках `Section_Coins` старого KartShop в place (вместо заглушек NEED_ICON_Coins). Ассеты Daniil'а, ничего не загружалось;
  - тексты KartShop в place: Tab/Header «Bucks», карточки «??? Bucks», VIP «+50% Bucks» — 9 текстов. **Daniil: Ctrl+S.**
- **Код UI:**
  - окно `windows/CoinShop` → `windows/BucksShop` (id в Registry/WindowStore = `BucksShop`);
  - `Shared.CoinShopConfig` → `BucksShopConfig` (`BucksCars`, `BucksCarById`, кейс `BucksCarCase`);
  - `UiTheme.Windows.BucksShop`, `UiTheme.Assets.Bucks/BucksStack`;
  - PlayerDataContext: поле `bucks`;
  - `DailyRewardsConfig kind = "Bucks"`;
  - стори `BucksShop*.story`, `KartShop_Bucks.story`;
  - KartShop принимает секцию «Bucks» как алиас (в place она по-прежнему `Section_Coins`).
- **Данные:**
  - `PlayerData.TEMPLATE.Bucks`; **миграция** при загрузке: `migrate()` до Reconcile переносит `Data.Coins` → `Data.Bucks` (складывает) и удаляет Coins;
  - leaderstats → **Bucks**; старый объект Coins удаляется при mirror;
  - `PlayerData.AddBucks`; `AddCoins` оставлен алиасом;
  - в `RoundService/Coins.luau` (`EnsureLeaderstats`) изменены 2 строки «Coins» → «Bucks». **Это файл coder'а** — правка минимальная, coder должен её не потерять.
- **Не переименовано (сознательно):**
  - поле Zap `coins` в `net.zap` (PlayerDataSync, RoundState Top) — нужна перегенерация Zap, за это отвечает coder/lead. В коде помечено, что это BUCKS;
  - матчевые `MatchCoins`, `ItemConfig.Coins.PerKO`, `RoundService.Coins` — серверная логика coder'а. Вопрос дизайна к lead: «денег в бою нет вообще» — убирать ли и начисление за KO в конце матча, или оставить его как награду на подиуме;
  - `ProductConfig.ShopCoins`, id секции KartShop «Coins», Product «Coins.1..3»;
  - VFX/звуки монет (`Fx.CoinsDrop/CoinPickup`, Harpoon) и эффект убийства «Coin Burst» — это эффекты, а не валюта;
  - legacy `Hud/Ui`, `Hud/Theme`, `PlayerState` (комментарии).
- **Lead: правки в docs/contracts.md** (сам контракт не трогал):
  - строки 78–79 «монеты»;
  - 82 атрибут `Coins`;
  - 89 / 99 / 159 Fx Coin* — можно оставить;
  - 155–158 раздел «Монеты» → BUCKS, leaderstats.Bucks;
  - 254 шаблон `Coins` → `Bucks`, API `AddBucks` (AddCoins = алиас).
  - Новое для контракта: атрибут карта `BotFace`, `ReplicatedStorage.BotFaces`, атрибут игрока `InLobby` (true = остров/лобби) — HUD на него опирается.

## Проверки
- Play ~25 с, 1 раз:
  - фаза Intro→Play, 8 ботов с никами и BotFace F1..F8, leaderstats `Bucks=0`, InLobby=true;
  - лобби-HUD с аватарами ботов;
  - ошибок наших скриптов нет (в Output только чужие ассеты, SSL и «LobbyIsland.Spawns is empty» от флоу coder'а).
- Edit, стори: CombatHud (бой без денег и лобби, HP вариант B), HP_Variants.
- Скриншоты в `docs/reports/shots/`:
  - `ui_hud_fix_combat.jpg` (стори боя; боты в Edit без сервера → буквы);
  - `ui_hud_fix_lobby_avatars.jpg` (Play);
  - `ui_hud_fix_hp_variants.jpg` (состояние «щит»);
  - `ui_hud_fix_hp_variants_damage.jpg` (белый хвост урона).
- **Не проверено в Play:**
  - бой с моим картом: игрок стоял в очереди лобби (новый флоу coder'а), HP в Play не видел;
  - смена кадра лица после правки дистанции камеры (крупнее, 1.32→1.12).
- Окна магазинов/инвентаря в Play не открывал — там только переименование.

## Снимки / временное
- Копии до правок: `docs/snapshots/hud_fix_0711/`.
- Временные превью-ScreenGui (`_HpPreview`, `_HpPreview2`, `_HudPreview`, Archivable=false) перенесены в `ServerStorage._to_delete`.

## Вопросы к Daniil
1. HP-полоса: A, B или C? По умолчанию стоит B.
2. Пилюлю роста LV.1/LV.2/KING над HP оставить? Она боевая, поэтому не убирал.
3. Награда «+N bucks» на подиуме после матча остаётся? В самом бою денег нет.
