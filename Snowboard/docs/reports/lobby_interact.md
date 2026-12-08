# lobby-interact (11.11)

Проблема: хижины/витрина в лобби были декором, при подходе ничего не происходило.

## Что сделано
- Новый модуль `src/client/ui/world/LobbyInteract.luau` + 2 строки в `ui/UiRoot.luau` (require и `React.useEffect` -> `LobbyInteract.Start(pg)`, рядом с PodiumPlates).
- Зоны: Part с тегом `LobbyInteract` и атрибутами `Opens` (id окна из `windows/Registry`) и `Label`. Если зоны в месте нет, код сам строит её (клиентски) из `Lobby.Huts.Hut_X.Doormat` (LOCKER / SHOP / DAILY) и `Lobby.Showcase.Deck` (BOARDS). Зона 24x14x24 стад. вокруг прилавка, невидимая, без коллизии.
- Вход в зону (фаза Lobby, другое окно не открыто) -> `WindowStore.open(Opens)` один раз за вход; выход -> закрывает окно, только если открыла эта зона. Закрыл окно сам и остался в зоне - не переоткрывается до выхода/входа.
- ProximityPrompt «Open» (E на ПК, кнопка на телефоне, дистанция 16) на каждой зоне; табличка BillboardGui над прилавком (видна с 48 стад.). Вне фазы Lobby (заезд, отсчёт, результаты) всё отключено, флаги входа сбрасываются.
- Построение зон в Studio (Edit) не делал: код создаёт их сам; при желании builder может положить свои Zone-Part с тегом/атрибутами, дубли код не создаёт.

## Проверка
- `luau-compile` OK (LobbyInteract, UiRoot).
- Play (~1 мин, один заход, Stop): телепорт в каждую зону -> открылись SHOP, BOARDS, LOCKER, DAILY; выход -> окно закрыто. Prompt и табличка созданы на всех 4. Новых ошибок в консоли нет (шум Asset permission/SslConnectFail/DataStore как раньше).
- Нюанс: на входе в игру само открывается DAILY (UiRoot), пока оно открыто, вход в другую зону окно не заменяет (по задумке); prompt «Open» заменяет.
- Не проверено: тач-кнопка prompt, вид таблички на кадре (скриншоты не снимал).

## v2 zones (coder, 11.11 15:20)
Жалоба Daniil: окно открывалось на расстоянии (ProximityPrompt 16 стад.) и иногда «лагало».

### Что сделано (`src/client/ui/world/LobbyInteract.luau`, переписан, --!strict)
- Открытие **только по входу** HumanoidRootPart в коробку зоны-Part: OBB `CFrame:PointToObjectSpace` против `Size/2`, опрос в Heartbeat с накопителем ~10 Гц. ProximityPrompt «Open» и Touched удалены.
- Один раз за вход; повторно — только после выхода. Гистерезис: выход = точка вне коробки, расширенной на `EXIT_MARGIN` = 1.5 стад. (дрожание на границе не переоткрывает).
- Если открыто любое окно (DAILY на входе, меню, другая зона) — зона не открывает и не заменяет его.
- Выход из зоны окно **не закрывает** (`CONFIG.CLOSE_ON_EXIT = false`; true — закрывать, если окно открыла эта зона).
- Фаза не Lobby — зоны и таблички выключены, флаги сброшены. При смене фазы, респавне и появлении новой зоны (стриминг/builder) первый опрос только запоминает «внутри/снаружи» без открытия — спавн внутри зоны окно не выскакивает.
- Атрибуты как раньше: `Opens`, `Section`, `Product` (+ `Label`). Читаются в момент входа; смена `Opens/Label/Product` на лету пересобирает табличку.
- Таблица HUTS и `buildMissing` (запасные зоны из Huts.Doormat / Showcase.Deck) **удалены** — единый источник = зоны в workspace по тегу. Код не зависит от позиций/имён, только от тега и атрибутов; зоны, появившиеся позже, подхватываются через `GetInstanceAddedSignal`, удалённые/выгруженные — через `GetInstanceRemovedSignal`.
- Табличка-подсказка над зоной оставлена (BillboardGui, Adornee = зона), теперь лежит в `PlayerGui.LobbyInteractSigns`, а не внутри Part (не теряется при стриминге).
- `docs/contracts.md`: раздел «Зоны лобби v2».

### Зоны в place сейчас (Edit, чтение 15:16)
- `Lobby.Zone_Shop` Opens=CashShop 24x14x24; `Lobby.Showcase.Zone_Boards` Opens=Boards; `Lobby.PremiumBoards.Item_*.Zone_*` ×5 Opens=Shop (Section/Product).
- **Нет зон LOCKER и DAILY** (раньше их строил удалённый запасной код) → builder должен поставить `Lobby.Zone_Locker` (Opens="Locker") и `Lobby.Zone_Daily` (Opens="Daily") с тегом `LobbyInteract`. До этого хижины LOCKER/DAILY не открываются.

### Проверка
- `luau-compile` OK.
- Edit, только чтение: симуляция логики на реальной `Zone_Shop` (проход сквозь зону, дрожание на границе ±0.5, выход, повторный вход при открытом окне) → 1 открытие, без дублей, выход на 13.6 (12 + 1.5).
- **Play не делал**: Studio занят builder-lobby-v21 (Edit, расстановка зон). Нужен 1 Play ≤30 с после него: телепорт HRP в Zone_Shop → CashShop открылся 1 раз; RideDevAutoStart/Armed = nil (сейчас nil).
