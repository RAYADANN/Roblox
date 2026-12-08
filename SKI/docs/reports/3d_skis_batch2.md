# 3D: лыжи шире + партия 2 (Order 9–19) — агент 3d-skis2, 15.11.2026

**Статус: модели и листы готовы. Загрузка в Roblox НЕ выполнена — заблокирована (папка не разрешена в MCP Permissions), поэтому вставки в place тоже нет. Studio не трогал, place не сохранял.**

## 1. Партия 1 шире (решение Daniil 21:03)
- `tools/blender/skis1_spec.py`: `W_SCALE = 1.6` (все полуширины ×1.6, `WMAX` ×1.6). Талия 0.54–0.61, нос 0.64–0.73, хвост 0.61–0.71 stud. Средняя ширина ≈0.6.
- Крепления шире на тот же коэффициент (`BW` в `skis1_build.py`): площадка 0.38, носок 0.48, «крылья» 0.58, пятка 0.45, ски-стопы ±0.30.
- Графика: атласы партии 1 перерисованы с растяжкой поперёк ×1.25 (`YK` в `skis1_textures.py`), чтобы рисунок «до края» (±0.3) доходил до нового канта. Буквы и круги стали на 25 % выше поперёк лыжи, на рендере не заметно.
- Манекен: `docs/reports/shots/skis_batch1_wide_mannequin.jpg` (First Tracks — самая узкая, Koi Current — самая широкая, 3/4 и сзади). Лыжа теперь читается «под ногой». Стопа R15 = 1.0 всё ещё шире на ~0.2 с каждой стороны, но ноги больше не «висят» над тонкой рейкой.
- FBX партии 1 переэкспортированы (`assets/models/skis1/*.fbx`, `skis1_parts.json` обновлён). Размеры SkiL теперь (5.598, 0.34–0.37, **0.64–0.71**). Boot/Tip/Tail/TrailPoint/Grip/TipEnd те же, что в `3d_skis_batch1.md`.

## 2. Партия 2 — `docs/reports/shots/skis_batch2_sheet.jpg`
| Id | Name | Rarity | Облик | Треуг. лыжа / палка |
|---|---|---|---|---|
| Ski09 | Chrome Flame | Rare | хром + языки пламени от носа, пламя на хвосте | 976 / 774 |
| Ski10 | Toxic Ooze | Rare | фиолетовая основа, лаймовая слизь с каплями по кантам, знак биоугрозы | 976 / 754 |
| Ski11 | Royal Velvet | Legendary | бархат + золотая филигрань; **объёмные короны** на носу и хвосте, рубины на креплениях; палка с короной | 1324 / 836 |
| Ski12 | Hologram | Epic | радужная фольга, призмы, острые кончики | 976 / 624 |
| Ski13 | Kintsugi | Epic | обсидиан с золотыми швами и оранжевым свечением | 976 / 674 |
| Ski14 | Circuit Pulse | Epic | печатная плата, светящиеся импульсы, чипы, квадратные кончики | 976 / 634 |
| Ski15 | Afterburner | Legendary | **реактивные сопла** на хвостах с голубым свечением, киль, обтекатель носа; палки-антенны с огоньком | 1258 / 766 |
| Ski16 | Twin Sabers | Legendary | **лыжи-клинки**: острый нос, гарда перед креплением, светящаяся кромка, рукоять-навершие на хвосте; палки-рапиры с гардой | 1114 / 858 |
| Ski17 | Quartz Spire | Legendary | гранёные кристаллы, **друзы кристаллов** на носу и хвосте, острые кончики; кристалл на рукояти | 1130 / 698 |
| Ski18 | Wyrmbone | Mythic | кости: рёбра, позвонки, **череп с рогами и горящими глазами** на носу, спинные шипы, шип на хвосте; палки-кости с когтями | 1362 / 798 |
| Ski19 | Turbo Livery | Epic | гоночная ливрея: №19, полосы, шашки; наклейки только вымышленные (TURBO / APEX / NITRO X) | 976 / 754 |

- Рабочая зона у всех одна: длина корпуса 5.6, крепление и Boot там же (x 0.06). Фантазийные детали стоят только вне зоны x −0.85…1.05. Длина с деталями ≤ 5.7.
- Пара целиком ≤ 4.3k треугольников, одна текстура 1024 на пару.
- Файлы: `assets/models/skis2/<Id>_Skis.fbx` (SkiL, SkiR), `<Id>_Poles.fbx` (PoleL, PoleR), `<Id>_color.png`, `skis2_parts.json` (Size/Center/Attachments в осях Roblox, как у партии 1), `skis2.blend` (копия общей сцены). Рабочая сцена со всеми 19 парами: `skis1/skis1.blend`.
- Внимание для кода: у фантазийных пар bbox больше, поэтому Boot.Y другой (Ski15 −0.123, Ski17 −0.157, Ski18 −0.105, у Ski18 Boot.X 0.068). Брать только из JSON или из Attachment.
- Чего не хватает: формы фантазийных пар с игровой камеры (сзади-сверху) читаются умеренно. Короны, череп и друзы небольшие (0.2–0.35 stud). Если Daniil хочет смелее, их можно увеличить в 1.5 раза одним множителем в `FX` (`skis1_build.py`).

## 3. Загрузка — ЗАБЛОКИРОВАНО
- Владелец игры SKI — **группа 435795083** (J-inx Games), поэтому грузить нужно с `creator.groupId = 435795083`.
- Open Cloud ответил: `C:\Projects\Roblox\SKI\assets\models\skis1\Ski01_Skis.fbx is not inside a directory approved for uploads`. В MCP Permissions разрешена только папка Snowboard. Копировать файлы туда инструмент прямо запрещает, и я этого не делал.
- **Нужно от Daniil:** Roblox Studio → Assistant Settings → MCP Permissions → добавить `C:\Projects\Roblox\SKI\assets\models` (подпапки skis1/skis2).
- После этого (следующий агент, ~15 мин):
  1. Для 19 пар × 2 FBX сделать `POST /assets/v1/assets` (assetType Model, groupId 435795083), опросить operations и записать ID в `assets/models/skis1/asset_ids.json` и `skis2/asset_ids.json` в формате `{"Ski01": {"Skis": id, "Poles": id}, …}`.
  2. Запустить `python3 tools/studio/gen_skis_insert.py .` — получится `tools/studio/skis_insert.luau`.
  3. При свободном `.studio_lock` выполнить его в **Edit**. Скрипт собирает `Assets.Skis.<Id>` (SkiL/SkiR + Boot/Tip/Tail/TrailPoint) и `Assets.Poles.<Id>` (PoleL/PoleR + Grip/TipEnd) по JSON. У каждого MeshPart обнуляет PivotOffset, у модели ставит WorldPivot, сверяет Size с JSON и печатает расхождения.
  4. Проверить текстуры: `PreloadAsync` + `GetAssetFetchStatus` по всем TextureID/MeshId. Failure — перезалить (урок tex_fix).
  5. Сделать кадр `docs/reports/shots/skis_ingame.jpg`.

## 4. Вставка в place — не делалась
Загрузки нет, поэтому вставлять нечего. Замок `.studio_lock` к 21:22 уже был свободен (level-V2), но Studio я не занимал.
- `src/shared/SkiConfig.luau`: Name для Ski01–Ski19 заменены на имена из таблицы (только поле Name). Ski20–31 остались «Ski NN».

## Скрипты (повторяемо)
- `tools/blender/skis1_spec.py` — `W_SCALE`, `PAIRS2`, `ALL`, `BATCH`.
- `tools/blender/skis1_textures.py` — растяжка `YK` для партии 1. `tools/blender/skis2_textures.py` — 11 новых атласов (`python3 tools/blender/skis2_textures.py assets/models/skis2`).
- `tools/blender/skis1_build.py` — `BW`, `FX` / `POLE_FX` (crown, jets, sabers, crystal, bone), вывод по партиям: `build_all(ids)`, `export_all(ids)`.
- `tools/blender/skis1_render.py` — шаг пар 2.6, `render_all(ids, shots, sheet, hero, mann)`. `tools/blender/skis2_sheet.py` — лист партии 2 и лист манекена.
- `tools/studio/gen_skis_insert.py` — генератор Luau-вставки.
- Рендеры: `docs/reports/shots/skis2/` (sheet_top, hero_*, mannequin_*_Ski18). Новые манекены партии 1: `shots/skis1/mannequin*_Ski01|Ski07.png`. Hero-рендеры партии 1 (узкие) не перерендерены, лист партии 1 остался старым.

## Чек-лист
- [x] Ширина ≈0.6, крепления пропорциональны, проверено на манекене.
- [x] Ч/б: пары различаются силуэтом (кончики, сопла, клинок, череп, кристаллы) и крупной графикой.
- [x] Рабочая зона и крепление одинаковые у всех 19 пар.
- [x] Бюджет ≤ 4.3k треугольников на пару, 1 текстура 1024.
- [ ] Загрузка, вставка, проверка текстур, кадр в Studio — ждут разрешения папки.

## Загрузка 16.11 (3d-upload, выполнено)
- Open Cloud (MCP) с `creator.groupId = 435795083`: 38 FBX (19 пар × Skis/Poles) загружены, все операции `done`, `moderationState Approved`, `state Active`. ID: `assets/models/skis1/asset_ids.json` (Ski01–08) и `skis2/asset_ids.json` (Ski09–19), формат `{"SkiNN": {"Skis": id, "Poles": id}}`. Загрузка заняла ~7 мин (папка `assets\models` теперь разрешена).
- Вставка в place «ski» (Edit, место не сохранял): `ReplicatedStorage.Assets.Skis.<SkiNN>` (SkiL, SkiR + Boot/Tip/Tail/TrailPoint) и `Assets.Poles.<SkiNN>` (PoleL, PoleR + Grip/TipEnd): 19 + 19 моделей, `PivotOffset` у всех MeshPart обнулён, Anchored, CanCollide/CanQuery/CanTouch выключены, Color белый, SmoothPlastic. Проверка Size против JSON: расхождений нет (issues: none). На моделях атрибуты `AssetId`, `DisplayName`.
- Скрипт: вместо `gen_skis_insert.py` (его вывод 20 КБ не влезал в вызов) выполнил компактный вариант с теми же данными; `gen_skis_insert.py` и `skis_insert.luau` остались рабочими для пересборки. **Ski17: SkiR не зеркало SkiL** (друза кристаллов только на SkiL): SkiR Size (5.5976, 0.4953, 0.7104), Center.Y 0.2476, Boot.Y −0.1226 — использованы данные из JSON отдельно для SkiL и SkiR. Генератор `gen_skis_insert.py` это учитывает (он берёт Size/Center/Att по каждой части).
- Текстуры/меши: `ContentProvider:PreloadAsync` по 76 MeshPart: 93 уникальных ассета (меши + текстуры), **Success у всех 93, Failure нет**, пустых MeshId/TextureID нет. Перезаливов не потребовалось.
- Кадр (только Edit, Play не запускал): `docs/reports/shots/skis_ingame.jpg` — R15-риг (CreateHumanoidModelFromDescription) стоит на Ski07 (Koi Current), рядом Ski11, Ski18, Ski16. Подошва ботинка легла на Boot, левая стопа ровно на SkiL (z +0.5), правая на SkiR; нос смотрит −X. Рендер в Studio: узоры читаются (кои на волнах, золото на Royal Velvet, неон на Twin Sabers). Риг и временная папка `workspace._SkiShot` удалены.
- Важно для кода: у моделей `PrimaryPart = SkiL/PoleL`, поэтому `Model:GetPivot()` идёт от PrimaryPart (а не от WorldPivot): `PivotTo` сдвигает пару на Center SkiL (0, y, 0.5). Код (Ride/Skis) работает с частями и Attachment, ему это не мешает; для витрины/ставить пару лучше по частям: `part.CFrame = origin * part.CFrame` или обнулить `PrimaryPart` перед PivotTo (тогда работает WorldPivot = точка между лыжами).
- Studio: в Edit-кадре в окне видны гизмо Attachment; для кадров клоны без Attachment.
