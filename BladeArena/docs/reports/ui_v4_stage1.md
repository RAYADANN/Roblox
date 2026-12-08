# UI v4 — этап 1: UI-кит RA + 3D-иконки (ui-kit, 22.11)

Источник истины: `docs/references/ui/ra_full/RA_UI_SPEC.md` (разделы A, B0–B8, D) + скрины `ra_full/*.png`.
Studio: только «Blade Arena». Лок `ui-kit 15:59 мск`, снят. Place НЕ сохранялся. Ничего не удалялось.

## Скрины
- `docs/reports/img/uikit_buttons.jpg` — кнопки 8 типов, keycaps, док с бейджами, валюта, вкладки, X.
- `docs/reports/img/uikit_controls.jpg` — строки настроек: Segmented, OFF/ON, слайдеры-сегменты.
- `docs/reports/img/uikit_cards.jpg` — «Your cases» + сетка карточек редкости, фильтры, таймер.
- `docs/reports/img/uikit_icons.jpg` — все 25 3D-иконок в игре.
- `docs/reports/img/uikit_vs_ra.jpg` — **коллаж: слева RA, справа наш кит** (те же элементы).
(Скрины с окна Studio 1243×602 → UIScale 0,557, поэтому мелко; на 1080p всё 1:1 по px спецификации.)

## 1. React-кит `src/client/ui/ra/kit/` (Luau strict, React-Lua, анимации Flipper)
Размеры — design px 1920×1080 из спецификации; масштаб делает `ScaleRoot` (холст 1920×1080 + UIScale = min(w/1920, h/1080)).

| Файл | Что | По спецификации |
|---|---|---|
| `Tokens` | палитра A2, кнопки (верх/середина/низ/губа), редкости, радуга Mythic 7 ключей, радиусы A4, Builder Sans ExtraBold/Bold/Medium, id иконок | A2–A4 |
| `Motion` | Flipper SingleMotor + свой goal `Ease` (длительность + EasingStyle) → тайминги точно по таблице D | D |
| `Button` | green/blue/yellow/red/orange/grey/disabled/white; корпус-градиент, блик 42 %, полосы-скос (текстура), губа 4–5 px, обводка 2 px; иконка/текст; замок; hover 1,04 +8 % (0,10 Quad Out), press −4 px 0,95 (0,06), release 0,12 Back Out | A5 |
| `Panel` / `Row` / `SettingRow` | панель #14161B 0,1 r12; строка #1C1F26 + обводка #2A2D36; строка настройки h90 (иконка 56, 20/13, контрол справа) | A2, B8 |
| `TabBar` | [Q] вкладки [E], 3D-иконка вылезает за верх, активная белая + зелёная полоска 40×4, 0,15 Quad Out, Q/E листают, вариант без клавиш (фильтры) | B0, B4, B8 |
| `Toggle` | `Segmented` (белый + полоска) и `OnOff` 120×44 (ON зелёный, OFF белый) | B8 |
| `SegmentSlider` | [−] N делений #3AA8FF/#2A2D35 [+] + коробка 80×40; клик по делению | B8 |
| `RarityCard` | Common…Mythic: градиент + лучи (Epic+) + свечение, полоса #191C25 (ярлык с разрядкой + имя), радужная вращающаяся рамка Mythic (3 с), EQUIPPED (белая+зелёная рамка, скошенный ярлык), замок (кольцо на hover), +FX, год; hover подъём 4 px + 1,03 | A2, B2 |
| `CurrencyBar` | монета/гем 62 поверх таблетки, подчёркивания #FFC21A/#FF3B4E, зелёный «+»; докрутка числа 0,45 с + пульс | B0 |
| `NotifBadge` | #DB2C2C 22, белая обводка 2; pop 0→1,2→1 за 0,20 | B0, D |
| `KeyHint` | белая плашка, губа #B8BCC4, Q/E 34×28, длинные по тексту + 12, пустая привязка | A6 |
| `ScreenHeader` / `CloseButton` / `Timer` | иконка + 46/17; [Bksp] + красный X (Bksp закрывает); «Season ends in ⏰ 10d 12h» | B0, B8 |
| `DockItem` | иконка 84 над полосой, подложка + зелёная подпись #8EC949 на hover/active, бейдж, Leave — красная кнопка | B0 |
| `Backdrop` | BlurEffect 0→20 (0,25 Quad Out) + ColorCorrection −0,1; закрытие 0,15 Quad In | A2, D |
| `Appear` | открытие страницы: fade + 20 px снизу, лесенка 0,04 | D |

## 2. 3D-иконки (Blender → PNG 512 с альфой → Open Cloud)
Blender CLI на ПК не ответил 2 раза подряд (80 с таймаут) → по правилу рендерил облачным bpy 5.1 (Cycles), коммит на ПК.
Скрипты: `tools/blender/ui_icons/` (`lib.py` — сцена/свет/материалы/кадрирование, `i_coin.py`, `i_gem.py`, `i_case.py daily|royal|holo|shogun`, `i_misc.py <name>`, `post.py` — толстая тёмная обводка по альфе цветом тёмного оттенка предмета + искра). PNG: `assets/ui/icons/`.
Стиль: объёмные мультяшные модели с фасками, глянцевый coat, тёплый ключевой + холодный контровой свет, обводка ~12 px.
Иконки (25): coin (восьмиугольник с **ножом** вместо пули), gem, case_daily/royal/holo/shogun, calendar, clock, lightning, trophy, skull, target, gamepad, ticket, shield (ранг), shop, toggles, gear, friends, speaker, fire, close_x, lock, crown, knife. Текстуры: sunburst, glow, btn_shine (полосы-скос), spark. Логотипы RA не копировались.

Загрузка: Decal на users/7814861363, все **Approved**; Image id через `game:GetObjects` — таблица в `Tokens.Icon`/`Tokens.Tex`:
coin 128406738069958 · gem 93214018297608 · case_daily 94987792898757 · case_royal 97683121687974 · case_holo 76656618133976 · case_shogun 109544608385266 · calendar 75024236811946 · clock 101620208031764 · lightning 110394018693624 · trophy 134727210222382 · skull 133536101858980 · target 85968714676573 · gamepad 104784969166418 · ticket 107950623334181 · shield 102601455918777 · shop 115677283668954 · toggles 109460056591960 · gear 101585342328043 · friends 97358251375024 · speaker 137593659918092 · fire 73116317562278 · close_x 104697084382670 · lock 102647438334235 · crown 91292326807565 · knife 114578236494714 · sunburst 125197060330300 · glow 140482026363804 · btn_shine 80455519809215 · spark 133737491171747.

## 3. Витрина `StarterGui.UIKit_Showcase`
- ScreenGui Enabled=false, ResetOnSpawn=false, IgnoreGuiInset; LocalScript `Mount` (`src/startergui/UIKitShowcaseMount.client.luau`), React-дерево `src/client/ui/ra/showcase/Showcase.luau` монтируется лениво.
- Включение: `LocalPlayer:SetAttribute("UIKitShowcase", true)` / `ScreenGui.Enabled = true` / **F8 в Studio**; закрытие — X, Bksp или атрибут false. Вкладка снаружи: атрибут `UIKitTab` = buttons|controls|cards|icons. Пока открыта — остальные ScreenGui игрока скрыты и восстанавливаются при закрытии.
- 4 вкладки (Q/E): Buttons · Controls · Cards · Icons. Интерактив: цена 1,200 списывает монеты и краснеет при нехватке, «+» в валюте добавляет 500/10 (докрутка), клик по иконке дока = +1 бейдж (pop), ×1/×3, все тумблеры/слайдеры/вкладки рабочие.
- **Важно для lead:** StarterGui добавлен в `default.project.json`, но запущенный `rojo serve` новые узлы проекта не подхватил → ScreenGui создан в Studio вручную (тот же код). Нужно: **перезапустить rojo serve** и **сохранить place** (я не сохранял).

## 4. Проверка
Play-сессии короткие (<20 с каждая на проверку). Итог последней: открытие → 4 вкладки → закрытие (blur 20→0, HUD вернулся) → повторное открытие; ошибок UI/React — 0. Найдено и исправлено по ходу: `key` — зарезервированный проп React (KeyHint → `label`); `createRoot(gui)` удалял сам скрипт Mount (теперь рендер в папку `ReactRoot`); затемнение рисовалось поверх кита (ZIndex); UIGradient на CanvasGroup красил весь арт карточки (вынесен в Base-фрейм). В консоли остаются только прежние чужие предупреждения (TexturePack, звук 203785492).

## 5. Отличия от RA / вопросы Daniil
1. В карточках стоит одна иконка ножа-заглушки — арт скинов (рендеры наших ножей) подключим на этапе Loadout.
2. Иконки настроек в RA — плоские белые глифы; у нас пока 3D (глифов не делал — нужно решение: рисовать плоские в Blender или оставить 3D).
3. Иконки — моя интерпретация стиля RA (оригиналы не копировались); если стиль не тот — правлю по одному, скрипты параметрические.
4. Hover/press видны только вживую (F8 в Studio).
