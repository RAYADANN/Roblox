# sfx-rewards 19.11 — звуки наград и рулетки кейсов

Всё через `src/shared/SfxConfig.luau`, ничего не загружено в Roblox. Все id проверены в Studio-клиенте этого опыта (PreloadAsync, IsLoaded=true, длительность ниже). Опорные уровни: UiClick 0.5. Звуки группы Sfx (MusicHit — Music).
Прослушать alt-кандидаты я не мог (нет слуха) — выбор по названию/длительности/библиотеке; Daniil слушает и выбирает.

| Ключ | Id | Название | Длит., c | Vol | Где играет |
|---|---|---|---|---|---|
| RewardClaim | 74417157313184 | fit_archive_donation_chime | 1.15 | 0.6 | Daily CLAIM и FreeReward CLAIM (ShopReply ok: ClaimDaily / Group) в Audio/Sfx; Playtime CLAIM — когда в PlaytimeChanged выросло число забранных слотов |
| CaseTick | 114475771299615 | Blox_WheelTick_01 | 0.11 | 0.5 (+-6% jitter) | каждая карта под указателем; pitch 0.8..1.3 по реальной скорости ленты (замедляется вместе с ней) |
| CaseStop | 3299794881 | Slot Machine Stop | 0.58 | 0.6 | остановка ленты (land) |
| CaseCard | 77868357899507 | fit_archive_purchase_chime | 0.50 | 0.4 | карточки x3/x10 по очереди (pitch растёт) |
| CaseWinCommon | 91735091370012 | UI synth_success (CoreKit) | 0.70 | 0.55 | Common, Uncommon |
| CaseWinRare | 1840076509 | Through the Roof (sting, APM) | 2.25 | 0.5 | Rare |
| CaseWinEpic | 9047103106 | All It Takes Sting 2 (APM) | 3.45 | 0.5 | Epic |
| CaseWinLegendary | 9046178426 | Yes Sting 2 (APM) | 3.42 | 0.6 | Legendary |
| CaseWinMythic | 1840028292 | Toccata (sting, APM, хор) | 3.47 | 0.65 (+MusicHit 0.6) | Mythic, Secret |

Приз играет через 0.2 с после Stop, чтобы не слипаться. Open (открытие окна) без звука. PSE Mouth Pops / Table Hit не использованы.

## Запасные кандидаты (в SfxConfig.Alt)
- Награда: UI synth_success 91735091370012 (0.7), purchase_chime 77868357899507 (0.5), PathComplete 96659579913194 (1.65), Upgrade 135996502799215 (0.9).
- Тик: tick 127634741885020 (0.08), ui_click_2 110948579458469 (0.19).
- Стоп: 896_CheckPoint 128062463831151 (2.22).
- Rare: Early Bird Hit1 9040476898, OrbRainbow 112318048963203. Epic: Hustler Sting 2 9047100306. Legendary: Roll With The Punches 115475565309914, FullFinisher 80287318963864 (6.64). Mythic: Explosion Prize 119620526223720, Twentyfourseven Sting 3 1843946260 (8.36).

## Код
- `src/client/Audio/Sfx.luau`: RewardClaim на ShopReply ClaimDaily/Group + слежение за PlaytimeChanged.
- `src/client/ui/CaseOpening.luau`: старая папка Assets.Sfx.CaseOpening в place отсутствовала (тишина) — sfx() теперь идёт через Audio/Sfx; тик-pitch от скорости ленты; приз по редкости. Логика выдачи не тронута.

## Проверка
luau-compile OK (3 файла); Rojo синкнул (проверено по Source в Studio). 1 Play ~40 с: тестовая лента Legendary без записи в профиль — 22 тика с pitch 1.38 -> 0.79 (замедление), Stop, затем Legendary-фанфара; RewardClaim играет. В Output ошибок звуков нет (ContentId 203785492 "Asset type does not match" — старое, не моё). Playtime/Daily/Group CLAIM в живую не жал (чтобы не писать профиль) — они через те же Sfx.Play.
