# 3d-import v3: двери, лутбоксы и пьедестал в игре

17.11.2026 · агент 3d-import · замок `docs/.studio_lock` взят в 16:50 и снят. `src/` и Blender не трогал. **Place не сохранял.** Без сохранения Daniil (File → Save/Publish) всё пропадёт. Тогда собрать заново можно по assetId из `docs/snapshots/3d-import_v3/manifest.json`, загружать повторно не нужно.

## 1. Загрузка
Путь как в Snowboard. `open_cloud_invoke` → `POST /assets/v1/assets` (Model, FBX, User 7814861363). Ключ вручную не нужен: инструмент MCP сам авторизуется, папка StealADoor уже разрешена. Все 11 загрузок **Approved**, встроенная текстура подтянулась сама (MeshPart.TextureID). В Studio вставлял через `InsertService:LoadAsset`.

| Что | Файл | assetId |
|---|---|---|
| Door Common (A «Stone Gate») | doors/v3/Door_Common_A.fbx | 134732939222834 |
| Door Rare | doors/v3/Door_Rare.fbx | 92347342255855 |
| Door Epic | doors/v3/Door_Epic.fbx | 110338020752430 |
| Door Legendary | doors/v3/Door_Legendary.fbx | 94549603627586 |
| Door Mythic (A «Void Rift») | doors/v3/Door_Mythic_A.fbx | 78924079607428 |
| Lootbox Forest Common (вар. A) | lootboxes/v3/Lootbox_Forest_A_Common.fbx | 88897399423396 |
| Lootbox Forest Rare | …_A_Rare.fbx | 124460163988998 |
| Lootbox Forest Epic | …_A_Epic.fbx | 89672220308910 |
| Lootbox Forest Legendary | …_A_Legendary.fbx | 118889317149526 |
| Lootbox Forest Mythic | …_A_Mythic.fbx | 119892109610384 |
| Pedestal Forest (v2) | pedestals/v2/Pedestal_Forest.fbx | 123269456301836 |

## 2. Оси и масштаб
- 1 unit = 1 stud. Габариты совпали с отчётом 3d-A v3: двери 12 × 14.5–16 × 5–6, лутбоксы 3.6³ (Legendary 5 × 4.4 × 5, Mythic 5 × 5.6 × 5), пьедестал 12.5 × 4.5 × 11.5.
- **Перёд в FBX снова = +Z** (урок Snowboard повторился). В сборке все части повёрнуты на 180° вокруг Y. Теперь перёд = **LookVector (−Z)**, `Leaf_L` слева (x −1.5), pivot = центр низа.
- Формула переноса точек: Blender (x, y, z) → Roblox (x, z, −y).

## 3. Структура в place
**`ReplicatedStorage.Assets.Doors.<Common|Rare|Epic|Legendary|Mythic>`** (Model)
- PrimaryPart = `Frame` (рама + ступени-основание), PivotOffset = центр низа, LookVector = перёд.
- Части с именами из отчёта 3d: `Frame`, `Leaf_L/Leaf_R`, `Portal`, `Float_N`, `Float_N_Glow`, `Glow_*`, `Sun` + `Glow_Sun` (Legendary).
- Материалы: части с текстурой — SmoothPlastic, белый Color, текстура запечена. Неон — Material Neon, без текстуры, цвета из имён материалов FBX `SADV_neon_<HEX>` (см. manifest). У Mythic: `Glow_Rim` белый `#FFD6F6`, остальное `#FF4FD8`, плюс неоновые осколки `Float_5`, `Float_7`. `Portal` — тёмная плоскость SmoothPlastic `#12101A`, вихрь делает vfx.
- Attachments: `Leaf_L.Hinge_L`, `Leaf_R.Hinge_R` (ось вращения — Y), `Portal.PortalCenter`, `Frame.Threshold`, у Legendary `Sun.SunCenter`.
- WeldConstraint `Weld_<имя>`: `Glow_Leaf_*` → своя створка, `Float_N_Glow` → `Float_N`, `Glow_Sun` → `Sun`, прочие `Glow_*` → `Frame`. Створки, Float и Sun к Frame **не** приварены, чтобы их можно было анимировать.
- Коллизия только у `Frame` (CollisionFidelity по умолчанию). Атрибуты `Rarity`, `AssetId`.

**Лутбоксы**
- `ReplicatedStorage.Assets.LootboxVariants.Forest.<Rarity>` — все 5.
- `ReplicatedStorage.Assets.Lootboxes.Forest` — копия Common, чтобы текущий код работал без правок.
- Внутри: PrimaryPart `Body`, `Lid`, у старших редкостей `Glow_Seam`/`Glow_Q`/`Glow_QTop`/`Glow_Edge`/`Float_1–4`/`Halo`.
- Attachments: `Lid.LidHinge` (ось X, петля сзади), `Body.Top`, `Body.Center`.
- **Все части приварены к Body** (`Glow_QTop` — к `Lid`). Иначе при переноске код снимает Anchored, и коробка рассыпалась бы. Для анимации крышки coder отключает или пересоздаёт `Lid.Weld_Lid`.
- CanCollide=false.

**Пьедестал** `ServerStorage.Worlds.Forest.Gameplay.Pedestal` — Model вместо Part.
- PrimaryPart = `Top` (8 × 0.5 × 8). Верхняя грань Y = 303.1 — ровно как у заглушки, поэтому GrabPrompt и посадка лутбокса работают через `WorldCopy` (берёт PrimaryPart).
- Pivot = центр низа заглушки (0, 300.1, −4185), ориентация та же.
- `Top.BoxPoint`, туда же перенесён PointLight заглушки.
- Неон: `Body_Neon1`/`Top_Neon1` `#7CFF6B`, `Body_Neon2` `#5CF2C8`.
- Старая заглушка и детали builder `PedestalFoot`, `PedestalGlow` (они торчали бы сквозь модель) перенесены в `ServerStorage._Import3d.OldPedestalStub`, не удалены. `PedestalRune` на земле оставлен.

`ServerStorage._Import3d` — сырые результаты LoadAsset, после сохранения place можно удалить.

## 4. Витрина — ВРЕМЕННО
`workspace._Preview` (атрибут `Temporary`). Удалить после того, как Daniil посмотрит.
- `Doors`: 5 дверей в ряд слева от конвейера, x = −22, z −97 → −47 (Common → Mythic), лицом к конвейеру, створки приоткрыты на 35° наружу.
- `Lootboxes`: 5 лутбоксов на белых подставках справа от конвейера, x = 20, z −94 → −54 (Common → Mythic), у скамейки.

## 5. Play (около 15 с)
- Ошибок скриптов нет: `server ready` / `client ready` / `ui ready`.
- На конвейере (`ClientConveyor`, 11 дверей) уже новые меши с неоном.
- Дверь у базы и лутбокс на пьедестале в Play не проверены. Вызвать `Doors.Place` из консоли инструмента нельзя: require даёт отдельную копию модуля. Код берёт те же `Assets.Doors.<Rarity>` / `Lootboxes.Forest` / `Pedestal.PrimaryPart` — нужен короткий прогон у tester или Daniil.
- В логе `ContentId rbxassetid://203785492 … Asset type does not match` ×6. Это не наш ассет: в edit-дереве его нет, он создаётся в рантайме чужим кодом/эффектом. Передать coder/vfx.

## 6. Расхождения с кодом (для coder-core / coder-systems)
1. **Лутбокс по редкости.** Код берёт `Lootboxes.<World>`, редкость двери не учитывает. Сейчас у всех Common.
   - Предлагаю: `Loot.make` и `BaseVisuals.MakeModel` сначала ищут `Assets.LootboxVariants.<World>.<door.Rarity>`, затем `Lootboxes.<World>`.
   - Вариант `Lootboxes.Forest.<Rarity>` внутри Model не подходит: клон тянул бы все 5 коробок, а `GetBoundingBox` ломал бы посадку. Другой путь — Folder `Lootboxes.Forest` с моделями редкостей и правка кода, но тогда до правки будет заглушка.
2. **`Frame` как PrimaryPart.** Промпт и BillboardGui над дверью встанут на центр `Frame` (≈ y 6–8). Высота дверей 14.5–16, поэтому текст стоит поднять (Attachment `Threshold` = низ проёма, верх ≈ +15.5).
3. **Порог z = 1.0 studs над низом.** Точка возврата «7 studs перед дверью» — ок.
4. **Анимации.** Створки — вокруг `Hinge_*`, ось Y, наружу = к LookVector. `Sun` — вокруг `SunCenter`. Float — покачивание. Двери клонируются с WeldConstraint между anchored-частями: двигать створку через `.CFrame` (Glow поедет следом), а не через `.Position`.
5. **Mythic лутбокс 5 × 5.6 × 5** (нимб и кубы выходят за коробку). Над головой при переноске будет крупнее Common — проверить офсет.

## 7. Наблюдения для lead / Daniil
- Неон Epic `#A050FF` в Roblox выглядит скорее малиновым, чем фиолетовым (кадр 02). Если нужен «фиолет», поднять синий: `#8A5CFF`.
- Двери Common и Rare днём выглядят спокойно, Legendary очень яркая (жёлтый неон).
- Отзыв Daniil (GDD §19, «выглядят как ИИ») — решать после просмотра витрины.

## Кадры — `docs/reports/3d-import_v3/`
`01_doors_row.jpg`, `02_doors_close_legendary_epic_rare.jpg`, `03_lootboxes_all.jpg`, `04_lootboxes_close.jpg`, `05_pedestal_forest.jpg` (Forest временно клонирован в workspace для кадра и сразу удалён).
