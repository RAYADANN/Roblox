# Lead-log — Snowboard
- 09.11 21:05 lead: GDD v1 записан (docs/GDD.md), каркас стека развёрнут (копия конфигов и Wally-пакетов из Kart, Zap net.zap + сгенерированный код, Boot-скрипты).
- 09.11 21:15 lead: решения по открытым вопросам (GDD §12), интерфейсы ролей в contracts.md. Запуск: research-refs, coder-ride, coder-systems, level-designer (Studio-замок), 3d (Blender-замок).
- 09.11 21:25 lead: запущены research-refs (sonnet), coder-ride, coder-systems, level-designer (Studio), 3d (Blender). Id досок зафиксированы в contracts.md.
- 09.11 21:30 lead: Daniil (21:12) — реалистичная езда, процедурные анимации наклона/корпуса, камера за телом; предложил R6. [Решение lead] оставить R15: у R6 нет колен, локтей и таза — нельзя ни присесть/закантоваться реалистично, ни ломать кости по частям ног/рук (основа денег за крах). Передано coder-ride и coder-systems.
- 09.11 lead: готовы доски (8) и кит окружения (24 FBX) — ждут «да» Daniil на загрузку.
- 09.11 22:02 lead: level-designer сдал Zone1 (4500 studs, 90 TrackNode) и лобби. Таблички — на английском [Решение lead, язык игры англ.]. Рискованная линия 40 — оставляем до игры Daniil. Запуск builder (Studio).
- 09.11 22:46 lead: coder-ride v1 и coder-systems v1 сданы (без Play — Studio занята builder). Экономика: финиш Zone1 ≈1100, доски 1500–40000, Zone2/3 = 6000/25000 [Решение coder-systems, принято lead]. Запущены ui (код) и coder-ride-fix (sonnet). Для Daniil: R15 в Game Settings, API Services, ID Robux-товаров.
- 09.11 22:59 lead: builder сдал мир v1 (10.6k Parts, без кадров — screen_capture таймаутит). Запуск tester (sonnet) на Play-проверку.
- 09.11 23:01 lead: tester — загрузка чистая, R15 работает (серверный запасной путь), автостарт не сработал (StreamingEnabled). Запуск coder-fix (sonnet).
- 09.11 23:05 lead: полный цикл заезда работает (отсчёт → езда 30→51 → крах 355 m, 4 кости, $385 → рестарт). Запуск vfx (Studio) и sound (sonnet, только файлы).
- 09.11 23:30 lead: vfx v1 (34 шаблона, Fx наполнен, Ambient) и sound v1 (20 кандидатов в SfxConfig, ждут «да» Daniil) сданы. Ждём ui.
- 09.11 23:33 Daniil: [Утверждено] все эффекты вывести в Workspace на просмотр/правку. [Утверждено] управление слишком лёгкое — сделать тяжелее и реалистичнее: легко перевернуться и сломать кости, наклон вперёд = больше разгон, «как в жизни», в этом весь смысл. Запуск vfx-showcase (sonnet) и coder-ride v2 (opus).
- 10.11 00:35 lead: coder-ride v2 сдан (наклон=физика, кант с зацепом/выносом, жёстче баланс, F8-панель, Difficulty.Level). Контракт обновлён (crashType, angularVelocity, EdgeLean, Danger, greenHalf).
- 10.11 11:45 Daniil: управление «детский симулятор» — нужны настоящие toe/heel канты, ведущая нога/Switch, торможение, зрелищное падение. lead: GDD §4-bis (езда v3 + падение v2). Запуск coder-ride v3 и coder-crash v2 параллельно (разные файлы).
- 10.11 11:44 Daniil: [Утверждено] агентам можно брать Studio на короткие проверки и смотреть YouTube-ролики падений/катания — всё, что помогает понять. [Утверждено] камера: не статичная — «продолжение игрока»: вправо — камера чуть вправо, вперёд — чуть вперёд, больше движения. [Утверждено] скорость сильно увеличить.
- 10.11 12:18 lead: coder-crash v2, ui stories (41+), coder-ride v3, integration-v3 сданы. Долг: Controller.luau 818 строк — разбить; настройки не сохраняются в профиль; варнинг ассета 203785492 (иконка из Kart-UI, тип не совпадает); звуки ждут «да» Daniil; FBX досок/кита ждут «да» Daniil.
- 10.11 12:40 Daniil: скучно → [Утверждено] трюки+комбо, парк, общий спуск, лобби наверху и drop-in без Play. lead: GDD §3-bis, contracts v4. Запуск: level-designer v2 (Studio), coder-ride v4, coder-systems v2, ui v2.
- 10.11 12:50 Daniil: [Утверждено] направление SSX + рэгдолл/кости, рок/металл, звук ключевой. GDD §0-bis. Запуск research-ssx и sound-v2; правки level-designer v2 и coder-ride v4 на лету.
- 10.11 13:11 lead: level-designer v2 сдал SSX-парк (11960×4625, 5 DropIn, хафпайп, ярусы, обрыв). [Решение lead] высота горы оставлена; арка drop-in — «PEAK 1» до решения Daniil. Запуск builder v2.
- 10.11 13:15 Daniil: карта — «тупой спуск вниз», в SSX всё иначе → [Утверждено] делать карту на Terrain с разными путями. lead: остановил builder v2; ride v4 сдан (трюки/Hype/Uber/грэбы, AirGravity 60). Следующий шаг: level-designer v3 — 2–3 варианта раскладки на Terrain (схемы+3D-превью) на выбор Daniil ДО стройки.
- 10.11 13:26 Daniil: нет музыки в игре; трюки слабые (только 180/360) → GDD §3-ter «Трюки v2 как в SSX». Запуск audio-debug (Studio) и coder-tricks v5.
- 10.11 13:29 Daniil: доски «как школьник делал» → переделка 3d-boards v2 по референсам SSX и реальных досок 2026, цель — хочется купить. lead: в игре сейчас Part-заглушки (FBX не загружены), Blender v1 тоже слабый (плоско, текст на базе, простые крепления).
- 10.11 13:31 Daniil: [Утверждено] доски v1 из Blender — «отличные, оставляй». Плохо выглядят только временные Part-доски в игре. v2 отменён.
- 10.11 13:32 Daniil: [Утверждено] всё, что делаем в Blender, загружать в Roblox без отдельного разрешения, если нет ничего запрещённого. Запуск 3d-import: доски → кит окружения.
- 10.11 13:41 Daniil: [Утверждено] строить вариант C «Пик» на Terrain для просмотра. lead: Rojo ServerStorage._TerrainData → tools/terrain_data. Запуск terrain-builder (C).
- 10.11 13:46 lead: 3d-import — 8 досок и 24 модели кита загружены (Open Cloud, Approved), Assets.Boards/Props; доски в игре.
- 10.11 14:00 lead: coder-tricks v5 сдан (офф-аксис, 8 грэбов+твик, 6 Uber, свой проигрыватель поз, Terrain-поверхность). Запуск trick-presentation (vfx+ui+sfx хуки, файлы).
- 10.11 14:09 lead: trick-presentation сдан (11 Fx-хуков, HypeMeter, восклицания, BOOST на тач, звуки-кандидаты). Play-проверка — после terrain-c (очередь tester).
- 10.11 14:19 lead: terrain-c остановился (данные 19 модулей синкнуты, снимок level-v3_before есть, Mountain убран, Terrain не записан). Daniil: [Утверждено] перезапуск — terrain-c2.
- 10.11 14:50 Daniil: правки после Terrain C (скорость, стенки-трамплины, UI, кино-камера, кикеры выше, цель). Запуск coder-ride v6 и ui v3; кикеры/стены — terrain-c2.
- 10.11 14:52 lead: terrain-c2 сдал карту C (кикеры выше: гиганты 3.4–6 с, стены с радиусом перехода 24–26; порог пещеры срезан вручную — повторить при пересборке). Все модули ready.
- 10.11 14:55 Daniil: [Утверждено] объём недели — только спуск; очки крутости = счёт → Cash; уровни; кастомизация доски/райдера; эффекты; пропуски; Revive 9 R$; Replay. Запуск: 3d-gear (Blender), coder-systems v3 (экономика/уровни/инвентарь/монетизация), coder-replay. ui v4 и builder-пьедесталы — после ui v3 и ride v6.
- 10.11 15:04 lead: ui v3 (центр свободен, палитра 3 цвета) и ride v6 (скорость ×1.62, стенки-квотерпайпы Ride/Wall, кино-камеры езды/краха) сданы. [Решение lead] offtrack-крах ослаблен (kill-plane / >800 studs >3 с) — передано coder-systems v3 вместе с MaxSpeed 300 и багом writeu32 nil.
- 10.11 15:09 lead: replay сдан (30 Гц, 5 камер, панель). Блокер у coder-systems: RunResult не уходит (Invalid enumerator + writeu32 nil). [Решение lead] EXIT из повтора → на экран итогов (можно пересмотреть).
- 10.11 15:14 lead: coder-systems v3 сдан (блокер итогов исправлен, Style, уровни, косметика 52, кейсы, VIP/x2, Revive 9/19/29, Podium). Запуск ui v4 и builder-podium.
- 10.11 15:43 lead: ui v4 сдан (итоги Style+REPLAY, REVIVE, LevelUp, LOCKER, кейсы, таблички пьедесталов), builder-lobby-c сдан. [Решение ui] плитка BOARDS → LOCKER. Долг: casePity в Data, Edge на Deck_*, графики только Rookie/Pine, пустая розовая вывеска в лобби, DAILY не в кадре, warn LobbyReturn, ассет 203785492, Fx_<Slot> эффекты (vfx) не сделаны. Следующее: tester интеграционный.
- 10.11 16:02 lead: asset-fix — текстуры Gear/Deck_*/Binding_* (загружены после 12:11Z) Roblox ещё не обработал («No asset content representation»), не наш баг; перепроверить через несколько часов, иначе перезалить. 203785492 — запрос самой Studio, не игры (прежняя пометка про Kart-иконку неверна). Неиспользуемые ассеты: Decal 132508025779014, Image 89459255329487.
- 10.11 16:40 Daniil: правки 16:35 (GDD). Запуск: coder-ride v7 (анимации, Uber доступнее, камера ближе), coder-systems v4 (косметика end-to-end, доска крупнее, поза статуи), ui v5 (Style и комбо видимее), 3d v3 (Blender: посадка на стандартную голову, фантазийные доски и косметика); VFX — режим одобрения.
- 10.11 17:03 lead: vfx-cosmetics — код готов (18 эффектов 6/4/4/4 + TrailBasic, Approved=false до одобрения Daniil; причина «trail не меняется» — лента v1 почти невидима, переделана на стандартный Trail). Выставка/кадры не сделаны: Studio занята Play Daniil. ui v5 сдан.
- 10.11 17:18 lead: coder-ride v7 сдан (8 разных грэбов, 3 стиля спина, 9 поз в воздухе, позы ollie/посадки/рельсов, Hype ×2 быстрее, камера ближе на ~35%). Долг: камера в Play 14 studs вместо 9–11; подсказка UBER по UberWindow (ui).
- 10.11 17:36 lead: coder-systems v4 сдан (косметика end-to-end работает — у Daniil просто не было надетых вещей; волосы сквозь шлем починены; доска ×1.3; позы статуй; casePity; Uber-ретранслятор; каталог 18 досок + Mythic). Запуск ui v6 и small-fix scale. Ждут Studio: выставка VFX (одобрение Daniil).
- 10.11 17:43 lead: ui v6 и scale-fix сданы. Studio свободна — запуск vfx-showcase2 (ряд COSMETICS для одобрения Daniil).
- 10.11 18:16 Daniil: [Утверждено] 6 трейлов (Approved снят lead). Landing/Uber/Finisher — «слабенькие, фигня» → переделка vfx v2. Камера краха сбоку — «ужасно» → новые ракурсы. Вопрос цели заездов — предложение lead.
- 10.11 18:26 Daniil: правки 18:24 (GDD). Запуск coder-ride v8 (Uber-цепочки, зум камеры, меньше тряски), sound (аплодисменты), level v4 (сглаживание C + вторая карта «Ущелья» как Zone2).
- 10.11 18:40 lead: crashcam сдан (3 стиля, по умолчанию 2 Impact; F8/CrashCamStyle). sound crowd — кандидаты, ждут Daniil. Запуск crash-fix (крах обрывается через ~3 с в полёте).
- 10.11 19:08 lead: плановая проверка текстур Gear/BoardParts — не удалась (Play закрылся во время вызова, затем Studio не ответила 80 с). Повторить, когда Studio свободна.
- 10.11 19:11 lead: crash-fix сдан (обрыв краха — DevStart рестарт через 3 с; REVIVE после остановки/на 4-й с). Замечено: в Edit нет DropIn зоны 1 (level v4 в работе) — предупредил.
- 10.11 19:11 lead: coder-ride v8 сдан (Uber-цепочки, зум 6–24, тряска камеры убрана). Запуск small-fix: сохранение CamZoom (systems) + тач-зоны Active (ui).
- 10.11 19:34 lead: vfx v2 (12 эффектов крупные, 3D-слой FxShapes) — ждут «да» Daniil. level v4: C сглажена (кривизна 0.71–0.91 → 0.15–0.36), карта 2 CANYONS построена (+8000 по X). Запуск zone2-wire (пад, доступ, направление drop-in).
- 10.11 19:39 lead: tester — zone 2 работает (перелёт, drop-in, заезд 117→164); текстуры Gear/BoardParts обработаны Roblox (30/30 Success). Мелкие варнинги: RunStartReq 215 studs from DropIn (автотест), [Shop] Busy nil, ассет 122693562169537 без представления.
- 10.11 19:45 Daniil: карта 2 CANYONS отклонена (высокие стены — ошибка брифа lead: не ограничил высоту). Убрать в снимок; level v5 — несколько версий по правилам GDD «Карта: правила рельефа».
- 10.11 19:58 Daniil: камера на карте C всё ещё трясётся — «ужасно, напрягает»; эффекты кроме трейлов — «как школьник», не брать RIVALS, найти лучшие по VFX игры Roblox и сделать так же. Запуск camera-jitter (диагностика замером) и vfx v3 (референсы лучших VFX Roblox 2026 → шаблоны из проф. текстур/флипбуков).
- 10.11 20:17 Daniil ушёл, lead решает сам. [Утверждено] доска не должна «прилипать» к земле — отрыв на перегибах по физике (передано camera-jitter, та же зона Ride).
- 10.11 20:36 lead: coder-ride v9 сдан. Тряска — рассинхрон шагов Heartbeat/RenderStep (−0.95 корр.), исправлено: камера 0.31°→0.04°. Прилипание — snap 2.5 studs на каждом шаге; теперь отрыв по прогнозу баллистики, snap только на вогнутых. Добавлено сопротивление воздуха >265, предел 280.
- 10.11 23:01 lead: level-v5 и vfx-v3 остановились молча (v5: превью 3 версий есть, стройки нет; vfx v3: ничего). Мой недосмотр — проверять статус агентов по lock/отчётам. Daniil: езда нравится. [Утверждено] открыть туннель-пещеру на главной линии C (сейчас ледяная стена); шлем НЕ должен снимать головные уборы аватара — надевать поверх. Перезапуск: level v5b, vfx v3b, gear-fix.
- 10.11 23:28 Daniil: превью v5 не подходят — нет стен; [Утверждено] стены между линиями той же высоты, что борта главной линии C (как трамплины); другая тематика у каждой карты. Передано level v5b.
- 10.11 23:29 Daniil: по новой карте сам посмотрит и скажет — стройка Zone 2/3 на паузе; level v5b делает только туннель C.
- 10.11 23:30 Daniil хочет прогон новой карты — её нет в Studio. level v5b: после туннеля — одна карта Zone 2 по правилам (стены как у C между линиями + тема). После — lead запускает Play с RideDevAutoStart=2 для Daniil.
- 10.11 23:58 Daniil: [Утверждено] карта Zone 2 SUNSET PINES — «нормальная, оставляй пока».
- 11.11 00:10 lead: vfx v3b сдан (FxPro: flipbook, кольца-текстуры, Beam-молнии; пак Euphoric 112672322113504; референсы JJS, TSB, Sol's RNG, Anime Vanguards). Ждёт «да» Daniil. Лишние паки: 9872152586, 112565725809100, 99987311514598.
- 11.11 12:02 Daniil: [Утверждено] вернуть кнопку PLAY с выбором карты (PEAK/SUNSET PINES) и точки старта (DropIn-линии). Запуск play-menu. Studio не подключена к MCP — превью VFX после подключения.
- 11.11 12:08 Daniil: решения 12:06 (GDD). Запуск: quests+playtime+boards (systems/ui), lobby-interact, vfx-showcase-fix, zone-lighting.
- 11.11 12:21 lead: play-menu сдан (PLAY/QUICK PLAY, окно карт и 5 линий, PlayService, AGAIN=тот же старт). Зона 1 = PEAK. lobby-interact сдан.
- 11.11 12:33 Daniil: монетизация v5 (GDD). Запуск: bugfix (автозапуск в лобби, QUICK PLAY), 3d boards v4 (5 кейс + 3 Robux, Secret), monetization v5 (systems). ui shop v7 — после systems. Lobby showcase — после 3d.
- 11.11 12:44 lead: progression сдан (22 шаблона заданий, список справа, награды за время 12 слотов (копятся за день), TOP SPENDERS/MOST PLAYED). [Решение progression, принято lead] награды за время — за день, забирать в любом порядке; задания — автозачисление.
- 11.11 12:53 lead: bugfix сдан — причина автозапуска: RideDevAutoStart=2 оставлен visual-fix; защита Armed; QUICK PLAY убран.
- 11.11 12:54 lead: visual-fix сдан — выставка играет в Edit (строка Command Bar в visual_fix.md), обводки убраны (снежинка 575880543→1190797289, LightEmission 1), закатный свет Zone 2 по атрибуту Zone. Долг: cosmetic 18/23 — 5 новых эффектов без шаблонов (монетизация v5) → vfx позже.
- 11.11 12:59 lead: monetization v5 сдан (32 товара, Secret Case 99/279/849 R$, наборы 5, витрина недели, доски за R$ 199/449/799/1499, Starter 99, Cash-наборы). [Решение monetization, принято lead] цены наборов/витрины/Secret Case. Запуск ui shop v7 и vfx v4 (5 новых эффектов).
- 11.11 13:03 lead: boards-wire сдан (8 досок в конфигах, статы ≤ Dragon, BoardAnim). Долг: Weekly-доски WeeklyAurora/WeeklyCandy/WeeklyTiger — плейсхолдеры, нужны модели 3d.

## 11.11 — builder: витрина PREMIUM BOARDS (принято)
- workspace.Lobby.RobuxShowcase справа от DROP IN: 5 постаментов (Celestial R$1499 Mythic, Phantom R$799 Mythic, Secret Case/Prism Seraph R$99, Comet R$449 Legendary, Neon Viper R$199 Epic), неон-кольца по редкости, клиентское вращение, зоны LobbyInteract (Opens=Shop, Section, Product).
- Старая витрина BOARDS сдвинута; добавлен Lobby.Zone_Shop. Кадры отправлены Daniil.
- Слабые места: таблички с телефона читаются с ~30 st; лучи днём не видны. TAP TO BUY поверх досок → передано ui-shop-v7.

## 11.11 — vfx v4 сдан (ждёт одобрения Daniil)
- TrailSakura, TrailNeon, TrailVoid; FinStarburst, FinSnowman. Approved=false, cosmetic 23/23, 0 ошибок. Выставка обновлена.
- Найдено в старых: Star4 даёт квадрат (LandStars, UberFrost, FinConfetti), ShockBurst лучи обрезаны (UberGalaxy, FinConfetti) → отдельный заход после решения Daniil по v3.
- Текстуры из Creator Store (не наша загрузка): 243344623 сакура, 11932370255 снеговик.

## 11.11 — 3d weekly boards (принято)
- WeeklyAurora "Polar Light" 88097902063212, WeeklyCandy "Candy Rush" 104342353909392, WeeklyTiger "Tiger Claw" 119307229300573; Placeholder снят.
- Решение лида: имена оставляем из BoardConfig. TODO coder: перелив Aurora ограничить зелёный→фиолетовый (сейчас весь спектр).

## 11.11 — ui shop v7 (принято с правками)
- 7 вкладок FEATURED/PASSES/BUNDLES/WEEKLY/CASES/BOARDS/CASH, Secret-редкость, CONTENTS, открытие из витрины лобби с подсветкой товара. Тест-покупка Comet ок.
- Лид заметил на телефоне: заголовок «Featured» наезжает на «SHOP»; превью досок в Secret Case крошечные → отдельный агент ui-fix.
- Открыто: FPS телефона (~50 ViewportFrame), открытие из витрины в живой игре не проверено (мешал DAILY).

## 11.11 13:30 — Daniil: правки
- Weekly-доски оставляем. Эффекты (ауры) для досок Legendary / Mythic / Secret — ресерч + свои идеи, на одобрение.
- Инвентарь: статы досок под превью (полоски, сравнение) → агент ui-inventory-stats.
- Витрина PREMIUM BOARDS: постаменты и билборд «выглядят ужасно» → переделать по образцу Deagle Arena (скины за Robux в лобби) и лыжной игры Roblox; можно Toolbox.
- Лобби: компактнее, убрать Pine Ridge / Ice Canyon. Оставить: пьедестал (топ игроков), PREMIUM BOARDS, обычный BOARDS + украшения (ёлки). Сейчас «мусор в рандомных местах».
- План: ресерч референсов → показать Daniil → builder перестраивает лобби+витрину одним заходом; vfx ауры досок.

## 11.11 — ui inventory stats (принято, без кадров)
- Locker/BoardStats.luau: SPEED/STABILITY/GRIP полоски + дельта к надетой. Превью 400→252 px.
- TODO: кадр телефона, когда Studio свободен (builder/vfx); текст ~11 px — поднять, если Daniil скажет мелко.
- ui shop fix: Featured/SHOP наложение и превью кейсов — исправлено, кадр ок.

## 11.11 13:56 — Daniil: магазин/HUD/экономика
- Магазин: x1/x3/x10, POPULAR, MYTHIC+ GUARANTEED — на кнопках; крупнее R$-иконка и цена; зачёркнутые цены и −N% не обрезать.
- Два магазина: ROBUX SHOP (кнопка HUD + Robux-витрина) и CASH SHOP (домик SHOP в лобби, Opens="CashShop").
- HUD: ZONES → REWARDS (Free Rewards). Квесты на 20–25% меньше.
- Экономика Cash: 2700 за 49 R$ при ~3000 за заезд — пересчитать → агент economy (docs/economy.md).
- Агенты: ui-v8 shops split, economy v2; builder уведомлён про CashShop.

## 11.11 — economy v2 (принято, числа показать Daniil)
- Доход заезда не трогали (~3000). Цены досок ×2…×8 (Dragon 2M), паки 49→40k / 199→185k / 499→520k / 999→1.2M, CashPerRobux 800. docs/economy.md.
- Риск: x2 Cash за 2 R$ навсегда сокращает цели ~в 1.7 раза — сказать Daniil.
- Решение лида: кривую XP растянуть (Lvl 60 ≈ время до Dragon ~22 ч, Lvl 100 ≈ 60 ч) — отдельной правкой LevelConfig после UI-агента.

## 11.11 14:37 — Daniil одобрил ВСЕ эффекты
- «Все эффекты на сцене хорошие, оставляю»: v3 Landing/Uber/Finisher, крах, трейлы, v4 (3 следа+2 финишера), ауры 12 досок.
- Лид: снял Approved=false во всём CosmeticConfig, BoardAura Approved=true. Копии до — docs/snapshots/approve_fx/.
- Остались дефекты старых: Star4 квадрат (LandStars, UberFrost, FinConfetti), обрезанные лучи ShockBurst (UberGalaxy, FinConfetti) → чинить без смены вида.

## 11.11 — builder lobby v2 (сдан, ждёт оценки Daniil)
- Площадь ~130×120: спавн → дорожка → DROP IN; справа PREMIUM BOARDS (дуга из 5, парят ×4, текст в стиле Deagle), слева HALL OF FAME + BOARDS (Cash), лавки SKI: LOCKER, SHOP (Opens=CashShop), DAILY; TOP SPENDERS/MOST PLAYED; ёлки кольцом.
- Удалено: Lift2 PINE RIDGE, Lift3 ICE CANYON, Zone2Pad, EdgeFlags, Dressing (809), старые витрины. Снимок до: ServerStorage._Snapshots.lobby_v2_before. Sunset Pines доступна через меню PLAY.
- Лид видит: доски витрины полупрозрачные/бледные (Comet), витрины прижаты к дорожке и перекрывают HALL OF FAME, табличка арки DROP IN пустая. Ждём слово Daniil, потом правки одним заходом.
- ui v8 shops split принят; ui fix2 (ПК-клиппинг, убрать FREE REWARDS над квестами) в работе.

## 11.11 — vfx fix (принято)
- Star4 → Sparkle 1053546634 (LandStars, UberFrost, FinConfetti); ShockBurst → RingSpiky (UberGalaxy, FinConfetti). Ряд Board Auras пересобран. Кадры aura_*.jpg, fxfix_*.jpg.
- Заметки (вид одобрен, не правим без слова Daniil): Comet облачко на неподвижной витрине, угли LavaWing белёсые на снегу, тёмная дымка Seraph пятном на светлом.
- ui fix2 принят: ПК-клиппинг магазинов, без гориз. полосы, синхрон вкладок; FREE REWARDS над квестами убрана.
- XP v2.1: монотонная кривая (лид), Lvl60 ≈ 21 ч, Lvl100 ≈ 70 ч.

## 11.11 15:11 — Daniil о лобби v2: «интересно, но»
- Доски витрин слишком большие → ×2–2.5, по центру диска. «Всё серое» → разобраться (гипотеза: Highlight-заливка BoardAura Showcase).
- LOCKER/SHOP/DAILY рядом напротив выхода (DROP IN), зоны не пересекаются; видимая зона на полу, открытие при входе в зону (не по дистанции — лагает).
- Лидерборды ближе к площади. Лавки детальнее/интереснее.
- Агенты: builder lobby v2.1, coder LobbyInteract zones v2.
- coder LobbyInteract v2 zones: вход в OBB, 1 раз за вход, без ProximityPrompt; HUTS удалён → builder ставит Zone_Locker/Zone_Daily. Play-проверка за builder.
- builder v2.1 сдан: доски ×2.4 (Secret ×2.8) по центру дисков; Highlight Fill=1; лавки сруб в ряд за спавном лицом к DROP IN, зоны 10×10×10 через 16 studs; табло на ~65 studs. Лид проверил: Studio жив, 3 зоны в place, 9 тегов.
- Причина серости №1: битые текстуры 4 досок (NeonViper, Comet, Glacier, Phoenix — Failure) → агент 3d-tex-fix.
- Не проверено: открытие окон по входу в зону (DAILY открывается сам при входе и блокирует) — проверит tester/Daniil.
- 3d tex fix: 4 текстуры перезалиты (NeonViper 91779846129943, Comet 77464659313711, Glacier 78325260496337, Phoenix 100717717499186), 22 TextureID заменены. Проверка Success — после сохранения place и перезапуска Studio (Daniil).

## 11.11 16:31 — Daniil: «отличная игра, очень нравится» + правки
- Витрины лобби: ProximityPrompt → сразу покупка dev-продукта, без магазина → ui v9 direct buy. (RobuxId=0 у всех — товары ещё не созданы.)
- ROBUX SHOP: CASES сразу после PASSES (VIP).
- Ауры в заезде в полную силу — сделал лид (BoardAura: SHOW_MUL и свет в Ride как на витрине, Highlight-край у всех). Риск: лимит Highlight ~31 на клиенте при большом сервере.
- Шлем снимает шляпу, голова чёрная → coder helmet fix (поверх клоунской шляпы).
- Музыка: без приглушения в прыжке; аудит прав/ошибок ассетов; +10–15 треков Roblox; API плеера → sound v3; затем UI-плеер справа вверху.
- ui v9 direct buy принят: ProximityPrompt «BUY X — R$», без магазина; RobuxId=0 → тост; CASES после PASSES. Studio-халява только при IsStudio (проверено лидом: RunManager Revive).
## 11.11 16:44 — Daniil
- Ауры не видны на досках витрин → починить. Secret Case на витрине → открывает магазин на CASES (исключение). Гарантия: каждые 10 открытий Secret Case = Seraph, x10 = гарантированно Seraph → агент secret-pity-auras.
- 16:55 Daniil: быстрая езда без Shift → лид: RideConfig.AutoTuckSpeed=true, GroundStep берёт прирост Tuck (MaxSpeed ×1.12, разгон ×1.3) всегда. Shift остаётся для grab в воздухе и позы. Проверить подсказки обучения про Shift.
- helmet fix принят: причина — Hair-аксессуар (колпак+лицо) удалялся (LOCKER-превью, старый Gear, Hide Hats); голова аватара чёрная сама. HeadFit.luau сажает шлем поверх (подъём, scale ≤1.25). Ждём оценку Daniil «шапка на шапке» (SINK/MAX_SCALE).
- secret pity + showcase auras принят: причина аур — нет тега/BoardId (Board_ префикс) → BoardAura.IdOf + авто-тег; Secret Case → ROBUX SHOP/CASES, табличка OPEN CASES; гарантия 10 открытий/x10 = Seraph (сим 1000/1000), дубль → 80k Cash; бесплатные кейсы двигают счётчик. Place-правки (теги, тексты) не сохранены — сохраняет Daniil.
- sound v3 принят: дакинг в полёте убран; ошибки Output = 262 Sound чужого пака _VfxLib_v3.pack_AstricFox (удалены); 8 чужих id в src заменены ProSoundEffects; +14 треков APMOfficial (19 в заезде, вокал не проверен на слух); MusicPlayer API. Остались не-звуковые ошибки ассетов: 203785492, 71165869439989, 137949390410271, 127426416552760, 129760027671750, 100042493056401 → в задачу чистки. → ui v10 music player запущен.
- ui v10 music player принят без кадров (Studio-вьюпорт 1×1 — окно свёрнуто?). Телефон-заезд: компакт между Cash и STYLE — решение лида оставить. Не проверено: слайдер мышью, TopbarInset на телефоне.

## 11.11 18:19 — Daniil
- Писк — найти и убрать; UI-клик «глухой удар» → мягкий поп как в тайкунах; «всего 2 песни» (плейлист лобби 1/2) → больше → sound v4.
- Карты/зоны открываются за Cash (прогрессия); обводка выбранной зоны круглая; убрать «walk to the edge to drop in» → coder play-unlocks.
- Экран загрузки с кат-сценой + PreloadAsync (магазин грузится вживую — плохо) → coder loading-screen.
- Обучение: лид ответил «да, коротко — 3–4 подсказки в первом заезде» — после loading.
- sound v4: писк — кандидаты EdgeLoop (шипение ×1.7 на ребре) и Grind (то же шипение ×1.9) → питч снижен, grind = металл 9116893787; UiClick = PSE Mouth Pops 10 (окно 0.38–0.60); лобби 15 треков, заезд 19. Не на слух. Чужие кандидаты клика 109359226723492, 132673746791429 — только с разрешения Daniil.
- play unlocks принят: PEAK старты 0/6k/15k/250k L20/450k L30; SUNSET PINES 120k L10 → 50k/90k/350k L25/600k L35; всего 1.93M ≈15 ч. Круглая обводка, хинт drop-in удалён. Лид: звук Purchase на UnlockStart.
- loading screen принят без кадров (Studio не рендерит): ReplicatedFirst src/first/Loading, пролёт PEAK 14 с с призраком Celestial, Preload (78 img, 58 snd, 3 трека, Assets, лобби), таймаут 25 с, min 4 с, LoadingGate. Нужно: Daniil перезапустить rojo serve (новый маппинг src/first). Вопрос PLAY+SKIP — решу после его просмотра. → tutorial агент запущен.
- tutorial принят: 4 подсказки (TURN/JUMP/TRICK/BOOST), NICE!, TutorialDone, SHOW AGAIN в Settings. Не проверено: исчезновение после поворота (MCP-ввод не доходит) — Daniil.
- РИСК: SkipLoading в Studio не сработал у tutorial-агента — вероятно, устаревшая копия ReplicatedFirst.Loading до перезапуска rojo. После перезапуска rojo — проверить SkipLoading.

## 11.11 19:39 — Daniil
- Мелкие кочки → не включать трюки (micro-air) → coder ride v10.
- UI-клик: звук Daniil из workspace 110059654435553 — поставил лид в SfxConfig.UiClick. PSE Mouth Pops отклонён навсегда.
- Loading v1 лагает → v2 лёгкий 2D + автопереход без PLAY → агент loading v2.
- Boost (E) Daniil не понимает → убрать шаг 4 обучения; механику пока не трогаем (спросить).
- DAILY не открывать новичку; Limited Offer Neon Viper R$99 на 24 ч; VIP-доска Aurora → Legendary + аура → агент offers-onboarding.
- Награда за группу+лайк: доска Rare «Snow Crew» (3d), киоск FREE у SHOP + окно (после доски). Нужен Group ID от Daniil. Лайк проверить нельзя (API нет) — условие = вступление в группу (IsInGroup).
- loading v2 принят: 2D (~260 объектов), автопереход ≥2.5 с, таймаут 20 с; SkipLoading чинен (ждёт атрибуты workspace до 3 с). Сообщено агентам: Offer.luau:13 Theme crash (UI в лобби падает), DevTune:271 nil.
- 3d Community «Snow Crew» Rare готова (FBX 124396283313568, tex 137872728109839), BoardConfig Source=Group. → coder group reward + builder FREE kiosk запущены.
- ride v10 micro-air принят (21 отрыв: 0 ложных трюков/крахов на кочках). ВАЖНО: Rojo не синкал ReplicatedStorage.Shared (RideConfig/BoardConfig/EconomyConfig/SfxConfig отставали) → Daniil перезапустить rojo serve / переподключить плагин.
- builder FREE kiosk: workspace.Lobby.FreeKiosk за LOCKER в торце ряда (52, 12212), KioskStand с тегом FreeRewardKiosk, доска Board_Community ×2, кадра нет (screen_capture). Ждём coder group reward.
- offers-onboarding принят: Offer require fix (UI в лобби снова есть); DAILY авто только TutorialDone+≥1 заезд; обучение 3 шага; LimitedOffer NeonViper R9 24ч (Offer.NeonViper Id=0); Aurora VIP → Legendary 130/1.38/1.40 + аура. Rojo Shared всё ещё не синкается (агенты вписывают руками) — ждём Daniil.
- group reward принят: GroupRewardService (IsInGroup+GetGroupsAsync recheck), окно FREE BOARD (PromptJoinAsync), промпт на KioskStand, CLAIMED. GROUP_ID=0 → в живой игре «Coming soon». Нужен ID группы от Daniil.
- 12.11 podium billboard: стиль витрины (LuckiestGuy, градиент, обводка), крепление к Head, 10×6 studs; узко из-за 11.5 studs между пьедесталами — мелковато со спавна. Rojo снова синкает.
- лид: podium #1 поднят на 6 studs (лесенка), ширина 10→13 studs.
- 12:48 Daniil: podium текст слишком большой (×0.5), убрать билборды лавок и BOARDS → агент lobby-clean (sonnet). Вопрос о мультиплеере — ответил: общий склон, видят друг друга, без столкновений, заезды личные; тест вдвоём не проводился.
- lobby-clean: podium ×0.5; LobbyInteract таблички только у зон с Product; удалены 5 PriceSign витрины BOARDS (снимок billboards_before). Призрак: выключен по умолчанию (решение 10.11) — ждём выбор Daniil (вкл/кнопка в PLAY/убрать).
- 12:55 Daniil: призрак ВКЛ по умолчанию; сортировка: владеемые (редкие→обычные), потом не открытые (редкие→обычные); R$ → иконка Robux; Cloud9/SharkBite/IceBlade не грузятся → агенты ui-v11 и 3d-tex-fix2. Список 26 иконок FX+кейсов → docs/fx_icons_list.md, папка assets/icons/fx (Daniil генерирует).
- ui v11 (sort/robux/ghost) код готов, без Studio-проверки (чужой Play). DataVersion 5 (HideGhost=false всем). Нужна проверка после освобождения Studio. Папку _to_delete удалить Daniil.
- 3d-tex-fix2: битые МЕШИ 6 досок (Cloud, Shark, IceBlade, Crystal, GalaxyWhale, WeeklyTiger) → перезалиты (assets/models/fix2), скрипт tools/studio/fix2_swap_board_meshes.luau НЕ запущен (Studio в Play у Daniil). Лид: чужая звезда 127699514777871 (Failure) → Roblox Sparkle 1053546634 в BoardAura/FxCosmetic/FxPro/PreloadList (копии docs/snapshots/star_swap).
- 13:49 иконки Daniil: 16 файлов, имена перепутаны (сдвиг) — лид переименовал по содержимому → assets/icons/fx_final (15). UberFrost.png = дубль CaseSecret. Нет: FinSnowman, LandPuff, 9 Trail. → агент fx-icons загружает (разрешение Daniil) и подключает.
- fx-icons: код готов (Icon в ItemView/LOCKER/CaseOpening/кейсы/LevelUp), загрузка заблокирована MCP Permissions (папка assets/icons/fx_final не одобрена) → Daniil добавить папку. Rojo опять не синкает Shared. Дальше: загрузка 15 PNG → tools/fx_icons_apply.py → gen_preload_list.py.
- 13:55 Daniil: Trails без иконок. FinSnowman, LandPuff пришли — ок, в fx_final (17). → агент: загрузка 17 + apply + swap мешей + Play-проверка.
- 12 новых мешей Success, старые id убраны (18 MeshPart). Rojo Shared рассинхрон: 6 модулей. Гипотеза лида: агенты при монтаже сторис подменяли Shared клоном и возвращали — Rojo трекает исходный инстанс → патчит отсоединённый. Daniil: переподключить плагин Rojo. Мусор: ReplicatedStorage._CJProbe.
- 14:37 иконки: 17/17 загружены (Approved), Icon в CosmeticConfig (16) и CaseConfig Secret, PreloadList 94 img, Play: 17 Success. Rojo Shared синкается снова.

## 12.11 14:54 — Daniil
- Убрать TAP TO BUY; билборды над ВСЕМИ досками лобби (лид неверно понял 12:48 и убрал BOARDS — вернуть); LOCKER → INVENTORY; сортировка от меньшей редкости к большей (владеемые, затем не открытые); Graphic — дубли (это деки разных досок) → показывать только для выбранной доски; DropIn → открывает меню PLAY; Daily: монеты зелёным, день 7 = новая Legendary «Golden Week» (DailyLegend). Playtime — не трогать.
- Агенты: ui v12, builder billboards v2, 3d DailyLegend.
- builder billboards v2: BOARDS 4 новых билборда (имя/редкость/цена Cash), заголовки PREMIUM BOARDS/BOARDS, Snow Crew FREE (стойка поднята на 5), вывеска и коврик INVENTORY. Кадра нет.
- ui v12 принят: TAP TO BUY off, INVENTORY, сортировка Common→Secret (владеемые, затем нет), Graphic только надетой доски, DropIn→меню PLAY, Daily монеты зелёные, день 7 = DailyLegend (дубль → 50k). Лид: добавить остановку игрока при меню DropIn (в работе).
- 3d DailyLegend «Golden Week» готова (127801252291597), BoardConfig Order 31, аура. Выдача на 7-й день — уже в ui v12.
- DropIn стоп: WalkSpeed/Jump 0 пока меню из DropIn; закрытие без выбора → отход 8 studs; ниже края вне заезда → LobbyReturn (проверено). Закрытие кликом не проверено. Остались ошибки ассетов 203785492, 137949390410271, 127426416552760 → чистка.

## 12.11 15:51 — Daniil
- BOARDS-витрину (Cash) убрать от Robux-досок; лавку DAILY → BOARDS; DAILY только из HUD → builder.
- Обводка Limited Offer скруглённая → ui (sonnet).
- Сценарный туториал: заморозка → A/D → автопилот к трамплину → Space → в воздухе A/D спин → W/S флип → E Uber → чистое приземление → coder tutorial v2.
- offer outline: OfferPill кольцо → Frame+UICorner 16; Glow карточки 24→25. Не проверено визуально.
- BOARDS hut: Hut_BOARDS вместо DAILY (Zone_Boards Opens=Boards), витрина BOARDS у PREMIUM снесена, место закрыто декором (ёлки, сугробы, фонарь). Play: вход открывает доски.
- tutorial v2 сценарный принят: заморозки TURN→автопилот к кикеру→JUMP→SPIN→FLIP→UBER, гравитация ×0.4, чистое приземление, TutorialDone. 2 Play прошли сценарий (TutorialDevAuto). Не проверено: ввод клавиатурой, затемнение/звук глазами. Риск: автопилот по прямой — дерево на пути.
- 17:42 Daniil: название SNOWBOARD UNIVERSE (GAME_TITLE, GDD). Новый экран загрузки — refs + 3 варианта. Аудит UI в эмуляторе телефона.
- 18:29 Daniil: экран загрузки — 3 варианта из UI-форм (без арта). Аудит телефона ещё без отчёта, велено свернуть.
- ui phone audit: исправлено — тач Roblox поверх окон, HUD заезда (Cash/плеер/квесты/FWD-BACK), лобби мелкое ×0.377→×0.445, обрезка названий (StrokeText), крестик 46pt, Offer лента. Осталось: INVENTORY телефон мелкий (нужна раскладка — решение Daniil), Neon Viper 3D не грузится, трюки задевают стик. Не проверено: CaseOpening, итоги/Revive, туториал, вкладки магазинов, 667×375.
- loading v3: 3 варианта (A постер, B universe, C экстрим-рок), Config.VARIANT='A' сейчас. Ждём выбор Daniil.
- лид: подсказки экрана загрузки устарели (balance needle, lean) — переписать под текущую игру (трюки, Uber, кейсы, призрак) после выбора варианта.

## 12.11 18:45 — Daniil: аудит телефона нашёл не то
- Окна (Shop, Rewards, Inventory, Daily, PLAY, Offer) обрезаны сверху, крестик кривой; Cash/XP вернуть, Settings меньше, плеер меньше, квесты — выезжающая панель → ui phone v2.
- Тач: оставить BOOST/TUCK/JUMP, убрать SWITCH/BRAKE/R, меньше, круглое заполнение, WIPEOUT, STYLE по центру → ui touch v2.
- Экран загрузки A — нравится, убрать доску на полосе; подсказки переписать.
- Урок: агент-аудитор проверял замерами без глаз — пропустил главное. Аудит UI без кадров ≠ аудит.
- NeonViper: Failure не воспроизвёлся — все 507 MeshPart Success; вероятно сессия Studio со сбоем сети. Перезалив не делали.
- ui touch v2: справа BOOST/TUCK/JUMP (69/55/55 pt дугой), SWITCH/BRAKE/R убраны из тача (ПК клавиши оставлены), круглое заполнение, STYLE по центру; WIPEOUT → передан агенту окон.
- ui phone v2: SafeArea util (окна внутри безопасной зоны ниже topbar), круглый крестик, WIPEOUT на плашке, Cash/XP вернул, Settings меньше, плеер компактный, квесты-язычок, загрузка без доски + новые подсказки. Осталось: NEW RECORD бейдж пустой (проверить вживую), открытые квесты задевают JUMP.
- 19:08 Daniil: окна с видимыми отступами → подложка на весь экран, контент в безопасной зоне; крестик — скруглённый квадрат; плеер растёт при движении — баг; плеер в заезде меньше; Bones-уведомления меньше → ui phone v3.
- ui phone v3: SnowUI/SnowResults ScreenInsets=None, подложка край в край, контент в безопасной зоне; крестик скруглённый квадрат; плеер не меняет раскладку от WASD на телефоне; Bones ×0.5/×0.75. Не проверено в Play (Studio в Play у Daniil). CaseOpening — своя ScreenGui, ещё в safe area.

## 14.11 15:30 — Daniil
- Открыт place «Snowboard Universe» (placeId 120871643737262, universe 10776590626) — новый place; содержимое проекта на месте (Lobby, Shared, 31 доска).
- Поручено: создать все developer products и game passes, цены −20% (кроме решений Daniil: x2 = 2 R$, Revive 9) → агент monetization. Аналитика максимально подробная (onboarding/воронки/экономика/выходы) → агент analytics (AnalyticsService).
- monetization: цены −20% в 6 конфигах (docs/products.md), 34 товара не созданы — нет прав game-pass:write / developer-product:write в MCP Permissions. Rojo не синкал Shared в новом place (агент вписал руками байт-в-байт) — Daniil подключить Rojo к Snowboard Universe.
- analytics принят: onboarding 16 шагов, воронки Run/RobuxPurchase/CaseOpen, экономика Cash по SKU, progression, 18 custom-событий (Exit по фазам и т.д.). Раздел в contracts.md внесён лидом. Не проверено: Exit, Reveal, RobuxCancel; FirstTrick пропал в туториальном заезде.

## 14.11 23:04 — Daniil
- Права game-pass:write / developer-product:write выданы. Создать 34 товара и тщательно проверить каждую покупку (без ложных покупок) → агент monetization v2 (аудит ProcessReceipt, идемпотентность, компенсации, тест каждого ключа).
- Конфетти после покупки за Robux из AnimeTycoon (src/client/ui/fx/Confetti.luau + звук 76586276648178) — скопировано в docs/ports/animetycoon_confetti → агент порта 1:1.
- 23:15 Daniil ушёл спать: решения лиду, ничего глобального не менять, утром отчёт.
- confetti port: Confetti.luau+FxOverlay (SnowFx DisplayOrder 40), вызов на ShopReply Robux ok + звук ConfettiPop. Блокер: MonetizationService ждёт MonetizationTest (WaitForChild) → сервер не стартует; передано агенту монетизации.
- monetization v2 принят: 3 пасса (VIP 2089413409, x2 Cash 2089533404, x2 XP 2089353429) + 31 продукт созданы, GetProductInfo OK. Закрыто 8 дыр (замок PurchaseId, выдача+запись без yield, таймаут сохранения, компенсация дублей в наборах, ретраи пассов, пасс до загрузки профиля, единая точка покупки с проверкой «уже есть», тест-хук не блокирует сервер). Прогон 31/31 ОК, пассы ОК, конфетти на тестовой покупке Cash.1 появилось.
- Лид: текст карточки x2 XP «unlock boards 2x faster» → «Level up faster from riding» (честно: удваивается XP заездов).
- Нужно Daniil: иконки товаров в Creator Hub; удалить _to_delete (пустой PNG 1×1 агента); проверить звук конфетти; Revive в активном заезде не прогнан.
- 15.11 12:29 Daniil: иконки 28 товаров в одном стиле → агент (шаблон: радиальный градиент цвета редкости/категории, единый ракурс/свет/плашки). Сначала лист на проверку лида, загрузка — после.
- product icons: 30 готовы (assets/icons/products), лист docs/reports/shots/product_icons_sheet.jpg — стиль единый, принято лидом; ждём ОК Daniil на загрузку. Не хватает от Daniil: VIP, Revive, Weekly.TrailNeon, Weekly.TrailVoid.
- 15.11 13:22 Daniil: группа J-inx Games 435795083 → GroupConfig (лид). Игра будет опубликована в группе. Daniil хвалит иконки; 4 оставшиеся (VIP, Revive, 2 трейла) — делаем сами в Blender.
- 15.11 проверено лидом: игра принадлежит группе J_inx Games (435795083), пасс VIP creator=J_inx Games; продукты в продаже. game.CreatorType=User в Studio — артефакт сессии. Ошибка лида: сказал Daniil, что игра на его аккаунте.
- 4 иконки (VIP корона+Aurora, Revive шлем+стрелка+сердце, TrailNeon, TrailVoid) готовы, лист 34. Ждём «да» Daniil на загрузку иконок в товары.
- 15.11 14:15 Daniil: «оставляй и загружай» → иконки поставлены на 34/34 товара (Open Cloud PATCH), цены/имена/продажа не изменились. Таблица — docs/products.md «Иконки 15.11».
- 16.11 Daniil: у некоторых досок не грузятся текстуры. Output: «No asset content representation» на TextureID (DailyLegend, Sunset, Pine, Rookie, Deck_*, шарфы). Гипотеза: ассеты пользователя в опыте группы (asset privacy) или Decal/Image. Ранее лид ошибочно назвал это безвредным. → агент 3d-tex-fix3.
- 16.11 Daniil: телефон не переключается в горизонталь → лид: Loading/init ставит PlayerGui.ScreenOrientation = LandscapeSensor с первого кадра. TODO: StarterGui.ScreenOrientation = LandscapeSensor в place (Studio был в Play).
- 3d-tex-fix3: в Studio Play все 288 MeshPart (текстуры 96/96, меши 288/288) Success; «No asset content representation» = запрос облегчённой версии, не поломка (лид ошибся дважды: сначала «безвредно», потом «причина»). Перезалиты 12 картинок от группы. Гипотеза для живой игры: Asset Privacy аккаунта. StarterGui.ScreenOrientation=LandscapeSensor поставлен лидом.
- 16.11 11:37 Daniil: иконка группы не видна в Creator Hub, но видна на странице группы → вероятно кэш Creator Hub. Текстуры на телефоне грузятся все, на ПК — нет (вероятно сеть/кэш ПК: ранее SslConnectFail). Asset Privacy не причина (на телефоне ок).
- 16.11 playtime per session: PlaytimeService только память сессии, Data.Playtime не читается/не пишется, окно «SESSION». Проверено: после Stop→Play слот снова забирается. Побочно +600 Cash в профиле Daniil (DataStore в Studio включён).

## 17.11 21:48 — Daniil
- Экран загрузки «хрень» → 3 новых варианта D/E/F (агент).
- Онбординг-туториал интерфейса: затемнение + прожектор на кнопке: PLAY → старт → GO → заезд (агент onboarding); камеру чуть дальше.
- Daily: дни 2/4/6 — бесплатные кейсы (Gear/Style/Secret); скрыть шкалу баланса; экран Revive — только REVIVE/NO THANKS + таймер; меню PLAY упростить; «клод графика» — найти кандидатов и показать (не удалять) → агент ui v13.
- Неясно: «Сноуборды слишком высокие…» — спросить Daniil (билборды в лобби или доски на витринах?).
- ui v13: шкала баланса скрыта (HudConfig), Revive — только кнопки+таймер, PLAY упрощён, Daily 2/4/6 кейсы (не проверено выдачей), «клод графика» — кандидаты: доска Cloud Nine (вероятно), небо/Atmosphere. Ждём Daniil.
- premium small: доски ×1.6 (Seraph ×1.9), Snow Crew ×1.6, билборды над доской (верх ~17–18 studs, было 26–29), заголовок ниже. 9–10 studs не влезает — варианты для Daniil: билборд сбоку/перед диском, доски ×1.2, наклон.
