# sound v2 — звук подключён к циклу зоны 1
17.11.2026 · sound. Studio через MCP не писал, Play не запускал. luau-lsp (strict, rojo sourcemap, облачный контейнер /home/claude/check.sh) — **0 ошибок** по `src/client/Audio` и `src/shared/SfxConfig.luau` (проверка сработала: тестовая ошибка ловилась). Ничего не загружено в Roblox — только существующие ассеты Creator Store (APM / ProSoundEffects и пара сторонних, как в sound_v1). Источники ещё надо записать в `docs/audio_credits.md` после «да».

## Файлы (только мои)
- `src/shared/SfxConfig.luau` — реестр: Asset, Volume, Group (Music/Sfx/UI), Pitch, PitchJitter, Variants, Loop, Dur/Start, Alt (запасные id для замены).
- `src/client/Audio/`: `Boot.client.luau` (свой Boot), `Groups` (шины Music, MusicDuck, Sfx, UI), `Music` (кроссфейды), `Sfx` (2D/3D/петли), `Guardian3D` (шаги и рык у модели), `Events` (подписки на сигналы).
- Громкости шин: атрибуты игрока `Setting_MusicVolume` / `Setting_SfxVolume` (0..1), по умолчанию 0.7 / 0.9. У ui таких ползунков пока нет — когда будут, достаточно ставить эти атрибуты.

## Музыка (петли, кроссфейд)
| Режим | Когда | Трек | Фейд |
|---|---|---|---|
| Lobby | старт, WorldLeft | Play Time (1837710635) | 1.0 с |
| Forest | WorldEntered, конец погони, Caught, Safe | Spring Weaver (9042623779) | 1.0 с |
| Chase | GuardianWoke на мою базу | Adrenalin Overkill C (1848107453) | 0.5 с, уход 0.8 с |
Уходящий трек ставится на паузу (не стоп) — возврат в Forest продолжает с места. Погоня заканчивается по GuardianChanged Return/Stop/Idle, Caught, Safe, WorldLeft. На стингерах музыка приглушается (Duck).

## Выбор по категориям (1 лучший; ЗАГЛУШКА = слабая категория, прослушать в первую очередь)
- Клик UI: ui-simple-button-click 88442833509532 (хук ниже). Ошибка: Robot Servos 9118413281 — ЗАГЛУШКА.
- Покупка двери: Coin Sack Drop 97539362955458. Дверь встала у базы (моя): Time Breach Sting 9120052909. Вход/выход портала: Whoosh Fast Swish 9120718279 / Doppler Whooshes 2 9114159112.
- Рык хранителя: Lion Roar 9116296503, питч 0.7 — ЗАГЛУШКА (чистого медведя нет). Удар хранителя (state Hit): Crab Growl 4 9113980644. Шаги: Stomping 9125965053 (+вариант 9125965330), питч 0.7.
- Лутбокс: Box Grab 9113563794 + блеск (Coin Pickup питч 1.4). Caught: Deep Impacts 7 9114036511 + Bone Cracks 9113542363. Safe: Everything Works Out 1848281810. RunDone: How The Story Goes 9041792228.
- Распаковка: L1 (Common/Uncommon) Coin Pickup · L2 (Rare–Legendary) Hustler Sting 2 9047100306 · L3 (Mythic+) Fanfare 9042409054 + Crash Cymbal 9113966184. Чужой вау-дроп (Announcement): тихий Cymbal.
- Деньги: тик дохода — Coin Pickup (тихо, раз в сек, тон растёт серией); офлайн/доставка/продажа — BagOfCoins 9121189379.
- Кража: тревога Sci Fi Klaxon 9118805558 (обрезан до 1.8 с); уронил — Apartment Bumps. Бита: замах Wood Swish (3 варианта), попадание Table Hit 9119909107 + Rock Impacts (3D в точке удара).
- Защита вкл/выкл — Time Breach питч 1.6 / REVERSE Build 06 — ЗАГЛУШКИ. Апгрейд («Success»-Notify: новое место, уровень питомца, дорожка) — Sugar Crash 9044739323 — ЗАГЛУШКА. Перерождение — Fanfare + Time Breach — ЗАГЛУШКА. Дорожка — Skateboard Rolling 9125955711 (петля) — ЗАГЛУШКА.

## Подключение к сигналам
- Run: WorldEntered, WorldLeft, LootboxGrabbed, GuardianWoke, GuardianChanged, Caught, Safe, RunDone, DoorPlaced, BuyResult.
- Systems: Unpacked (по Order редкости), Announcement, StealAlert (Stolen/Lost/Taking/Recovered/Delivered/Dropped/Returned), BatSwung, BatHit, SpeedTrain (петля дорожки держится 2.5 с после последнего пакета), OfflineEarnings, RebirthDone, PurchaseResult, Notify (Error / «Not enough» → ошибка, Success → апгрейд, Cash → мешок), DataChanged (cash вырос в лобби → тик дохода), BaseChanged (моя база: protectedUntil вырос → ProtectOn, по истечении → ProtectOff).
- **UI-клик:** хука у ui нет, не нужен — `Events` вешает `Activated` на любой `GuiButton` в PlayerGui (и на новые, DescendantAdded). Ui-кнопка `components/Button` — TextButton, подходит. Отказ от клика: атрибут `NoClickSfx = true` на кнопке.
- **3D хранителя:** модель `workspace.WorldCopies.Copy<base>.Guardian`, корень `HumanoidRootPart`. Шаги — пока атрибут `State` = Chase/Return и скорость корня ≥ 4; интервал = 9 studs / скорость (0.22–0.7 с), звук сидит на корне, InverseTapered до 160 studs. Рык/удар — на корне (до 220 studs); нет модели — 2D.

## Что не сделано / открытое
1. **Нарастание перед раскрытием:** `Systems.Unpacked` приходит в момент вау-кадра, до него события нет — риз-ер (REVERSE Build 01) не подключён. Нужен хук ui «начало распаковки» (или задержка раскрытия на ~1 с) — решает Daniil/lead.
2. **Окна открыть/закрыть, тосты, RUN!/SAFE!/CAUGHT! баннеры:** отдельных звуков нет — баннеры озвучены сигналами Run, окна ловятся общим кликом. Если нужен «whoosh окна» — ui даёт сигнал `WindowStore.changed`, могу подписаться в v2.1.
3. Кат-сцена Forest, мутации (Gold/Rainbow/Crystal) и тревожный звук «вор рядом» без отдельных звуков. Эмбиент мира Forest (ветер/птицы) не добавлен — нужны кандидаты.
4. Длительность треков не проверена (без Studio): петли без шва не проверены на слух; лобби-трек и Spring Weaver — на слова/вокал тоже (APM — без вокала по описанию).
5. Тик дохода идёт от DataChanged.cash в лобби — если синк чаще/реже секунды, звучит соответственно (порог 1 с, громкость 0.22 — правится в SfxConfig.CoinTick / Events).
6. Лицензии: APM и DistroKid — внутри Roblox ок, не переиспользовать на Yandex Games.

## Как проверить Daniil (Play)
Лобби: музыка + клик кнопок + тик монет; купить дверь (покупка + портал); войти (whoosh, смена музыки лес); взять лутбокс → хранитель (рык 3D + музыка погони + шаги); поймали / сейф / вынес; распаковка разных редкостей; бита; защита; перерождение. Что не понравилось — назвать категорию, заменю Asset (запасные в `Alt`).
