# builder v5 — пьедестал Desert, тёплые контрасты и мягкое сияние Ice
17.11.2026 · builder v5 · Studio (`docs/.studio_lock` 21:10–21:15), Blender (`docs/.blender_lock` 21:10–21:13, только текстура). **Place НЕ сохранён — Daniil/lead, Ctrl+S.**

## 1. Desert — настоящий пьедестал
- Временный (атрибут `TempPlaceholder`) убран в `ServerStorage._Snapshots.DesertPedestal_temp_v4` (откат — вернуть в `Worlds.Desert.Gameplay` с именем `Pedestal`).
- `Worlds.Desert.Gameplay.Pedestal` = клон `Assets.Pedestals.Desert`, PrimaryPart `Top`, pivot (0, 300.1, −4190) — то же место, низ на земле; развёрнут к игроку (LookVector +Z, как Ice). Все части Anchored. Верх `Top` = 303.6 = самая высокая точка, `Top.BoxPoint` на поверхности.
- Play: лутбокс стоит нижней гранью ровно на Top (303.60 = 303.60) — не тонет.

## 2. Ice — тёплые контрасты + мягкое сияние
- **Текстура сияния:** своя, сгенерирована в Blender (белая лента с альфой: мягкий колокол по ширине, мягкие концы, лёгкие вертикальные «шторки»). `assets/textures/aurora_band.png` 512×128. Загружена Open Cloud как Decal `118420722481003` (User 7814861363, Approved) → image `rbxassetid://139531213691449`.
- **Beam** (`Atmos.AuroraAnchor`): 3 старых + 1 новая (выше, розово-фиолетовая, `Aurora4_A0/A1`). Texture Stretch, TextureSpeed ±0.03–0.04 (медленное «течение»), ширина ×1.25, Brightness 1.6. Палитра — только зелёный/бирюза + розовый/фиолетовый (без радуги): 1) зелёный→бирюза→розовый→фиолет, 2) фиолет→розовый→бирюза→зелёный, 3) бирюза→зелёный→розовый, 4) розовый→фиолет→розовый.
- **Тепло:** фонари тропы (7) — PointLight ffa55a, Brightness 3.4, Range 28, неон ffbe69; костёр лагеря — Fire (оранжевый) + свет 3.2/30; свет внутри палатки (`TentDoor.TentGlow`); 2 жаровни `Arena.Brazier` у входа на арену (±9, ·, −4156) — камень+снежный бортик, неон-угли, Fire, PointLight 3/24. Все новые части Plastic + Studs на 6 гранях.
- **LightingPreset:** Atmo_Decay 96,64,af (фиолетовая дымка у горизонта), Atmo_Color afaadc, Ambient 625a7a, OutdoorAmbient 9696b9, ColorShift_Bottom 5a4682, CC_Tint f2ecff — ночь ушла от чистого синего к сине-лиловой.

## 3. Витрина _PreviewDesert
- В 3d_desert.md просят снять кадры, затем удалить. `screen_capture` (кадр 1) — таймаут 80 с, по уроку не повторял → **витрина оставлена**, `studio_desert.jpg` не снят. Lead/Daniil: вывести окно Studio вперёд, снять 2 кадра (камеры в 3d_desert.md), затем удалить `workspace._PreviewDesert`.

## 4. Проверка (Play)
- Desert: `world/door` → Copy1 World=Desert, tp Pedestal — игрок на Top, лутбокс низом на 303.60 (= верх Top).
- Ice: (второй короткий Play — у игрока уже стояла дверь Desert) → Copy1 World=Ice, 4 Beam с текстурой, 2 жаровни, LightingPreset с новым Decay, лутбокс на Top (303.80), хранитель Idle в 21.7.
- Ошибок нет (только мок DataStore, `PlayerModule not found` в Cutscene — не моё).

## Самокритика
1. Кадров нет (screen_capture таймаут) — вид сияния и баланс тепла не проверены глазами; яркость Beam (1.6) и жаровни могут потребовать подстройки после взгляда Daniil.
2. Тёплый свет PointLight виден только вблизи; если с порога мало тепла — добавить ещё жаровни/окно-свет у пещеры йети.
