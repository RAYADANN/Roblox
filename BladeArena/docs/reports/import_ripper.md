# Импорт masterpiece-скина: Tactical «Ripper» (import-ripper, 21.11)

Studio: только «Blade Arena». Лок `import-ripper 15:21 мск`, снят (ждал ~15 мин, пока лок держал vfx-v5). Place НЕ сохранялся (модель есть только в открытом месте Studio — **lead: сохранить место**). Ничего не удалялось, Blender не трогал. Процесс — как в `import_chandelier.md` / `import_skins_v2.md`.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, обе Approved)
| Скин | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|
| Tactical Ripper | 126186312773118 | 125865358085241 | 97331583814951 |
SurfaceAppearance из импорта отсоединены (как в v1/v2).

## 2. Модель `ReplicatedStorage.Assets.KnifeSkins.Tactical.Ripper` (новая папка `Tactical`)
- Структура как у Whirlwind/Chandelier: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов: `Glow`, `Gem`, `Outline`, `Chain`, `Chain_Glow`, `ChainB`, `ChainB_Glow`, `Drive`, `Drive_Gem`, `Drive_Glow`, `Nose`, `Nose_Gem` + Attachment `Grip/Tip/TrailA/TrailB`. Атрибуты `Source`, `Rarity = "Rare+"`. Все части Anchored, без коллизий/запросов/касаний/теней, Massless.
- Масштаб s = 0,8522 (Grip→Tip базы Tactical) / 27,25 см (Tip скина) = **0,03127 studs/см**. Поворот = Body базы, Grip импорта → Grip базы, PivotOffset Body = Grip, WorldPivot модели = базе.
- Attachment скопированы с базы (мировые CFrame), Grip→Tip = 0,8522 = база. У базы Tactical Tip смещён по x на 0,0073 studs от оси (у меша Ripper Tip на оси) — на след/хитбокс не влияет.
- Зеркало X учтено: import x = −Blender x (меш Chain при Blender x −1,22 см стоит на +1,22). Pivot подвижных частей пересчитаны с учётом зеркала.
- Neon (палитра `mpr_ripper.py`): Glow + Chain_Glow/ChainB_Glow/Drive_Glow **#FF6A10** (riphot), Gem + Drive_Gem/Nose_Gem **#FFD040** (ripcore). Outline (18,14,38).

## 3. Подвижные части (оси Blender→Body: Y→Z, Z→Y; метры → studs: ×100·s)
| Деталь (+ дети) | Anim | Параметры |
|---|---|---|
| Chain (+Chain_Glow) | **Scroll** | AnimAxis (0,0,1), AnimSpeed **+0,1876** studs/с (= 0,06 м/с), AnimAmp **0,02502** (= шаг 0,8 см) |
| ChainB (+ChainB_Glow) | **Scroll** | AnimAxis (0,0,1), AnimSpeed **−0,1876**, AnimAmp 0,02502 |
| Drive (+Gem, Glow) | Spin | AnimAxis (0,1,0), −172°/с, pivot (0; 5,4 см) |
| Nose (+Gem) | Spin | AnimAxis (0,1,0), −409°/с, pivot (0; 22,7 см) |
- Направление вращения проверено с учётом зеркала: ветвь Chain (Body +x) идёт к острию (+Z); точка звёздочки на +x при ω<0 вокруг +Y тоже идёт к +Z → знаки из anim_parts.json подходят без смены.
- Антистроб: шаг за кадр 0,1876/60 = 0,0031 < Amp/2 = 0,0125 (запас ×4; при ×3 тоже в пределах).

## 4. Код
- `src/shared/combat/KnifeSkinAnim.luau`: новый тип **Scroll** (Defaults `{speed = 0.06, amp = 0.008}`, пила-сдвиг вдоль AnimAxis на период AnimAmp, масштаб k как у Float), описание в шапке и в warn. Синк в Studio проверен (9708 байт = диск).
- `src/shared/config/LoadoutConfig.luau`: `SkinModels.Tactical = { Ripper, Legendary }` — «ВРЕМЕННО».
- ThrowMul (×3 в полёте) в коде нет нигде — множитель в полёте сейчас не работает, ни у Ripper, ни у других скинов. Если нужен — отдельная задача кодеру (место: KnifeModel/брошенный нож).

## 5. Проверка (1 Play, скин через атрибуты Player/Character KnifeId=Tactical, KnifeSkin=Ripper)
- Вьюмодель: 2 модели Ripper в камере, TextureID скина, k = 0,31.
- **Цепь бежит**: смещение Chain по Z за 6 замеров по 0,05 с — 0,0059 → 0,0016 → 0,0050 → 0,0005 → 0,0033 → 0,0001 (растёт и сбрасывается на период 0,0078 = Amp·k). Drive: 69,8° за ~0,4 с, центр не смещается (0,00002).
- Консоль: ошибок скриптов не видно; только прежние «Asset type does not match» для звуков. (Лог обрезан по длине.)
- Play длился дольше 20 с (замеры и скриншот), чужой Play не прерывал — Studio была в Edit.
- Скриншот FP: `docs/reports/img/ripper_fp1.jpg` (текстура уже обработана).

## 6. Риск в руке: D-петля — **ЗАДЕВАЕТ**
Замер центральной линии петли (из `mpr_ripper.py`) относительно коробки RightHand/LeftHand вьюмодели (в см модели):
i0 (y −1,0) снаружи 2,2; i1 (y −2,2) снаружи 1,1; i2 (y −3,5) на границе; i3…i7 (y −4,7…−9,6) **внутри кисти на 1,2–3,4 см**; i8 (y −10,8) внутри 0,5.
Задняя D-петля проходит сквозь кисть FP-руки (на скриншоте видно, как оранжевая петля уходит в кулак). Не правил. Кисть вьюмодели — коробка шириной ~11 см (в масштабе модели), рукоять тоже внутри неё; поэтому уменьшение вылета (x 0,034 → 0,028, предложение 3d) только глубже спрячет петлю в кулак, но не уберёт пересечение у входа/выхода (i2, i8). Решение (убрать петлю в кулак / укоротить / вынести наружу) — за Daniil/3d.

## 7. Замечания
1. Редкость/цена временная (Legendary), ждёт решения Daniil.
2. Место не сохранено — **нужно сохранить place**.
3. Экран Loadout (B → SKINS, вкладка Tactical) глазами не проверял.
