# Эффекты на ножах KnifeFxV5 включены в игре (vfx-enable, 21.11)

Daniil одобрил ревизию 2 (Grave, Galaxy, Whirlwind, Unicorn). `KnifeFxV5.ENABLED = true`.
Studio: только «Blade Arena», лок `vfx-enable 19:26 мск`, отпущен. Place не сохранялся, ничего не удалено.
`CombatConfig.DefaultKnifeFx`, старый `Assets.KnifeFx` и витрина `VFX_Showcase` не тронуты.

## Как работает
Новый модуль `src/shared/vfx/KnifeFxBind.luau` — единая точка привязки.
- Вариант эффекта берётся **только по надетому скину**: `KnifeFxV5.forSkin(нож, скин, шаблон скина)`. Атрибут `KnifeFxV5` на модели скина перекрывает `SKIN_FX`. Если модели скина нет (показан базовый нож), эффекта нет.
- `attach(model, knifeId, skinId, lite)` → ручка. Она сама запускает `KnifeFxV5.run`, держит его соединение и считает `live`.
- `setVisible(h, on)` включает и выключает эмиттеры, Beam и Trail. Пока ручка скрыта, таймлайн стоит (атрибут `Hidden`).
- `setFull(h, on)` переключает полный эффект и lite **без пересоздания**: слои `Full` гаснут, `Rate` ×0.5, как в `apply(lite)`. Без пересоздания частицы не «прыгают» при смене переднего ножа.
- `detach(h)` отключает Heartbeat-таймлайн и снимает эффект. Вызывается перед уничтожением модели.

| Где | Режим | Файл |
|---|---|---|
| Свой нож во вьюмодели, обычная поза (обе руки) | полный | `ViewmodelKnives.luau` (`makeHand`); копии веера Fan (тестовые позы A–F) — lite |
| G3 Blade Storm, столбики | полный только у видимого ножа, **ближайшего к центру экрана** в каждом столбике (наименьший \|X\| места с учётом `Jitter`); остальные lite. Пересчитывается каждый кадр, после броска и на сборке | `ViewmodelFloat.luau` (`columnGroup`; в дуговых G1/G2 — передний нож) |
| Нож в 3-м лице (игроки и боты) | lite | `HeldKnives.luau` |
| Летящий нож | lite, виден только в полёте. Включается вместе со следом в `KnifePool.setTrail`: launch → stick/release. В стене и в пуле эффект скрыт | `KnifePool.luau` (ключ пула `Kunai@Grave`) |

Как снимается эффект:
- **Смена скина или позы (V)** → пересборка рук. `Viewmodel.destroyRig` теперь вызывает новый `ViewmodelKnives.destroy`, а тот вызывает detach у всех ручек, включая парящие ножи.
- **Смерть** — ножи скрыты через `update(0,0)`, эффект выключен.
- **Респавн** — `buildRig` → `destroyRig` → detach.
- **3-е лицо** — `HeldKnives.clear` (rebuild/remove) делает detach.
- **Пул** — ручка живёт вместе с моделью пула (пул ограничен). Таймлайн скрытой ручки стоит.

## Проверка (1 Play)
Качество графики 21. Боты убраны под карту, у игрока ForceField (только в сессии). Скин переключался атрибутом `KnifeSkin`, поза — клавишей V.
- Кадры FP: `img/fxon_grave_default.jpg`, `img/fxon_galaxy_default.jpg`, `img/fxon_galaxy_g3.jpg`, `img/fxon_grave_g3.jpg`.
  Galaxy в обычной позе снят сразу после пересборки, поэтому частиц на кадре мало: дымка ещё не набралась.
- Эмиттеров FxV5 в мире (из них во вьюмодели):
  - G3 Grave: 89 (48);
  - после 4 смен скина: 89 (48);
  - после 3 смен позы (обычная): 53 (12);
  - снова G3: 89 (48).

  **Число эмиттеров не растёт.**
- G3 после 2 бросков: у каждого столбика один нож полный (Rate 51, 6 эмиттеров), видимые остальные — lite (Rate 25, 5 эмиттеров), брошенные скрыты (0 включённых).
- Летящий нож: во время полёта включено 5 эмиттеров (lite Grave), после втыкания 0.
- Лог: **0 ошибок игрового кода**. Остались старые сообщения (TexturePack «Referenced Asset 3», ContentId 203785492, DataStore). Ошибки `AssistantCommand:8` — от моего отладочного счётчика, не от игры.
- Play шёл дольше 20 с по стене часов из-за задержек инструментов. Сама проверка — около 10 действий.

## Честно: слабые места и риски
1. Свой бросок в обычной позе: эффект lite на летящем ноже проверен счётчиком, но кадра в полёте нет.
2. Whirlwind и Unicorn в игре глазами не смотрел: в задаче требовались кадры только Grave и Galaxy. Привязка та же, по таблице.
3. G3: все 8 ножей построены полными (часть приглушена). Это 8 таймлайнов Heartbeat и ~48 эмиттеров во вьюмодели. Активных частиц по бюджету (1 полный + 3 lite на столбик), но FPS не замерялся.
4. Предупреждение VFX остаётся: на низком качестве графики Roblox прореживает частицы, эффект будет беднее.
5. Чужие скины для 3-го лица берутся из атрибута `KnifeSkin` на модели персонажа (как уже делал `HeldKnives`).
6. `tools/vfx/knife_fx_v5/KnifeFxV5.luau` (копия VFX) не менялся. Там `ENABLED = false`, в `src/` — `true`.

## Контракты
- Новый API для кода: `ReplicatedStorage.shared.vfx.KnifeFxBind` (attach / setVisible / setFull / detach). Новые места, где появляется нож, подключать только через него и обязательно вызывать detach.
- `ViewmodelKnives.destroy(knives)` — новый метод, его вызывает `Viewmodel.destroyRig`.
- Отключить эффекты целиком: `KnifeFxV5.ENABLED = false`, тогда `attach` возвращает nil.

## Файлы
`src/shared/vfx/KnifeFxBind.luau` (новый), `src/shared/vfx/KnifeFxV5.luau` (ENABLED), `src/client/viewmodel/ViewmodelKnives.luau`,
`src/client/viewmodel/ViewmodelFloat.luau`, `src/client/viewmodel/Viewmodel.luau`, `src/client/thirdperson/HeldKnives.luau`, `src/client/combat/KnifePool.luau`.
