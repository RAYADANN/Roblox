# Табло лобби: TOP RIDERS / MOST PLAYED / TOP SPENDERS (lb 19.11)

## 1. TOP RIDERS — по какому значению
**Было (два разных источника):**
- Табло — `LeaderboardService`: только игроки, которые сейчас на сервере, рекорд **по участку** (вкладки 1–3), сортировка по `Records[zone].BestStyle`, а в строке показывалась **дистанция/время**.
- Пьедестал — `PodiumService`: **все времена**, OrderedDataStore `StyleBest_v1` = лучший Style Score одного заезда (`Data.BestStyle`, по всем участкам), топ-3.
→ поэтому на пьедестале одни игроки (глобальный рекорд), а в таблице другие (кто на сервере, по участку).

**Как хранятся Style points:** в профиле только «лучшее за заезд» — `Data.BestStyle` (общий) и `Records[zone].BestStyle`. Суммы за всё время в профиле нет.
Выбор: **лучший Style Score одного заезда за всё время** (`Data.BestStyle`) — уже копится в OrderedDataStore и есть у всех старых игроков. Сумма потребовала бы новое поле профиля с нуля (история потеряна) — не делал; если Daniil хочет сумму — это отдельная правка (новое поле + новая ODS).

**Стало:** один список `AllTime` в `PodiumService` = OrderedDataStore `StyleBest_v1` (топ-10) + живые значения игроков сервера (ODS отстаёт до 30 с), одна сортировка. Табло рисует все 10 строк из Zap `PodiumSync AllTime`, пьедестал — ранги 1–3 этого же списка. Вкладки участков убраны. Значение в строке — «47.9K STYLE» (как на табличках пьедестала).

## 2. Вёрстка табло
Новый общий модуль `src/client/ui/world/BoardRows.luau` для всех трёх табло: заголовок (иконка + текст 34 px) одной группой по центру; 10 строк одной колонкой (блок 480 из 585 px по центру); в строке колонки: медаль места | ник (влево) | значение (вправо), текст 21 px, чередование плашек строк. Новой векторной графики нет (только Theme.Img: корона, Robux, звезда).

## 3. Аватар №1 у MOST PLAYED / TOP SPENDERS
- Подставки (в стиле пьедестала: синий куб + неоновая полоса + золотая крышка): `Lobby.TopSpenders.ChampionStand`, `Lobby.MostPlayed.ChampionStand` — сбоку от табло, со стороны спавна. Крышка `Spot` — тег `StatChampion`, атрибут `Kind`.
- `src/server/Progression/StatChampionService.luau`: после каждого `StatBoardService.Refresh` (раз в 60 с) берёт №1; модель пересобирается только при смене №1 (иначе меняется лишь текст). №1 нет → модель удалена.
- Аватар: `Players:GetHumanoidDescriptionFromUserId` → R15, Animate удалён, корень Anchored, все части без коллизий/касаний. Танец зациклен через Animator на сервере (реплицируется): TOP SPENDERS — Dance (507771019), MOST PLAYED — Dance2 (507776043). Проверено в Play: треки загрузились (Length 1.08 / 2.04 с), на клиенте трек играет. На Roblox ничего не загружалось.
- Плашка ника — та же, что у пьедестала (`PodiumPlates`): «#1 / ник / 24,963 ROBUX» или «102H 43M PLAYED».
- Общий код аватаров вынесен в `src/server/Podium/Avatar.luau`; `PodiumService` теперь строит статуи через него.
- Пьедестал TOP RIDERS: статуи уже стоят в позах (Trophy с доской над головой / Shoulder / Lean, решение Daniil 10.11) — не трогал. **Вопрос Daniil:** нужен ли №1 на пьедестале танец вместо позы «Трофей»? Тогда доску придётся убрать из рук (поставить рядом).

## 4. Производительность
Аватары строятся на сервере один раз при смене игрока (кэш HumanoidDescription), каждый кадр ничего не происходит. Анимация — Animator. Табло перерисовываются только по событию (PodiumSync / StatBoardSync).

## Изменённые файлы
- `net.zap` (PodiumSync entries `[..3]` → `[..10]`) + перегенерированы `src/server/net/NetServer.luau`, `src/client/net/NetClient.luau` (zap 0.6.29).
- `src/shared/RunConfig.luau` — `Podium.Top = 10`.
- `src/server/Services/PodiumService.luau` — список AllTime топ-10 + живые значения, mergeAllTime, Studio-мок.
- `src/server/Podium/Avatar.luau` (новый), `src/server/Progression/StatChampionService.luau` (новый), `src/server/ProgressionBoot.server.luau` (запуск).
- `src/server/Progression/StatBoardService.luau` — `OnRefreshed`, Studio-мок.
- `src/client/ui/world/BoardRows.luau` (новый), `LeaderBoard.luau` (переписан), `StatBoards.luau`, `PodiumPlates.luau` (тег ChampionStatue, ValueText).
- Сторис: `src/ui/stories/MockBridge.luau`, `Screens.luau`, `Mocks.luau`.
- `docs/contracts.md` — новые контракты.
- Place (Edit): `Lobby.TopSpenders.ChampionStand`, `Lobby.MostPlayed.ChampionStand`; снимок `ServerStorage._Snapshots.leaderboards_before` (LeaderBoard, TopSpenders, MostPlayed, Podiums). `LeaderBoardService` (рекорды по участкам) не менялся — его данные ещё используют другие экраны.

## Проверка
- `~/luau-compile` — 15 файлов без ошибок; Rojo синкнул новые модули (Avatar, StatChampionService, BoardRows, RunConfig.Top).
- 1 Play: тестовые данные через `workspace.LeaderboardDevMock` (только Studio, только в Play, запись в DataStore в моке отключена). Табло TOP RIDERS = MockRider1…10, пьедестал = MockRider1/2/3 (совпадает); TOP SPENDERS/MOST PLAYED — 10 строк, чемпионы танцуют, плашки верные. Ошибок наших модулей в Output нет (повтор `rbxassetid://203785492 Asset type does not match` — аксессуар с аватара тестового пользователя Roblox, не из кода).
- Кадры: `docs/reports/shots/leaderboards_spenders.jpg`, `docs/reports/shots/leaderboards_riders.jpg`.
- SkipLoading / LeaderboardDevMock / RideDevAutoStart / Armed = nil. Place не сохранён.
