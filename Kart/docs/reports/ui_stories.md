# Отчёт ui — стори Hoarcekat для экранов Kart, 05.11

Цель: смотреть каждый экран UI и его состояния в Studio (Edit, без Play) через плагин **Hoarcekat**. Паттерн взят из roblox-starter: стори лежат в `ReplicatedStorage.UI.stories`, контракт стори `function(target) → cleanup`, mount-модуль и один модуль MockData.

## Список стори (`src/ui/stories/` → `ReplicatedStorage.UI.stories`)
| Стори | Что показывает |
|---|---|
| `KartShop` | окно магазина целиком, первая вкладка (Bundles) |
| `KartShop_Bundles` / `_Cases` / `_Coins` / `_VIP` | окно сразу прокручено к секции, активная вкладка этой секции |
| `KartLobby` | лобби HUD (монеты 1,142, уровень 15, 120/420, бейджи) + боевой HUD в режиме лобби поверх (таймер/портреты/килфид — как в игре) |
| `KartDeath_Countdown` | RESPAWN тусклый, цифры отсчёта (5 → 0 по кругу), REVENGE есть |
| `KartDeath_Ready` | RESPAWN яркий, REVENGE есть |
| `KartDeath_NoRevenge` | без REVENGE, отсчёт → яркий RESPAWN (по кругу) |
| `KartRespawnFx` | плитки (Mode = Tiles) по циклу: закрытие → пауза → открытие с кольцом и вспышкой |
| `CombatHud` | мок-матч: таймер 02:34↓, 8 портретов с местами/киллами, KING, килфид 3 строки, HP 64/100, LV.2, монеты 245, слот Legendary (Spirit Wave) |
| `CombatHud_Cards` | то же, слот скилла каждые 2 с: Common → Rare → Epic → Legendary → Mythic |
| `CombatHud_Lobby` | только таймер / портреты / килфид (режим лобби) |
| `CombatHud_Podium` | подиум конца матча (тот же код Hud/Podium) |

Анимации работают и в стори: блики, точки, радуга x10/1%, пульс VIP, появление карточек и плашка вкладок в магазине; подпрыгивающая стрелка PLAY; пульс слота, попапы кил-фида (строки исчезают через 6 с и пушатся снова).

Скриншоты (Edit, стори смонтированы во временный ScreenGui): `docs/reports/shots/ui_stories_combathud.jpg`, `ui_stories_shop_coins.jpg`, `ui_stories_lobby.jpg`.

## Как открыть в Hoarcekat
1. **Один раз перезапусти `rojo serve`** (поменялся `default.project.json`, добавлен узел `ReplicatedStorage.UI` → `src/ui`, `$ignoreUnknownInstances: true` — TargetLock_Template / RevengeMark_Template в `ReplicatedStorage.UI` не трогаются). До перезапуска я положил те же файлы в Studio руками (побайтно = диск), Rojo потом просто их подхватит.
2. Hoarcekat у тебя **уже установлен** (виден в PluginGuiService). Вкладка Plugins → Hoarcekat → в списке слева `UI › stories` → кликни стори.
3. Нажми **Ctrl+S**, чтобы стори сохранились в place (если Rojo ещё не перезапущен).
Если когда-нибудь плагина не будет: Toolbox → Plugins → «Hoarcekat» (автор Kampfkarren) → Install.

## Как устроено
- `src/ui/stories/mount.luau` — `mount.instance(name, fill)` клонирует `StarterGui.<name>` в окно Hoarcekat. ScreenGui внутри Frame не рисуется, поэтому дети шаблона переносятся в Frame с тем же именем и атрибутами (ручки Daniil читаются оттуда). `mount.screen(element)` — как в шаблоне, для этапа 3 (React-Lua).
- `src/ui/stories/Screens.luau` — фабрики стори (Shop, Lobby, Death, RespawnFx, Hud). Каждый `*.story.luau` — одна строка.
- `src/ui/MockData.luau` — все мок-значения в одном месте.
- Чтобы не дублировать логику, из клиентских скриптов вынесены view-модули (тот же код, вид и поведение в игре не меняются):
  - `src/client/KartShopView.luau` — всё окно магазина: `Mount(gui, opts) → {open, close, destroy}`; `KartShop.client.luau` теперь только Mount + Open/Close/ShopPreview.
  - `src/client/KartDeathView.luau` — `Bind`, `SetCountdown`, `Hover`, `ResetHover`.
  - `src/client/KartLobbyView.luau` — `Bind`, `HideMatchCopies`, `SetCoins`, `SetLevel`, `Bob`, `SetBadge` (последнее только для стори; сеть в KartLobby.client не тронута).
  - `src/client/RespawnTiles.luau` — рисование плиток (`Build`, `DrawClose`, `DrawOpen`) из RespawnFx; машина состояний осталась в RespawnFx.
  - `src/client/Hud/World.luau` — откуда HUD читает матч: в игре workspace/Karts/LocalPlayer (как раньше), в стори `World.Use(mock)`. Board/Feed/Vitals/init читают через World; `Hud.Mount(parent, mock) → cleanup` строит тот же HUD в переданный parent. Build модулей HUD сбрасывает своё состояние (в игре Build один раз — без разницы).
- Копии изменённых файлов до правок: `docs/snapshots/stories_0511/`.

## Как добавить новую стори
1. Экран-шаблон в StarterGui: вынеси заполнение данными из его client-скрипта в `src/client/<Экран>View.luau`, вызывай его и из скрипта, и из стори.
2. В `Screens.luau` добавь фабрику: `return mount.instance("<ИмяВStarterGui>", function(holder, target) … return cleanup end)`.
3. Мок-значения — в `MockData.luau`.
4. Файл `src/ui/stories/<Имя>.story.luau`: `local Screens = require(script.Parent.Screens) return Screens.<Фабрика>(…)`.
5. Этап 3 (React): `return mount.screen(React.createElement(MyScreen, MockData.x))` — как `Reference.story` в roblox-starter.

## Проверка
- Каждая из 14 стори: require → вызов с Frame во временном ScreenGui в CoreGui → 1.2 с → cleanup. Все OK, ошибок/варнингов в Output нет, после cleanup в target 0 потомков.
- Death-состояния проверены по значениям: Countdown (dim/цифры, Active=false, REVENGE), Ready (яркий, Active=true), NoRevenge (без REVENGE).
- Все изменённые скрипты компилируются (`loadstring`), Source в Studio = диск побайтно. Play не запускал (по задаче) — короткий Play coder'а покажет, что игра работает как раньше.
- Для скриншотов временно выключал Enabled у ScreenGui в StarterGui и вернул как было.

## Ограничения
- Окно Hoarcekat — это не экран игры: магазин масштабируется под размер окна плагина (UIScale по target), HUD — по своему AT.uiScale. Если ZIndexBehavior окна Hoarcekat Global, порядок слоёв может слегка отличаться от игры.
- В KartRespawnFx сейчас Mode = Fly (камера, не UI); стори показывает режим Tiles — единственное, что там видно на экране.
- Бейджи Inventory/Settings в лобби не видны: у этих плиток в шаблоне бейдж скрыт, стори Visible не меняет.
