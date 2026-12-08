# sound v2 — музыка и звук SSX-уровня (10.11.2026)
Статус: **все звуки и треки — кандидаты, ждут «да» Daniil.** Ничего не загружено в Roblox: только существующие бесплатные ассеты Creator Store (почти всё APMOfficial / ProSoundEffects — официальные библиотеки Roblox). Все id проверены в Studio (Edit): `PreloadAsync` = Success, `TimeLength` записан, временные Sound удалены (в place ничего не осталось).
Studio весь срок под замком level-designer-v2 (до 14:35 мск) → **Play не было**; файлы синкнулись Rojo (проверил в дереве), компиляция `luau-compile` всех файлов — 0 ошибок. Снимок «до»: `docs/snapshots/sound_v2/SfxConfig.luau`.

## 1. Музыка (`src/shared/MusicConfig.luau`) — всё APM, инструментальные версии
| Роль | Id | Трек (альбом) | Длит. | Почему |
|---|---|---|---|---|
| Заезд 1 | 9038389507 | Fight Fuel (b) — Battle Ready Rock Riffs | 154 c | мрачное интро → рвущие риффы, «для адреналиновых видов спорта» |
| Заезд 2 | 9043019379 | Forged In Fire A — Hard Rock Guitar Action | 156 c | heavy metal rock 122 bpm, гитарные соло |
| Заезд 3 | 9038388156 | Master Blaster (a) — Battle Ready Rock Riffs | 137 c | быстрый riff-rock |
| Заезд 4 | 9044604772 | Face Full Of Courage Underscore — Pedal To The Metal 3 | 129 c | метал, двойная бочка, без лидов (не мешает SFX) |
| Заезд 5 | 9043018829 | Lightning Strike A — Hard Rock Guitar Action | 153 c | hard rock 126 bpm «для экстрим-спорта» |
| Лобби 1 | 9043015324 | I Will Return B — Hard Rock Guitar Action | 147 c | ритм-подложка 81 bpm, рок, но спокойно |
| Лобби 2 | 9038389225 | Finger on the Trigger (b) | 149 c | фузз-бас, мид-темп грув |
| Рекорд | 9045702179 | Roll With The Punches (link) — Hybrid Electro Sport | 4.8 c | электро-рок удар |
Запас (только в панели): Locked and Loaded (b) 9038389813, Going for Speed (b) 9038390360 (панк), One In A Million F 9039854430, Ultimate Rush 1839854183 (электро-рок), Adrenalin Overkill C 1848107453; лобби Driven to Dreams (b) 9038389986, Simplicity 9042040977; стингеры Fanfare Sting 9042409054, Kooky Rock Out 1841324088.
Исключил: версии «(a)» с вокалом (Finger on the Trigger (a), Battle Ready (a)), Bruton pop-punk с вокалом, все DistroKid (неизвестно про слова/реальных артистов). Права APM — только внутри Roblox (для Yandex нельзя).

## 2. Динамическая музыка как в SSX (`src/client/Audio/Music.luau`, ручки `MusicConfig.Mix`)
- Шины: `SoundService.Music` и `SoundService.Sfx` (SoundGroup) — ползунки ui уже ищут их по имени; громкость дополнительно держится по атрибутам `Setting_MusicVolume/SfxVolume`. Группа `SFX` от RideAudio тоже следует ползунку «Sounds».
- Лобби ↔ заезд: кроссфейд 1.0/0.8 с; плейлист заезда по кругу (новый заезд → следующий трек, конец трека → следующий).
- **Воздух:** после 0.35 с полёта (мелкие прыжки не трогают) за 0.6 с `EqualizerSoundEffect` на группе Music: High −26 дБ, Mid −9, Low +2, громкость ×0.72; на высоте ≥40 studs верх режется ещё на −8.
- **CLEAN:** фильтр снимается мгновенно + удар `MusicHit` (APM boom) + «панч» громкости ×1.12, затухает 0.5 с. **SLOPPY:** возврат за 0.35 с без удара.
- **Boost:** фильтр снят, громкость ×1.15, пока держишь; рывок + подъём (riser). **Uber:** всплеск ×1.25 + тарелка + удар.
- **COMBO BANKED:** стингер-тарелка (тон чуть выше с множителем) + звон монет. **COMBO LOST:** глухой бум.
- **Крах:** скретч пластинки, лента замедляется 1→0.35 за 0.4 с и обрывается → тишина под хруст костей.
- **Итоги:** через 0.6 с лобби-рок; рекорд (`recordKind ≠ None` или `recordCombo`) → стингер Record. R/возврат → лобби.

## 3. SFX (`src/shared/SfxConfig.luau`, подключение `src/client/Audio/Sfx.luau` + `Probe.luau`)
| Событие (сигнал) | Ключ | Звук |
|---|---|---|
| Ollie `Ride.Event "Pop"(charge)` | Ollie | Skateboard Tail Kick Up 10 (PSE) 1.4 c, громче/ниже с зарядом |
| Полёт, атрибут `Airborne` | AirRush (луп) | Plasma Trails Airy Whooshing Windy (PSE) 33 c, громкость по высоте (луч раз в 0.1 с) |
| Вращение, атрибут `Trick` растёт | Spin | 3 варианта Ruler Whoosh (PSE) 0.5–0.7 c |
| Грэб `"Grab"` | Grab | Snowballs Hit Leather Coat 5 (PSE) — шлепок перчатки |
| Приземление `"Landed"{quality}` | LandClean / LandSloppy | Snow Impact Big Hits Stomping 1/10 / 2 (PSE) |
| Грайнд `"GrindStart"/"GrindEnd"`, `"RailBounce"` | GrindStart + GrindLoop | Metal Slide (PSE) 2.2 c + луп Metal Tank Scrape 4 (PSE) 6.5 c |
| Boost `"BoostToggle"(true)` | Boost + BoostRiser | Fast Whoosh Air Mass 2 (PSE) + APM Reverse Noise Build |
| Hype полная `Ride.HypeChanged.uberReady` | UberReady | Dramatic Whoosh (APM) |
| Uber `"UberStart"` | Uber + MusicHit | Crash Cymbal Metal Hit 2 (PSE) |
| NEAR MISS / бонусы `Ride.Trick{kind="Bonus"}` | NearMiss / TrickBonus | Whoosh Fast Swish By 1/5 (PSE) |
| Крах `Ride.Crashed(speed)` | Scratch + CrashBurst + BodyFall | Record Scratch 1, Snow Impact Big Hits 1, Body Fall Heavy 3 (PSE) |
| Кость `RunClient.BoneBroken` | Bone1–4 | Bone Cracks 10/16/32 + Squishy Bone Cracks 10 (тяжёлые: бедро, таз, позвоночник, череп); без повтора подряд |
| Удары тела в рэгдолле (свой детектор: скачок скорости торса ≥26 → луч) | HitSnow / HitWood / HitRock / металл | PSE Snowboard Impacts 16, Table Hit Wood 10, Rock Hit Dirt 3, Metal Slide |
| Пикап, покупка, нет денег | Pickup / Purchase / PurchaseFail | Coin Pickup, Cash Register (CoderSays), высокий бум |
| UI-клики (любой GuiButton в PlayerGui) | UiClick | ClickUp (reaIuni) 0.2 c (кандидат v1 оказался 0.03 c — почти тишина) |
Вариативность: Variants + случайный pitch ±4–10 %. Все звуки своего игрока — 2D (`SoundService.Sfx`-папка).

## 4. Как слушать (только Studio)
Play → клавиша **[** → панель справа. Верхний ряд — проверка SSX-динамики без заезда: RIDE, LOBBY, AIR (вкл/выкл фильтр), CLEAN, SLOPPY, BOOST, UBER, CRASH, RECORD. Ниже — все кандидаты (основные, варианты, запас): ▶ Play/■ Stop, **PICK** печатает в Output готовую строку (`[Sound PICK] SfxConfig.X.Asset = "rbxassetid://…"` или строку трека MusicConfig). F9 не использовал — это консоль Roblox.

## Файлы (моя зона)
`src/shared/MusicConfig.luau` (новый), `src/shared/SfxConfig.luau` (переписан, старые ключи сохранены; MusicLobby/MusicRide переехали в MusicConfig), `src/client/Audio/{Boot.client, Groups, Music, Sfx, Probe, DevPanel}.luau`. Чужие файлы не трогал.

## Нужно от других
- **coder-ride:** после «да» Daniil подставить в `RideConfig.Sfx`: `Boost` = 9114377525 (бустер-пад), `Creak` = 9120877442, `Skid` = 9125955711 (Skateboard Constant Rolling, 14.7 c), `EdgeCarve` — оставить пустым. Ничего не требуется для работы v2: всё по существующим сигналам.
- **ui:** ничего. Кнопкам, которым клик не нужен, можно поставить атрибут `NoClickSfx = true`.
- Звуки других игроков (их трюки/крахи) не озвучены: их события не реплицируются. Можно позже через атрибуты RideState.

## Не проверено (нужен Play ≤30 с, когда замок свободен)
Консоль без ошибок в Play; фильтр EQ на группе на слух; громкости/микс; Daniil слушает в панели и говорит «да»/PICK. После «да» — `docs/audio_credits.md` (источник и лицензия).

## fix: нет звука (audio-debug, 10.11.2026 13:30 мск)
Причина: `Audio/Groups.luau` ставил `EqualizerSoundEffect.MidRange` — такого свойства нет (есть только Low/Mid/HighGain) → ошибка «MidRange is not a valid member» при require Groups → Boot.client падал, `[Audio] ready` не печатался, ни музыки, ни SFX. Фикс: строка `e.MidRange = 0.35` удалена. Проверено Play (Client): `[Audio] ready`, лобби-трек IsPlaying/IsLoaded, группы Music 0.6 / Sfx 0.8 / SFX 1, настройки не 0, затем трек заезда Fight Fuel vol 0.5; PlaybackLoudness до ~188 (>0). Ассеты разрешены, «permission» ошибок нет.
Не относится к звуку, в консоли: `203785492 Asset type does not match requested type` (не из src/, вероятно чужой анимационный/иной id, чужая зона) и SslConnectFail на анимациях (сеть Studio).

## crowd — реакция толпы (sound v3, 10.11.2026, GDD «Правки 10.11 18:24» п.3)
Статус: **кандидаты, ждут «да» Daniil** (как и весь v2). Только существующие ассеты Creator Store: ProSoundEffects «Wrestling Crowd» (арена/трибуны: волны, свист) и «Crowd Reaction/Disappointment», APM — только в запасе. Загрузок в Roblox нет.
**Проверка:** Studio в Play у Daniil → Edit недоступен, `PreloadAsync`+`TimeLength` сделал в Client-датамодели (Sound с Volume=0, папка удалена): все 22 id `IsLoaded=true`. Сам Play-тест на слух не делал (нужен перезапуск Play — файлы синкнулись, но запущенный клиент их ещё не подхватил); `luau-compile` в среде нет, код проверен ревью.
| Уровень | Банк (`Run.ComboBanked.multiplier`) | Ключ SfxConfig | Основной звук (Len) | Duck музыки |
|---|---|---|---|---|
| 1 гул | ×2–3 | Crowd1 (vol .42) | WC3 9120974378 (4.3 c) · варианты 9120974402 | ×0.78 |
| 2 аплодисменты | ×4–6 | Crowd2 (.55) | WC6 9120974515 (5.3) · 9120974700 · 9120974708 | ×0.72 |
| 3 овация+свист | ×7–9 | Crowd3 (.65) + CrowdWhistle (.35) | WC2 9120975307 (3.5) · 9120975406 · 9120975564; свист Stadium Whistle 9125997043 (2.3) | ×0.64 |
| 4 стадион | ×10+ или Uber в серии | Crowd4 (.8) + CrowdWhistle | 9120975204 (9.5, хвост режется на 6 c) · 9120975130 (12.1) · 9120973417 (12.0) | ×0.55 |
| «ооох» | крах: скорость ≥70 или сгоревшая комбо ≥500 | CrowdOoh (.3, тихо) | Crowd Reaction 2 9114013034 (5.0, режется на 2.4 c) | — |
Микс: толпа идёт в группу Sfx (не в Music); `Music.Duck(depth)` — мгновенно вниз, удержание 0.2 c + возврат 0.3 c (≈0.5 c); задержка толпы 0.25 c после стомпа/BANKED-стингера; общий кулдаун **2 c** (толпа и «ооох» делят его); варианты рандомом + pitch ±3–4 %; хвосты длинных записей плавно гасятся (0.8 c) по `Max`.
Подключение: `Audio/Sfx.luau` — `Run.ComboBanked` → `Sfx.Crowd(Sfx.CrowdTier(mult, uberInChain))` (флаг Uber ставит `Ride.Event "UberStart"`, сбрасывается банком/потерей/крахом); `Ride.Crashed` → `Sfx.CrowdOoh()`. `Landed` отдельно не нужен: банк приходит на посадке, стомп/MusicHit играют как раньше. Пороги/громкости/кулдаун — `Sfx.CrowdCooldown`, `CROWD_DUCK`, `SfxConfig.Crowd*`.
Панель `[`: в списке Sfx появились Crowd1–4, CrowdWhistle, CrowdOoh с вариантами и запасом (Claps Fast APM, Bar Crowd, Applause Tight, Jubelnde Menge APM 36 c — длинно, Disappointment 1/2). Проверить на слух: клавиша `[` → PICK. Для живой проверки с флагами: `Sfx.Crowd(1..4)` из консоли клиента.
Файлы: `src/shared/SfxConfig.luau` (+Max, +Crowd*), `src/client/Audio/Music.luau` (+Music.Duck, множитель duck), `src/client/Audio/Sfx.luau` (+Sfx.Crowd/CrowdOoh/CrowdTier).
Нужно от Daniil: «да» на набор (или PICK другого варианта); права на APM только внутри Roblox. Сомнение: PSE «Wrestling Crowd» — реслинг-арена (с редким «бу» в записях 9120974911/…); взял только «surge/cheer/whistle» записи, без «Various Boos».
