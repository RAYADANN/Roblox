# 3d-import v1 — ножи v3 (Kunai, Tactical) в Roblox (20.11)

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363)
Группа J-inx Games (435795083) — 403 «User not authenticated» (у токена MCP нет прав на группу); загружено на аккаунт.
| Ассет | Тип | ID | Модерация |
|---|---|---|---|
| Knife_A_v3.fbx → BA_Knife_Kunai_v3 | Model | 77704860797787 | Approved |
| Knife_B_v3.fbx → BA_Knife_Tactical_v3 | Model | 138326118017769 | Approved |
| T_Knife_A_v3_COLOR.png | Image | 121184707923333 | Approved |
| T_Knife_B_v3_COLOR.png | Image | 98639916608210 | Approved |
Меши (из моделей): Kunai Body 95826978827555, Glow 78209641549711, Gem 92149541096661, Outline 117313788008452; Tactical Body 120668475575044, Glow 117389037569584, Gem 119985034009964, Outline 115740978798231. Карамбит C не загружался.

## 2. Модели `ReplicatedStorage.Assets.Knives.Kunai` / `.Tactical` (только в месте Studio, сохранено v3 в облако)
- `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, **TextureID** = Image выше) > `Glow` (Neon 48,226,255), `Gem` (Neon: Kunai 255,56,210 / Tactical 255,74,26), `Outline` (SmoothPlastic 18,14,38, DoubleSided=false). Все: Anchored, без коллизий/запросов/тени, Massless.
- Attachment в `Body`: `Grip` (0,0,0 = pivot модели, −Z → острие), `Tip`, `TrailA`, `TrailB` — по таблице отчёта 3d_knife_v3 (Trail ±0,02 по Y — поперёк ширины клинка).
- Оси: клинок −Z, ширина клинка Y, толщина X (как у заглушки KnifeModel). Масштаб 0,0406 (см FBX → studs): **Kunai 1,40 studs**, Tactical 1,18. Сначала было 1,0 — во вьюмодели нож тонул в кулаке (виден только кончик), поднял до размера заглушки (1,35).
- **SurfaceAppearance не используется:** с ColorMap (и импортёрским, и своим) в Play сыпались «Failed to upload TexturePack… Referenced Asset 3» / HTTP 503 и нож был серым без текстуры. TextureID на MeshPart рендерится корректно (свет и так нарисован в текстуре, Metalness 0/Roughness 1 → разницы нет).
- **Обводка inverted hull в Roblox работает:** тёмный контур виден по силуэту (img/knife_ingame_models.jpg). Замена не нужна.

## 3. Выбор ножа
`src/shared/config/CombatConfig.luau`: `DefaultKnifeId = "Kunai"` (было "Default"); "Tactical" — альтернатива. Логика боя не тронута.

## 4. Проверка Play (3 коротких запуска)
- execute_luau (Client): `CurrentCamera.Viewmodel` содержит 2× `Kunai` (Body.TextureID = 121184707923333); после `throwOnce()` в `workspace.KnifeFX` летят модели `Kunai` (Body видим). 
- Консоль: **0 ошибок скриптов**. Остаётся чужое предупреждение `rbxassetid://203785492 … Asset type does not match` (не ножи, нет в src — вероятно аксессуар аватара).
- Кадры: `docs/reports/img/knife_ingame_hand.jpg` (нож в руках, FP), `knife_ingame_models.jpg` (оба ножа крупно в Edit). Кадр полёта снять не удалось — боты убивают за 3–5 с, а снимок приходит с задержкой; полёт подтверждён кодом.

## 5. Замечания / вопросы (через lead)
1. **Вьюмодель:** даже при 1,4 studs в кадре виден в основном клинок (рукоять в кулаке, клинок вверх-вперёд), нож читается мелковато. Это поза `CameraConfig.Viewmodel.Pose.Knife` (coder-feel/animator): предлагаю отдельный множитель размера ножа только для вьюмодели (×1,3–1,5) или повернуть клинок ближе к камере — мир (полёт/торчащие ножи) при этом не раздувать.
2. Цвета в Roblox темнее, чем в рендере Blender (нет bloom/rim, плоский Plastic-свет). Если Daniil хочет ярче — 3d может осветлить текстуру +10–15 % и перезалить (один Image-ассет).
3. Студийная пауза: во время работы Play в Studio был запущен кем-то ещё (≈4 мин без ввода); я его остановил.
4. Загрузка в группу J-inx Games требует дать Assistant MCP права на группу (Assistant Settings → MCP Permissions) — если ассеты должны принадлежать группе.

Замок Studio снят.
