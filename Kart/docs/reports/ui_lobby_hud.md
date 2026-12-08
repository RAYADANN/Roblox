# Отчёт ui — HUD лобби (KartLobby), 05.11

Референс: `docs/references/lobby/ka_lobby_hud.png`. Игровая область на нём — 1919×1009 px: заголовок окна (23 px) и панель задач Windows (48 px) отрезаны. Все замеры сделаны от этой области (≈1920×1010).
Сравнение: `docs/reports/shots/lobby_hud_compare.jpg`. Сверху референс, снизу наш KartLobby в Edit. Корень временно выставлен в то же соотношение 1.9, кадр отмасштабирован до 1920×1010.

## Что сделано
1. **`StarterGui.KartLobby`** (ScreenGui, `Enabled=false`, IgnoreGuiInset, DisplayOrder 5). Структура:
   - `Root` → `Timer{Inner{Fill}, Label}`;
   - `Players{UIListLayout, Slot_Template{Ring{Avatar{Img, Letter}}, Place, Kills}}`;
   - `Feed{UIListLayout, Row_Template{Killer, Icon(ViewportFrame), Victim}}`;
   - `Menu{Inventory|Shop|Settings|Rewards{Tile{Fill}, Icon, Label, Badge{Fill, Text}}}`;
   - `Offers{Offer1..3{Icon, OldPrice{Robux, Text, Strike}, Price{Robux, Text}, Timer, Badge}}`;
   - `Coins{Icon, Amount}`, `Level{Bar{Inner{Back{Fill}}}, Text, Star, Number}`, `Play{Arrow, Button{Inner{Fill}}, Label}`.
   - Если для элемента нет нашей иконки, ImageLabel называется `NEED_ICON_<что>` (см. ниже). Так названы и `Star`, и `Arrow`.
   - Всё задано в Scale. У каждого верхнего блока есть UIAspectRatioConstraint (ScaleWithParentSize, DominantAxis=Height), поэтому HUD растёт с высотой экрана, как в референсе. Привязка: левые блоки — к левому краю, правые — к правому, Timer/Players/Play — к центру.
   - Обводки рамок сделаны вложенными Frame с Scale-отступами, поэтому масштабируются вместе с блоком. Обводки текста — UIStroke ScaledSize.
   - Сборщик: `tools/lobby_hud_build.luau` (Studio Edit, `FORCE=false` защищает ручные правки).
2. **Код** `src/client/KartLobby.client.luau` (новый файл, Rojo синкнул, длина Source 8578 = диск). Меняет только данные:
   - Enabled;
   - Text таймера, монет, уровня;
   - клоны слотов и строк ленты, цвета мест из атрибутов `Players.Place1..3Color`;
   - ширину `Fill`;
   - смещение подпрыгивающей стрелки от позиции шаблона.

   Показ включается при любом из условий: `workspace.MatchPhase=="Lobby"` (такой фазы пока нет), `LocalPlayer.InLobby==true` или **`workspace.LobbyPreview=true`** (для Studio). Пока лобби показано, `PlayerGui.KartHUD.Enabled=false`.

   Данные:
   - таймер — `MatchEndsAt` текущего матча;
   - ряд #1–#8 — `workspace.Karts` (Rank → Kills), аватары через `Hud.Icons.SetAvatar`;
   - лента — `Remotes.Feed` (Killer/Victim/Card) с 3D-иконкой карточки;
   - монеты — `leaderstats.Coins`;
   - уровень — атрибуты игрока `Level/XP/XPNeed`. На сервере их нет, поэтому остаётся текст шаблона «15», «120 / 420».
3. **Кнопки:**
   - Inventory, Shop, Settings, Rewards и офферы только пишут в Output: `[Lobby] X pressed — window not made yet`.
   - **PLAY!**: remote для входа в матч нет (есть только RespawnRequest/SetDeck/…). Сейчас печатает `[Lobby] PLAY pressed — no join-match remote yet`. Если появится `Remotes.JoinMatch`, кнопка сама вызовет `FireServer()`.

## Таблица параметров (px от 1920×1010; совпадение по замерам текста на кадрах)
| Элемент | Референс | Наш | Цвета (пипетка) |
|---|---|---|---|
| Timer | 188×69 @ (866,17), цифры 118×33 | то же, цифры 121×31 | обводка чёрная 3 + светлая (135,142,147) 2, заливка (97,105,111)→(90,102,112) |
| Слоты | Ø94, шаг 104.6, центр y150, кольцо 4 | то же | #1 (255,225,80), #2 (120,190,255), #3 (255,140,40), прочие (50,50,50) |
| Kills «11» | 27×22 | 26×22 | белый, обводка чёрная |
| Лента | плашка 440×56 @ (1468,66), «emma_74567» 159 px | 159 px | чёрный, прозрачность 0.83, мягкие края |
| Плитки | 121×120, зазоры 8/15, @ (15,377) | то же | Inv (252,184,90)/(251,135,22)/(237,112,16); Shop (252,124,183)/(250,54,137)/(229,36,117); Settings (116,188,252)/(44,137,251)/(28,112,233); Rewards (193,138,252)/(154,71,250)/(131,53,224); рамка чёрная 4 |
| Подписи плиток | Shop 67×23, Rewards 107×17 | 70×24, 111×17 | белый, обводка чёрная |
| Бейдж | 40×39, угол плитки −23/−16 | то же | (254,109,111)→(199,10,10), рамка 3 |
| Офферы | шаг 198, бейдж @ x1755 | то же | зачёркивание (252,16,20) 5 px, 11°; цена (96,242,100)→(66,214,66); таймер (232,84,84)→(204,44,48) |
| «49» / «9» | 64×40 / 25×29 | 62×32 / 25×30 | |
| «1d 21h» | 127×34 | 124×29 | |
| Монеты | монета 42, «1,142» 97×35 | 100×35 | (255,246,80)→(252,234,50) |
| Уровень | полоса 372×30 @ (40,962), «120 / 420» 101×18 | 101×18 | рамка чёрная 2 + (163,163,167) 2, фон (91,91,98), заливка (110,209,253)→(12,137,199) |
| PLAY! | 252×97 @ (834,885), текст 181×41 | 186×42 | (0,40,0) 4 + (112,255,122) 4, (127,227,120)→(61,188,31); обводка текста (6,58,0) |
| Стрелка | 46×54 @ (936,818) | слот NEED | — |

**Шрифт:** GothamBlack. Сравнивал рядом с Montserrat Heavy/ExtraBold/Bold, BuilderSans Heavy, FredokaOne, GothamBold и Nunito. Ближе всех GothamBlack (≈Montserrat Black). Он чуть шире референса, поэтому «899» почти касается правого края.

## Иконки (только наши, из AnimeTycoon)
- Shop → `hud.shop` 119325325993830 (корзина, как в референсе).
- Rewards → `hud.gift` 75637736664555.
- Оффер 1 (набор) → `shop.moneyX2Icon` 138510376717252 (пачки денег = набор валюты).
- Робукс у цены → `shop.robux` 88261939855261. У новой цены та же иконка, окрашенная `ImageColor3` в зелёный цвет референса.
- Монеты → `moneyIcon` 139435282900609 (пачка денег, как в боевом HUD; в референсе — золотая монета).

**Недостающие иконки** (стоят ImageLabel `NEED_ICON_*` с пустым Image и бледной подложкой):
1. `NEED_ICON_Inventory` — рюкзак. Из наших ближе всех по смыслу `index` (книга-коллекция), но это не инвентарь.
2. `NEED_ICON_Settings` — шестерёнка.
3. `NEED_ICON_OfferCar` — машина-оффер. Можно сделать рендер нашей машины.
4. `NEED_ICON_OfferChest` — сундук.
5. `NEED_ICON_LevelStar` — звезда уровня.
6. `NEED_ICON_PlayArrow` — синяя стрелка вниз. Из наших есть `hud.upgrades`, но она зелёная и смотрит вверх.
7. Фоновый узор плиток: тонкие уголки-скобки на заливке. Это текстура, её нет — плитки без узора.

## Что не совпадает / ограничения
- **Play-проверку сделать не смог.** MCP `start_stop_play` раз за разом отвечал «Start play hasn't finished yet», при этом Studio оставался в Edit. Сравнительный кадр снят в Edit с временными данными-заглушками (8 слотов, строка ленты), потом всё вернул. Код компилируется (`loadstring`), но вживую показ, скрытие KartHUD и данные не проверены — нужен один короткий Play. В Studio: workspace → атрибут `LobbyPreview` (bool) = true.
- **В StarterGui сейчас нет `KartHUD`**: там только пустой `ScreenGui` и `KartDeath`. Боевой HUD (`Tpl.Screen("KartHUD")`) в Play упадёт. Это не моя правка — похоже, шаблоны 05.11 не были сохранены в place. Восстановить можно через `tools/hud_templates_build.luau`.
- Мягкая «размытая» тень строки ленты заменена плашкой-пилюлей с горизонтальным градиентом. Вертикального размытия у Frame нет.
- Аватары ботов: как в боевом HUD — цвет карта и буква.
- Кнопки без анимации нажатия: в референсе её не видно, поэтому не добавлял.

## Файлы
- `src/client/KartLobby.client.luau` — новый.
- `tools/lobby_hud_build.luau` — новый.
- `docs/reports/shots/lobby_hud_compare.jpg`.
- Существующие файлы не менялись, поэтому `docs/snapshots/lobbyhud_pre_0511/` пуста.
- В Roblox ничего не загружалось. Файлы и инстансы KartDeath, боевой HUD, бой и езда не тронуты.

**Daniil: сохрани place (Ctrl+S) — KartLobby живёт только в place.**
