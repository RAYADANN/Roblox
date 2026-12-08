# Отчёт ui-hud — лобби, боевой HUD и экран смерти на React, 07.11

## Итог
- Лобби, боевой HUD (включая подиум) и экран смерти переведены на React-Lua. Они живут в одном корне KartUI рядом с App: `HudRoot`, папка `src/client/ui/hud/`.
- Стиль общий с магазином и инвентарём. Это компонент `Plate`: градиент светлый → цвет → тёмный, тёмный кант, крупные ползущие точки 82527333109471, блик, hover/press. Текст белый FredokaOne с обводкой, у появления есть анимация.
- Раскладка и функции прежние. Сохранены все правки Daniil:
  - топ-3 выглядят как все;
  - в килфиде белые ники, иконка оружия между ними;
  - в лобби тот же таймер, портреты и лента;
  - REVENGE прячется за 3 с до конца матча;
  - в REVENGE/RESPAWN отсчёт "%.3f", кнопка затемнена, а когда отсчёт кончился — яркая;
  - Robux и цена в офферах не налезают друг на друга.
- Play (~30 с, 1 раз) проверены:
  - лобби через `LobbyPreview` — плитки, офферы, монеты, уровень, PLAY;
  - матч — таймер, 8 портретов, килфид с 3D-иконками, HP;
  - смерть (атрибуты Dead/RespawnAt/KilledBy) → RESPAWN → `RespawnRequest` → сервер респавнит (`[Round] respawn <me>`);
  - подиум (форс `MatchPhase=Podium`): пьедесталы, корона, конфетти.
  - Ошибок скриптов нет. В Output только чужие звуки и ассеты.
- В Edit на моках проверены все стори: матч, карты, лобби, подиум, смерть.
- Скриншоты: `docs/reports/shots/ui_react_hud_lobby.jpg`, `_match.jpg`, `_death.jpg`, `_podium.jpg`.

## Как устроено (`src/client/ui/hud`)
| Файл | Что |
|---|---|
| HudRoot | 3 слоя. `CombatHud` (DisplayOrder 5): Board, Feed, Words; в матче ещё Vitals и CardSlot; Podium. `KartLobby` (4): Lobby. `KartDeath` (6): Death. Окна закрываются (WindowStore.close + KartShop Close) при выходе из лобби или смерти — решение lead |
| Layer | В игре — портал в отдельный ScreenGui в PlayerGui (имена старые, поэтому KartShop/App по-прежнему прячут HUD через Enabled; React не трогает Enabled). В стори — Frame |
| Canvas | Масштаб. HUD: 1280×720, AT.uiScale (как было). Лобби и смерть: 1920×1010, scale = высота/1010 (замеры Kart Arena) |
| useMatch | Опрос Hud/World примерно 12 раз в секунду на FxClock. Перерисовка только когда меняется ключ: фаза, места, килы, HP, монеты, карта, Dead… |
| HudBus | События от Hud API к React: feed, text, flash, hit, count, hurt, roll, spectate, podium |
| Board / Feed / Vitals / CardSlot / Words / Podium | Те же функции, что у старых модулей: отсчёт, поп таймера ≤30 с, сдвиг портретов, корона и плашка KING, ряды ленты живут 6 с, лаг HP, вспышка и тряска, LV-пилюля, мигание при неуязвимости, счётчик монет с флоатерами, рулетка карты, пульс готовой карты, LMB, тач-кнопка вместо FIRE, 3-2-1-GO, -N/HIT!/SHIELD!, красный край экрана, «Spectating» |
| Lobby | Плитки → `WindowStore.open` (Inventory / Settings / Rewards — id из Registry). Shop → `KartShop.Open`. Офферы → KartShop на секции Bundles / VIP / Cases. Монеты → CoinShop. PLAY печатает в Output: JoinMatch пока нет |
| Death + DeathActions | Логика старого KartDeath.client без изменений: RespawnFx.Close → RespawnRequest; Revenge — продукт или RevengeTest в Studio. Модуль подключается в KartUI.client, поэтому RespawnFx (камера Fly) стартует как раньше; сам RespawnFx не трогал |

- Внешний API `Hud` сохранён: Start, Roll, Feed, Flash, HitConfirm, Hurt, KnockedOut, Countdown, Spectate, Winner, Podium, Mount. ItemClient, CombatClient и CameraDirector не менялись.
- Производительность:
  - всё идёт на одном Heartbeat — FxClock;
  - `useTween` переведён на FxClock (API тот же), добавлена защита от добавления задачи внутри кадра и от ошибки в задаче;
  - экраны лобби и смерти вне своей фазы размонтированы и ничего не стоят;
  - вращается одна модель — карта в слоте;
  - конфетти — 1 задача на 40 кусочков, живёт 4 с.

## Мелкие решения (мои)
- Плитки лобби оставил в утверждённых цветах Kart Arena (оранжевая, розовая, синяя, фиолетовая), но в стиле магазина.
- Монеты в лобби кликабельны и открывают CoinShop. Иконку «+» не добавлял.
- Офферы открывают KartShop на секции: 1 → Bundles, 2 (машина) → VIP, 3 (сундук) → Cases. Раньше они только печатали в Output.
- Бейджи: по умолчанию как в шаблоне (Shop «!», Rewards «4»); атрибут игрока `Badge_<Tile>` их переопределяет.
- Уровень берётся из атрибутов `Level/XP/XPNeed`. Пока сервера нет, показываются шаблонные 15 и 120/420, как раньше.
- Килфид в лобби: 3 строки, справа сверху, чтобы не наезжать на офферы. На узком экране в матче лента уходит под ряд портретов, как раньше.
- Предпросмотр HUD в окне телефона в Studio (атрибут `HudPreview`) не перенёс — это был dev-режим.
- Ширину плашек KING, строк ленты и строки подиума считаю через TextService. AutomaticSize ломался из-за слоя точек.

## Перенесено (не удалено)
- `src/client/Hud/{Board,Feed,Vitals,CardSlot,Podium}.luau` и `KartLobby.client`, `KartLobbyView`, `KartDeath.client`, `KartDeathView` перенесены в `dev/_to_delete/hud_old_0711/*.old`.
- В place: `StarterGui.KartLobby` → `ServerStorage._to_delete.KartLobby_old_0711`, `StarterGui.KartDeath` → `ServerStorage._to_delete.KartDeath_old_0711`. **Daniil: Ctrl+S.**
- Остались `Hud/Theme, Ui, Icons, World, Tpl`: ими пользуются DevMenu, KartShop и модели предметов.
- Копии до правок: `docs/snapshots/react_hud_0711/`.

## Стори (mount.screen)
- `Screens.Lobby / Death(state) / Hud(variant, cycleCards)` собирают `PlayerDataProvider → HudContext → HudRoot` на `MockData.hudWorld`. Добавлен вариант `"death"` с `KilledBy` и `RespawnAt`.
- Файлы *.story те же: KartLobby, CombatHud(_Cards/_Lobby/_Podium), KartDeath_Countdown/_Ready/_NoRevenge. Отсчёт смерти в стори крутится по кругу.

## Не проверено в Play / слабые места
- Карта в слоте, рулетка, вспышка HP при уроне и тач-кнопка в Play не проверены: за 30 с сервер не выдал игроку карту, урон не пришёл. Это проверено только в стори.
- Смерть в Play сымитирована атрибутами, а не реальным KO: `require Health` из командной строки — отдельная копия модуля. Сам RESPAWN → сервер отработал.
- Корона (11322089611) в Edit не грузится (AssetFetchStatus.Failure), в Play видна. Так было и раньше.
- Кнопки смерти, как и раньше, касаются HP-бара снизу на 1–2 px (раскладка 1:1 с референсом).

## Вопросы к Daniil
1. Плитки лобби перекрасить в цвета окон (Inventory бирюзовый, Settings тёмно-синий, Rewards розово-оранжевый, магазин сине-фиолетовый), чтобы плитка совпадала с окном? Сейчас стоят цвета Kart Arena.
2. Нужна ли у монет в лобби кнопка «+», чтобы открывать магазин монет? Сейчас кликабелен сам счётчик.
3. Нужны id иконок: звезда уровня (голубая), стрелка над PLAY, иконки Inventory/Settings, машина и сундук в офферах. Сейчас на их месте полупрозрачные заглушки `NEED_ICON_*`.
