# 3D-импорт байков — ГОТОВО 40/40 (3d-import 20:48–21:05 + 3d-import2 22:28–22:45 мск, 13.11)

## Итог партии 2 (3d-import2)
- Open Cloud снова работает (401 больше нет). Загружено 18 FBX + 9 масок; FBX SkyGlider/GoldenAurora — повтор из партии 1 оказался успешным (id в таблице), перезаливать не пришлось.
- Собрано 20 байков тем же способом (шаги 3–7). Δ центров колёс/шатуна с метой ≤ 0.005. BikeRig.IsBike/FrameOf/Prepare/Read/Drive/Reset на копиях — **20/20 без ошибок**, pivot (0,0,0), Look −Z.
- **Нюанс сборки:** `Model.WorldPivot = CFrame.new()` не сбросил pivot (у Frame из FBX свой PivotOffset) → нужно явно `Frame.PivotOffset = Frame.CFrame:Inverse()`. Исправлено у всех 20.
- Rookie сейчас в Studio с цветом (не белый) — FBX не перезаливал.
- Сверка: `ReplicatedStorage.Assets.Bikes` = 40 детей, все 40 Id каталога есть, лишних нет, у всех 8 MeshPart + 13 Attachment + AssetId. **Расхождений нет.**
- Витрина: новые 20 — второй ряд `_BikeShowcase` (x 0…79.8, z −3158, поворот как у первого ряда). Кадр: `docs/reports/3d_import/row_all_40.jpg` (края рядов слегка обрезаны).
- Place НЕ сохранён, Play не запускался — **Daniil должен сохранить place сам**. Операции/id партии 2: `3d_import_ops2.txt`, `3d_import_ids2.json`.

---
# (Партия 1) 
## Итог
- В `ReplicatedStorage.Assets.Bikes.<Id>` собрано **20 байков** (таблица ниже). BikeRig.Prepare/Read/Drive на копиях в Edit — 20/20 без ошибок, перёд = −Z.
- **Блокер:** после 2-й партии Open Cloud отвечает `401 Invalid Grant` на любой запрос (повторы через ~1 мин не помогли).
  Нужно, чтобы Daniil переподключил Assistant / Open Cloud (MCP Permissions или перезапуск Studio-ассистента). Потом продолжить по этому отчёту.
- Place НЕ сохранён, Play не запускался. **Чтобы модели остались, Daniil должен сохранить place сам**; иначе пересобрать по assetId (без повторной загрузки).

## Путь (рабочий)
1. Open Cloud `POST /assets/v1/assets` assetType `Model`, файл `<Id>.fbx` (user 7814861363). **FBX-импорт сам создаёт SurfaceAppearance**
   с ColorMap/MetalnessMap/RoughnessMap (карты встроены в FBX) — отдельно грузить их не нужно.
2. Отдельно грузится только `<Id>_EmissiveMask.png` (assetType `Image`) — у 19 светящихся байков; у остальных 21 Emissive пустой (чёрный).
3. Сборка в Studio (`InsertService:LoadAsset`): 8 MeshPart переносятся в чистую Model `<Id>`, **поворот 180° вокруг Y** (FBX пришёл передом в +Z, как в Snowboard),
   после поворота центры колёс/шатуна совпали с точками меты (Δ < 0.001).
4. SurfaceAppearance: `EmissiveMaskContent` = маска, `EmissiveStrength` = emissive_strength из меты, `EmissiveTint` белый (ColorMap в зонах маски = цвет свечения).
   **Важно:** импортёр ставит битую маску `rbxassetid://5` у байков без свечения → у них маска очищена (`Content.none`), иначе текстуры не генерируются.
5. Attachments (13 точек `points_roblox`) в частях по мете; у всех BMX одни точки, у всех MTB другие (проверено по мете).
6. Части: Anchored, CanCollide/CanQuery/CanTouch=false, Massless (BikeRig всё равно переставляет). PrimaryPart = Frame, **pivot модели = (0,0,0)** —
   земля посередине между колёсами (TrailPoint.Y=0), LookVector −Z. Атрибуты модели: `AssetId`, `EmissiveMaskId`, `DisplayName`, `Rarity`.
7. Phantom: `Frame.Transparency = 0.45`, свечение сохранено (видно на кадре).

## Таблица
| Id | база | модель assetId | маска assetId |
|---|---|---|---|
| Rookie | BMX | 137622599068837 | — |
| Phantom | MTB | 82759966641882 | 95283247361967 |
| Sandstorm | MTB | 91131522616976 | — |
| Gravity | MTB | 104255727496252 | — |
| ChromeClassic | BMX | 126234237890848 | — |
| NeonRush | BMX | 132365501818307 | 81346328545233 |
| Mudzilla | MTB | 130685432158410 | — |
| SharkBite | MTB | 74539527834448 | — |
| Hoverbike | BMX | 116301839674383 | 117030024525383 |
| FrostCrystal | MTB | 92844859136976 | 115402798693620 |
| Dragon | MTB | 118155799122852 | 122110451112965 |
| Dusty | MTB | 121317681931927 | — |
| Parkline | BMX | 80611259098884 | — |
| Mossback | MTB | 71890489791095 | — |
| Frostbite | MTB | 87358909781092 | — |
| Gummy | BMX | 101050539016416 | — |
| GraffitiKing | BMX | 101902535017706 | — |
| NeonViper | BMX | 109314439528257 | 91078389782221 |
| LavaCore | MTB | 76983611418376 | 127850362446773 |
| RocketRider | BMX | 99455011292709 | 114732987910690 |
| SkyGlider | MTB | 121951963633079 | 88014948305663 |
| GoldenAurora | MTB | 105026393015998 | 99997193600835 |
| Celestial | MTB | 81231230098317 | 131476605865382 |
| Asphalt | BMX | 94898659412502 | — |
| GateRush | BMX | 129169983977112 | — |
| Switchback | MTB | 77534143811660 | — |
| Oilslick | BMX | 73376613366052 | — |
| StealthCarbon | MTB | 118096687777773 | — |
| PolarLight | MTB | 74025740076011 | — |
| RetroWave | BMX | 113235150489357 | 135226884382616 |
| Thunderbolt | MTB | 78451982912164 | — |
| RallyRed | MTB | 112655250195671 | — |
| MechaCore | MTB | 86126293508060 | 131072809011943 |
| VikingLongride | BMX | 71055293096499 | 123449803256379 |
| BoneRider | MTB | 76845845084555 | 75118024028051 |
| StormBringer | MTB | 106649586548564 | 139434843582303 |
| PrismSeraph | BMX | 137943574914536 | 128687687401513 |
| TigerClaw | MTB | 98661380503680 | 109293731021676 |
| CrewRider | BMX | 102631358221859 | — |
| GoldenWeek | BMX | 76401530558388 | 123041203983841 |

Загружено, но не собрано: маски SkyGlider 88014948305663, GoldenAurora 99997193600835. FBX SkyGlider/GoldenAurora — первая загрузка «Unknown Error»,
повтор отправлен (operations `697dc12b-df26-4f95-bb77-c186492eb6ab`, `a674efd1-7ad6-42f2-9f7b-3085b711505e`) — статус не получен из-за 401.
Лишняя проба: Rookie_Metalness как Image 90466601539825 (не используется).

~~Осталось (20)~~ — сделано в партии 2: SkyGlider, GoldenAurora, Celestial, Asphalt, GateRush, Switchback, Oilslick, StealthCarbon, PolarLight, RetroWave, Thunderbolt, RallyRed,
MechaCore, VikingLongride, BoneRider, StormBringer, PrismSeraph, TigerClaw, CrewRider, GoldenWeek (+ маски у Celestial, RetroWave, MechaCore, VikingLongride,
BoneRider, StormBringer, PrismSeraph, TigerClaw, GoldenWeek). Сборка: тот же код (шаги 3–7).

## Проверка
- Масштаб: рядом с R15-болваном (~5 studs) BMX 3.7 / MTB 3.55 studs в высоту — нормально, как в мете.
- Текстуры: 19 из 20 в Studio с цветом. **Rookie показывается белым** — в Studio закэширован сбой загрузки его MetalnessMap (`SslConnectFail` сети ПК)
  + битая маска «5» при первой вставке. Ассеты целы (Approved, EditableImage 1024² грузится). Лечится перезапуском Studio или перезагрузкой Rookie.fbx
  (новые id карт). В игре на клиенте, скорее всего, нормально — проверить.
- Свечение только на вставках (колёса/полосы Phantom, лава LavaCore, жёлтые ободья Dragon) — по маске; днём слабое, видно в тени/вечером.
- Витрина `workspace._BikeShowcase` (Anchored копии без Attachments, ряд x 0…80, z −3150, y 2522, R15_Dummy слева). Удалить перед релизом.
- Кадры: `docs/reports/3d_import/bikes_row_all.jpg`, `bikes_close_glow_phantom.jpg` (LavaCore, RocketRider, FrostCrystal, Dragon, Phantom),
  `check_phantom_rookie_dummy.jpg` (первая проверка, видны точки-Attachments).

## Для coder (src не менял)
- BikeRig находит всё; несовпадений нет. Модель без Motor6D/сварок — BikeRig строит их сам.
- `[Loading] ReplicatedStorage.Assets missing` в старом логе — теперь Assets есть (только Bikes).
- Остальные пункты из `3d_import_batch2.md` (BikeService.Attach «доскный», BikeConfig.List) — проверить coder'у, я не трогал.
