# 3D-импорт досок и кита окружения (агент 3d-import, 10.11)

Daniil разрешил папку `C:\Projects\Roblox\Snowboard\assets\models` в MCP Permissions (13:36). Загружено всё, place НЕ сохранён: чтобы модели остались, Daniil должен сохранить place сам (File → Save / Publish).

## Путь загрузки (рабочий)
1. Open Cloud `POST /assets/v1/assets`: assetType `Model`, файл FBX, создатель User 7814861363. Текстура, встроенная в FBX, загружается автоматически (MeshPart.TextureID). Все ассеты прошли модерацию (Approved).
2. Опрос `GET /assets/v1/operations/{id}` → assetId.
3. Вставка в Studio: `insert_asset` (доски) или `InsertService:LoadAsset` из Luau (кит). При ошибке `SslConnectFail` (сеть на ПК Daniil) — повторить, со второго раза проходит.
4. Сборка в чистую Model без PackageLink: части перенесены, ориентация и pivot выставлены заново.
- Масштаб: 1 unit = 1 stud подтверждён, размеры совпали с отчётами 3d (доска 5.4 × 1.30).
- Empty из FBX **не импортируются**: точки сделаны как Attachment по координатам.

## ВАЖНО: ось «перед» в FBX перевёрнута
В Roblox-импорте Blender +Y (нос, фасад) = **+Z** меша (−LookVector), а не −Z, как в отчётах 3d. X тоже зеркален, то есть это поворот на 180° вокруг Y. Проверено: ScreenPlane на +Z, вешки трамплина на +Z, у направленных досок выше кик на +Z, плавники Comet на −Z.
- **Props**: меш повёрнут на 180° внутри модели. Теперь контракт из `3d_props.md` верен: перёд = LookVector (−Z), pivot = origin из Blender (центр низа; у LiftChair — точка троса). Координаты SignPoint/Cable из отчёта совпадают.
- **Доски**: оставлены как есть. Нос = +Z модели, но код ориентирует доску по Attachment `FootFront` → `FootBack`, так что это ни на что не влияет.
- Для 3d на будущее: в экспорте FBX нужно `axis_forward='Z'` (или поворачивать при сборке, как сделано здесь).

## Доски — `ReplicatedStorage.Assets.Boards.<Id>`
Model: PrimaryPart `<Id>_Board` (MeshPart, SmoothPlastic, встроенная текстура 1024²), у Rare и выше `<Id>_Neon` (Neon, цвет по 3d_boards). Attachments в `<Id>_Board`: `FootFront` (0, подошва, +0.95 — нос), `FootBack` (… −0.95), `TrailPoint` (0, низ+0.27, −2.64 — хвост). Подошва = низ базы + 0.16. Pivot = центр низа. Anchored, CanCollide/CanQuery/CanTouch=false, Massless. Атрибут `AssetId`.

| Id | assetId | Neon |
|---|---|---|
| Rookie | 136998979691815 | — |
| Pine | 102868461792061 | — |
| Glacier | 122465490170073 | — |
| Sunset | 100119806484328 | — |
| Thunder | 138051622218797 | #FFE14A |
| Aurora | 84457057434755 | #5CFFC8 |
| Phoenix | 98732961195387 | #FF9A1F |
| Comet | 76012595714088 | #5CF2FF |

### Подключение (код не правил, он уже готов)
- Сервер `src/server/Services/BoardService.luau`, клиент `src/client/Ride/Board.luau` и превью магазина `src/client/ui/components/BoardView.luau` берут `Assets.Boards.<Id>`, а без модели — Part-заглушку.
- Play (замок 13:40–13:44): заезд с моделью Rookie, `character.Board` = `Rookie_Board`. `BoardService.Attach(char,"Comet")`: FootFront в HRP (−0.95, −2.70, 0), то есть нос = −X HRP (контракт), Neon горит. Ошибок скриптов нет.
- Предупреждения `No asset content representation found…` у новых текстур — это нормально, текстуры отображаются. `SslConnectFail` — сеть ПК, не наш код.
- Кадры: `shots/boards_ingame_1.jpg` (в езде), `shots/boards_ingame_2_lineup.jpg` (все 8 досок в Studio).
- При Play: `no DropIn for zone 1` (лобби в переходе на Terrain) — заезд стартовал с задержкой. Это вопрос builder/coder, не досок.

## Кит окружения — `ReplicatedStorage.Assets.Props.<PropId>`
Model: PrimaryPart `<PropId>_Mesh` (SmoothPlastic + общая палитра), `<PropId>_Neon` отдельно (Neon, без коллизий и теней), у LeaderBoardFrame есть `ScreenPlane` (без коллизий). Всё Anchored. Pivot = origin Blender, перёд = LookVector. Атрибут `AssetId`. Заглушки в мире НЕ заменялись.
- Коллизии: Box — ёлки, камни, Hut, Snowman, Fence, StartPad, LeaderBoardFrame. Hull — Drift_A/B, Ramp_Kicker. Default (выпуклое разбиение, проезд свободен) — StartArch, FinishArch. Off — Netting, флажки, LiftTower, LiftChair. CanTouch=false везде: теги GDD (`Obstacle`/`Soft`/`Ramp`) builder ставит при расстановке.
- Attachments: Hut `SignPoint` (0, 7.3, −3.82); StartArch `SignPoint` (0, 10.35, −0.25); FinishArch `SignPoint` (0, 11.15, −0.25); LiftTower `CableL` (−5.6, 28.25, 0) / `CableR` (5.6, 28.25, 0); LiftChair `CablePoint` (0,0,0) — `chair:PivotTo(tower.CableL.WorldCFrame)` вешает кресло на трос (проверено).
- **SurfaceGui на ScreenPlane**: Face = **Back**: деталь повёрнута на 180°, её локальная +Z смотрит в мировую −Z (перёд модели). Для вывесок на SignPoint: SurfaceGui на отдельной Part, ориентированной по модели (Face=Front).
- Кадры: `shots/props_kit_studio_1.jpg` (арки, площадка, табло, хижина, сетка, кресло на опоре), `shots/props_kit_studio_2.jpg` (ёлки, камни, снеговик, забор, флажки).

| PropId | assetId | Neon |
|---|---|---|
| Pine_S | 98569435512547 | — |
| Pine_M | 114654964148591 | — |
| Pine_L | 126419717270813 | — |
| Pine_S_Snow | 110788172090021 | — |
| Pine_M_Snow | 131179114463297 | — |
| Pine_L_Snow | 111607645602152 | — |
| Rock_A | 93756844252037 | — |
| Rock_B | 123467651109875 | — |
| Rock_C | 98037434174326 | — |
| Drift_A | 103612558441972 | — |
| Drift_B | 124074401968387 | — |
| Snowman | 101956554933996 | — |
| Fence | 108452128968664 | — |
| Flag_Red | 115589513646505 | — |
| Flag_Blue | 96454973942350 | — |
| Netting | 72491936788611 | — |
| Hut | 85529326312061 | — |
| StartPad | 72430313928819 | #5CF2FF |
| StartArch | 85645078598241 | #5CF2FF |
| FinishArch | 125638748392178 | #FF4F7B |
| LiftTower | 126450107912328 | — |
| LiftChair | 88097237876010 | — |
| Ramp_Kicker | 139870497161463 | #5CF2FF |
| LeaderBoardFrame | 130129082194646 | — |

## Что осталось / риски
- `Assets` живёт только в place, Rojo его не описывает. **Без сохранения place Daniil всё пропадёт**; тогда пересобрать можно по assetId из таблиц, без повторной загрузки.
- Ramp_Kicker: кромка с неоном на −Z, разгон заходит со стороны +Z, вылет — в сторону LookVector, как в отчёте 3d_props.
