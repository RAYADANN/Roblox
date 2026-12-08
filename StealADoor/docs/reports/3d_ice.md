# 3d-ice: мир Ice (йети, 6 питомцев, лутбоксы, пьедестал) + беговая дорожка

17.11.2026 · агент 3d (3d-ice) · Blender (`docs/.blender_lock` 20:05–20:39) · Studio (`docs/.studio_lock` 20:28–20:37). **Place не сохранял** — без File → Save всё пропадёт; пересборка без перезагрузки: `tools/studio/import_3d_ice.luau` (LoadAsset по assetId).

## 1. Что сделано
Стиль и пайплайн как у Forest (эталон 3d-B): воксели на сетке 0.5 / 0.25 / 0.2, greedy-слияние граней, текстура Stud на всех 6 гранях, низ темнее, AO. Палитра сдержанная: белый мех / снег, холодный сине-серый, 1 неоновый акцент Ice `#7FE8FF`.

- **Йети `Guardians.Ice`** — 19 × 17 × 13.5 studs (как медведь), 1 932 треуг. Белый шаггиный мех с рваной бахромой (грудь, бёдра, манжеты), синее лицо/кулаки/ступни, нависшая бровь, светящиеся ледяные глаза с тёмным зрачком, клыки снизу, загнутые костяные рога с ледяным кончиком, ледяные кристаллы на загривке и плечах, снежная шапка на горбе. **Риг 1:1 как у медведя** (те же части, Motor6D и точки суставов) → клипы `Forest*` подходят без правок; Humanoid R15 + Animator.
- **Питомцы Ice** (рост 2.25–4 studs, «чиби», глаза как у Forest): Penguin (красный шарф — акцент лобби), ArcticFox (пушистый хвост, щёки), SealPup (лежит, ласты), SnowOwl (жёлтые «очки» вокруг глаз, крапинки), IceWolf (Rare: кристаллы на спине, неоновые глаза), FrostDragon (Rare: ледяные рога/гребень/кончики крыльев).
- **Лутбоксы Ice ×5** — дизайн A (цвет редкости, как Forest) + снежная шапка и подтёки на крышке, сосульки по краям (не перекрывают «?»).
- **Пьедестал Ice** — 12.5 × 3.5 × 11.5: плиты сланца, ледяной барабан с неон-рунами, верх `Top` — снег + неон-кольцо, ледяные кристаллы вокруг. **Всё тело ниже верха `Top`** (Top = самая высокая точка, Y 3.5).
- **Беговая дорожка `Assets.Treadmill`** — 9 × 12.5 × 16: белый корпус, тёмное полотно `Belt` 6 × 13, оранжевые акценты + оранжевый неон по бортам, ступенчатые стойки, поручни, пульт с экраном, сверху крупная жёлтая молния — видно издалека (высота 12.5 ≈ 2.5 роста игрока).

Превью (Blender): `docs/references/3d_previews/ice/` — `yeti.png`, `pets_ice.png`, `lootboxes_ice.png`, `pedestal_ice.png`, `treadmill.png`; кадры из Studio: `studio_yeti_pets.jpg`, `studio_treadmill_pedestal_lootboxes.jpg`.

## 2. Asset id (User 7814861363, все Approved)
| Модель | assetId | Треуг. |
|---|---|---|
| Guardians.Ice | 91933179361999 | 1 932 |
| Pets.Penguin | 106292400141429 | 226 |
| Pets.ArcticFox | 110773849132301 | 304 |
| Pets.SealPup | 120514081507808 | 296 |
| Pets.SnowOwl | 99398772279377 | 310 |
| Pets.IceWolf | 102868539009932 | 380 |
| Pets.FrostDragon | 119032953897739 | 386 |
| Lootbox Ice Common / Rare / Epic / Legendary / Mythic | 133977040071640 / 82592398143588 / 106798889116970 / 71409709558280 / 71757746389180 | ~1.7–1.9k |
| Pedestal Ice | 110803664791303 | 1 274 |
| Treadmill | 92462314786629 | 406 |
| Декаль полотна (шеврон, своя PNG) | 101175267483271 → image `rbxassetid://71240407699882` | — |

Файлы: генератор `tools/blender/sad_ice.py` (на базе sad_chars/sad_vox3), исходник `assets/models/sad_ice.blend`, FBX+PNG в `assets/models/{guardians,pets,lootboxes/ice,pedestals/ice,props}/`, риг `assets/models/ice_rig.json`, манифест `docs/snapshots/3d_ice_manifest.json`.

## 3. Структура в place (подробно — contracts.md, раздел «3d-ice»)
- Оси: перёд = LookVector (−Z) у всех; pivot = центр низа без поворота (проверено `GetPivot().UpVector = (0,1,0)`).
- `Assets.Guardians.Ice` — HRP 6³ (CanCollide), Humanoid HipHeight по габариту; неон приварен.
- `Assets.Pets.<Id>` — HRP = габарит, AnimationController; части не якорены (якорить только HRP).
- `Assets.LootboxVariants.Ice.<Rarity>` + `Assets.Lootboxes.Ice` (= Common): как Forest — Body (PrimaryPart), Lid + `Weld_Lid`, `Glow_QTop` → Lid, остальное → Body; `Lid.LidHinge`, `Body.Top`, `Body.Center`; атрибуты Rarity/World/AssetId.
- `Assets.Pedestals.Ice` — **мира `ServerStorage.Worlds.Ice` в place нет**, поэтому пьедестал лежит в Assets. Builder: клон → `Worlds.Ice…` с именем `Pedestal` (код берёт PrimaryPart `Top`).
- `Assets.Treadmill` — Frame (PrimaryPart), Belt (атрибут `TreadmillBelt`, Texture `BeltLines` на Top: 6 × 2.5 studs/тайл), Frame_Neon1, Screen (Part 5 × 1.5 × 0.1, Front смотрит на бегущего), Attachments `Belt.BeltTop`, `Frame.TopPoint`. Тег `Treadmill` в шаблоне не ставлю: шаблон лежит в ReplicatedStorage у точки 0,0,0, и SpeedService (GetTagged) считал бы его дорожкой.
- Старое — в `ServerStorage._Import3d` (там ещё от 3d-import; удалить после сохранения).

## 4. Проверка
- Studio: все модели собраны, ориентация и текстуры — на кадрах из Studio (йети/питомцы лицом вперёд, лутбоксы стоят правильно, у дорожки пульт спереди, экран к бегущему). Play не запускал (анимации/код не мои).
- Ошибка при импорте, исправлена: `WorldPivot = CFrame.new()` давал наклонённый pivot (лутбоксы падали набок/вверх дном при PivotTo) → `PrimaryPart.PivotOffset`. Скрипт в tools уже исправлен.

## 5. Самокритика
1. Йети — тот же «блок-торс», что и медведь (риг общий). Силуэт держат рога, плечи-кристаллы и бахрома; в покое стоит столбом — нужна idle-анимация с сутулостью.
2. Бахрома меха слишком регулярная («зубчики» через клетку) — читается как узор. Можно рандомизировать длину.
3. ArcticFox и SealPup почти целиком белые: на белом снегу Ice-мира будут теряться — vfx/level стоит дать им тень/контур, или я сделаю спинку светло-голубой.
4. Дорожка большая (16 studs длиной). Если база тесная, могу дать версию 12 studs.

## 6. Нужно от других
- **builder:** клон `Assets.Treadmill` у каждой базы (пульт к дальнему краю, хорошо видно с прохода) + тег `Treadmill` на `Belt`; пьедестал Ice в мир.
- **animator:** Ice — переиспользовать клипы Forest (риг совпадает) или сделать свои `Ice<Key>`; Idle для 6 питомцев (`Pet<Id>Idle`).
- **coder/vfx:** движение полотна: `Belt.BeltLines.OffsetStudsV` (вперёд к пульту = уменьшать по V; проверить знак), SurfaceGui на `Screen` (Face Front).
- **lead:** сохранить place; удалить `_tmp/3d_ice/` и `ServerStorage._Import3d`.
