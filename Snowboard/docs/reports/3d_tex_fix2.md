# 3d-tex-fix2 — «не прогрузились Cloud Nine / Shark Bite / Ice Blade» (12.11)

## Итог в одну строку
Это не текстуры, а **меши**: у 6 досок (12 MeshPart) `MeshId` на клиенте = **Failure**. Все TextureID досок и вчерашние 4 перезалитые текстуры = Success. Новые меши залиты; **замена в place ещё НЕ сделана**: Studio всё время был в чужом Play (Daniil, ~12:50–13:30+, персонаж стоит в лобби) — скрипт замены готов.

## 1. Проверка (Client в Play Daniil, после PreloadAsync экрана загрузки; только чтение)
Собраны все id из `ReplicatedStorage.Assets` (Boards 30, Gear, BoardParts, Vfx, FxPreview, Props), `workspace.Lobby`, `workspace.VfxShowcase`: MeshPart Mesh/Texture, SpecialMesh, SurfaceAppearance (Color/Normal/Roughness/Metalness), Decal/Texture, Particle/Beam/Trail, ImageLabel.

| Статус | Кол-во уникальных id | Что |
|---|---|---|
| Success | 293 | все текстуры досок (вкл. NeonViper/Comet/Glacier/Phoenix), шлемы/косметика, Props, лобби, FX |
| **Failure** | **13** | 12 мешей досок (ниже) + 1 чужая текстура частиц |
| None | 0 | (в Assets/Lobby/VfxShowcase всё запрашивалось) |

PreloadList (232 id): 228 Success, 1 Failure (та же чужая 127699514777871), 3 None — это не из PreloadList, а GUI/аксессуар игрока (SpeedLines, Frost, mascara); при дозапросе — Success.

### Failure — меши досок (наши, Blender)
| Доска | MeshPart | старый MeshId |
|---|---|---|
| Cloud (Cloud Nine) | Cloud_Board | 72173283059669 |
| Shark (Shark Bite) | Shark_Board | 127428046549266 |
| IceBlade | IceBlade_Board / _Neon | 122980274066078 / 119762902261404 |
| Crystal | Crystal_Board / _Neon | 108423673065440 / 74428832280082 |
| GalaxyWhale | _Board / _Neon / _Neon2 | 126573965138739 / 83499048154797 / 116132457341965 |
| WeeklyTiger | _Board / _Neon / _Neon2 | 121268785510096 / 126892605186942 / 74319395473494 |

Тот же id стоит и в витринах Lobby (PremiumBoards/Showcase/Huts), VfxShowcase, снимках — сбой у всех копий.

### Failure — чужой ассет (сообщаю, не трогал)
- **127699514777871** «star particle (fixed again)», Image, владелец user **502595258** (не мы), Approved/Active. Используется `Assets.Vfx.Cosmetic.Landing.LandStars.Core.Twinkle` (×256 эмиттеров) и есть в PreloadList (из src). Эффект LandStars без звёздочки. Нужна замена текстуры (наша или из Toolbox — решение Daniil/VFX).

## 2. Причины
- Open Cloud по всем битым мешам: `assetType=Mesh`, `Approved`, `Active`, владелец 7814861363 = владелец place — **как у рабочих** (Rookie 85305472831086 — те же поля).
- **Сервер** этот же меш читает (`AssetService:CreateMeshPartAsync` → OK, размеры верные), **клиент** — нет («Failed to load mesh asset», повторный PreloadAsync → Failure).
- Сбой кучкуется **по доскам** (все части одной доски, ни одной частичной), остальные ~100 мешей той же заливки (boards3 10.11 14:02: Dragon/Guitar/Hover/Katana/LavaWing/Rocket) — Success. Вывод: битая клиентская версия (обработка/доставка) конкретных Mesh-ассетов, как вчера с 4 текстурами. Лечится новым ассетом.
- **Подвох**: перезаливка того же FBX дала **те же** Mesh id (Roblox дедуплицирует меши по содержимому; модели `*_v2` 137812000958310 / 100465242944881 / 81031609162714 / 75654329116102 / 75211476655210 / 100252844422962 — бесполезны). Поэтому в Blender сдвинул вершину 0 каждого меша на +0.0001 (невидимо) и экспортировал с теми же настройками → новые id.
- **Внимание:** в текущем Play Daniil клиент вообще перестал грузить *новые* меши — даже старые рабочие меши шлемов из снимков `gear_v1_head_before_3dv3` дают Failure, а картинки грузятся. Сеть Studio сбоит (у сервера `LoadAsset` → `HttpError: SslConnectFail`). Поэтому новые id в этом Play проверить нельзя (тоже Failure). **Нужен перезапуск Studio** перед проверкой.

## Новые ассеты (Open Cloud, все Approved)
Исходники: `assets/models/fix2/<Id>.fbx` (из boards3/boards4/boardsW .blend, +0.0001 по Z у вершины 0; .blend не менялись). Текстуры внутри — те же рабочие id.

| Доска | Model | MeshPart → новый MeshId |
|---|---|---|
| Cloud | 139387086605563 | Cloud_Board → 98231842056968 |
| Shark | 83314530665758 | Shark_Board → 72901967267765 |
| IceBlade | 72711483690403 | _Board → 81272552726793, _Neon → 117294809732224 |
| Crystal | 95478981305764 | _Board → 71012824199026, _Neon → 117121827001557 |
| GalaxyWhale | 118015165894830 | _Board → 94287340175147, _Neon → 72983478535538, _Neon2 → 134932110357541 |
| WeeklyTiger | 136866882296587 | _Board → 139211905579994, _Neon → 138036940209873, _Neon2 → 116533362120235 |

## Замена в place — НЕ сделана (ждёт Edit)
Скрипт: `tools/studio/fix2_swap_board_meshes.luau` (Edit). LoadAsset 6 новых моделей → каждому MeshPart в Workspace/ReplicatedStorage/ServerStorage со старым MeshId делает `ApplyMesh(new)` и возвращает Size/CFrame/TextureID/Material/Color/Transparency. Покрывает Assets.Boards, витрины Lobby, VfxShowcase, `ServerStorage._Snapshots`. В src/ этих id нет (меши только в place).
Порядок: Stop Play → **перезапуск Studio** (сеть/кеш Failure на сессию) → выполнить скрипт в Edit → Play без SkipLoading ≤30 с → `GetAssetFetchStatus` 12 новых id = Success, доски на витрине целые → Daniil сохраняет place.
Если после перезапуска Studio **и старые** меши станут Success — значит виновата была сессия Studio; замену всё равно стоит сделать (геометрия та же).

## 3. Предзагрузка
- `python3 tools/gen_preload_list.py` перезапущен: 78 картинок / 58 звуков / 3 трека (изменился 1 звуковой id — правка sound, учтена).
- Сверка с п.1: все id `workspace.VfxShowcase` покрыты (0 непокрытых); `Lobby` = Persistent (реплицируется целиком, PreloadAsync по нему полный); все 6 папок Assets (Boards, Gear, BoardParts, Vfx, FxPreview, Props) предзагружаются целиком как инстансы (меши + текстуры + SA + частицы). Иконки/FX/скайбоксы — PreloadList.
- Экран ждёт `Preloader.Done()` (все задачи PreloadAsync, включая id из PreloadList, а не только модели) или `Timeout = 20 с`. Генератор/список/вид экрана не менял — дописывать нечего.
- Риск: у Daniil в Studio сеть сбоит → упирается в таймаут 20 с, и доски догружаются уже в лобби. Битые ассеты экран не держат (Failure считается «готово»), т.е. экран загрузки битый меш не вылечит — только замена.

## Studio
Только чтение в чужом Play (Client/Server), временные LoadAsset-модели уничтожены, в place ничего не изменено, своего Play не было, Place не сохранён; SkipLoading/RideDevAutoStart/Armed не трогал. Blender: работал во временной сцене открытого boardsC.blend (append → экспорт → удалено, файл не «грязный»); 2 вызова фонового Blender не ответили за 80 с — если досчитаются, перезапишут те же fix2/*.fbx тем же содержимым.

## NeonViper (12.11, 3d-neonviper)
**Итог: Failure не воспроизвёлся — перезаливка не понадобилась.** Заявка (ui_phone_audit №20: «меши NeonViper Failure») относится к сессии Studio с битой сетью, как описано выше.
- Play ≤40 с, без SkipLoading, Client: `PreloadAsync` + `GetAssetFetchStatus` по всем 79 MeshPart `Assets.Boards` (30 досок) = **79 Success, 0 Failure/None**. NeonViper: Board 137782660418561, Neon 94054697580299, Neon2 90334976057349 — Success; Board TextureID 91779846129943 — Success; `AssetService:CreateMeshPartAsync` на клиенте OK (размеры верные 1.71×0.62×5.97).
- Расширенно: все MeshPart `ReplicatedStorage` + `workspace` (Lobby, VfxShowcase, Gear, Props) = **507 Success, 0 прочих**. Замена fix2 (6 досок) в place уже есть и держится (Cloud/Shark/IceBlade/Crystal/GalaxyWhale/WeeklyTiger — новые id, Success).
- Клон NeonViper в ViewportFrame (как BoardView): все 3 части загружены, bounding box нормальный. Глазами кадр не снят (screen_capture не работает), код BoardView/Shop дефектов не показал.
- Подготовка на случай повтора: вызов фонового Blender (сдвиг вершины 0 +0.0001 и экспорт Seraph/NeonViper/Kraken/Mecha/VoidReaper/Phantom/Celestial из boards4.blend в assets/models/fix3) не ответил за 80 с и файлов не создал; ничего не залито, MeshId не менялись.
- Если Daniil снова видит пустую доску — это сессия Studio (перезапустить Studio; Failure кешируется на сессию). Тогда нужно открыть Play и сразу снять `GetAssetFetchStatus`; если Failure сохранится после перезапуска — повторить процедуру fix2 для boards4.
- Studio: Play без SkipLoading, только чтение, тест-GUI удалён; SkipLoading/RideDevAutoStart/Armed = nil; Place не сохранён. Чужая текстура частиц 127699514777871 (см. п.1) не трогалась.
