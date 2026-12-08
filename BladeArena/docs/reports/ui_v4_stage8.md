# Этап 8 — Ranked: бэкенд и окно (coder+ui «ranked», 22.11)

Заготовка дока «Ranked» заменена настоящим окном: 4 вкладки (Play / Leaderboard / Ranked Pass / Quests), Elo-ранги,
ranked-очередь без ботов, лидерборд топ-100, Ranked Pass и ranked-квесты. Контракт описан в `docs/contracts.md`, раздел «Ranked».

## 1. Ранги и очки
- **Ранги** (`RankedConfig.Tiers`, шаг `DivisionStep` = 100 Elo), порядок как в RA (решение lead):
  - Bronze, Silver, Gold, Platinum, Diamond, Legendary, Masters — у каждого дивизионы I–III;
  - Pro — без дивизионов.
  - Всего 22 ранга: Bronze I = 0, Bronze II = 100, Silver I = 300 … Legendary I = 1500, Masters I = 1800, Masters III = 2000, Pro = 2100.
- **Очки FFA за место**: +24 / +17 / +10 / +3 / −2 / −5 / −9 / −12 и +0.25 за убийство. Elo не опускается ниже 0.
  - Если в матче меньше 8 игроков, места растягиваются на шкалу: первый всегда получает +24, последний −12. Иначе при 4 игроках все были бы в плюсе. Отключается флагом `ScalePlaces`.
- **Сезон**: длина `SeasonDays` = 28 дней от `Season1Start` (Season 1 закончится 07.12 00:00 UTC; сейчас таймер показывает «14d 05h», как в RA).
  - Новый сезон: Elo, статистика, пасс и награды сбрасываются, итог прошлого сезона сохраняется в `history`.
- **Статистика**: matches, wins, best (лучший Elo сезона). Пороги Ranked Pass считаются по best.

## 2. Ranked-матч — решение
Режим задаётся флагом на матч в одном place (`server/match/MatchMode`). Голосование не понадобилось.
- **Очередь**: кнопка «Play» в окне. Встать в очередь можно только из лобби. Пока ждёшь, кнопка серая «Searching… · Cancel», под чипами строка «2 / 4 players · starts with the next match in 3:12».
- **Старт**: на границе матчей (Voting → Playing), если в очереди набралось `MinPlayers` = 4 (в Studio хватает `MinPlayersStudio` = 1). Тогда матч идёт как Ranked:
  - боты выключаются (`Roster.setBotsEnabled(false)`);
  - участники — первые `MaxPlayers` = 8 из очереди;
  - игроки обычного матча возвращаются в лобби с сообщением;
  - PLAY обычного матча закрыт до конца ranked-матча;
  - под таймером HUD написано «Ranked · Free for all».
- **Конец матча**: Elo считается по `MatchServer.Ended`. В начале Voting участники возвращаются в лобби, где видят тост «+25.5 Elo · BRONZE I» и «Rank up!».
- **Уход из матча**: если игрок ушёл до конца (Lobby, выход с сервера, вылет), ему засчитывается последнее место без убийств.
  - На старте матча в профиль пишется `pend = N`. Если игрок не доиграл, штраф применяется при следующем входе.
- **Ограничение**: на сервере идёт один матч, поэтому ranked-матч временно отбирает арену у обычного. Для релиза лучше отдельный ranked-place с очередью MemoryStore и TeleportService: тогда обычные игроки не уходят в лобби. Это решение за Daniil.

## 3. Лидерборд
- Хранилище: OrderedDataStore `RankedElo_S<сезон>`, ключ — UserId, значение — Elo.
  - Запись не чаще раза в 30 с.
  - Топ-100 читается раз в 2 мин, клиенты получают кеш.
  - Имена берутся из UserService.
- В Studio нет доступа к API, поэтому таблица строится из игроков сервера; внизу подпись «Showing this server…». В Studio это даёт ожидаемые предупреждения DataStore.
- **Слева** — своя карточка: аватар 150, имя, эмблема, ранг, «✦ Elo», «Not in the top 100 yet» или «#5 this season», кнопка Play.
- **Таблица**: # / PLAYER / RANK / ELO; топ-1 выделен цветом #FFD84A, топ-2 и топ-3 — #F0A35E, своя строка зеленоватая.

## 4. Ranked Pass
- Награда на каждом из 22 порогов (FREE и PASS), список в `RankedConfig.FreeTrack` / `PassTrack`: монеты, гемы, кейсы Rookie / Crown / Nebula / Ronin.
- **Финал Pro** — скин-заглушка «Ethereal», MYTHIC KATANA, PASS ONLY. В профиль пишется `exclusive.RankedS1Ethereal`; модели ещё нет, на витрине стоит 3D-иконка ножа.
- **Покупка** за R$ 399: offer `rp:<сезон>` через `Catalog.registerKind`.
  - Продукт `EconomyConfig.DevProducts.RankedPass`, id = 0 — плейсхолдер. В Studio покупка выдаётся сразу.
  - Подарок другу работает через GiftPicker магазина.
- **CLAIM**: зелёная рамка и кнопка. Если пасс куплен позже, все уже открытые PASS-награды становятся доступны.
- Бейджи: на вкладке Ranked Pass, на кнопке «Open Pass» и в доке Ranked (награды + квесты).

## 5. Quests (ranked-квесты)
Свой простой движок в `RankedLogic`: ежедневные квесты со сбросом в 00:00 UTC, в зачёт идут только ranked-матчи. Движок tasks не подходил: его квесты привязаны к Daily/Weekly/Monthly, и пришлось бы править чужие файлы.
- Квесты:
  - PLAY 3 RANKED MATCHES +150;
  - FINISH TOP 3 TWICE +200;
  - GET 20 RANKED ELIMINATIONS +150;
  - WIN A RANKED MATCH +300.
- Переиспользовано у tasks:
  - строка квеста `ui/ra/tasks/QuestRows.Row`;
  - выдача монет `EconomyServer.addCoins(…, "Quest")` (2× Coins удваивает);
  - кнопка GO PLAY встаёт в ranked-очередь.

## 6. Окно (по RA 11–13)
- **Шапка** меняется по вкладке: эмблема ранга, билет или календарь + заголовок + подзаголовок. Справа «Season 1 ends in ⏰ 14d 05h», по центру валюта, внизу док с Leave.
- **Вкладки** 187×48 с 3D-иконками ([Q]/[E]): Play (наш зелёный треугольник), Leaderboard (кубок), Ranked Pass (наш красно-синий билет), Quests (календарь).
- **Play**:
  - слева карта цвета тира с лучами: эмблема 300 мягко «дышит», «BRONZE I» 60, «✦ 0 Elo» с докруткой, полоса цвета ранга, «100 Elo to [эмблема] BRONZE II», MATCHES / WINS / BEST;
  - справа сверху синяя карта «Free for All», «+0.25 per elimination», 8 чипов мест (зелёные / красные) и большая зелёная Play с идл-бликом;
  - справа снизу малиновые лучи, билет, «NEXT AT BRONZE II · 150 coins» и синяя «Open Pass» с бейджем.
- **Ranked Pass**: в RA это отдельная страница без вкладок, у нас — 3-я вкладка. Раскладка та же, только сжата по высоте под ряд вкладок:
  - витрина финала, плитка ранга с полосой «best / next Elo»;
  - ряды PASS (красные), порогов (эмблема + число, взятые зелёные) и FREE (синие);
  - лента едет к странице (7 карточек);
  - внизу скраббер сезона: [Q]/[E] кликабельны, белая рамка видимой страницы.
  - Ромбы RA заменены маленькими эмблемами рангов: векторные примитивы запрещены, а эмблемы ещё и информативнее.
  - Q/E клавиатуры остаются за вкладками окна.
- **Анимации** только из `kit/Motion` и `kit/Appear`: лесенка появления, докрутка Elo, доезд полос, hover и подъём карточек, переезд ленты пасса, пилюля вкладок, идл-блик главной кнопки.
- **Адаптивность**: один UI. Тело ужимается через UIScale, если не влезает (телефон, 4:3). Проверено расчётом на окне 800×600: Play/Leaderboard/Quests ×0.92, Pass ×0.75.

### Эмблемы и иконки (Blender, облачный bpy 5.1 → Open Cloud)
Скрипты `tools/blender/ui_icons/i_rank.py <tier>` и `i_rank_extra.py ticket_ranked|play`, обводка `post.py`. PNG лежат в `assets/ui/icons/`, лист — `docs/reports/img/stage8_rank_emblems.png`.

Сложность эмблемы растёт с тиром: щит → боковые клинки → шпиль → лучи звезды → корона; от Diamond в центре гранёный камень. Все Decal загружены и **Approved**. Image id (они же в `RankedConfig.Emblem` / `Icon`):

| Эмблема / иконка | Image id |
|---|---|
| bronze | 88871187226287 |
| silver | 124246431239711 |
| gold | 134144737160839 |
| platinum | 135944263263728 |
| diamond | 103169385757527 |
| masters (v2, с короной) | 86491587493606 |
| legendary (v2, лучи звезды) | 135890050243897 |
| pro | 96759549301680 |
| ticket_ranked | 98150694690240 |
| play_tab | 74012146923617 |

## 7. Проверка (Studio, замок «ranked» 21:54–21:59 мск)
- **Play**: сервер готов за ~1 с («[Ranked] started: season 1, min players 1»). Ошибок нет, кроме старых TexturePack и ожидаемых DataStore в Studio.
  - Первый запуск нашёл ошибку: клиент Zap слушает через `.On`, а не `.SetCallback`. Исправлено.
- **Тест-хук** `RankedDev`:
  - `place 1/8, 6 убийств` → 0 → **25.5**;
  - `3/4, 2 убийства` → 25.5 → **21** (шкала растянута, −5 +0.5);
  - `8/8` → 21 → **9**;
  - таблица и прогресс квестов обновились.
- **Claim**: free 2 → true, повтор → false, free 4 (порог не взят) → false, pass 3 (кейс Crown) → true.
- **Ranked-матч** через хуки `queue → begin → end`:
  - ботов 8 → **0**, игрок ушёл в матч (`InLobby false`), режим «Ranked · Free for all»;
  - итог 1-е место, 5 убийств: Elo 260 → 285.25, `pend` снят, игрок вернулся в лобби;
  - следующий матч обычный — боты снова **8**.
- **Клиент**: окно открывается атрибутом `BA_OpenRanked`, вкладки переключаются `BA_RankedTab`.
  - Все 4 вкладки строятся: тексты, бейдж дока 7, 4 CLAIM на вкладке пасса, «PASS OWNED».
  - Ошибок и предупреждений клиента — **0**.
- **Lune**: `tests/RankedLogic.test.luau` — 9 / 9.
- **Глазами не проверено.** Экран ПК заблокирован, Studio не рисует кадр: screen_capture не ответил за 80 с. Сравнение «наш | RA» нужно снять, когда экран будет активен.
- ⚠ **Rojo перестал синхронизировать изменения**: правки после ~21:50 в Studio не пришли. Те же правки я внёс в Edit-копию скриптов вручную (содержимое совпадает с диском):
  - RankedClient, RankedBoot, RankedRoot, RankedDev, RankedServer.
  - Place не сохранял.
  - Lead: перезапустите `rojo serve` / переподключите плагин.

## 8. Файлы
- **Новые**:
  - `src/shared/config/RankedConfig.luau`, `src/shared/ranked/RankedLogic.luau`;
  - `src/server/match/MatchMode.luau`, `src/server/ranked/{RankedServer,RankedBoard,RankedDev}.luau`;
  - `src/client/ranked/RankedClient.luau`, `src/client/RankedBoot.client.luau`;
  - `src/client/ui/ra/ranked/{RankedRoot,RankedPage,PlayTab,BoardTab,PassTab,QuestsTab,RankUi,RankedData}.luau`;
  - `tests/RankedLogic.test.luau`, `tools/blender/ui_icons/i_rank*.py`, `assets/ui/icons/rank_*.png`, `ticket_ranked.png`, `play_tab.png`.
- **Точечные правки чужих файлов**:
  - `net.zap`: раздел Ranked, NetServer/NetClient перегенерированы zap 0.6.29 в облачном контейнере;
  - `MatchServer`, `Roster`, `LobbyService`, `PlayerData`, `EconomyConfig` (RankedPass), `server/init`, `LobbyRoot` (бейдж, исключение страницы), `tests/init`, `docs/contracts.md`.

## 9. Вопросы Daniil
2. Минимум игроков для ranked: 4? И подходит ли «ranked отбирает арену сервера» или делаем отдельный ranked-place?
3. Награды дорожек и финальный скин Ethereal (нужна модель от 3D).
4. Ranked-квесты: ежедневные 4 штуки устраивают?
