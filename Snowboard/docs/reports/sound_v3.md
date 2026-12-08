# sound v3 — права на аудио, больше треков, API плеера (11.11.2026)
Ничего не загружено в Roblox. Place не сохранён. Снимки «до»: `docs/snapshots/sound_v3/{SfxConfig,MusicConfig}.luau`, `docs/snapshots/sound_v2/Music.luau.v2`.

## 1. Музыка в заезде ровная (правка Daniil 16:31 п.1)
`Audio/Music.luau`: убраны фильтр полёта (EqualizerSoundEffect AirEQ на группе Music; сам эффект удалён из `Audio/Groups.luau`), снижение громкости в воздухе, «панч» на приземлении, подъём громкости при Boost/Uber и сайдчейн под толпу (`Music.Duck`). `SetAir/SetHeight/Landed/SetBoost/Uber/Duck` оставлены пустыми заглушками (вызовы из Sfx.luau и DevPanel не ломаются). Остались: кроссфейд лобби↔заезд, плейлист, обрыв музыки при крахе (это не полёт). Звуковые эффекты (MusicHit, стингеры, толпа) играют как раньше, на музыку не влияют.

## 2. Откуда были ошибки «ассет недоступен» в Output (п.2)
Все ошибки `Failed to load sound ... Requester does not have permission for Asset / Asset is not approved / Requested asset is archived` (45 разных id, ~160 строк) шли **не из src**, а из чужого VFX-пака в `ServerStorage._VfxLib_v3.pack_AstricFox_Meshes` — внутри папок `VFX.SFX.*` лежали 262 Sound (чужие/приватные/архивные ассеты 2014–2018 годов) — Studio пытался грузить их при каждом Play. Код проекта на них не ссылается (grep по src: 0). **Удалены все 262 Sound из `_VfxLib_v3`** (меши/эффекты пака не тронуты). Другие ошибки Output не про звук и не мои: `203785492 Asset type does not match requested type` (6×), `71165869439989 / 137949390410271 / 127426416552760 / 129760027671750 / 100042493056401 No asset content representation found` — это меши/текстуры вне зоны звука (передать lead).

Проверка прав на все audio id из src (102 id; `MarketplaceService:GetProductInfo`: Creator, тип=Audio; в Edit `PreloadAsync` → IsLoaded). Правило Daniil: разрешены официальные библиотеки Roblox (APMOfficial = «Courtesy of APM Music», ProSoundEffects = «Courtesy of Pro Sound Effects») и наши; всё остальное — удалено. (Важно: Creator у этих библиотек — пользовательские аккаунты APMOfficial 7462718749 и ProSoundEffects 7462895450, а не аккаунт «Roblox»; это официальные библиотеки, которые Roblox выдаёт всем играм. Если нужен только Creator «Roblox» буквально — таких музыкальных треков в Creator Store практически нет.)

| Источник | Creator | id (кол-во) | Статус |
|---|---|---|---|
| Музыка (MusicConfig), SFX музыкальные (BOOM, стинги, Toccata и т.д.) | APMOfficial | 1837830213/263/314, 1837834257, 1839854183, 1840028292, 1840076509, 1840084272, 1841324088, 1844574679, 1848107453, 9038388156, 9038389225, 9038389507, 9038389813, 9038389986, 9038390360, 9039693350, 9039854430, 9042040977, 9042409054, 9043015324, 9043018829, 9043019379, 9043342825, 9043342931, 9044604772, 9045702179, 9046178426, 9047103106 (30) | ок |
| SFX (удары, снег, кости, толпа, whoosh, металл, свист и т.д.) | ProSoundEffects | 9113138157 … 9126283906 (64 id: все остальные 911…/912… в SfxConfig/RideConfig, в т.ч. 9125742111, 9125997043) | ок |
| Coin Pickup (Pickup, ExclaimNice) 130378474223829 | DailySoundsFX (чужой юзер) | 1 | **удалён**, заменён PSE 9126123087 (Tone Clusters 0.54 c) |
| Cash Register (Purchase) 134810204798705 | CoderSays (чужой юзер) | 1 | **удалён**, заменён PSE 9126123087 ×0.8 |
| wind_loop_02 (SfxConfig.Wind + RideConfig.Sfx.Wind) 5113213873 | WOOFER137 (чужой юзер) | 1 | **удалён**, заменён PSE 9125742111 (Plasma Trails Windy 1, 18 c) |
| ClickUp (UiClick) 72467819049463 | reaIuni (чужой юзер) | 1 | **удалён**, заменён PSE 9119909107 ×1.8 (0.34 c) |
| ui-simple-button-click (Alt) 88442833509532 | AmbientSorcery (чужой юзер) | 1 | **удалён** |
| VB400 Beep (CountdownTick) 72469458991898 | QuitUnexpectedly (чужой юзер) | 1 | **удалён** (отсчёта в v4 нет) |
| levelwin (RecordFanfare) 93219962075549 | KAYAKNYA COMMUNITY (чужой) | 1 | **удалён** (в коде не использовался) |
| Coin Sack Drop (Alt) 97539362955458 | Tw4_1rkMelu (чужой юзер) | 1 | **удалён** |
| 262 Sound в `_VfxLib_v3` (пак AstricFox) | чужие/приватные/архивные | 262 (45 уникальных id падали) | **удалены** |

Итого: из src удалено **8 чужих id** (130378474223829 стоял в двух ключах), из place — **262 Sound**. Остальные 94 audio id из src — ок (Creator APMOfficial/ProSoundEffects, в Edit `IsLoaded = true`). Фактический Play-тест — см. раздел 5.

## 3. Новые треки (п.3) — в плейлист заезда `MusicConfig.Ride` (теперь 19, было 5)
Все: Creator **APMOfficial** (Courtesy of APM Music), тип Audio, `PreloadAsync` → IsLoaded = true, длина измерена `TimeLength`.
| # | id | Название | Автор (поле Artist) | Длит. | Жанр |
|---|---|---|---|---|---|
| 1 | 1839853991 | Primal Instinct | APM Music (Juice Music) | 236.6 c | энергичный рок |
| 2 | 9043387140 | Raw Dawg (Underscore) | APM Music | 157.1 c | инди-рок, без вокала |
| 3 | 9038252543 | Rock the Chequered Flag | APM Music (Cezame Metal Factory) | 197.8 c | heavy/power metal |
| 4 | 1845374864 | Punk Culture | APM Music | 146.0 c | панк |
| 5 | 1839809533 | Energetic Punk Rock | APM Music | 100.0 c | панк-рок |
| 6 | 1839809746 | Boardercross | APM Music | 105.7 c | спорт-рок |
| 7 | 1839809817 | Drag Racer | APM Music | 119.8 c | спорт-рок |
| 8 | 1839809770 | Burning Wheels | APM Music | 105.8 c | спорт-рок |
| 9 | 1839809534 | Fast Run | APM Music | 106.1 c | быстрый рок |
| 10 | 1839809826 | Highway To LA | APM Music | 114.5 c | рок |
| 11 | 9039423886 | Final Effort (b) | APM Music (Ded Good) | 126.4 c | тяжёлый рок-гибрид |
| 12 | 1845738513 | Backseat Rock | APM Music | 172.0 c | рок |
| 13 | 1840309764 | Raw Muscle (A) | APM Music | 178.0 c | жёсткий рок |
| 14 | 1844502076 | Rage Machine | APM Music | 134.1 c | тяжёлый рок/метал |
Что не удалось: «Creator = Roblox» буквально (см. выше — музыкальных нет, только официальные библиотеки APM). Вокал на слух не проверял (агент не слушает): у id без описания (1839809xxx, 1845374864, 1845738513, 1840309764, 1844502076) инструментал не подтверждён текстом; подтверждён у Raw Dawg (Underscore) и по описанию у Primal Instinct / Rock the Chequered Flag / Final Effort. Если Daniil услышит вокал — выкинуть строку из `MusicConfig.Ride`. Длинный Primal Instinct 236.6 c (≤ 4 мин).
Кандидаты, которые я не брал (ещё хватает на запас): Boosters/Nasty/Skate Trick/Backflip/Motor Racing (1839809xxx), Act Of Treason D, Riffomatic D, Garage Groove C, Equalizer A, Mutilated (c).

## 4. API плеера (п.4) — `src/client/Audio/MusicPlayer.luau` (UI-агент только вызывает)
```lua
local MusicPlayer = require(StarterPlayerScripts.Client.Audio.MusicPlayer)
MusicPlayer.Next() / .Prev() / .Pause() / .Resume() / .Toggle() / .PlayIndex(i)
MusicPlayer.IsPaused() -> boolean
MusicPlayer.GetCurrent() -> { Name, Artist, Index, Count, Id, Length, Mode ("Lobby"|"Ride"), Paused }?   -- nil, пока музыки нет
MusicPlayer.GetPlaylist() -> { {Index, Name, Artist, Length} }       -- плейлист текущего режима
MusicPlayer.SetVolume(0..1) / .GetVolume()                           -- = настройка MusicVolume
MusicPlayer.TrackChanged:Connect(function(info) end)                 -- смена трека (в т.ч. авто-переход и лобби↔заезд)
MusicPlayer.PausedChanged:Connect(function(paused) end)
MusicPlayer.VolumeChanged:Connect(function(volume) end)
```
- Громкость: `SetVolume` → `ui/SettingsStore.set("MusicVolume", v)` → атрибут `Setting_MusicVolume` (его уже применяет `Audio/Groups` к SoundGroup «Music») → `RunClient/Settings` через 1.5 с сохраняет в профиль (`SaveSettings`, поле `musicVolume`) — тем же путём, что ползунок в Settings. Новых сохранений/полей не заведено.
- Next/Prev/PlayIndex работают в пределах режима (в лобби — лобби-плейлист, в заезде — плейлист заезда), кроссфейд 1 c. Пауза сохраняется при смене режима (новый трек стартует на паузе). Next/Prev/Toggle в состоянии без музыки (после краха до итогов) ничего не делают.
- Модуль подключается в `Audio/Boot.client` (сигналы живут с запуска). Код: `Audio/Music.luau` (+Current/Next/Prev/PlayIndex/Playlist/SetPaused/IsPaused, сигналы), `Audio/MusicPlayer.luau` (фасад), `shared/MusicConfig.luau` (поле Artist у каждого трека).

## 5. Проверка
- Edit: `GetProductInfo` (Creator/тип) + `PreloadAsync` (IsLoaded, TimeLength) для всех новых и заменённых id.
- Play (1 заход, ~30 с, RideDevAutoStart/Armed = nil, Place не сохранён): Output **без единой ошибки загрузки звука** (раньше ~160 строк `Failed to load sound`); `[Audio] ready`. Из клиента через MusicPlayer: Ride → трек 1/19, Next → 2/19, Prev → 1/19, Prev с переходом через край → 19/19, Toggle → paused true/false, SetVolume(0.33) → атрибут Setting_MusicVolume = 0.33 и SoundGroup Music = 0.33, TrackChanged срабатывал на каждую смену; все 19 треков заезда `IsLoaded` и длиннее 10 с.
- Не проверено: на слух (агент не слушает) — вокал в новых треках, шов петли ветра 9125742111 (18 c вместо прежних 2 c), клик UiClick (wood tap ×1.8) и звон Pickup/Purchase на замену чужим. Правка `Audio/Groups.luau` (удаление AirEQ) сделана после Play-прогона; без неё эффект просто существовал с нулевым усилением.
- Сохранение громкости через профиль в Studio не проверить (DataStore API выключен в Studio) — путь тот же, что у остальных настроек.

## v4 (11.11 18:19) — писк, клик UI, плейлист лобби
Снимки «до»: `docs/snapshots/sound_v4/{MusicConfig,SfxConfig,RideConfig}.luau`, `Sfx.luau`. Ничего не загружено, Place не сохранён, правки только в src (нужна синхронизация Rojo; в Edit-копии Studio закешированы старые модули: Ride=5, Lobby=2).

### 1. Что пищало
Play-замер (лобби ~15 с): играет только музыка лобби «I Will Return B» (vol 0.35, speed 1.0), других Sound с IsPlaying нет; в workspace/ServerStorage/Assets Sound-объектов нет (кроме 262 уже удалённых). То есть в лобби источник писка — только сам трек; других петель нет. Автозаезд в Play не удалось запустить (атрибуты надо ставить до старта клиента), поэтому заезд — разбор кода, на слух не проверено. Главные кандидаты в заезде:
1. **EdgeLoop** (RideAudio): запись Carve (шипение снега), которую питчили до ×1.7 (CarvePitchHigh 1.3 × EdgeCarvePitch 1.2 + 0.15·danger) — тонкий свист на ребре, «кричит» перед срывом. Сделал: CarvePitchHigh 1.1, EdgeCarvePitch 1.0, EdgeScrapePitch 0.05 → максимум ≈ ×1.15.
2. **Грайнд по перилам**: Config.Sfx.Grind был пустой, подставлялся Carve с pitch 1.7–1.9 — тонкий визг. Теперь Grind = Metal Tank Scrape 4 (9116893787), pitch 1.0–1.2; в SfxConfig.GrindLoop Pitch 0.9, vol 0.5.
3. Ветер: WindPitchHigh 1.3 → 1.1.
4. Мелкое: Tweak (реверс-нойз ×1.8 → ×1.25, vol 0.3), Pickup/ExclaimNice (Tone Clusters Ringy ×1.15/1.3 — «дзынь» на каждый пикап → pitch 0.95/1.0, vol ниже, обрезка 0.4–0.45 с).
Если писк остаётся — скажи, когда он слышен (лобби / на ребре / на перилах / в воздухе / при пикапе).

### 2. Новый UiClick
`SfxConfig.UiClick` = PSE «Bubbling Gurgling Gore Juicy Mouth Pops 10» 9113607285, окно 0.38–0.60 с (`Start`/`Dur`, новые поля, поддержаны в `Sfx.Play`), pitch 1.25, vol 0.4. Поп найден замером PlaybackLoudness (пик на 0.40–0.44 с). Hover-звука нет. Не слушал. Поиск в APM/PSE дал мало коротких поп-звуков; альтернативы (меняются одной строкой Asset/Start/Dur): 9112872239 (PSE Small Bubbles Pop 5, 0.76 с, очень тихий), 9112872244 (Pop 6, 1.35 с), 9126123087 (Tone Clusters Ringy, ×2 pitch, Dur 0.2), старый 9119909107 (глухой). Чужих (не PSE/APM) не брал по правилу; лучшие по названию там: 109359226723492 «cartoon bubble pop», 132673746791429 «Pop bubble».

### 3. Плейлисты
Лобби: было 2, стало **15** (2 прежних + 4 из RideAlt + Driven to Dreams + 8 из заезда мид-темпа, vol 0.35), заезд: **19**. Новых треков не добавлял (все id уже проверены в v2/v3).
