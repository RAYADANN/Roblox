# Импорт masterpiece-скинов: Stiletto Chandelier, Stiletto Unicorn, Kunai Whirlwind (import-chandelier, 21.11)

Studio: только «Blade Arena». Лок `import-chandelier 14:54 мск`, снят. Place НЕ сохранялся (модели есть только в открытом месте Studio — **lead: сохранить место**). Ничего не удалялось, Blender не трогал. Процесс — как в `import_skins_v2.md`.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363, все Approved)
| Скин | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|
| RoyalStiletto Chandelier | 123613819612185 | 71508573376436 | 83049244690993 |
| RoyalStiletto Unicorn | 117902548676173 | 118778673110784 | 95591566577252 |
| Kunai Whirlwind | 109331548769676 | 121706523637486 | 118408998999216 |
SurfaceAppearance из импорта отсоединены (не используются, как в v1/v2).

## 2. Модели `ReplicatedStorage.Assets.KnifeSkins.<Нож>.<Скин>` (новая папка `RoyalStiletto` = id базового ножа)
- Структура как у Galaxy/Rift: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов (`Glow`, `Gem`, `Outline`, подвижные `Crown`, `Prisms`, ... и их `_Outline/_Glow/_Gem`) + Attachment `Grip/Tip/TrailA/TrailB`. Атрибуты модели `Source`, `Rarity = "Rare+"`. Все части Anchored, без коллизий/запросов/касаний/теней, Massless.
- Масштаб s = (Grip→Tip базы) / (Tip скина, см): Chandelier и Unicorn 0,03816 (Tip 0,266 м, база RoyalStiletto 1,0150); Whirlwind 0,03691 (Tip 0,243 м, база Kunai 0,8968). Поворот = Body базы, Grip импорта → Grip базы, PivotOffset Body = Grip.
- Attachment скопированы с базы (мировые CFrame). Проверка Grip→Tip = базе (1,0150 / 0,8968); у Stiletto Tip базы x=0 — совпадает с острием меша (зеркало X импорта на него не влияет). Зеркало X (import x = −Blender x) учтено при пересчёте pivot (Mane pivot x −0,012 → +1,2 см).
- Neon-цвета (из палитр скриптов Blender): Chandelier Glow/Flames #FF7A12, Gem #FF1A4E; Unicorn Glow/Sparkles/Mane_Glow #4AEEFF, Gem/Crystal #FF2EC0, Crystal_Glow #FF8AE0; Whirlwind Glow + Shuriken_Glow + Wind_Glow #14FFD4, Gem + Shuriken_Gem #FF1E4A. Outline (18,14,38).

## 3. Подвижные части (оси Blender→Body: Y→Z, Z→Y; PivotOffset = pivot из anim_parts.json, у детей тот же pivot)
| Скин | Деталь (+ дети) | Anim | Параметры |
|---|---|---|---|
| Chandelier | Crown (+Outline) | Spin | AnimAxis (0,0,1), 40°/с |
| Chandelier | Prisms (+Outline) | Sway | AnimAxis (0,1,0), 1,2 Гц, ±6° |
| Chandelier | Flames | Pulse | 5 Гц, AnimAmp 0,16 (код: размер 1..1+amp, т.е. ±8% вокруг среднего) |
| Unicorn | Mane (+Glow, Outline) | Sway | AnimAxis (0,1,0), 1,2 Гц, ±7° |
| Unicorn | Sparkles | Orbit | AnimAxis (0,0,1), 110°/с, AnimCenter = pivot рога (0, 0,17 м) |
| Unicorn | Crystal (+Glow) | Pulse | 1,6 Гц, AnimAmp 0,14 (×1,14) |
| Whirlwind | Shuriken (+Gem, Glow, Outline) | Spin | AnimAxis (0,1,0), 420°/с |
| Whirlwind | Wind (+Glow, Outline) | Sway | AnimAxis (0,0,1), 0,9 Гц, ±16° |
| Whirlwind | Scarf (+Outline) | Sway | AnimAxis (0,1,0), 1,5 Гц, ±12° |
Код KnifeSkinAnim не менялся (Pulse и pivot уже были).

## 4. LoadoutConfig (`src/shared/config/LoadoutConfig.luau`, синк в Studio проверен)
- Новый блок `RoyalStiletto`: Chandelier, Unicorn — Legendary (6 000 / 60), «ВРЕМЕННО».
- Kunai: + Whirlwind Legendary; Grave Rare → Legendary; Galaxy уже был Legendary.

## 5. Проверка (Play, скин через атрибуты Player/Character KnifeId + KnifeSkin)
- 0 ошибок скриптов. В консоли только прежние «Failed to upload TexturePack», «203785492 Asset type does not match» и «Asset content representation is being generated» для новых текстур — это обработка свежих ассетов Roblox, через ~1–2 мин проходит.
- Вьюмодель: по 2 модели скина в камере, TextureID скина, анимация идёт (замер Whirlwind за 0,4 с: Shuriken 179° без смещения центра, Wind 16,8°, Scarf 18,5°).
- Скриншоты FP: `docs/reports/img/chandelier_fp1.jpg`, `unicorn_fp1.jpg`, `whirlwind_fp1.jpg` (у Whirlwind на снимке текстура ещё обрабатывалась — клинок серый; в следующем Play будет с текстурой).
- Play дольше 20 с: первый прогон Unicorn был пустой (меш/текстура ещё генерировались), пришлось перезапустить.

## 6. Риски в руке
- **Chandelier:** нижние подвески НЕ задевают пальцы — между ярусом и кистью вьюмодели явный зазор. Правка не нужна.
- **Unicorn:** кончик гривы правого ножа доходит до верхнего края кисти (касание, не прохождение насквозь). Не правил. Если мешает — поднять/укоротить Mane (сдвиг Mane +Mane_Glow/Outline вдоль Body Z на ~1 см или AnimAmp поменьше) — решение Daniil/lead.

## 7. Замечания
1. Редкости/цены временные, ждут решения Daniil.
2. Место не сохранено — модели живут только в открытом Studio. **Нужно сохранить place.**
3. Экран Loadout (B → SKINS) глазами не проверял.
