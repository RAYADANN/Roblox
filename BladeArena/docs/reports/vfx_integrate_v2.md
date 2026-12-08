# VFX: интеграция Mythic-эффектов групп B и C (vfx-integrate2, 25.11.2026)

Лок `vfx-integrate2` 13:40–13:43 мск (до этого ждал лок vfx-mythicB2). Place не сохранялся, файлы не удалялись, стенды VFX_Showcase не тронуты.

## Что включено (решение Daniil 25.11)
| Скин (реальный путь) | Вариант | Ключ KnifeFxV5 |
|---|---|---|
| Fang.SweetTeddy | T1 «Удар сердца» | SweetTeddy_T1 |
| Dragon.Toxic | X2 «Кислотные капли» | Toxic_X2 |
| Dragon.Sakura | S2 «Вихрь сакуры» | Sakura_S2 |
| Dragon.JingleBells | J2 «Волна звона» | JingleBells_J2 |
| Hunter.Vampire | V2 «Кровавый вихрь» | Vampire_V2 |
| Hunter.Antler | A2 «Дух леса» | Antler_A2 |
| Fang.SpiderQueen | S2 «Королева на нити» | SpiderQueen_S2 |
Не включены (переделываются): Honeyhunter, Gargoyle, Oni, Void, Mummy, Christmas Tree. `forSkin` для них отдаёт nil.

## Код
- `src/shared/vfx/MythicCFx.luau`, `MythicBFx.luau`: игровые копии модулей из `tools/vfx/mythic_c|b`. Витринные исходники не тронуты.
  - C: частицы масштабируются по `st.sm = k × sizeMul`. На витрине k = 1, там всё по-прежнему. В игре без этого сердечки, кольца и капли были бы ×3.
  - C X2: «низ» капли считается по **мировой гравитации** (`lowEdge`). Мировое «вниз» проецируется на сечение клинка, капля набухает на нижней кромке при любом наклоне ножа и дальше падает по −Y мира.
  - B: `opts.sizeMul`.
- `src/shared/vfx/KnifeFxMythic.luau` (новый): таблица вариантов, build/run/destroy, телеметрия, `SIZE_MUL = 1.0`, `MAX_PARTICLES = 60` (при превышении warn).
- `KnifeFxV5.luau`: 7 ключей в `SKIN_FX`. `apply/run/clear` отдают Mythic-варианты в KnifeFxMythic (папка `Body.FxV5` с атрибутом `Mythic`). Поэтому KnifeFxBind работает везде одинаково: нож в руке FP (full), чужие ножи и веер (lite), летящий нож (пул, lite), превью Loadout/кейсов/лобби, настройка Skin effects, бейдж «+VFX» (VfxBadge → variantFor).
- **Скрытие = разборка.** Пока нож скрыт (`Hidden`: пул, бросок, Skin effects Off/Mine), эффект разобран: 0 деталей, цвета Neon и бубенцы возвращены. При показе собирается заново. `Full = false` (передний нож веера) → пересборка в lite.
- `KnifeFxBind.luau`: в `refresh` добавлен атрибут `Full` на FxV5, новая функция `M.burst(h)` (только для Mythic).
- **Бросок:** `KnifePool.setTrail(item, true)` (старт полёта) → `KnifeFxBind.burst`. У Vampire стая разлетается от летящего ножа, у Spider Queen паучки прячутся. Нож в руке после броска (скрыт → показан) собирает стаю из-под гарды. Для этого хватило простого хука, отдельного события не понадобилось.
- **Бубенцы J2.** Выяснилось, что сварок в моделях нет: в игре все детали Anchored, а BellUp/BellDown (+_Outline) каждый кадр двигает **KnifeSkinAnim (Anim = Sway)**, поэтому J2 перебивался бы. Решение только для этого скина и только в рантайме: `KnifeSkinAnim.Hold[part] = true`. Это новая таблица, в `step` такие детали пропускаются. На время эффекта бубенцы ставятся в позу покоя из шаблона и качаются J2. При снятии эффекта поза возвращается, Hold очищается, Sway работает как раньше. Motor6D не нужен.
- **Цвета Neon** (T1, X2, J2): при снятии, скрытии и detach возвращаются (проверено: Glow.Color совпадает с исходным).
- `LoadoutConfig.luau`: 13 скинов → `rarity = "Mythic"` с комментарием «Mythic — решение Daniil 24.11, цена временно P.Mythic (было …)». Цена берётся из P.Mythic (12 000 / 120) автоматически. Скины: Oni, Void (Kunai), SpiderQueen, SweetTeddy (Fang), Mummy (Tactical), Gargoyle (RoyalStiletto), Toxic, Sakura, JingleBells (Dragon), ChristmasTree (Tanto, было Legendary), Antler, Honeyhunter, Vampire (Hunter).
- Копии до правки: `tools/vfx/integrate2/_old_*_pre_integrate2.luau` (KnifeFxV5, KnifeFxBind, KnifePool, KnifeSkinAnim, LoadoutConfig).

## Телеметрия нагрузки на нож (замер в Play; атрибуты `FxParts/FxEmitters/FxBeams/FxTrails/FxSprites/FxLights/FxParticles` на Body.FxV5, лог `[KnifeFx] Mythic …` один раз на вариант)
| Вариант | Full: части / эмиттеры / Beam / Trail / спрайты / свет / частиц | Lite |
|---|---|---|
| SweetTeddy_T1 | 38 / 37 / 0 / 0 / 0 / 1 / ~6 (+выбросы на ударе, ≈20 по отчёту C) | 20 / 19 / … / ~2 |
| Toxic_X2 | 35 / 31 / 0 / 3 / 0 / 1 / ~17.5 (+3 капли-Part) | 19 / 17 / 1 Trail / ~6 |
| Sakura_S2 | 8 / 7 / 0 / 3 / 0 / 0 / ~8 (+выброс лепестков с траектории, ≈32) | 8 / 7 / 1 Trail / ~3 |
| JingleBells_J2 | 33 / 32 / 0 / 0 / 0 / 1 / ~5 (+кольца/ноты на «дзынь», ≈23) | 21 / 20 / ~2 |
| Vampire_V2 | 16 / 15 / 0 / 9 / 11 / 1 / ~6.6 | 9 / 8 / 0 / 0 / 7 / 0 / ~2.3 |
| Antler_A2 | 27 / 26 / 0 / 8 / 8 / 1 / ~29 | 20 / 19 / 0 / 0 / 4 / 0 / ~10 |
| SpiderQueen_S2 | 27 / 26 / 19 / 0 / 3 / 0 / ~9.6 | 15 / 14 / 7 / 0 / 2 / 0 / ~3.4 |
`FxParticles` = Σ rate × жизнь (непрерывная эмиссия). Выбросы по событиям туда не входят, с ними по замерам авторов ≤32. Лимит 60 соблюдён везде.
Нагрузка по CPU: у C-эффектов step каждый кадр пересчитывает CFrame 8–38 зон (у B только когда нож сдвинулся). Для 1 ножа в руке и lite у чужих это нормально. Если профайлер на телефоне покажет пики, первым кандидатом будет Sweet Teddy и Jingle Bells (много мелких зон): их можно слить.

## Проверка
- Edit: `forSkin` → 7 нужных вариантов; Honeyhunter, Gargoyle, Oni → nil; Sugar Rush без изменений. apply full и lite + run + clear у всех 7 без ошибок, после clear FxV5 и папок Mythic нет, цвет Glow вернулся, бубенцы на месте.
- Play (одна короткая), Client: `KnifeFxBind.attach` на 8 клонах (KnifeModel.clone) перед камерой. Все 7 получили эффект (Honeyhunter nil). Зоны едут за ножом при PivotTo. Бубенцы J2 в Hold и качаются. Vampire: hide → разобран, show + burst → собран, Fire обработан. После detach `live = 0`, Hold снят. На сервере выставил себе Dragon@JingleBells: вьюмодель создала `JingleBells_J2` (в лобби скрыт, как и положено). **Ошибок KnifeFx/Mythic в консоли нет**, только чужие предупреждения (TexturePack, ContentId 203785492, DataStore в Studio). Скриншот из Play сделан: эффекты видны на всех 7 ножах.
- Не проверял (без долгих тестов): нож в руке в матче, полёт и бросок вживую, превью Loadout/кейсов глазами. Путь кода тот же, что у Sugar Rush и Frost Demon.

## Как проверить Daniil
1. Loadout → Skins: Fang **Sweet Teddy / Spider Queen**, Dragon **Toxic / Sakura / Jingle Bells**, Hunter **Vampire / Antler**. Эффект в превью, бейдж «+VFX», редкость Mythic (цена 12 000 / 120).
2. Матч: эффект на ноже в руке. Toxic: капли падают с нижней кромки при любом наклоне. Jingle Bells: бубенцы качаются. Vampire: при броске стая слетает с летящего ножа, на новом ноже в руке собирается.
3. Если в руке мелко или крупно, скажи, на сколько: поправлю `KnifeFxMythic.SIZE_MUL`.
