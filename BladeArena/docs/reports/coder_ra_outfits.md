# coder-ra: наряды RA в матче, аватарки, дебаг подиума (27.11)

## 1. Внешность в матче
- Набор `tools/bots/ra_outfits.luau` перенесён в Rojo: `src/shared/config/BotOutfits.luau` (+ `FolderName`, `attrFor`; в `SetAccessories` добавлен `Order` — без него Roblox ругался).
- Новый `src/server/match/OutfitService.luau`: **наряд = номер места в составе (слот 1..8)** → у 8 участников 8 разных нарядов; игрок, вытеснивший бота, получает его наряд; ушёл — бот того места снова в нём. Вне состава (перебор) — по UserId.
- Боты: `BotFactory.describe` → `OutfitService.describe` (флаг `BotConfig.UseRaOutfits`, false = старая палитра).
- Игроки: `AvatarNormalizer.loadCharacter` — в составе матча наряд RA, в лобби свой аватар (флаг `AvatarConfig.MatchOutfits`).
- Хитбокс не тронут: масштабы/части тела из AvatarConfig, хитбокс по именам частей (CombatConfig.StandardHitbox). Аксессуары (волосы/брови): CanCollide/CanQuery/CanTouch = false, Massless (боты — шаблон, игроки — PlayerSpawner.onCharacter).
- Клиенту: `ReplicatedStorage.BA_Outfits` — 8 готовых моделей `Outfit<i>` (собираются один раз на старте сервера) + атрибуты ключ участника → наряд.
- Подиум (`VictoryStage`): живые модели уже в нарядах; запасной вариант (боец мёртв/вышел) теперь клон его наряда из BA_Outfits, а не аватар с сайта.

## 2. Аватарки (TopBar, Scoreboard, DeathCard/killer, MatchEnd — все через `HudKit.Avatar`)
- Игрок (UserId > 0) — headshot его настоящего аватара Roblox (как было).
- Бот (и тестовый игрок Studio) — снимок головы его наряда RA во ViewportFrame из BA_Outfits (раньше — с живой модели, мог пропадать).
- Красная заливка убрана: единый фон `HudKit.C.avatarBg` (#4A5060) в TopBar и карточке убийцы; своя плитка по-прежнему синяя. Свет вьюпорта снижен (кожа не выгорала в белый).

## 3. Дебаг превью конца матча (только Studio)
`src/client/dev/MatchEndPreview.luau`, подключён из ArenaBridge. В матче: **F6** — экран итогов + подиум сразу (текущие участники, меньше 3 — фейковые); **F7** — сцена VictoryStage_A ↔ VictoryStage_B (пересборка без шторок); **F6 повторно / Esc** — закрыть. Подпись сцены сверху по центру. В лобби не показывается (так устроен MatchEnd). Закрытие сбрасывает ленты килфида (как начало матча) — только дебаг.

## Проверка (Play)
8 нарядов на ботах, игрок в матче в наряде места вытесненного бота, волосы на голове, аксессуары без коллизий; F6/F7/Esc работают; новых ошибок нет (TexturePack, DataStore, asset 203785492 — были раньше).
Скрины: img/coder_ra_bots_outfits.jpg, img/coder_ra_topbar.jpg, img/coder_ra_podium_debug.jpg.

## Замечания
- Персонажи на подиуме (особенно в сцене B) пересвечены bloom/светом сцены — это свет сцены строителя, не код.
- Копии до правок: tools/coder_ra/_old_*. Place НЕ сохранён.
