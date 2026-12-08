# 3d-import v2 — ножи H (v4) и I–M (v5) в Roblox (20.11)

## 1. Загрузка (Open Cloud, аккаунт Daniil users/7814861363; все Approved)
| Нож (Id) | Файл | Model asset | Decal asset | Image id (TextureID) |
|---|---|---|---|---|
| RoyalStiletto (H) | knives_v4/Knife_H_v4.fbx | 88302529717322 | 100830119593627 | 86141871626407 |
| Hunter (I) | knives_v5/Knife_I_v5.fbx | 132405373745498 | 87468718801815 | 133202888727364 |
| Fang (J) | Knife_J_v5.fbx | 126506393485946 | 106953945558972 | 125427917661131 |
| Tanto (K) | Knife_K_v5.fbx | 101499513705814 | 95918963053658 | 102768604231608 |
| TwinFang (L) | Knife_L_v5.fbx | 124033432442494 | 124940519483200 | 131460993007514 |
| Dragon (M) | Knife_M_v5.fbx | 85921102659889 | 99037537209816 | 94043701754454 |
Текстуры залиты как Decal, Image id получен через game:GetObjects. D–G (v4) не загружались.

## 2. Модели ReplicatedStorage.Assets.Knives.<Id> (только в месте Studio, place не сохранён)
Id сверены с LoadoutConfig: RoyalStiletto, Hunter, Fang, Tanto, TwinFang, Dragon.
- Структура как у Kunai/Tactical: `Body` (MeshPart, PrimaryPart, SmoothPlastic, белый, TextureID) > `Glow` (Neon 48,226,255), `Gem` (Neon: H 255,60,140 / I 255,138,28 / J 255,74,26 / K 24,240,138 / L 160,76,255 / M 255,36,64), `Outline` (SmoothPlastic 18,14,38, DoubleSided=false) + Attachment `Grip`, `Tip`, `TrailA`, `TrailB` (в Body, координаты из отчётов 3d_knives_v4/v5).
- Все части Anchored, без коллизий/запросов/касаний/тени, Massless. SurfaceAppearance не используется (меши взяты из импортированных моделей, SurfaceAppearance вынесены в ServerStorage._ImportTmp, удаление не делалось).
- Масштаб 0,0406 (как Kunai), ориентация та же (клинок -Z, ширина Y, толщина X), Grip в (0,0,0) = pivot (PivotOffset Body). Длина, studs: Kunai 1,40 / Tactical 1,18; RoyalStiletto 1,45, Hunter 1,33, Fang 1,34, Tanto 1,38, TwinFang 1,47, Dragon 1,46.
- Старого Default/заглушки не затронуто; DefaultKnifeId остаётся Kunai.

## 3. Проверка Play (один запуск)
- Client: для каждого KnifeId (атрибут LocalPlayer) вьюмодель содержит 2 модели с нужным именем, заглушки нет; KnifeModel.info даёт template = модель ножа. KnifeFx-скин (QuartzWhite) в Play подменяет TextureID/цвета Body, Glow, Gem — так задумано.
- KnifeFlights.launch для всех 6: модель в workspace.KnifeFX создаётся (по 1 на нож). Сервер: Player/Character KnifeId выставлены (как LoadoutServer.apply).
- Консоль: 0 ошибок скриптов. Предупреждения «Asset content representation is being generated» для новых Image id (свежезагруженные ассеты, пройдёт сами). Остаётся старое «rbxassetid://203785492 Asset type does not match».
- Loadout-превью (ItemViewport) использует тот же KnifeModel.clone; отдельный визуальный прогон превью не снимался (скриншоты не требовались).

## 4. Замечания
1. Текстуры могут сначала показаться серыми/пустыми 1–2 мин после загрузки (генерация представления) — перепроверить на глаз.
2. Заметил: в месте остаётся пустой Folder ServerStorage._ImportTmp (+6 SurfaceAppearance), можно удалить вручную.
3. TwinFang: клинок идёт и назад от хвата (grip ближе к центру), поэтому во вьюмодели он визуально «глубже в кулаке»; при необходимости подстроить через Pose.Knife.

Замок Studio снят.
