# Витрина Robux-досок «PREMIUM BOARDS» (builder-robux-showcase, 11.11)
Place НЕ сохранён (сохраняет Daniil). Снимок «до»: `ServerStorage._Snapshots.robux_showcase_before` (старая витрина BOARDS + сугроб Drift_B, теги сняты).

## 1. Референсы (`docs/references/robux_showcase/`)
Кадры — реальный геймплей (авто-кадры YouTube maxres1–3; yt-dlp из контейнера блокируется проверкой «not a bot», поэтому без выбора таймкода).
| файл | игра / видео | ценное |
|---|---|---|
| 01_BladeBall_lobby_crates_row | Blade Ball, youtu.be/lRWkmQwF6ek (Halloween-апдейт) | ряд кейсов на приподнятом помосте с неон-кантом, парящая надпись группы «SWORD CRATES», у каждого предмета тёмная бирка с именем; стоит сразу у спавна, сбоку от основного пути |
| 02_BladeBall_item_glow_closeup | Blade Ball, youtu.be/bAF9gpT00bM (Eclipse Crate) | дорогой предмет = свечение цвета редкости + частицы вокруг |
| 03_Rivals_lobby | RIVALS, youtu.be/9Hj9sNf5GiE (Christmas update) | лобби: яркий акцент-логотип, всё остальное спокойное |
| 04_Rivals_bundle_item_showcase | RIVALS, там же | предмет крупно, медленно вращается, плашка «Included in the Legendary Crystal Bundle» |
| 05_Rivals_shop_bundles | RIVALS, там же | магазин: зелёная ценовая пилюля, бейдж выгоды |
Честно: кадров именно «постамент в лобби» крупным планом не добыл (нет таймкодов), PS99 / Kart Arena — в выдаче только кадры геймплея без лобби.

5 наблюдений:
1. Платное ставят у спавна, сбоку от главного пути — видно сразу, но путь к игре не перекрыто.
2. Группа объединена одной крупной надписью над ней (SWORD CRATES) + помост с неон-кантом — читается как «магазинный уголок».
3. Предмет в 2–3 раза крупнее обычного, медленно вращается, редкий — со свечением и частицами.
4. Над/перед предметом — тёмная бирка: имя белым, редкость цветом, цена в зелёной пилюле.
5. Свет — цвет редкости на самом предмете/кольце, а не прожекторы на всю площадь: лобби остаётся светлым.

## 2. Что построено — `workspace.Lobby.RobuxShowcase` (ModelStreamingMode = Atomic)
- Место: справа от дорожки DROP IN, центр (32, Y0, 12131), площадка повёрнута лицом к спавну (yaw −23°). Со спавна ~65 st, в кадре сразу справа от арки. Путь спавн → DROP IN свободен (край помоста x ≈ 12, дорожка x ≤ 10).
- **Старая витрина BOARDS (Cash) перенесена** на (80, 12124), развёрнута к спавну (зона BOARDS из `LobbyInteract` строится от Deck — едет вместе). Сугроб Drift_B сдвинут на (112, 12138). Пересечений нет (проверено GetPartBoundsInBox).
- Помост 40×24, тёмно-синий пластик со студами, золотой неон-кант, ступень спереди; арка на 2 столбах с баннером **PREMIUM BOARDS** (SurfaceGui, золото, обе стороны), верх ~33 st.
- 5 постаментов (слева направо от зрителя): **Celestial** (Mythic) · **Phantom** (Mythic) · **SECRET CASE / Prism Seraph** (центр, сзади, выше и шире) · **Comet** (Legendary) · **Neon Viper** (Epic). Ped_<Id>: база, колонна, неон-кольцо цвета редкости (Theme: Epic #B054FF, Legendary #FFAA1C, Mythic #FF3B5C; Secret — радужный перелив + кольцо на полу), белая крышка, мягкий Beam-луч вверх цвета редкости, PointLight в доске (Range 12, без теней).
- Доски — клоны `Assets.Boards`, ×2.2 (Seraph ×2.4), стоймя (нос вверх), высота 12–14.5 st. Seraph — частицы-искры радугой.
- BillboardGui `PriceSign` над каждой доской (в студах 6.4×3.2, Secret 7.6×3.6; MaxDistance 170): имя, редкость цветом, зелёная пилюля «R$ 799». Цена берётся из `ProductConfig` на клиенте (атрибут `ProductKey`), в Edit — текущие 199/449/799/1499/99.
- `ShowcaseSpin` (Script, RunContext = Client, внутри модели): вращение досок 30–40°/с + покачивание, Anim-части (нимб/призма Seraph, орбита Celestial) по атрибутам Spin, перелив HueCycle, радуга колец/надписей Secret, обновление цены. Работает только при камере ≤ 260 st. Сервер ничего не крутит.

## 3. Подход / клик → магазин
- 5 зон `Zone_<Id>` (8×12×8, перед постаментом, невидимые): тег `LobbyInteract`, `Opens = "Shop"`, `Label = "TAP TO BUY"`, **`Section` = "Boards" / "Cases"**, **`Product` = "Board.NeonViper" … / "Case.Secret.1"**. Работает сейчас: вход в зону открывает SHOP (Featured), выход закрывает; ProximityPrompt «Open» — тап/E.
- `Opens = "Shop:Boards"` не использовал: `LobbyInteract` такие id отбрасывает (warn), зона бы не работала.
- **Добавлена `Lobby.Zone_Shop`** (как у fallback, на Doormat хижины SHOP): `LobbyInteract` не строит fallback для id, у которого уже есть зона, — без неё хижина SHOP перестала бы открываться.
- **Для ui (1–2 строки в `LobbyInteract`):** при открытии передавать `WindowStore.open(opens, { section = part:GetAttribute("Section"), product = part:GetAttribute("Product") })`; в `Shop` — проскроллить к разделу `Boards`/`Cases` (разделы в магазине уже есть) и подсветить карточку `product`.

## Play (1 заход ~60 с, Stop)
- Витрина на клиенте есть, доски вращаются (проверено изменением RightVector), Secret-кольцо переливается, цена из ProductConfig подставлена.
- Вход в Zone_Phantom → открылся SHOP; выход → закрылся. Prompt + LobbyHint созданы на всех 5 зонах и на Zone_Shop.
- Нюанс: при входе в игру само открывается DAILY (UiRoot, известно) — пока оно открыто, зона окно не заменяет.
- Консоль: ошибок скриптов нет; шум как раньше (SslConnectFail, Asset permission, DataStore в Studio).
- RideDevAutoStart / Armed = nil (не трогал).

## Кадры
- `shots/robux_showcase_spawn.jpg` — вид со спавна в Play (витрина справа от DROP IN).
- `shots/robux_showcase_close.jpg` — крупно, Edit (таблички, кольца редкости).
- `shots/robux_showcase_shop_open.jpg` — подход к Phantom открыл SHOP.

## Слабые места
1. Таблички в студах — со спавна (65 st) на телефоне мелкие; читаются с ~30 st. Можно сделать их в пикселях с мин. размером — но тогда налезают друг на друга издали.
2. LobbyHint «TAP TO BUY» (жёлтый, AlwaysOnTop) появляется поверх низа досок вблизи — хорошо бы опция `HideHint`/свой стиль в LobbyInteract (ui).
3. Помост тёмно-синий и плоский; Beam-лучи днём почти не видны. vfx: искры/конфетти над Secret, блик-«sweep» по доскам.
4. Магазин открывается на Featured, не на товаре — ждёт ui (см. п.3).
