# coder-arms v2 — Roblox-руки во вьюмодели, фикс рэгдолла, Baseplate/Spawn/StartMap (19.11.2026)
Роль: coder-feel. Studio — только «Blade Arena» (Snowboard не трогал). Place не сохранён — сохраняет Daniil.

## Статус
Сделано, проверено двумя Play по ~15–20 с: сервер и клиент грузятся, **0 ошибок** (только штатные DataStore/ProfileStore в Studio), карта PlusYard, 8 участников. Скриншотов **нет**: `screen_capture` в этой сессии не работает ни в Play, ни в Edit (таймаут / «Target is not reachable»), в Play клиент не рендерил кадры (окно Studio не в фокусе). Вместо снимков — замер проекции частей на экран (ниже). Daniil: 1 Play и посмотреть руки глазами.

## 1. Руки — родные Roblox-руки аватара (GDD §18.2)
- `ViewmodelRig.build(character)` клонирует из персонажа `RightUpperArm/RightLowerArm/RightHand` и `Left*` (MeshPart с мешем, цветом, SurfaceAppearance, WrapTarget; суставы и прочее вычищаются) + `Shirt` и `BodyColors` на мини-`Humanoid` модели — рубашку на части R15 накладывает сам Roblox. Блочный аватар → блочные руки, R15-меши → его меши. Нет R15-рук (R6 / ещё грузится) → дефолтные блочные R15-руки Roblox (цвет R6-руки, иначе Light orange).
- Риг как у R15: невидимый якорь `UpperTorso` у камеры, Motor6D `RightShoulder/RightElbow/RightWrist` и `Left*`, `Humanoid > Animator`. В C0 запечена FP-поза из `CameraConfig.Viewmodel.Pose`: задаётся точкой запястья и направлениями сегментов, плечо считается назад от кисти → кисть в кадре на одном месте при любой длине рук аватара (Rthro, дети, блоки).
- Нож — Attachment `KnifeR/KnifeL` в `RightHand/LeftHand` (Grip ножа = он; кулак, лезвие вперёд-вверх).
- Пересборка: новый персонаж (респаун), догрузка/замена частей рук (ApplyDescription), смена Shirt/BodyColors/цвета рук — с дебаунсом 0,25 с. Атрибут модели `Source` = "Avatar"/"Default".
- API вьюмодели не менялось: `play/stop/isPlaying` по 11 именам, `getKnifePoint`, `setVisible`, bob/sway/позы/отвод у стены/компенсация FOV, процедурный бросок «кунай Jett». Процедурные клипы переведены на R15: ключ `ShoulderX` → сдвиг плеча + поворот локтя, `WristX` → кисть (в осях корня, форма клипов прежняя). Проверено в Edit на модели аватара: все 7 разовых клипов двигают руки, ошибок нет.
- Blender-руки и `ReplicatedStorage.Assets.Viewmodel` больше не используются (код их не ищет).
- **Для animator** (подробно — `docs/contracts.md` → «Руки вьюмодели v2»): анимирует только 6 суставов RightShoulder/RightElbow/RightWrist/Left*; Transform отсчитывается от запечённой FP-позы; риг для работы — одна строка в командной строке Edit (в контракте).
- Замер (Edit, аватар MuraMitchiRAYA, кадр 16:9, FOV рук 74; координаты экрана −1…1 от центра): правая кисть x 0,30…0,56, y −0,86…−0,37; предплечье x 0,33…0,74, y −1,16…−0,40; плечо уходит за нижний край; клинок ножа x 0,18…0,36, y −0,52…−0,11; левая — зеркально. После замера `ArmScale` уменьшен 0,42 → 0,38 (руки были толстоваты), повторно не замерялось.
- В Play: модель `Viewmodel` в камере, `Source = "Avatar"`, 6 MeshPart аватара + Shirt + BodyColors + 2 ножа, `KnifeR` в RightHand.

## 2. Баг: HRP мёртвых проваливается под пол
Причина: боты (и игроки) — аватары нового типа: суставы — `AnimationConstraint` + `BallSocketConstraint` (Motor6D нет вообще, старый `Ragdoll.apply` их не видел). При смерти движок выключает AnimationConstraint, сокеты держат конечности, а у сустава **Root** (HRP→LowerTorso) сокета нет → HRP (CanCollide = false) отрывается и падает до −500. Замер до: HRP −32 → −120 → −438 за 2 с, тело на полу.
Фикс `src/server/combat/Ragdoll.luau`: Root фиксируется `RigidConstraint` "RagdollRootLock" (HRP едет с телом), прочим суставам без сокета — шарнир с пределами, балансир `AlignOrientation` в HRP выключается; то же по `Humanoid.Died` для смертей не от ножа. Замер после: HRP 5,6 → 0,5 → 0,7 (лежит с телом), у ботов, убитых в бою, HRP Y 0,5 / 1,6. Старые Motor6D-риги работают как раньше.

## 3. Решения lead (GDD §18.3)
- `workspace.Baseplate` → Position Y −50 (верх −42), не удалена. Карты: PlusYard и Bay03 — низ −2, Baseplate им не мешает.
- **Карты C (SkateBowl) в месте нет** — по lead-log 20:28 Daniil её удалил; проверять «+8» нечего.
- `SpawnLocation.Enabled = false`.
- `MatchConfig.StartMap = "PlusYard"`; `MapService.startMap()` (нет такой карты — warn и первая по имени); `MatchServer.start()` грузит её. Play: `map loaded: PlusYard (12 spawns)`.

## 4. Временные копии карт в workspace
Нет: в workspace только Camera, Baseplate, Terrain, SpawnLocation; в ServerStorage только `Maps` (PlusYard, Bay03). Переносить в `_to_delete` нечего. Мои временные объекты замера (модель аватара и превью рук) созданы и убраны в этой же сессии.

## Файлы
- Переписан: `src/client/viewmodel/ViewmodelRig.luau`.
- Правки: `src/client/viewmodel/Viewmodel.luau` (пересборка рук по внешности вместо перекраски), `ViewmodelAnimator.luau` (процедурные ключи → суставы R15), `src/shared/config/CameraConfig.luau` (`ArmScale`, `Pose`, `RebuildDebounce`), `src/server/combat/Ragdoll.luau`, `src/shared/config/MatchConfig.luau` (`StartMap`), `src/server/match/MapService.luau` (`startMap`), `src/server/match/MatchServer.luau` (1 строка).
- Studio (не сохранено): Baseplate Y −50, SpawnLocation.Enabled = false.
- `docs/contracts.md`: «Руки вьюмодели v2» вместо «Ассеты рук», StartMap в «Матч», RagdollRootLock в «Бой».

## Изменения контрактов
- `Assets.Viewmodel` (Blender-руки) упразднён; суставы рук — R15-имена (были ShoulderR/WristR); атрибуты `Tint` больше не используются.
- Новый `MatchConfig.StartMap`.

## Не проверено / риски
- **Вид глазами** (скриншоты не снимались): раскладка, толщина, наложение рубашки на клон — посмотреть в Play; тюнинг только числами `CameraConfig.Viewmodel.ArmScale/Pose`.
- Рубашка на клоне: Shirt и Humanoid в модели есть, но наложение текстуры видно только глазами. Если не легла — вариант: `HumanoidDescription` + `ApplyDescription` на мини-модель.
- Слоёная одежда (3D-куртки) на руках не переносится (это аксессуары, нужна каркасная деформация по телу) — видна только рубашка/цвет. Аксессуары на руках (часы, браслеты) не клонируются.
- Процедурный бросок на R15 — та же форма, но рычаг другой (поворот от локтя); тон щелчка оценить в игре.
- stylua/selene/luau-lsp не прогонялись (нет в окружении) — проверено загрузкой в Studio.
