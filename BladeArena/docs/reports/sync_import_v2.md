# Синк облако→ПК + импорт v2 (sync-import-v2, 23.11, ~18:35–18:50 мск) — ЧАСТИЧНО: Studio занят Play

Studio: только «Blade Arena». **В DataModel ничего не делал**: всё время Studio был в Play без лока (лок — брошенная строка
`import-hunter 12:37`), в логе несколько сыгранных матчей подряд (`match over` ×2+, смены карт PlusYard → Bay03) → Play > 10 мин = по правилу это Daniil.
Play не останавливал, лок не брал. Place не сохранял, ничего не удалял.

## 1. Перенос из облака — СДЕЛАНО (98 файлов, 0 отказов)
- `tactical_v2/**`, `hunter_v2/**` → в проект по той же структуре (assets/models/{tactical,hunter}_v2, docs/references/weapons/*, docs/reports/3d_*_v2.md, tools/blender/tv2_*, hv2_*). `_wip` пропущены.
- `maps_v3/*` → `docs/references/maps/maps_v3/` (refs, планы, анализ, level/*); `docs/reports/maps_v3_layouts.md` + `img/maps_v3_layouts.jpg` (архив отклонённых).
- `ui_v4_fix4.md` → `docs/reports/`.
- **KnifeFxV5 v6**: diff с ПК — v6 чистая надстройка (V6_ENABLED=false, SKIN_FX_V6, INFO v6, рецепты R.*, `o.inward`, Xc в apply); v5-части на ПК не новее → v6 записан в `src/shared/vfx/KnifeFxV5.luau` и `tools/vfx/knife_fx_v5/KnifeFxV5.luau` (+ `KnifeFxV5_v6.luau` — та же копия). Прежняя версия src — была идентична v5-частям v6.
- **LoadoutConfig**: внесены ТОЛЬКО `SkinRarityV6Apply = false` + `SkinRarityV6` + применяющий блок (после SkinModels). Tanto/Hunter-блоки текущего файла сохранены. Полный v6-файл лежит справочно в `tools/vfx/knife_fx_v6/LoadoutConfig_v6.luau` (он БЕЗ Tanto/Hunter — не копировать в src!).
- `build_showcase_v6.luau` → `tools/vfx/knife_fx_v6/`.

## 2. UI fix4 — правки внесены, в Play НЕ проверено
- grep ui-fix4: в PlayCluster не было, в Motion.S не было (были только строки про Scroll). Внёс:
  PlayCluster Tooltip — `Sine` + `EasingDirection.InOut` в обе стороны; Motion.S `release.dampingRatio 0.5→0.62`, `pop 0.45→0.52`.
- «+VFX» у Kill FX: `EcoData.item` для KillFx `fx = true → false` (LoadoutPage уже давал fx только Skin).
- Компиляцию kit/Scroll, kit/VfxBadge и др. проверить не смог (Studio в Play у Daniil).

## 3. Ёлка + Hunter v1 в Assets.KnifeSkins — НЕ проверено (Studio занят)
Косвенно: LoadoutConfig (Tanto/Hunter), CameraConfig Area (Tanto@ChristmasTree, Hunter@*) и тип Blink в KnifeSkinAnim уже есть — кто-то сборку делал после import_hunter_tree.md. Есть ли модели в открытом place и сохранён ли он — проверить при следующем окне.

## 4. Импорт 8 скинов — загрузка СДЕЛАНА, сборка НЕТ
Open Cloud, users/7814861363, всё **Approved**:
| Скин | Файл | Model asset | Decal asset |
|---|---|---|---|
| Hunter Vampire | hunter_v2/Hunter_Vampire.fbx | 114318410522355 | 118338034453334 |
| Hunter SnowGlobe | Hunter_Globe.fbx | 91953954119561 | 82742005259381 |
| Hunter Champion | Hunter_Champion.fbx | 131179476874161 | 136488370115501 |
| Hunter EyeMonster | Hunter_Eye.fbx | 122792809512869 | 125862608603896 |
| Hunter UFO | Hunter_UFO.fbx | 136113355864685 | 113350590696438 |
| Tactical Mummy | tactical_v2/Mummy.fbx | 94066442892601 | 130751633312882 |
| Tactical RoboClaw | RoboClaw.fbx | 135235244950012 | 92985980098059 |
| Tactical Kraken | Kraken.fbx | 137096007886255 | 93260884379532 |
**НЕ загружать повторно.** Image id (TextureID) — получить через `game:GetObjects("rbxassetid://<decal>")` в Edit.

Данные для сборки (процесс — import_dragon_v2.md / import_hunter_tree.md):
- Масштаб s = Grip→Tip базы / Grip→Tip скина. Tip скинов (м, Blender x,y): Vampire (−0.004, 0.254), Globe (−0.003, 0.260), Champion (0, 0.266), Eye (−0.012, 0.262), UFO (0, 0.262); Mummy (0, 0.268), RoboClaw (0.002, 0.270), Kraken (−0.030, 0.252 — загнутый кончик, сильно вне оси; Tip брать с базы).
  База Hunter Grip→Tip 0.9584 studs (из import_hunter_tree), Tactical — замерить.
- Neon (Glow / Gem): Vampire #FF1438 / #FF1040; Globe #38D8FF / #FFC21E; Champion #2E9CFF / #FFC81E; Eye #2EFFB4 / #FFE01E; UFO #86FF2E / #FF3CC8;
  Mummy #3CFF4A / #B4FF1E; RoboClaw #1EE6FF / #8EF4FF; Kraken #18F2D8 / #FFC81E. Outline (18,14,38).
- Anim — из anim_parts.json обоих наборов; Axis X/Y/Z Blender → Body (X→X зеркально, Y→(0,0,1), Z→(0,1,0)); pivot = (−x, z, y)·100·s.
  **Phase и отрицательный Amp**: KnifeSkinAnim уже поддерживает (атрибут `AnimPhase` 0..1; Sway = amp·sin → знак Amp работает). Правка кода не нужна: Phase → AnimPhase, Amp как есть (FingerB −4, CurlB −8).
  Hunter Eye StalksUp/StalksDown «пары в противофазе» — в json Phase нет; поставить StalksDown AnimPhase 0.5.
- LoadoutConfig (Epic «ВРЕМЕННО») и CameraConfig Area — **не внесены специально**: без моделей в Assets скины появились бы в UI пустыми. Внести вместе со сборкой.

## Следующему агенту (окно Studio в Edit)
1. Лок → проверить Assets.KnifeSkins.Tanto.ChristmasTree и Hunter.{Outlaw…Honeyhunter}.
2. Собрать 8 моделей (ассеты выше), Anim-атрибуты, LoadoutConfig + Area.
3. Play ≤30 с: ошибки компиляции (kit/Scroll, VfxBadge, KnifeFxV5 v6, LoadoutConfig), FP-кадры `img/import_v2_*.jpg`.
4. Daniil — сохранить place.
