# VFX: интеграция утверждённых эффектов Dragon + снятие эффектов с 4 скинов (vfx-integrate, 24.11.2026)

Лок `vfx-integrate` 18:47–19:00 мск (в 18:49–18:55 Studio был в Play у Daniil, я ждал). Place не сохранялся. Файлы не удалялись.

## Что сделано
1. **Новый модуль `src/shared/vfx/KnifeFxZones.luau`**: три утверждённых рецепта перенесены 1:1 (текстуры, цвета, жизнь, частоты, зоны):
   - `SugarRush_4n` → **Dragon@SugarRush** (4n «только частицы», из `tools/vfx/sugar_mesh/SugarRushMesh.luau`, F4n);
   - `FrostDemon_F1` → **Dragon@FrostDemon** (F1 «Иней и холодный пар», из `tools/vfx/frost_boo/FrostBooFx.luau`);
   - `Boo_B2` → **Dragon@Boo** (B2 «Хэллоуин-ночь», оттуда же).
   Альтернативы (4h–4m, F2–F4, B1, B3, B4) в игру не включены.
2. **`KnifeFxV5.luau`**: `apply()` отдаёт эти 3 имени в `KnifeFxZones.build` (та же папка `FxV5` на Body), поэтому всё остальное общее и без правок: `KnifeFxBind` (нож в руке FP, чужие ножи lite, летящий нож, превью Loadout/кейсов в мире), `run/clear/setVisible`, настройка Skin effects, бейдж «+VFX». Ключи добавлены в **`SKIN_FX`** (всегда включено, как Grave/Galaxy/Whirlwind/Unicorn) и перекрывают старые v7-рецепты этих скинов.
3. **Без эффектов: Ripper (Tactical, он же Reaper), Chandelier, Rift, Legion.** Привязка вынесена из `SKIN_FX_V6` в `M.SKIN_FX_OFF`, а `forSkin` для них возвращает nil (даже при `V6_ENABLED = true` и тест-флаге `BA_VfxV7` в Studio). Рецепты `R.Ripper` и другие остались в коде для витрины v7. В моделях `Assets.KnifeSkins` у этих 4 скинов эмиттеров, Beam/Trail и атрибута `KnifeFxV5` нет (проверено), поэтому в моделях ничего менять не пришлось. Анимации `KnifeSkinAnim` не тронуты.
4. **`LoadoutConfig.SkinRarityV6`**: Ripper, Chandelier, Rift и Legion убраны из предложения с комментарием «без эффектов, решение Daniil 24.11». Редкости не менялись, `SkinRarityV6Apply = false`.
5. Остальные v6/v7 (Prism ×4, v7 FrostDemon/SugarRush/Boo) и `V6_ENABLED = false` не тронуты.
6. Копии до правки: `tools/vfx/integrate/_old_KnifeFxV5_pre_integrate.luau`, `_old_LoadoutConfig_pre_integrate.luau`.

## Как работает в игре (отличия от витрин)
- Зона = невидимая Part с Weld к Body, как `volume()` в v5. Частицы едут с ножом в руке, у чужих и в полёте. Зоны с одинаковой геометрией общие для слоёв.
- На витрине частица рождалась в случайной зоне через ручной Emit (по весу). В игре частота слоя делится между зонами пропорционально весу и идёт через обычный `Rate`. Статистически это то же самое, а своего Heartbeat не нужно.
- Витрины были в ×3 от игровых ножей. Позиции и размеры зон, а также размер, скорость, ускорение и ZOffset частиц умножаются на `s = Body.Size.Z / REFZ`, поэтому эффект выглядит так же относительно ножа. Общий множитель размера: `KnifeFxZones.SIZE_MUL = 1.0` (у v5 стоит 1.3: в Play эффекты v5 казались мелкими). Если в руке мелко, поднимать надо его.
- LOD (чужие ножи): частоты ×0.35, каждая вторая зона, как в исходных модулях. При setFull(false) у переднего ножа веера срабатывает общее для v5 Rate ×0.5.

## Бюджет (замер в Studio, Σ rate × жизнь)
| Скин | Full: Part / эмиттеров / живых частиц | Lite |
|---|---|---|
| Sugar Rush 4n | 9 / 45 / ~35 | 6 / 24 / ~12 |
| Frost Demon F1 | 46 / 103 / ~54 | 25 / 55 / ~19 |
| Boo B2 | 27 / 61 / ~44 | 19 / 36 / ~15 |
Частиц не больше 60, как на витринах. У F1 много мелких зон и эмиттеров (зоны сняты с меша). Если профайлер на телефоне покажет нагрузку, зоны можно слить.

## Проверка (одна короткая Play)
- Edit: `forSkin` → SugarRush_4n / FrostDemon_F1 / Boo_B2. Ripper, Chandelier, Rift, Legion → nil. Grave и Prism без изменений. Apply full и lite без ошибок.
- Play (Client): `KnifeFxBind.attach` на 5 клонах скинов перед камерой. Три Dragon получили эффект (45/103/61 включённых эмиттеров), Ripper и Rift получили nil. Зона едет вместе с ножом (смещение не меняется). После detach `live = 0`, утечек нет. **Ошибок KnifeFx/KnifeFxZones в консоли нет.** Скриншот: в лобби у Boo видны фиолетовые завитки, у Sugar Rush и Frost Demon блёстки мелкие.
- Нож в руке FP и матч не проверял (без долгих тестов; путь кода тот же, что у Grave и других v5).
- Чужие ошибки в консоли, не мои: `RankedClient:61 attempt to call a nil value`; `KnifeViewport:240 Parent property ... locked` (сеточные превью в магазине).

## Как проверить Daniil
1. Play → Loadout → Skins → Dragon: **Sugar Rush / Frost Demon / Boo**. Эффект в большом превью, бейдж «+VFX» на карточке.
2. Надеть и зайти в матч: эффект на ноже в руке, в полёте и у ботов (lite).
3. Tactical **Ripper**, RoyalStiletto **Chandelier**, Fang **Rift** и **Legion**: эффектов нет, анимации на месте.
4. Если в руке эффект мелкий или крупный, скажи, на сколько: поправлю `KnifeFxZones.SIZE_MUL`.
