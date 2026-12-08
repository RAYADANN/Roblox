# ui-vote 30.11 — голосование за карту (RA 1:1) и гарантия/шансы кейсов

## 1. Голосование за карту
**Референс RA** (`docs/references/ui/ra_full/01_lobby.png`, кроп `tools/ui_vote/frames/ra_vote_crop.png`, RA_UI_SPEC B1; в видео RA голосования нет):
тёмная таблетка «VOTE NEXT MAP» + жёлтый таймер `#FFD647`; 3 карточки-превью (белая рамка, скругление, номер 1/2/3 в белом чипе слева сверху,
имя карты ExtraBold с обводкой слева снизу); на превью — белые квадратные плитки-аватарки проголосовавших, вразброс, с наклоном ±14°; под карточкой жёлтая полоса голосов.

**Сделано** — `src/client/ui/ra/hud/VoteBoard.luau` (вместо `arena/screens/MapVoteScreen`, файл оставлен), подключён в `ra/hud/init.luau`:
- раскладка как в RA, по центру поверх затемнения; HudCanvas — одно адаптивное UI (ПК 1:1, тач ×1,4; ширина карточек считается от экрана, 220–500 design px);
- аватарки: игрок — AvatarHeadShot, бот — бюст его наряда (HudKit.Avatar); места по порядку голоса, наклон стабильный по игроку;
- счётчик «N VOTES» в углу (у лидера — жёлтый), полоса доли голосов, свой выбор — зелёная рамка;
- анимации: появление (таблетка сверху, карточки лесенкой с back-out), плитка «влетает» (scale+поворот), счётчик подпрыгивает при новом голосе, полоса доезжает, hover-подъём/нажатие на ПК, тик таймера последние 5 с;
- итог: за 2,5 с до конца — «NEXT MAP | <КАРТА>», выбранная карточка ×1,06 с золотой рамкой, остальные гаснут;
- клик/тап или 1–3 (как было, ArenaBridge); звуки кита hover/click. Векторных украшений нет.

**Сервер** (`MatchServer`, `VoteLogic`): один голос на участника (ключ p<UserId>/b<BotId>), менять можно; ушедший — голос снимается; честный подсчёт, ничья — случайно (как было);
новое: порядок голосов, закрытие голосов на итоге (`VoteLogic.lock`), итог заранее (`MatchConfig.VoteRevealTime = 2.5`), боты голосуют случайно через 1–7,5 с,
20 % из них потом передумывают (`BotVoteDelay`, `BotVoteSwitchChance`). Сеть: `MapVoteUpdate.voters`, zap 0.6.29 перегенерирован, все 51 событие и их id совпадают со старыми.
Лобби: `LobbyClient` больше не сбрасывает голосование на итоге (иначе 2,5 с «матч идёт»); в лобби теперь тоже видны превью карт (общий `UiConfig.MapThumbs`).

**Превью карт**: Studio-камера недоступна (окно Studio не рисует: screen_capture — таймаут, ViewportSize 1×1, как у прошлых агентов),
поэтому — рендер наших карт в Blender (CLI) из тех же данных maps_v5 (`tools/maps_v5/src/*.py` + `assets/models/maps_v5/MapKit_v5.fbx`), кадр сверху 3/4 как в RA:
`tools/ui_vote/render_thumbs.py`, PNG `tools/ui_vote/thumbs/`. Загружены Decal через Open Cloud (Approved):
Depot 93042152702146 → image 91020514555674, TestSite 100465613920538 → 88211860887459, Harbor 98678066862022 → 125988821360392 (`UiConfig.MapThumbs`).

## 2. Гарантия и шансы кейсов
- Проверено: pity Legendary+ есть у всех 4 кейсов (Rookie 30 / Crown 10 / Nebula 4 / Ronin 3), единственный бросок — `EconomyServer.openCases` → `CaseLogic.roll` со счётчиком профиля `cases.pity` (в т.ч. бесплатный Daily Rookie).
  Тесты: `tests/CaseLogic.test.luau` — для каждого кейса CasesConfig гарантия срабатывает ровно на after-м открытии, сумма шансов 100 %.
- UI: «What's inside» → сверху блок `src/client/ui/ra/eco/CaseOdds.luau`: «DROP CHANCES» — все редкости с % (`EcoData.odds` = `CaseLogic.displayOdds` на тех же пулах, что сервер),
  и «LEGENDARY+ GUARANTEED IN N OPENS» (на последнем — «NEXT OPEN: LEGENDARY+ GUARANTEED») + полоса и «k / after opens without it» — личный счётчик из `EconomySync.pity`.
- Шансы в Play: Rookie 0.5/4.5/15/40/40, Crown 2/18/35/45, Nebula 5/50/45, Ronin 10/60/30 — совпадают с CasesConfig, пулы не пустые. Цены не трогал.

## Проверка
- Lune: VoteLogic 9 + CaseLogic 12 тестов — ок (`tools/ui_vote/run_tests.luau`; общий `tests/init` падает на RebirthLogic шаблона — не моё).
- Play (MatchDuration временно 30 в Edit-копии, возвращено 300): 4 голосования подряд, боты заполняют карточки (например 2/2/3, 4/2/1, 5/2/0), мой голос — зелёная рамка + мой headshot,
  итог за 2,5 с: золотая рамка, заголовок «NEXT MAP | TEST SITE», следующая карта загрузилась = победитель. Блок CaseOdds смонтирован (Rookie, pity 12 → «IN 18 OPENS»). 0 ошибок наших скриптов.
- **Скриншотов из Studio нет** — окно Studio не рисует. В `docs/reports/img/ui_vote.jpg` — кадр RA и 3 наших превью карт. Посмотреть UI вживую — Play в Studio.

Копии до правок: `tools/ui_vote/_old_*`. Place не сохранён.

## Вопросы Daniil
- В RA голосование в лобби; у нас — после итогов в матче (как было в игре). Лобби-голосование (parts/MapVote) не трогал: показать там аватарки тоже?
- Длительность голосования 15 с (из них 2,5 с — итог). Ок?

## ui-vote2 30.11 — голосование в лобби = как VoteBoard
Daniil одобрил VoteBoard, 15 с / итог 2,5 с — оставлено.
- `ra/hud/VoteBoard.luau` теперь возвращает таблицу `{ Board, Card, groupVoters }` (Board — прежний экран после матча, `hud/init` обновлён); в `Card` добавлен необязательный `k` (масштаб номера/счётчика/имени для узких карт лобби). Логики не менялось.
- `ra/lobby/parts/MapVote.luau`: собственная карточка удалена, используется `VoteBoard.Card` + `groupVoters`: квадратные аватарки вразброс (игрок — HeadShot, бот — бюст наряда через HudKit.Avatar), «N VOTES» (лидер жёлтый), полоса, зелёная рамка своего выбора, влёт плиток, hover/press, итог (золотая рамка, ×1,06, остальные гаснут; шапка «NEXT MAP | <КАРТА>»). Превью — `UiConfig.MapThumbs`. Шапка/раскладка лобби прежние; высота ряда +6 px (ch+22), `LobbyHud` voteBottom поправлен, `touch` передаётся из Canvas.
- `LobbyClient`: Vote теперь хранит `voters`, `winner`, `wonAt` (подписка на VoteUpdated.voters и VoteEnded). net.zap не менялся.
- Play (MatchDuration временно 25, возвращено 300): в лобби 3 карточки, плитки 4→8, счётчики «1 VOTE/2 VOTES/5 VOTES», второе голосование тоже; итог — «NEXT MAP» + золотая рамка; затем «MATCH IN PROGRESS · HARBOR». Ошибок наших скриптов нет. Скриншотов нет (Studio не рисует). Копии: `tools/ui_vote2/_old_*`. Place не сохранён.
