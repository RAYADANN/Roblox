# VFX Showcase — выставка эффектов (vfx-showcase, 09.11)

**Где:** `workspace.VfxShowcase` (Folder, `DevOnly=true`). Площадка на плоской равнине западнее лобби: центр **(-320, 0, -170)**, плита 104×62 studs, свободна от построек (лобби занимает x от -128 до 128). Вид с трассы/лобби: идти на запад ~190 studs от спавна по оси X.
**Состав:** 14 постаментов со студами (шаг 14 studs), над каждым табличка «Группа / Имя + что это и где в игре».
Ряд 1 (z -184): Rider: Spray, Carve, Wobble, BoostStream, Groove, BoostTrail. Ряд 2 (z -170): OneShot: Boost, Land, Crash, BoneBreak, Pickup, Record. Ряд 3 (z -156): Camera: SnowBox, LobbySparkle (боксы уменьшены до 12 studs для показа).
Постоянные эффекты (Rider, Camera) включены на максимуме (Rate = MaxRate). Разовые (OneShot) повторяются через Emit каждые 2 с. Trail (Groove, BoostTrail) едут туда-сюда между двумя Attachment.

## Как править
Внутри постамента-модели: `<Имя>.Mount` → Attachment → ParticleEmitter (или Trail). Правишь свойства (Color, Size, Lifetime, Rate, Texture, Speed…) и атрибуты `Emit`, `Delay` (разовые). Атрибут модели `Template` = имя шаблона, `Group` = папка в Assets.Vfx.
- У постоянных эмиттеров правь **Rate** (при синхронизации он станет `MaxRate` шаблона). Атрибут `MaxRate` в showcase не трогай.
- Позиция/поворот Attachment и размер боксов Camera не переносятся (игра задаёт их сама).
- Анимацию (повтор разовых, движение Trail) в Edit-режиме запускает Command Bar: `loadstring(workspace.VfxShowcase.Driver.Source)()` (сейчас уже запущен; живёт до часа или до удаления папки; повторный запуск заменяет старый). В Play работает Script `Driver` сам, только в Studio.

## Как применить (showcase → игра)
Command Bar, одна строка: `require(workspace.VfxShowcase.Sync)()`
(или целиком `tools/vfx_sync.luau` в execute_luau). Скрипт заменяет шаблоны в `ReplicatedStorage.Assets.Vfx` клонами из showcase (14 штук), перед этим делает бэкап всего `Assets.Vfx` в `ServerStorage._Snapshots/vfx_<время UTC>/Vfx` (откат: вернуть оттуда папку). Проверено: круговой прогон без правок даёт 0 отличий от старых шаблонов; правка Rate → MaxRate и возврат работают. После синхронизации Ctrl+S, иначе шаблоны живут только в открытом place.
Игра подхватывает новые шаблоны при следующем запуске клиента (пулы one-shot строятся при Prewarm).

## Важно
- Showcase **не влияет на игру до синхронизации**: клиентский код читает только `ReplicatedStorage.Assets.Vfx`. Вне Studio Driver не работает (`IsStudio`).
- Перед публикацией удалить `workspace.VfxShowcase` (всё помечено `DevOnly=true`).
- Place не сохранялся; при проверке два раза запускал Sync (в т.ч. одна тестовая правка Rate 34→50→34), шаблоны сейчас идентичны исходным.
- Файлы: `tools/build_vfx_showcase.luau` (пересборка, сохраняет Driver/Sync), `tools/vfx_sync.luau`, `tools/vfx_showcase_driver.luau`. В Studio: `VfxShowcase.Sync` (ModuleScript), `VfxShowcase.Driver` (Script).
