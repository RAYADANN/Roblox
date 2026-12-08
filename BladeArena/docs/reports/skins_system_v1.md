# Система модельных скинов + 5 скинов куная в игре — v1 (skins-sys, 20.11)

Studio: только «Blade Arena». Лок `skins-sys 14:52 мск`, снят. Place НЕ сохранялся (модели скинов есть только в открытом месте Studio — **lead: сохранить место**). Ничего не удалялось, Blender не трогал.

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363; все Approved)
| Скин | Model asset | Decal asset | Image id (TextureID) | Длина, studs |
|---|---|---|---|---|
| Grave | 122290827785399 | 134286773629312 | 105924798305697 | 1,40 |
| Mecha | 109570262602200 | 95159321387106 | 105402016593246 | 1,39 |
| Abyss | 105075398338925 | 99562469985083 | 125546033127073 | 1,33 |
| Oni | 110876861402968 | 101873560060523 | 95327774490362 | 1,52 |
| Celestial | 126967984657158 | 135136859990847 | 118934529768565 | 1,42 |

`ReplicatedStorage.Assets.KnifeSkins.Kunai.<Skin>`: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) > `Glow` (Neon, цвет из отчёта 3d), `Gem` (Neon), `Outline` (18,14,38, DoubleSided=false) + `Grip/Tip/TrailA/TrailB`. Масштаб 0,0406, поворот и pivot сняты с `Assets.Knives.Kunai`: Grip, Tip, TrailA/B совпадают с базовым кунаем до 1e-7 (проверено). SurfaceAppearance не используется (как в import v1). Атрибуты модели `Source`, `Rarity = "Rare+"`.

## 2. Код
- `src/shared/combat/KnifeModel.luau` — `clone(knifeId, skin?)` / `info(knifeId, skin?)`: модель скина, если есть, иначе базовая; ключ `"Kunai@Grave"` (`key/split/skinOf/skinTemplate/listSkins`), кэш по ключу, флаг `info.animated`; клон регистрируется в анимации деталей (только клиент).
- **Новый** `src/shared/combat/KnifeSkinAnim.luau` — атрибут `Anim` = Spin/Float/Orbit/Sway (+ AnimSpeed/AnimAmp/AnimAxis/AnimPhase/AnimCenter), один `BindToRenderStep`, `BulkMoveTo`, пропуск невидимых (за камерой, > 140 studs, прозрачные, пул под картой), учёт ScaleTo вьюмодели, снятие по Destroying.
- Где берётся скин: вьюмодель `ViewmodelKnives` (+ пересборка по `KnifeSkin` в `Viewmodel`), свой бросок `CombatClient` (ключ с скином), чужой `CombatNetClient` (атрибут бросившего), 3-е лицо `HeldKnives` + `ThirdPersonAnims` (пересборка), нож в трупе `KillResolver/BodyKnives` (сервер), превью Loadout (`ItemViewport` через id = ключ).
- Loadout: `LoadoutConfig` — SKINS = модельные скины (`SkinModels`), у каждого ножа бесплатный «Default» (базовая модель); прежние KnifeFx-скины (QuartzWhite…JadeDragon) убраны. `LoadoutLogic` — `skins[knife]`, `skinFor`, `skinName`; смена ножа возвращает его скин; sanitize чистит старые KnifeFx-id. `LoadoutServer` ставит `KnifeSkin` на Player/персонажа, `KnifeFx` больше не ставит. `PlayerData` — `skins = {}`. UI: `LoadoutView` (вкладка SKINS — только скины надетого ножа, счётчик «N / 6»), `ItemCard`/`PreviewPanel`/`RightPanel` (3D-миниатюры и превью = модель скина), `MockLoadout`. Zap не менялся.
- `tests/LoadoutLogic.test.luau` +2 теста (скины). Lune под рукой нет (скачивание заблокировано) — та же логика прогнана в Studio через execute_luau: всё совпало.
- `docs/contracts.md` — раздел «Модельные скины ножей».

## 3. Временные редкости/цены (решает Daniil)
Все 5 — класс «Rare+» (`tier`): Grave, Mecha — Rare (2 500 / 25); Oni — Epic (4 000 / 40); Abyss, Celestial — Legendary (6 000 / 60). Продаются в Shop.

## 4. Проверка (4 коротких Play, 0 ошибок скриптов)
- Сервер: KnifeSkin по очереди Grave→Celestial — вьюмодель пересобирается (2× модель скина, TextureID скина); бросок — в `workspace.KnifeFX` летит модель `Celestial`.
- Покупка + надевание всех 5 через Zap (LoadoutBuy/LoadoutEquip, монеты и гемы): у Player и персонажа `KnifeSkin` = скин, вьюмодель = этот скин (5/5).
- Экран Loadout (рендер LoadoutScreen в Play): вкладка SKINS — карточки Default, Grave, Mecha, Oni, Abyss, Celestial, в ViewportFrame модели скинов, превью «Celestial · LEGENDARY KNIFE SKIN · 6,000 / 60», вкладка-миниатюра SKINS = надетый скин.
- Анимация деталей (временные атрибуты в Play на Celestial): Float сдвиг 0,047, Spin 79°, Orbit 173° за 0,25 с; нож за 400 studs — 0° (пропущен).
- Консоль: только старые «Failed to upload TexturePack» (6 SurfaceAppearance в `ServerStorage._ImportTmp` из import v2) — не скрипты.
- **Скриншотов нет:** Studio в этот момент не рендерил (RenderStepped = 0, screen_capture — таймаут 80 с). Посмотреть глазами в Play: B → SKINS.

## 5. Замечания
1. У 5 скинов нет отдельных анимируемых мешей (нимб Celestial слит с Glow). Чтобы нимб парил/крутился, 3d: отдельный меш `Halo` с атрибутом `Anim` (контракт готов).
2. След ножа (CombatFx) красится по KnifeFx; у скинов — шаблонный цвет. Можно брать цвет из `Glow` скина — по решению lead/vfx.
3. Celestial шире (0,57 studs крыльями), Oni длиннее (1,52) — посмотреть в руке.

## 6. Цвет следа из модели ножа/скина (trail-color, 20.11)
`src/client/vfx/CombatFx.luau`: `skinTrailColor(model)` теперь берёт цвет в порядке: 1) атрибут `TrailColor` (Color3) на модели ножа/скина (или на её детали `Glow`); 2) цвет детали `Glow` модели (`Assets.KnifeSkins.<Нож>.<Скин>` / `Assets.Knives.<Id>`; пул клонирует именно их, поэтому работает и для своих, и для чужих бросков); 3) прежний путь `Assets.KnifeFx.<скин>` (`legacyTrailColor`); иначе шаблонный цвет. Скин-нож красит все три ленты (KnifeTrail, Glow, Air) как раньше (`tintTrail`).
Отладка: `workspace:SetAttribute("DebugTrailColor", true)` — в лог пишется `[CombatFx] trail color <модель> -> <цвет>`. `docs/contracts.md` («След ножа») ещё описывает старый путь KnifeFx — поправить по решению lead.
Проверка (Play ~15 с, 0 ошибок скриптов): Kunai -> 0.188, 0.886, 1; Kunai/Grave -> 0.345, 1, 0.165; Dragon -> 0.188, 0.886, 1 (у Dragon в Studio Glow пока того же цвета, что у Kunai); реальный бросок Kunai — тот же цвет. Place не сохранялся.
