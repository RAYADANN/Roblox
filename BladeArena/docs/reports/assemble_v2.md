# Сборка 8 скинов v2 + витрина VFX v6 (assemble, 23.11, 19:01–19:22 мск)

Studio: только «Blade Arena». Лок: `assemble 19:01` → по ошибке отпущен в 19:12 и сразу взят снова (`assemble 19:12`), отпущен в 19:22 (сейчас пуст).
Place НЕ сохранялся (**Daniil/lead: сохранить place**). В Roblox ничего не загружал. Существующее не удалял; удалены только мои временные
объекты: `_vmsize_tmp` (замер Area) и `_assemble_tmp` (стенд для кадров скинов).

## 1. Ёлка и Hunter v1 — ЕСТЬ
`Assets.KnifeSkins.Tanto.ChristmasTree` и `Hunter.{Outlaw, Corsair, Mammoth, Antler, Honeyhunter}` в открытом place есть (с Anim-атрибутами). Пересборка не нужна.

## 2. 8 скинов v2 — собраны
`ReplicatedStorage.Assets.KnifeSkins.Hunter.{Vampire, SnowGlobe, Champion, EyeMonster, UFO}`, `Tactical.{Mummy, RoboClaw, Kraken}`.
Структура как у Hunter v1: `Body` (PrimaryPart, SmoothPlastic, белый, TextureID) + прямые дети Body без префиксов (`Glow`, `Gem`, `Outline`,
подвижные части и их `_Glow/_Gem/_Outline`) + Attachment `Grip/Tip/TrailA/TrailB` с базы по мировым CFrame. Атрибуты `Source`, `Rarity = "Rare+"`.
Все части Anchored, без коллизий/запросов/касаний/теней, Massless. Кадр F = CFrame(Grip базы) × поворот Body базы; часть = F × raw.Position·s × raw.Rotation.

| Скин | s (studs/см) | Grip→Tip | Детали | Anim |
|---|---|---|---|---|
| Hunter Vampire | 0.03773 | 0.9584 | 9 | Bats Orbit (0,0,1) 120°/с, AnimCenter; Cape Sway (0,0,1) 0.9 Гц ±5°; Heart Pulse 1.3 Гц 0.12 |
| Hunter SnowGlobe | 0.03686 | 0.9584 | 8 | Key Spin (0,0,1) 90; Snow Spin (0,1,0) 40; Star Pulse 1.6 Гц 0.18 |
| Hunter Champion | 0.03603 | 0.9584 | 6 | Confetti Orbit (0,0,1) 100; Star Spin (0,1,0) 60 |
| Hunter EyeMonster | 0.03654 | 0.9584 | 12 | Iris Float (−1,0,0) 0.45 Гц amp 0.0088 studs; StalksUp Sway (0,1,0) 1.1 Гц ±9°; StalksDown 1.25 Гц ±9°, **AnimPhase 0.5** |
| Hunter UFO | 0.03658 | 0.9584 | 10 | Beacon Pulse 1.5 Гц 0.25; Rings Float (0,0,1) 0.8 Гц amp 0.0219; Saucer Spin (0,0,1) 70 |
| Tactical Mummy | 0.03180 | 0.8522 | 10 | Eyes Pulse 1.4 Гц 0.16; TailA Sway (0,1,0) 0.9 Гц ±7°; TailB 1.1 Гц ±9°, AnimPhase 0.35 |
| Tactical RoboClaw | 0.03156 | 0.8522 | 12 | Core Spin (0,1,0) 180; FingerA Sway 0.8 Гц +4°; FingerB −4° (в такт) |
| Tactical Kraken | 0.03358 | 0.8522 | 10 | CurlA Sway (0,1,0) 0.7 Гц +8°; CurlB −8°, AnimPhase 0.5; Eye Pulse 1.2 Гц 0.12 |
- s = Grip→Tip базы / |Tip скина| (Tactical база 0.8522 — замерил). Kraken: s по |Tip| = 25.38 см (загнутый кончик), Tip-attachment с базы — меш кончика на 0.005 studs короче Tip.
- Оси: Blender X → (−1,0,0), Y → (0,0,1), Z → (0,1,0); pivot = (−x, z, y)·100·s → PivotOffset каждой детали (и детей), у Orbit ещё AnimCenter. Float amp м → studs (×100·s).
- Neon Glow/Gem — по таблице sync_import_v2.md, Outline (18,14,38). Image id: Vampire 138772192707585, Globe 131160709053940, Champion 84228284802840,
  Eye 82034858695433, UFO 76671706167196, Mummy 79348267055351, RoboClaw 130275874235525, Kraken 134382045031944.
- Проверка: остриё Body каждого скина = Tip (0.958 / 0.852), Kraken 0.847.

### ⚠ Текстуры Tactical v2 НЕ грузятся
`ContentProvider:PreloadAsync` → **Failure** для 79348267055351 (Mummy), 130275874235525 (RoboClaw), 134382045031944 (Kraken); у всех Hunter v2 — Success.
Ассеты существуют (Image, создатель MuraMitchiRAYA, декали отдают эти id). Скорее всего картинки ещё на модерации или отклонены. Модели Tactical сейчас
чёрные с неоном — `img/import_v2_tactical.jpg`. Повторно не загружал (запрет). **Lead: проверить статус картинок в Creator Dashboard;** если отклонены — перезалить
(тогда поменять TextureID у всех текстурных деталей трёх моделей и атрибут Source).

### Конфиги
- `src/shared/config/LoadoutConfig.luau` — `SkinModels.Tactical` + Mummy, RoboClaw («Robo Claw»), Kraken; `SkinModels.Hunter` + Vampire, SnowGlobe («Snow Globe»),
  Champion, EyeMonster («Eye Monster»), UFO. Все **Epic, «ВРЕМЕННО»**.
- `src/shared/config/CameraConfig.luau` → `KnifeVisual.Area` (методика knife_visual_mass, сетка 0.015; базы совпали с конфигом 0.146/0.125):
  Vampire 0.178, SnowGlobe 0.167, Champion 0.210, EyeMonster 0.148, UFO 0.128, Mummy 0.140, RoboClaw 0.141, Kraken 0.133.
- Синк в Studio проверен (длина Source = байты файла), оба модуля `require` без ошибок.

## 3. Play (2 запуска) и компиляция
- `loadstring` всех 996 скриптов (ReplicatedStorage, StarterPlayer, ServerScriptService) — 0 синтаксических ошибок (kit/Scroll, kit/VfxBadge, KnifeFxV5 v6, fix4 — чисто).
- Play 1 (~30 с): в Output **0 ошибок** скриптов; клиент `boot complete`, лобби рисуется. Только старое: TexturePack «Referenced Asset 3», ContentId 203785492, DataStore.
  Скин через атрибуты KnifeId=Hunter, KnifeSkin=Vampire → в `Camera.Viewmodel` 2 модели `Vampire` (вьюмодель подхватывает).
- Play 2: клик по PLAY открыл Battle Pass (первый вход) — прокрутка/«+VFX» отрисованы, ошибок нет (`img/import_v2_play_lobby_pass.jpg`). Остановил, в матч не входил.
- **FP-кадров нет** (в матч за 30 с не попасть). Вместо них — кадры моделей в Edit: `img/import_v2_hunter.jpg`, `img/import_v2_tactical.jpg`.
- Третий Play (витрина VFX) длился ~3 мин — дольше лимита, т. к. снимал 8 кадров эффектов (см. vfx_knife_v6.md).

## Нужно от Daniil/lead
1. Сохранить place (модели, витрина v6).
2. Статус картинок Tactical v2 (см. выше).
3. Глянуть FP: Loadout → Hunter/Tactical → новые скины (руки у крупных гард: Champion, Vampire).
