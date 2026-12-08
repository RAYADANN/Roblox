# Import skins v2 — Kunai Galaxy, Fang Rift, Fang Legion (import-skins2, 21.11)

Studio: только «Blade Arena». Лок `import-skins2 13:57 мск`, снят. Place НЕ сохранялся (модели скинов есть только в открытом месте Studio — **lead: сохранить место**). Ничего не удалялось, Blender не трогал.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363; все Approved)
| Скин | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|
| Kunai Galaxy | 80173333953900 | 110452129527702 | 95109592769618 |
| Fang Rift | 97907101201856 | 95831050359990 | 115484545397077 |
| Fang Legion | 89224934899662 | 119754984523882 | 84241480646549 |
Текстуры залиты как Decal (T_*_COLOR.png), Image id получен через game:GetObjects. SurfaceAppearance из импорта отсоединены (parent = nil, не используются, как в v1).

## 2. Модели `ReplicatedStorage.Assets.KnifeSkins.<Нож>.<Скин>` (новая папка `Fang`)
- Структура как у Grave: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) > `Glow` (Neon), `Gem` (Neon, у Rift/Legion), `Outline` (18,14,38) + Attachment `Grip/Tip/TrailA/TrailB`. Подвижные части — прямые дети Body (имена без префиксов: Core, Moon, Ring, Shard, Cape + их _Outline/_Glow/_Gem). Атрибуты модели `Source`, `Rarity = "Rare+"`. Все части Anchored, без коллизий/запросов/теней, Massless.
- Цвета: Galaxy Glow/Core (255,74,216); Rift Glow (30,255,210), Gem (176,76,255); Legion Glow (255,42,60), Gem (255,194,30) (из палитр Blender/отчёта). У Galaxy отдельного Gem-меша нет.
- Масштаб по расстоянию Grip->Tip: s = (Grip->Tip базы) / (Tip скина, см). Galaxy 0,03951 (Tip 0,227 м, база Kunai 0,8968), Rift/Legion 0,04060 (база Fang 0,9995). Поворот как у Grave (R = Body.CFrame.Rotation), pivot = Grip в (0,0,0), PivotOffset Body = Grip.
- Attachment скопированы с базы (позиция относительно Grip как у базы, ориентация как у базы). Проверка: расстояние Grip->Tip = базе (0,8968 / 0,9995), мировые Grip/Tip/TrailA/TrailB совпадают с базой (dpos 0,00000).

## 3. Подвижные части (anim_parts.json -> атрибуты; оси Blender->Body: Y->Z, Z->Y, X->X)
| Скин | Деталь (+ _Outline/_Glow/_Gem) | Anim | Параметры |
|---|---|---|---|
| Galaxy | Core | **Pulse** (новый тип) | AnimSpeed 0,9 Гц, AnimAmp 0,18 (1,00..1,18) |
| Galaxy | Moon | Orbit | AnimAxis (0,0,1) (ось ножа), 100 град/с |
| Rift | Ring (+Gem, Glow, Outline) | Spin | AnimAxis (0,1,0) (нормаль клинка), 60 град/с |
| Rift | Shard (+Outline) | Float | AnimAxis (1,0,0), 0,9 Гц, AnimAmp **0,03** studs (по JSON было бы 0,005 — незаметно; поднял до дефолта кода) |
| Legion | Cape (+Outline) | Sway | AnimAxis (0,1,0), 0,9 Гц, +-7 град |
Дочерние Outline/Glow/Gem подвижной части несут тот же Anim (иначе остались бы на месте: BulkMoveTo двигает только детали с атрибутом).

## 4. Код
- `src/shared/combat/KnifeSkinAnim.luau`: **Pulse** (размер 1..1+AnimAmp вокруг pivot, учёт ScaleTo вьюмодели); Spin/Sway/Pulse теперь вращаются вокруг **pivot детали** (CFrame * PivotOffset), а не вокруг центра меша (нужно для Ring/Cape, у которых pivot != центр). Без PivotOffset поведение прежнее. Мелочь: в Studio модуль один раз остался пустым после записи файла (сбой синка), пересинхронизирован, сейчас 8948 байт = диск.
- `src/shared/config/LoadoutConfig.luau`: SkinModels — Kunai Galaxy (Legendary, 6 000 / 60), Fang Rift и Legion (Epic, 4 000 / 40); у Fang появилась вкладка SKINS с 3 карточками (Default, Rift, Legion). Помечено «ВРЕМЕННО» (редкости как в предложении отчёта 3d).

## 5. Проверка (3 коротких Play ~10 с, 0 ошибок скриптов)
Скин ставился атрибутами Player/Character KnifeId + KnifeSkin (как LoadoutServer.apply), вьюмодель пересобиралась сама.
- Вьюмодель: Galaxy, Rift, Legion — по 2 модели скина в камере (обе руки), TextureID скина.
- Анимация в вьюмодели (замер относительно Body): Core pulse размер +-0,0027; Moon orbit 161 град/~4 с; Ring spin 112 град за ~2 с (60/с), Float Shard 0,016; Cape sway до 12,8 град (амплитуда 7, размах 14) — всё двигается.
- Превью Loadout: `LoadoutConfig.Items.Skin` содержит Kunai@Galaxy, Fang@Rift, Fang@Legion; `KnifeModel.info/clone` отдаёт модель, animated = true (превью использует тот же clone). Сам экран Loadout не рендерил — **посмотреть глазами: B -> SKINS**.
- Консоль: только прежние «Failed to upload TexturePack» и «rbxassetid://203785492 Asset type does not match» — не скрипты.
- Скриншотов нет.

## 6. Замечания
1. Импорт Open Cloud зеркалит X (import x = -Blender x). Attachment скопированы с базы буквально, поэтому у Rift/Legion Tip-attachment смещён по Y на ~0,08 studs от реального кончика меша (база Fang так же: Tip x=+0,0345). Для следа/хитбокса несущественно.
2. Viewmodel масштабирует клинок (~0,3), Float Shard 0,03 тогда ~0,01 — малозаметно, при желании поднять AnimAmp.
3. Редкости/цены временные, ждут решения Daniil. Tactical/Stiletto/Hunter скины не трогал (решения нет).
