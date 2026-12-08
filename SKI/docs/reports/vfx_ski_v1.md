# vfx — SKI v1 «ощущение езды» (16.11)

## Что было
`ReplicatedStorage.Assets.Vfx` в новом place пуст → все эффекты молча выключены (Ambient печатал «Camera missing»).

## Сделано
**Шаблоны собраны в Studio через MCP** — `Assets.Vfx` (123 инстанса: 75 ParticleEmitter, 2 Trail). Скрипт сборки (для пересборки, запускать целиком в execute_luau, Edit): `tools/studio/build_vfx_ski.luau`. Текстуры — только существующие ассеты Creator Store (те же проверенные ID, что в Snowboard) + встроенная `sparkles_main.dds`. Ничего не загружалось.

Облик новый — «золотой час» (Riders Republic): пыль кремово-персиковая на свету → холодная лавандовая в тени, в пыли золотые блики-«алмазная пыль» (подпись SKI), boost янтарный, CRACK коралловый, Uber розово-золотой, лента трюков по уровням: персик→золото→янтарь→коралл (атрибуты `Rider.Trick*`).

| Шаблон | Что |
|---|---|
| Rider.Spray / Carve / Brake | пыль из-под **каждой** лыжи (Powder+Grains+Dust-блики), карв-веер наружу поворота, тормозной веер |
| Rider.Wobble / BoostStream / Groove / BoostTrail | дрожь, поток буста (искры+штрихи+угольки), 2 бороздки, лента буста |
| OneShot.Land / LandClean / LandSloppy / Pop | приземление (чистое — золотое кольцо+блики; грязное — лавандовые комья без бликов), отрыв с кикера |
| OneShot.Boost / Crash / BoneBreak / Pickup / Record / PolePlant | бустер, крах в снег, CRACK (вспышка+кольцо+радиальные трещины+осколки), подбор, рекорд, укол палкой |
| OneShot.SpinRing / Grab / Uber / ComboBank | кольца вращения, грэб, Uber, комбо засчитано (раньше строились кодом — теперь шаблоны) |
| Camera | SnowBox (тёплые снежинки+пылинки), LobbySparkle, **Wind** (3D-штрихи ветра у краёв экрана), линии скорости: атрибуты LinesFrom 115 / LinesFull 215 / LinesAlpha 0.55 / LinesColor; ветер WindFrom 110 / WindFull 210 |

**Код (только Fx*/Vfx):**
- `src/shared/Fx.luau`: лыжный риг `skiRigFor` — если у персонажа есть `character.Skis` (SkiL/SkiR), эффекты крепятся к лыжам: Spray у `TrailPoint`, Carve/Brake под `Boot`, бороздка под хвостом каждой лыжи, ленты трюков с хвостов обеих лыж; центр (Wobble, буст, грайнд, косметика) — на HRP. Иначе — старый риг на доске (чужие игроки). `SnowSpray` для лыж: темп+размер по скорости, внутренняя лыжа поворота даёт меньше, карв наружу поворота. Новые `Fx.BrakeSpray(rider, speed)` (сам гаснет через 0.25 с) и `Fx.PolePlant(rider, side?)` (side "L"/"R"/nil = обе палки, по `TipEnd`). `derived()` теперь берёт `OneShot.<имя>` из Studio раньше кодовой заготовки; `Fx.Pop` — свой шаблон `Pop`; цвета ленты трюков — из атрибутов шаблона.
- `src/client/Vfx/Ambient.client.luau`: пороги/тон линий скорости из атрибутов Camera; 3D-ветер `Camera.Wind` (слэбы слева/справа/сверху, центр чистый); занос по `Skid` на лыжах → `Fx.BrakeSpray` (10 Гц).

## Выставка
`workspace.VfxShowcase` (−400, 200, 400): ряд 1 — манекен с лыжами (настоящий код рига, 190 st/s, кант), тормоз, boost+wobble, слэб ветра; ряд 2 — Pop, Land, LandClean, LandSloppy, Boost, PolePlant; ряд 3 — SpinRing, Grab, Uber, ComboBank, Crash, BoneBreak. Таблички на каждом стенде. Кадры (Edit): `docs/reports/shots/vfx_ski_v1_1.jpg` (пыль с двух лыж + тормоз), `_2` (приземления/Pop), `_3` (крах).

## Проверка
Play 15 с (TutorialDevAuto + DevPlayStart="1:Center"): скорость до 184 st/s, на лыжах 18 объектов рига, до 6 эмиттеров пыли одновременно, 3 трейла, пул one-shot в Terrain 42 вложения, FxAmbient+Wind созданы, линии скорости видны, `[Vfx] ready v5 hooks 13/13`. Консоль: ошибок от Vfx/Fx нет (есть чужие: анимация 507766388 SslConnectFail, 203785492 «type mismatch», DataStore в Studio). Dev-атрибуты сброшены, Terrain без остатков.

## Важно
- **Place не сохранён** (по брифу). Assets.Vfx и VfxShowcase живут до закрытия Studio — Daniil/lead: сохранить place, иначе эффекты снова пропадут (пересборка: `tools/studio/build_vfx_ski.luau`).
- Не проверено вживую: тормоз/PolePlant/трюки/крах в Play (клавиши MCP не доходят) — Daniil, проверь: C (тормоз), толчок палками на старте, прыжок с кикера, крах.
- Косметика (Cosmetic.*) не трогалась — строится кодом FxCosmetic, как раньше.
- Тёплый тон на светлом снегу пока сдержанный; если мало «золота» — поднять Dust/Glints (MaxRate, размер) в Rider.

## Для Daniil — что решить
1. Облик (кадры 1–3 / выставка F7 или прилететь к −400,200,400): оставляем или правим.
2. Сила ветра/линий скорости: с 115 и полные на 215 st/s — норм?
