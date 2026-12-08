# Импорт скинов Dragon v2: Sugar Rush, Surprise, Toxic, Frost Demon, Boo (import-dragon2, 21.11)

Studio: только «Blade Arena». Лок `import-dragon2 20:42 мск`, снят. Place НЕ сохранялся (модели есть только в открытом месте Studio — **lead: сохранить место**). Ничего не удалялось, Blender не трогал. Процесс — как в `import_rainbow_crystal.md` / `import_ripper.md`.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, всё Approved)
| Скин | Файл | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|---|
| Sugar Rush | Dragon_Candy | 134326587495403 | 82427837418084 | 85596075902535 |
| Surprise | Dragon_Gift | 108642976951882 | 118553637122568 | 113602095911767 |
| Toxic | Dragon_Toxic | 113895932769006 | 118376691478032 | 80844147893326 |
| Frost Demon | Dragon_Frost | 93984511110047 | 98712979993453 | 98554987382006 |
| Boo | Dragon_Ghost | 94770037650465 | 70762856798404 | 83236993525771 |
Сырые импорты — `ServerStorage._dragon2_import` (не удалял; при сохранении папку можно убрать). SurfaceAppearance у клонов сняты, как в v1/v2.

## 2. Модели `ReplicatedStorage.Assets.KnifeSkins.Dragon.{SugarRush, Surprise, Toxic, FrostDemon, Boo}` (новая папка `Dragon` = KnifeId базы)
- Структура как у Ripper/Rainbow Crystal: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов (`Glow`, `Gem`, `Outline`, подвижные части и их `_Glow/_Gem/_Outline`) + Attachment `Grip/Tip/TrailA/TrailB`. Атрибуты модели `Source`, `Rarity = "Rare+"`. Все части Anchored, без коллизий/запросов/касаний/теней, Massless.
- Масштаб s = Grip→Tip базы Dragon (0,9338 studs) / Grip→Tip скина (см): Sugar Rush и Surprise 23,6 → **0,03957**; Frost 23,5 → 0,03974; Boo 23,4 → 0,03991; Toxic √(1,6²+23,4²)=23,45 → 0,03981 studs/см.
- Поворот = Body базы, Grip импорта (0,0,0) → Grip базы, PivotOffset Body = Grip, WorldPivot модели = базе (identity). Attachment скопированы с базы по мировым CFrame, Grip→Tip = 0,9338 у всех пяти.
- У Toxic острие тесака смещено от оси на 1,6 см (Blender x 0,016 → import x −1,6); Tip взят с базы (на оси), поэтому Tip-attachment ≈ 0,06 studs от угла тесака. На след/хитбокс не влияет.
- Зеркало X (Blender (x,y,z) → import (−x, z, y)) учтено при пересчёте pivot (Boo: ArmL/ArmR pivot x 0,018 → −1,8 см). Это отображение — поворот (det = +1), поэтому знаки вращений из anim_parts.json сохраняются.
- Neon (первые цвета палитр `tools/blender/ds2_lib.py`), Outline (18,14,38):

| Скин | Glow (+ *_Glow) | Gem (+ *_Gem) |
|---|---|---|
| Sugar Rush | #FF3FAE | #2CFFC8 |
| Surprise | #FFC21E | #FF2A3E |
| Toxic | #7CFF1E | #C24CFF |
| Frost Demon | #2ED8FF | #C83CFF |
| Boo | #A86CFF | #3CF2FF |
Подвижные части с ColorMap (Lolly, Lid, Badge, Bubbles, Iris, Eye, Shards, ArmL/R) — SmoothPlastic + TextureID скина.

## 3. Подвижные части (оси Blender→Body: X→X (зеркально), Y→Z, Z→Y; метры → studs: ×100·s; у детей тот же Anim и pivot)
| Скин | Деталь (+ дети) | Anim | Параметры |
|---|---|---|---|
| Sugar Rush | Lolly (+Gem, Glow, Outline) | Spin | AnimAxis (0,1,0), 45°/с, pivot (0; 7 см) |
| Surprise | Lid (+Outline) | Float | AnimAxis (0,0,1), 0,9 Гц, AnimAmp 0,00594 (=1,5 мм). Покой крышки сдвинут на +1,5 мм вдоль клинка → ход 0..+3 мм, как в JSON |
| Toxic | Badge (+Glow, Outline) | Spin | AnimAxis (0,1,0), 50°/с, pivot (0; 6,4 см) |
| Toxic | Bubbles | **Scroll** (пила) | AnimAxis (1,0,0) (= Blender −X, «вверх по экрану»), AnimAmp 0,01194 (3 мм), AnimSpeed 0,01672 (= 3 мм × 1,4 Гц) |
| Toxic | Iris (+Glow) | Float | AnimAxis (0,0,1), 0,5 Гц, AnimAmp 0,00876 (2,2 мм) |
| Frost Demon | Eye (+Gem) | Pulse | 0,7 Гц, AnimAmp 0,1 (1→1,10), pivot (0; 6 см) |
| Frost Demon | Shards (+Glow, Outline) | Float | AnimAxis (0,0,1), 0,8 Гц, AnimAmp 0,00715 (1,8 мм) |
| Boo | ArmL (+Outline) | Sway | AnimAxis (0,1,0), 1,1 Гц, ±12°, pivot плеча (−1,8; 3,8 см) |
| Boo | ArmR (+Outline) | Sway | то же, pivot (−1,8; 7,8 см), **AnimPhase 0,5** (противофаза) |
- Новый тип в KnifeSkinAnim **не понадобился**: пила для пузырьков = существующий Scroll (антистроб: 0,0167·k/60 ≪ Amp/2).
- Не сделано (нет в KnifeSkinAnim): моргание глаза Frost (scale Y → 0,1 раз в ~4 с) и синхронная яркость Neon; «случайные паузы» зрачка Toxic; все «×3/×4 в полёте» (ThrowMul в коде нет, см. import_ripper.md). Если нужно — задача кодеру.
- Амплитуды Float взяты из JSON как есть (1,5–2,2 мм). Во вьюмодели (k≈0,3) это ~0,002–0,003 studs — движение крышки/осколков/зрачка почти не заметно. Предложение: поднять AnimAmp до ~0,02–0,03 (как Rift Shard) — решение Daniil/lead.

## 4. Конфиги (синк в Studio проверен: длина Source = байты на диске, 10235 / 24465)
- `src/shared/config/LoadoutConfig.luau`: новый блок `SkinModels.Dragon` — SugarRush, Surprise, Toxic, FrostDemon, Boo, все **Epic (4 000 / 40)**, помечено «ВРЕМЕННО». (3d предлагал Sugar Rush и Surprise — Legendary.)
- `src/shared/config/CameraConfig.luau` → `Viewmodel.KnifeVisual.Area` (методика `tools/viewmodel/knife_visual_mass.luau`, сетка 0,015; база Dragon 0,182 — совпадает с конфигом): `Dragon@SugarRush 0.195`, `Surprise 0.186`, `Toxic 0.208`, `FrostDemon 0.177`, `Boo 0.156`. GripSink — default.
- `KnifeSkinAnim.luau` не менялся.

## 5. Проверка
- **Play (1 раз).** Скин выставлен атрибутами Player/Character KnifeId=Dragon, KnifeSkin=Toxic. Вьюмодель: 2 модели `Toxic` в `Camera.Viewmodel`, TextureID = 80844147893326. Ошибок скриптов нет. В логе сервера только прежние «Failed to upload TexturePack» (×13) и DataStore «StudioAccessToApisNotAllowed». Клиентский лог чист.
- **Play длился дольше 20 с (~1,5–2 мин)** — нарушение лимита. `screen_capture` и следующий вызов зависли на 80 с (Studio не отвечал, MCP на ~30 с отключался). Play остановил сразу после восстановления. Чужой Play не прерывал — Studio был в Edit.
- В Play анимация не двигалась: окно Studio не в фокусе, RenderStepped не идёт (та же проблема в animator_v1 / skins_system_v1). Поэтому анимацию проверил в Edit: клон KnifeSkinAnim, все 5 моделей во временной WorldModel, два ручных `step()` с интервалом ~0,38 с. Зарегистрировано треков: Sugar Rush 4, Surprise 2, Toxic 6, Frost 5, Boo 4. Lolly 17° (=45°/с), Badge 18,8° (=50°/с) — центр не смещается. Руки Boo 12,9°. Eye Pulse: размер меняется. Lid/Shards/Iris/Bubbles сдвигаются вдоль своих осей. Временные объекты убраны.
- **FP-кадров `docs/reports/img/dragon2_fp*.jpg` нет**: screen_capture не ответил, повторять не стал, чтобы снова не подвесить Studio. Нужно посмотреть глазами: 1 Play, B → SKINS → Dragon.

## 6. Замечания
1. Редкость и цена (Epic) временные, ждут решения Daniil.
2. Место не сохранено — **нужно сохранить place**.
3. Пальцы FP у рогов Frost (размах ~0,51 studs в масштабе шаблона) и у банта Sugar Rush не проверены глазами (нет кадра). Это риск из отчёта 3d.
4. Моя ошибка: случайно создал пустой файл `docs/reports/.tmp_none`. Удалить не могу (запрет удаления) — пусть его уберёт lead или Daniil.
