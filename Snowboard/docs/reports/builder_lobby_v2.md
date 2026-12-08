# Лобби v2 — компактная площадь + PREMIUM BOARDS в стиле Deagle Arena (builder-lobby-v2, 11.11)
Place НЕ сохранён. Снимок «до»: `ServerStorage._Snapshots.lobby_v2_before` (теги сняты, записаны в атрибут `_Tags`).
Референсы: docs/references/lobby_v2 (deagle_1/2 — парящий скин + текст без плашек, «ONLY R$99» зелёным; ski_hub — ряд деревянных лавок под снежными крышами, парящие буквы QUESTS/CREWS над лавками).

## Что удалено (Destroy, не спрятано)
- `Lift2` (ворота PINE RIDGE, LOCKED), `Lift3` (ворота ICE CANYON, тег LobbyStart Zone=3), `Zone2Pad` (пад «ZONE 2 — SUNSET PINES», LobbyStart Zone=2) — старые старты; выбор карты/линии теперь в меню PLAY (PlayService ищет DropIn в `Mountain.ZoneN.DropIns` по Zone+Line — в лобби их нет, не затронуто).
- `EdgeFlags` (флажки + «◀ MORE LINES ▶»), `EdgeFence`, `Campfire`, `Dressing` (809 деталей: ёлки/сугробы по всей вершине 330×330), старая `RobuxShowcase` (тумбы-цилиндры, лучи, плашки) и старая `Showcase` (стенка с досками, снеговик).
- `Hut_Mesh` (серый меш-кит в трёх хижинах) → заменён своими лавками из Parts; таблички `RoofSign_*` + `SignPost` → парящие объёмные буквы; `DropLane.Sign_DROPIN` (плашка) → объёмная надпись DROP IN.
- Проверено grep по src: код не требует ни одного из удалённых имён (LobbyInteract берёт `Huts.Hut_X.Doormat` и `Showcase.Deck` — оставлены; Gates/LobbyStart просто не находит тегов).

## Что где (workspace.Lobby, Y0 = 4880.9, площадь ≈ 130 × 120 вместо 330 × 330)
| Объект | (x, z) | Что |
|---|---|---|
| SpawnLocation | (0, 12188) | как было, взгляд −Z на DROP IN |
| DropLane + DropInArch | x ±10, z 12096–12180 / арка z 12090 | как было + объёмная надпись **DROP IN** (белый→голубой градиент) над аркой; LobbyReturn (0, 12107) не тронут |
| **PremiumBoards** (новая, Atomic) | дуга R40 вокруг (−6, 12134) справа от дорожки | NeonViper (16.4, 12100.8) · Comet (29.3, 12115.2) · **SECRET CASE**/Seraph (34, 12134) · Phantom (29.3, 12152.8) · Celestial (16.4, 12167.2) |
| **Showcase** (BOARDS за Cash) | дуга R36 слева | Dragon (−30, 12140) · Phoenix (−28.2, 12151) · Thunder (−23.1, 12161) · Glacier (−15.2, 12169); надпись BOARDS; `Deck` + `Zone_Boards` (−25, 12155) |
| Podiums (HALL OF FAME) | (−36, 12112), лицом к спавну | перенесён целиком, теги `Podium` Rank 1–3 на месте |
| LeaderBoard (TOP RIDERS) | (−48, 12092) | за сценой топ-3, лицом к площади |
| TopSpenders | (50, 12090) | справа от арки (симметрично TOP RIDERS) |
| MostPlayed | (−56, 12180) | слева у спавна |
| Huts.Hut_LOCKER | (−62, 12140) | лавка, синяя крыша, буквы LOCKER |
| **Huts.Hut_SHOP** | (62, 12132), лицом к площади | лавка, красная крыша + гирлянда, золотые буквы **SHOP**, большая вращающаяся монета над крышей, стопки монет у прилавка; `Lobby.Zone_Shop` на её Doormat (53.9, 12134.3), **Opens = "CashShop"**, Label = SHOP |
| Huts.Hut_DAILY | (58, 12170) | лавка, зелёная крыша, буквы DAILY |
| Decor | — | Pines: 13 групп по 3 (L+M+S, ×1–1.6) кольцом вокруг площади; Fence: ряд за спавном z 12206; 10 сугробов у лавок; снеговик (−46, 12190); 2 фонаря (±14, 12182) + гирлянда над дорожкой |

План (сверху, верх = край/спуск):
```
                 ~~~~~ край, спуск ~~~~~
  TOP RIDERS      [ DROP IN арка ]       TOP SPENDERS
     HALL OF FAME  |     |  ◎ NeonViper
       (топ-3)     |  ^  |     ◎ Comet
 LOCKER            |  ^  |       ◎ SECRET CASE      SHOP (монета)
   ○Dragon         |  ^  |     ◎ Phantom
    ○Phoenix BOARDS|  ^  |   ◎ Celestial           DAILY
 MOST  ○Thunder ○Glacier |
 PLAYED     фонарь  [SPAWN]  фонарь
        ёлки ─────── забор ─────── ёлки
```

## PREMIUM BOARDS (как в Deagle Arena)
- Доска = клон `Assets.Boards.<Id>`, ×4 (Seraph ×4.4), стоймя с наклоном 18°, парит (низ на Y0+3.4, высота 23–29 st), медленно вращается 30°/с (Seraph 22°/с) + покачивание.
- Под ней низкий диск: тёмный борт + неоновое кольцо цвета редкости + светлая неоновая середина + полупрозрачное пятно-«засветка» на снегу + PointLight. Никаких тумб и лучей (днём лучи не видны). Контур доски — `Highlight` цвета редкости (Secret — радуга).
- Надпись — BillboardGui в studs 17×8.5, LightInfluence 0, MaxDistance 48, без плашек: имя LuckiestGuy + градиент редкости + толстая тёмная обводка + тень; редкость (FredokaOne); цена «ONLY {Robux-глиф U+E002}799» зелёным градиентом. Secret: «SECRET CASE / 1% SECRET», радужный бегущий градиент. Обводка масштабируется от высоты строки (атрибут `K` на UIStroke), поэтому толстая на любом расстоянии.
- Цена в Play берётся из `ProductConfig` по `ProductKey` (проверено: «ONLY 799»).
- `AuraMode = "Showcase"` на каждой модели доски (Board_<Id>) в обеих витринах.
- Зоны: `Item_<Id>.Zone_<Id>` (8×12×8, перед диском к центру дуги), `LobbyInteract`, Opens="Shop", Label="TAP TO BUY", Section Boards/Cases, Product = Board.NeonViper / Board.Comet / Case.Secret.1 / Board.Phantom / Board.Celestial.
- Анимация: Script `ShowcaseSpin` (RunContext Client) в PremiumBoards / Showcase / Huts / DropLane: вращение, радуга, толщина обводки, цены; работает только при камере ≤ 260 st. Детали досок (Spin/HueCycle) крутит штатный `Vfx/BoardAnim`.
- BOARDS (за Cash): тот же язык скромнее — ×2.4, диск 7, без засветки света и без цены, надписи 12×5 (MaxDistance 34).

## Toolbox
Ничего не вставлено: искал «wooden market stall snow» — только средневековые/симуляторные ларьки чужого стиля. Лавки собраны из Parts (Wood/Snow), ёлки/сугробы/забор/снеговик — наши `Assets.Props`. Картинки не загружались.

## Play (1 заход ~15 с, Stop)
Спавн в лобби (2, 12187), фаза Lobby, автостарта нет (RideDevAutoStart / Armed = nil до и после). Доски вращаются, цена подставлена, обводка масштабируется. Зоны LobbyInteract: Boards, Locker, Daily, Zone_Shop=CashShop, 5 витринных = Shop. Ошибок скриптов нет (шум: Asset permission звуков, DataStore в Studio).

## Кадры (Edit, screen_capture 1243×730; телефон — FOV 83.4 + кроп 2.16:1 → 844×390, т.е. вертикальный FOV 70 как на телефоне)
- `shots/lobby_v2_spawn.jpg` — со спавна
- `shots/lobby_v2_premium_close.jpg` — PREMIUM вблизи
- `shots/lobby_v2_top.jpg` — план сверху
- `shots/lobby_v2_phone40.jpg` — телефон 844×390, 40 studs до SECRET CASE
В Edit доски стоят в стартовой позе (крутятся только в Play).

## Слабые места / заказы
- Comet в каталоге серо-белая — на витрине самая бледная (3d).
- ui: в LobbyInteract HUTS для SHOP по-прежнему opens="Shop" (fallback) — зона Zone_Shop с CashShop задана явно, fallback не нужен; при желании поправить таблицу.
- vfx: ауры BoardAura по AuraMode="Showcase"; снежная пыль/искры у DROP IN.
- Ёлки старого кита без ветра (статичны).
