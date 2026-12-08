# VFX: интеграция Christmas Tree T2 «Зажжение ёлки» (vfx-integrate3, 26.11.2026)

Лок `vfx-integrate3` 12:43–12:44 мск (до этого ждал лок vfx-idle). Studio «Blade Arena» сменил id: теперь 50b0e3bb-…
Place не сохранялся, файлы не удалялись, стенды не тронуты, Snowboard не тронут.

## Что включено (решение Daniil 26.11)
| Скин | Вариант | Ключ KnifeFxV5 |
|---|---|---|
| Tanto.ChristmasTree | T2 «Зажжение ёлки» | ChristmasTree_T2 |

Остальные варианты A v3 (O1/O2, V1/V2, M1/M2, T1) в игру не попали. Oni, Void, Mummy: `forSkin` → nil (проверено).

## Код
- **`src/shared/vfx/MythicA3Fx.luau` (новый)** — игровая копия модуля стенда, в ней **только T2**: общие хелперы, зоны Tree, snow, starSprite, рецепт T2 1:1.
  - Исходник `tools/vfx/mythic_a_v3/MythicA3Fx.luau` не тронут.
  - Масштаб: позиции и скорости × `k = Body.Size.Z / REFZ`, как на стенде. В игре k ≈ 0,33, потому что стенд был ×3.
  - Размеры частиц и спрайтов × `st.sm = k × sizeMul` (общий `KnifeFxMythic.SIZE_MUL`).
  - Салют и снег падают по мировой −Y.
  - Добавлен `budget(st)`: непрерывные частицы плюс выбросы цикла, для телеметрии.
- **LOD (lite)**: огоньков на гирляндах вдвое меньше (10 из 20), PointLight нет, частоты ×0,35, выбросы ×0,4.
- **`KnifeFxMythic.luau`**: вариант `ChristmasTree_T2` (mod = MythicA3Fx) и новое поле `holdColor`.
  - GarlandA/B в модели мигают через KnifeSkinAnim (Anim = Blink), а он каждый кадр красит Color. Поэтому на время эффекта эти детали стоят в `KnifeSkinAnim.Hold` (поза не меняется), а исходный цвет берётся из шаблона.
  - При снятии эффекта цвета возвращаются, Hold снимается, мигание снова работает.
  - Звезда и Core (Anim = Spin) продолжают вращаться: их T2 только подкрашивает.
- **`KnifeFxV5.luau`**: `["Tanto@ChristmasTree"] = "ChristmasTree_T2"` в SKIN_FX. Отсюда автоматически работают нож в руке (full), чужие ножи (lite), полёт (пул), превью Loadout и кейсов, бейдж «+VFX», настройка Skin effects и разборка при скрытии.
- Копии до правок: `tools/vfx/integrate3/_old_KnifeFxMythic_pre_integrate3.luau`, `_old_KnifeFxV5_pre_integrate3.luau`.

## Телеметрия
| | части | эмиттеры | свет | спрайты | частиц (оценка) |
|---|---|---|---|---|---|
| full | 27 | 24 | 1 | 1 | ~29.6 |
| lite | 16 | 14 | 0 | 1 | ~12.2 |
Лимит 60 соблюдён.

## Проверка
- **Edit:** apply full и lite → run → clear. Цвета Neon меняются, после clear возвращаются к исходным (GarlandA/B, Star_Glow, Gem), FxV5 убран.
- **Play (одна короткая), Client:**
  - `KnifeFxBind.variantFor(Tanto, ChristmasTree)` = ChristmasTree_T2, значит бейдж будет.
  - attach на клоне перед камерой: эффект собран, GarlandA в Hold, Star_Glow не в Hold (крутится).
  - detach: Hold снят, FxV5 нет.
  - Ошибок нет, только старые чужие предупреждения (TexturePack, ContentId 203785492, DataStore).
- **Не проверял:** нож в руке в матче, бросок и полёт вживую, превью глазами. Путь кода тот же, что у остальных Mythic.

## Как проверить Daniil
Loadout → Tanto → Christmas Tree: эффект в превью, бейдж «+VFX». В матче — в руке. Если мелко или крупно, скажи, на сколько: поправлю `KnifeFxMythic.SIZE_MUL` (общий для всех Mythic) или сделаю отдельный множитель для ёлки.
