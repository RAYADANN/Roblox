# level-V1-build — V1 «Slopestyle Valley» в Studio (15.11, 20:55–21:10 мск)

Роль: level-designer. Блокаут для теста Daniil (не красота). V2 и V3 строят следующие агенты.

## Что построено (`workspace.Mountain_V1`, Model, атрибут Zone = 1)
- **Terrain по V1_Z без изменений.** Рельеф генератора, проверено: max |ΔZ| к `out/V1_Z.npy` = 0.
  - Залито через WriteVoxels: 2448 чанков 32×32, 113 млн вокселей, 16.7 с, с task.wait.
  - Материалы: Snow — катаемое; Rock/Slate — склоны > ~52°; Rock — подложка, оболочка ≥ 40 st.
- **Размещение.** Мир X = x (центр 0, рельеф |x| ≤ 1536), Y = z + 387, Z = −2600 − y (вниз по склону = −Z).
  - Карта занимает Z −1702 … −14698, высоты Y 40 … 6100.
  - TestSlope (Z −1441 … +125) не задет. Baseplate ±1024 тоже.
  - **V2/V3:** тот же Z0 = −2600, XOFF = 4000 / 8000.
- **Parts из генератора (`Elements`).** Позиции поставлены по лучу к реальной земле, см. «Находки» п. 1.
  - Кикеры: 43 (S/M/L) — грани `Ramp` + `Size`, модель с `Lip`, как в Snowboard v5.
  - Перила и боксы: 19 (`Rail`/`Box`, ось = LookVector, въезд-горка `Snow`).
  - Деревянный дроп W1: 1, Ramp `Size="WOOD"`. Сделан новой функцией `P.wood`: въезд 15°, дек 26 st под 4°, высота губы 16.
  - Столы T1–T4: часть Terrain. Вместо Parts по краям каждого стола стоят оранжевые столбы-ориентиры.
- **Лобби** на плато. Верх площадки Y 4810, центр (−49, −2120).
  - Плоская площадка 240×180, бортик 4 st с трёх сторон; перед открыт к склону.
  - Табличка «V1 · SLOPESTYLE VALLEY».
  - SpawnLocation `Mountain_V1.Lobby.SpawnLocation`, Enabled = true.
  - `LobbyReturn`.
- **Служебные метки** (невидимые, Zone = 1):
  - 6 `DropIn` по краю плато, y 30. Атрибут Line: LeftBank −790 · Left −450 · Center −150 · Center +150 · Right +450 · RightBank +790.
  - `StartGate` между двумя Center.
  - 225 `TrackNode` по главной линии через 50 st; сервер видит трек длиной 12 402 st.
  - `Finish` шириной 1900 + красные ворота-блокаут.
  - Флажки-столбы по цвету линии у каждого DropIn.
- **Свет (временный золотой час):**
  - было: ClockTime 14.5, Ambient/OutdoorAmbient 70,70,70, Atmosphere D0.30 / O0.25 / серый;
  - стало: ClockTime 17.3, GeographicLatitude 30, тёплые Ambient/ColorShift_Top, Atmosphere Density 0.24, Offset 0.1, Color 255,196,150, Decay 190,120,110, Glare 0.4, Haze 1.

## Правки общего (минимально, снимки «до» — `docs/snapshots/level-V1-build/`)
1. **`src/shared/PlayConfig.luau`.** Зона 1 заменена на «SLOPESTYLE VALLEY»: 5 линий LeftBank / Left / Center (рекомендуется) / Right / RightBank. Зоны 2 и 3 (старые из Snowboard) не трогал — их заменят агенты V2/V3.
2. **`src/shared/EconomyConfig.luau`, StartUnlocks[1].** Две строки: `Cornice` → `LeftBank`, `Pillows` → `RightBank`, цены и уровни те же. Без этого красные линии V1 нельзя открыть: их Id не было в списке.
   - **[Решение Daniil/lead]** Бесплатна только линия Center (зона 1 бесплатна). Остальные линии по-прежнему открываются за Cash. Если для теста нужно открыть всё, это решает lead.
3. **TestSlope выведен из игры** (не удалён):
   - у 20 служебных Parts Zone = 0 (старое значение — в `_OldZone`);
   - тег `LobbyReturn` снят (атрибут `_OldTag`);
   - его SpawnLocation выключен.
   - Причина: TrackNode и DropIn с Zone = 1 смешались бы с V1.
4. **`default.project.json`.** Добавлено `ServerStorage._LevelV1 → tools/level_v1/build`. Rojo подхватит это только после перезапуска `rojo serve`: на лету проект не перечитал.

## Данные и пересборка
- `tools/level_v1/export_v1_build.py` → `tools/level_v1/build/`:
  - `V1_hm_00..12` — карта высот;
  - `V1_layout`;
  - `V1_build` (Terrain);
  - `V1_parts`, `V1_run` (Parts).
  - Запуск: `python3 export_v1_build.py`, ~11 с.
- В Studio сейчас лежит копия в `ServerStorage._LevelV1`.
- Сборка в Edit:
  1. `require(_LevelV1.V1_build:Clone()).new("V1").run(0, 2447, 20)`;
  2. `require(_LevelV1.V1_run:Clone())(…)` с шагами `"testslope"`, `"lobby"`, `"markers"`, `"kit"`, `"light"`.
- **Как данные попали в Studio.** Rojo не перечитал project.json, поэтому:
  1. скопировал файлы во временную `src/server/_LevelV1_transfer`;
  2. после синка клонировал их в ServerStorage;
  3. сразу перенёс папку в `tools/level_v1/_old/` (там 2 копии, можно удалить).
  - В `src` данных нет.

## Проверка
- **Гладкость, лучами в Edit.** 3288 точек по главной линии и ±40 st от неё, 2-я разность на 8 st.
  - Итог: ср. **0.26**, p95 0.58 (цель < 0.3).
  - Из этого рельеф генератора даёт 0.12 (переходы столов), квантование вокселей — 0.21 (p95 0.52).
  - Выбросы > 1 st только на кромке «Уступа 34» (узел 119) — там излом задуман.
  - Дыр 0, камня на линии 5 точек из 3288.
- **Кикеры.** Губа на 2–16 st над землёй у всех 43; выбросов нет.
- **Play ~20 с** (`TutorialDevAuto`, `SkipLoading`, `DevPlayStart = "1:Center"`):
  - спавн на лобби V1 (−49, 4814, −2074);
  - `play Center run 1 zone 1 (track 12402 studs)`;
  - за 13 с доехал до Стола 1 на ~198 st/s, засчитан первый трюк Air.
  - Ошибок от карты нет; в консоли только старые предупреждения DataStore и asset 203785492.
  - После Stop TutorialDevAuto, SkipLoading и RideDevAutoStart(+Armed) сброшены в nil. DevPlayStart живёт только в Play.
- **Скриншоты (Edit):**
  - `docs/reports/shots/level_v1_build_lobby.jpg` — вид с лобби;
  - `level_v1_build_railgarden.jpg` — рельсовый сад 1;
  - `level_v1_build_table2.jpg` — район Стола 2.

## Находки / вопросы
1. **Terrain из WriteVoxels лежит на +1.5…2.1 st (медиана 1.9) выше карты генератора.** Причина — мешер Roblox. Поэтому кикеры, перила и дроп ставятся по лучу к земле, иначе они на 2 st утоплены. TrackNode висят на 1 st над снегом, это не мешает.
2. **Атмосфера.** На дистанции 10 км даже Density 0.24 даёт сильную дымку: долина вдали в персиковом тумане. Финальный свет — работа builder.
3. **Ёлки и камни** генератора (1267 / 221) не ставил: это блокаут, и в SKI нет `Assets.Props`.
4. **Place не сохранён**, ничего не загружено. Замок снят.
