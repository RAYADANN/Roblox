# fx-icons — иконки эффектов и кейсов (12.11)

## Итог
- **Загрузка НЕ сделана**: Open Cloud отказал — папка `C:\Projects\Roblox\Snowboard\assets\icons\fx_final` не в списке одобренных для загрузки (Assistant Settings → MCP Permissions; одобрена только `assets\models`). Копировать файлы в одобренную папку инструмент запрещает. **Нужно: Daniil добавляет `C:\Projects\Roblox\Snowboard\assets\icons\fx_final` в MCP Permissions** → повторить шаг 1.
- Код UI и конфигов готов: предмет/кейс с `Icon` показывается картинкой, без `Icon` — как раньше (процедурное 3D / подарок). Сейчас у всех `Icon = nil` → в игре ничего не изменилось.
- Rojo **не синкает `ReplicatedStorage.Shared`** (CaseConfig/CosmeticConfig в Studio старые; Client синкнулся). Копии в Studio руками не правил. Нужен перезапуск `rojo serve`/переподключение плагина.

## Таблица Id → image asset id
Пусто до загрузки. Формат строк (по нему работает `tools/fx_icons_apply.py`): `| CaseGear | 123456789 |`.

| Id | image asset id |
|---|---|
| CaseGear | 115692411822596 |
| CaseSecret | 115369479429756 |
| CaseStyle | 111759920771556 |
| FinConfetti | 101105417449839 |
| FinExplosion | 136284222640458 |
| FinLightning | 135109354950126 |
| FinSkull | 77204526859094 |
| FinSnowman | 132718885032658 |
| FinStarburst | 132850732884093 |
| LandMeteor | 133184652232631 |
| LandPuff | 82877988892595 |
| LandShock | 106760244379961 |
| LandStars | 101866082641423 |
| UberFlames | 72297578046936 |
| UberFrost | 136784729033965 |
| UberGalaxy | 136115040349146 |
| UberSparks | 127120276992239 |

## Как доделать (после одобрения папки)
1. Для каждого PNG: `open_cloud_invoke POST /assets/v1/assets`, `assetType=Image`, creator userId 7814861363, файл `fileContent` = `C:\Projects\Roblox\Snowboard\assets\icons\fx_final\<Id>.png`, scopes asset:read/asset:write → опрос `/assets/v1/operations/{id}` → assetId (проверить `moderationState`). Вписать id в таблицу выше.
2. `python3 tools/fx_icons_apply.py` — ставит `Icon = "rbxassetid://…"` в `CosmeticConfig.List` (12 эффектов), `CosmeticConfig.Cases` Gear/Style и `CaseConfig.Secret` (проверено на копии с фейковыми id, повторный запуск идемпотентен, luau-compile OK).
3. `python3 tools/gen_preload_list.py` — генератор сам собирает все `rbxassetid://` из src → 15 id попадут в PreloadList.
4. Сторис LOCKER EFFECTS / Cases / CONTENTS (телефон) на свежем клоне Shared → `docs/snapshots/fx_icons/shots/*.jpg`.

## Код (готов)
- `components/ItemView.luau` — новый проп `image`: есть → ImageLabel (ScaleType Fit, размер по `fill`, поверх рамки редкости карточки), нет → прежний ViewportFrame.
- `util/Cosmetics.luau` — `Cosmetics.icon(item|id)` → Icon или nil.
- `windows/Shop/Parts.luau` (`P.Model`, через него `P.Thumb`) — CASH SHOP Gear, строка «5 самых редких» кейсов, окно CONTENTS, WEEKLY, бандлы/офферы.
- `windows/Locker/init.luau` + `LockerCard.luau` — карточки и большое превью LOCKER (для Fx-слотов; иконка не крутится).
- `CaseOpening.luau` — карточки ленты и выигрыша: ImageLabel вместо ViewportFrame; 3D-шаблон для таких предметов не строится.
- `windows/Shop/Sections.luau` (CaseRow) — `c.Icon` крупно 136×136 вместо подарка (без Icon — подарок как было).
- `windows/Playtime/init.luau` — слот-кейс: иконка кейса (104×104) вместо подарка.
- `hud/LevelUp.luau` — чип награды-эффекта получает иконку слева (подпись редкости сдвинута за иконку).
- `shared/CosmeticConfig.luau` — поле `Icon: string?` у Item и Case; `shared/CaseConfig.luau` — `Icon: string?`, переносится в `CaseConfig.List`/`ById`.
- Награды Daily / FreeReward / Offer предметы-эффекты не показывают — не трогал.

## Проверка
- `~/luau-compile` — все 11 изменённых файлов OK.
- Studio (Edit, свободна): только чтение (проверка синка). Play не запускал, Place не сохранён, сторис не делал (нечего показывать без id).

## Попытка 2 (12.11) — снова отказ, СТОП
Open Cloud `POST /assets/v1/assets` (CaseGear.png, Image, userId 7814861363):
`C:\Projects\Roblox\Snowboard\assets\icons\fx_final\CaseGear.png is not inside a directory approved for uploads. Ask the creator to add the file's directory to the approved upload directories in Assistant Settings -> MCP Permissions, then retry. Do not copy or move the file to work around this.`
Разрешение Daniil на загрузку есть, но папка `assets\icons\fx_final` всё ещё не в MCP Permissions. Ничего не копировал; шаги 2–5 (id, apply, preload, замена мешей, Play, сторис) не выполнялись; Studio не трогал, Place не сохранён.

## Шаги 3–4 без иконок (12.11, по указанию лида)
- **Rojo-синк Shared: НЕ работает.** Source в Studio ≠ диск у 6 модулей: CosmeticConfig (22108 vs 22404), CaseConfig (8058 vs 8181), SfxConfig (14987 vs 14174), FxPro/BoardAura/FxCosmetic (+5 символов). Руками не правил — нужен перезапуск `rojo serve` / переподключение плагина. Client синкается (OfferPill с Theme.Img.Robux на месте).
- **Замена мешей** (`tools/studio/fix2_swap_board_meshes.luau`, Edit): старых id в place 0, новых 18 MeshPart — `ReplicatedStorage.Assets.Boards` ×12, `Workspace.VfxShowcase.BoardAuras` ×6. В Lobby и `ServerStorage._Snapshots` старых id не нашлось. Ответ скрипта потерялся (MCP: «Target is not reachable»), результат проверил отдельным запросом.
- **Play ~40 с без SkipLoading** (Client): все 12 новых MeshId = **Success** (до и после PreloadAsync). Экран загрузки: `[Loading] timeout … done in 20.3 s (failed assets: 0)`. В Output много `No asset content representation found while do_not_fallback_to_baseline` (~40 id, не наши новые меши) и `203785492 Asset type does not match` — не разбирал.
- **Порядок в LOCKER**: SortItems на клиенте на всех 30 досках BoardConfig с синтетическим «владением» (каждая 3-я) — сначала владеемые Mythic→Uncommon, потом не открытые Secret→Common, порядок верный. С реальным профилем не проверял: профиль MOCK, у игрока только Rookie.
- **OfferPill**: `SnowLobby…Lobby.OfferPill.Content.PriceIcon` = Robux (88261939855261), видна, статус Success.
- RideDevAutoStart/Armed/SkipLoading = nil. Place не сохранён. Иконки ждут папку в MCP Permissions.

## Попытка 3 (12.11) — загрузка ВЫПОЛНЕНА
- Open Cloud `POST /assets/v1/assets` (Image, userId 7814861363): **17/17 загружено, moderationState = Approved** (в таблице выше; в папке 17 PNG, включая FinSnowman и LandPuff). Ничего не копировалось.
- `tools/fx_icons_apply.py` (assert поправлен 15→17): Icon проставлен — CosmeticConfig 16 (14 эффектов incl. FinSnowman/LandPuff + кейсы Gear/Style), CaseConfig 1 (Secret). Повторный запуск идемпотентен.
- `tools/gen_preload_list.py`: images 77→94 (все 17 id внутри).
- `~/luau-compile`: CosmeticConfig, CaseConfig, PreloadList — OK.
- **Rojo-синк Shared теперь РАБОТАЕТ**: Source CosmeticConfig в Studio = 23029 = диск (16 Icon, LandPuff есть), CaseConfig 8221 = диск (1 Icon).
- Play ~20 с (SkipLoading=true → nil): **17/17 GetAssetFetchStatus = Success** на клиенте. SkipLoading/RideDevAutoStart/Armed = nil. Place не сохранён, сторис не монтировал.
