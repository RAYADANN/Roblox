# VFX: эффекты на ноже v4 — метод Snowboard (vfx-v4, 21.11)

Задача Daniil: «в Snowboard эффекты хорошие, здесь плохие — почему? Сделать на примере топовых игр, средний уровень, несколько вариантов в Roblox».
Разбор «почему»: `docs/reports/vfx_v4_why.md` (коротко: на ноже рисовали свои PIL-текстуры и строили ореол из Highlight/Neon/Beam-капсул; Snowboard стал хорошим, когда перешёл на текстуры художников из Creator Store).
Studio: только «Blade Arena». Лок 13:39–13:54 мск, очищен. **Place не сохранялся. В Roblox ничего не загружено, своих картинок нет.** В игру по умолчанию **не подключено**.

## Где смотреть
- **Витрина:** `Workspace.VFX_Showcase.KnifeFx_v4` — тёмный задник над картой (центр 0, 228, −80), 5 колонок × 2 ножа ×3: **верх — базовый Kunai, низ — Celestial**. Подписи «№ имя / редкость · референс».
  Камера: общий план (0, 228, −40) → (0, 228, −80); крупно — (x, 232.3, −73.5) → (x, 232.3, −80), x = −26 / −13 / 0 / 13 / 26.
- **Edit:** плагин BA VFX Preview подхватывает витрину сам — в модели лежит `PreviewDriver` (крутит анимацию и эмитит частицы вручную, т.к. Studio не симулирует Rate в Edit). Trail-дуги Tempest в Edit не рисуются — смотреть в Play.
- **Play:** `ShowcaseFx` (Script, RunContext=Client) запускает анимацию витрины.
- **Кадры:** `docs/reports/img/vfx_v4_1_VioletFlame.jpg`, `_2_Starfall.jpg` (снят до снижения яркости звёзд br 1.4→0.9), `_3_ThunderEdge.jpg`, `_4_TempestArc_edit.jpg` (в Edit, без дуг), `_5_VoidInk.jpg`, `_0_VioletFlame_first_pass.jpg` (первый проход — «облако», исправлено).
- **Код:** `src/shared/vfx/KnifeFxV4.luau` (Rojo → `ReplicatedStorage.shared.vfx.KnifeFxV4`), копия `tools/vfx/knife_fx_v4/KnifeFxV4.luau`. (`tools/vfx/knife_fx_v4/_install.luau` — не используется, черновик установщика.)

## Референсы
Hypershot (кадры/видео Daniil, `docs/references/vfx/hypershot/`): **Violet Flame** — фиолетовые языки пламени и дымка по всему оружию + звёздочки; **Embossed Flowers / Cosmic Night** — разноцветные блёстки-звёзды, мерцание. RA Mythic Tempest (`references/vfx/top_fx/ra_tempest_fp_*`) — дуги ветра вокруг оружия в FP. Snowboard v3 (`Snowboard/docs/references/vfx_v3/`): JJS «чернильный» дым, Sol's RNG лучи/молнии, TSB золотые блики.

## 5 вариантов
| # | Имя (Id) | Редкость (предл.) | Слои (все текстуры — Creator Store) | Ритм |
|---|---|---|---|---|
| 1 | **Violet Flame** (`VioletFlame`) | Legendary | аниме-пламя flipbook 4×4 с поверхности клинка+гарды (за клинком, чтобы нож читался); языки на острие; тёмная фиолетовая дымка (не светится); звёзды-блики; мягкое гало | пламя непрерывно, поднимается вверх |
| 2 | **Starfall** (`Starfall`) | Epic | мерцающие 4-лучевые звёзды 3 цветов (золото/розовый/циан) по клинку; звёздная пыль; туманность-гало индиго→розовый; большая звезда-блик на острие | блик раз в ~2.4 с |
| 3 | **Thunder Edge** (`ThunderEdge`) | Legendary | 2 Beam-молнии BertoVFX по кромкам к острию (форма меняется каждые 0.045 с, иногда гаснут); треск flipbook-молний 2×2; искры с острия; голубое гало | искры раз в ~0.9 с |
| 4 | **Tempest Arc** (`TempestArc`) | Mythic | 2 Trail-дуги кружат вокруг клинка в противофазе (белый→циан, сужение); полумесяцы-смазы flipbook; штрихи ветра; бирюзовое гало | орбита ~1.2 об/с, дуга «ходит» вдоль клинка |
| 5 | **Void Ink** (`VoidInk`) | Mythic | чёрно-фиолетовый «чернильный» дым flipbook (не светится — читается на светлой карте); маджента-искры разлома; маджента-гало; блик на острие | блик раз в ~3 с |
У всех ещё перекраска Neon-деталей ножа (Glow/Gem) под цвет эффекта, откатывается в `clear`.

Текстуры (id → что): FireAnime 16676544947, Smoke 16669188960 (4×4), Bolt2 16951505034 (2×2), Crescent 12542784457 (4×4), Sparkle 1053546634, Spark 8037777212, Streak 10439119562, Glow 1075864321, BoltBeam 6192240017 (BertoVFX «Random Lightning»). Пак «VFX PACK» Euphoric Games (112672322113504) + Roblox Particle Pack — те же, что в Snowboard FxPro; проверены PreloadAsync в Blade Arena (все Success). Найдено: Sparkle с LightEmission < 1 даёт серые квадраты — у звёзд стоит LE 1.

## Первое лицо / прицел / телефон
- Проверено в Play: `KnifeFxV4.apply` на оба Kunai во вьюмодели (`Workspace.Camera.Viewmodel`) — масштаб определился сам (0.315), ошибок нет. **Кадра в FP нет** — бот убил игрока за 12 с, оба снимка — экран ELIMINATED. Нужна быстрая проверка вживую.
- Всё держится вокруг ножа (пламя/дым поднимаются ≤ ~0.5 длины ножа), основные слои `LockedToPart` — не размазываются по экрану при повороте камеры; к центру экрана ничего не летит.
- Бюджет на нож (Rate×Lifetime): Violet Flame ~37 частиц, Starfall ~30, Void Ink ~22, Tempest ~7 + 2 Trail, Thunder ~6 + 2 Beam. Без PointLight, без Highlight. `opts.lite = true` → частиц ×0.4 (чужие/летящие ножи).

## Для coder (если Daniil выберет)
```lua
local KnifeFxV4 = require(ReplicatedStorage.shared.vfx.KnifeFxV4)
KnifeFxV4.apply(knifeModel, "VioletFlame")          -- после ScaleTo вьюмодели; {lite = true} для чужих
local conn = KnifeFxV4.run(knifeModel)             -- анимация (Heartbeat), отключить при уничтожении
KnifeFxV4.setVisible(knifeModel, false)            -- при броске (нож скрыт)
KnifeFxV4.clear(knifeModel)
```
Масштаб берётся из Grip→Tip (у моделей ножей `GetScale()` ненадёжен: Kunai 0.04, скины 1), поэтому работает на любом скине куная и в любом масштабе. Объём клинка — невидимый Massless Part на Weld (CanCollide/CanQuery/CanTouch = false).

## Проверка
- Edit: модуль компилируется, витрина 10 ножей, PreloadAsync текстур — 0 ошибок.
- Play ~25 с (чуть дольше 20 — ждал респаун для кадра): **0 ошибок от KnifeFxV4/ShowcaseFx**. В логе только старое: TexturePack «Referenced Asset 3», ContentId 203785492, DataStore Studio.
- Удалено только своё за эту сессию: первая сборка витрины с ошибкой масштаба (ножи ×74) и её дубли — в проекте ничего не удалялось.

## Честно: слабые места
1. **Galaxy нет в place** — в `Assets.KnifeSkins.Kunai` только Grave/Mecha/Abyss/Oni/Celestial; Galaxy лежит FBX в `assets/models/kunai_skins_v2/` (импорт — работа 3d). Вместо него — Celestial. Эффекты от формы ножа не зависят — на Galaxy встанут без правок после импорта.
2. Кадры Edit — застывший момент; пламя/дым/дуги в движении смотрятся иначе, судить лучше в Play или плагином.
3. Violet Flame на кадре ещё ближе к «фиолетовому облаку», чем к отдельным языкам Hypershot; можно сделать языки крупнее и реже.
4. Нет FP-кадра (см. выше) и звуков.

## Вопросы к Daniil
1. Какие из 5 оставить / на какие скины и редкости?
2. Импортировать Galaxy (3d) и повесить эффект на него?
3. Включать ли эффект в руке по умолчанию (сейчас нет)?
