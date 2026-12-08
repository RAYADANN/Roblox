# Crash — промпты для ChatGPT

> **Стиль утверждён (31.10): B «Roblox studs».** Якорь стиля — `assets/icons/icon_cases_styleB_studs.png` (прикладывать к каждому запросу). Раздел 0 (машинка) больше не нужен. (картинки UI, набор на утверждение стиля)

## Как генерировать

1. **Сначала якорь стиля.** Сгенерируй картинку №0 (ниже). Если нравится, сохрани её. Во всех следующих запросах прикладывай её и добавляй фразу из блока «Хвост для каждого промпта».
2. **Одна иконка на картинку**, квадрат 1024×1024, **прозрачный фон** (ChatGPT это умеет: пиши «transparent background, PNG»). Если фон не прозрачный — не страшно, агент вырежет.
3. Если иконка не та — пиши в тот же чат «same style, but …», а не начинай новый (так стиль держится).
4. **Куда класть:** `C:\Projects\Roblox\Crash\assets\icons\` с именем из списка (например `icon_shop.png`). Фоны и рамки — в `assets\ui\`.
5. Не нужно ничего обрезать или подгонять — это сделают агенты.

## Хвост для каждого промпта (копировать в конец)

```
Same art style as the attached reference image (icon_cases_styleB_studs.png): authentic Roblox look, built from classic Roblox plastic bricks with visible round studs on top surfaces, smooth matte-satin plastic (not glassy gloss), soft even lighting with gentle ambient occlusion, slightly rounded block edges, bright saturated Roblox colors, clean thin dark outline, slight 3/4 front view, centered with 8% padding, no text, transparent background, PNG, square.
```

---

## 0. Якорь стиля

**icon_anchor.png**
```
A single game UI icon of a chunky red toy car (monster-truck proportions, huge black tyres with gold rims), glossy 3D cartoon style like top Roblox simulator games (Pet Simulator, Steal a Brainrot UI icons), bold saturated colors, soft studio lighting from top-left, strong specular highlights, thick dark navy outline around the whole silhouette, slight 3/4 front view, centered with padding, no text, transparent background, PNG.
```

---

## 1. Иконки HUD (кнопки)

| Файл | Промпт (+ хвост) |
|---|---|
| icon_shop.png | `A red-and-white striped shopping bag with a golden wrench sticking out and a small gold coin, game shop icon.` |
| icon_cases.png | `A sturdy steel crate with gold corners, a glowing question mark on the front, small colorful crystals peeking out of the lid, loot box icon.` |
| icon_garage.png | `A small cream-brick garage building with a yellow roll-up door and hazard-stripe frame, tiny red car nose peeking out, garage icon.` |
| icon_rebirth.png | `Two curved glowing purple arrows forming a circle around a car tyre, rebirth / prestige icon.` |
| icon_daily.png | `A red tear-off calendar page with a gift ribbon on top and a big golden star, daily reward icon.` |
| icon_rewards.png | `A red gift box with a big gold bow, sparkles around it, rewards icon.` |
| icon_weekly.png | `A gold star badge with a checkered racing ribbon and a small car silhouette in the center, weekly shop icon.` |
| icon_settings.png | `A chunky silver gear made of car parts (bolts, a spark plug), settings icon.` |
| icon_index.png | `A thick blue book with a car emblem on the cover and a gold bookmark, collection / index icon.` |
| icon_close.png | `A rounded square red button with a thick white X, glossy, close button icon.` |

## 2. Иконки валют и статов

| Файл | Промпт (+ хвост) |
|---|---|
| icon_cash.png | `A thick stack of green cash banknotes with a gold coin on top, money icon.` |
| icon_bone.png | `A cartoon white bone, slightly cracked with a small crack line, bones / damage counter icon.` |
| icon_depth.png | `A bold blue downward double-chevron arrow with a small rocky ground piece, depth meter icon.` |
| icon_x2cash.png | `A green money bag overflowing with cash and gold coins with a big glossy golden "x2" badge (the only text allowed: x2), premium boost icon.` |
| icon_robux_coin.png | `A shiny gold coin with an emerald hexagon gem in the middle, premium currency icon.` |

## 3. Фоны карточек кейсов (по редкостям) — в `assets\ui\`

Квадрат 1024×1024, **без прозрачности**, без обводки. Один промпт, меняется только цвет:

```
Game UI card background, square, radial sunburst rays from the center, smooth gradient from light center to darker edges, a few soft sparkles and diagonal light streaks, subtle stud/dot pattern texture, no objects, no text, polished mobile game shop card art, color: <COLOR>.
```

| Файл | <COLOR> |
|---|---|
| card_common.png | `cool grey and silver` |
| card_uncommon.png | `lime green` |
| card_rare.png | `bright sky blue` |
| card_epic.png | `vivid purple and magenta` |
| card_legendary.png | `gold and warm orange` |
| card_mythic.png | `crimson red with ember-orange glow` |
| card_exclusive.png | `emerald green with gold sparkles` |

## 4. Рамка окна и кнопки — в `assets\ui\`

**panel_window.png** (16:9, прозрачный фон снаружи рамки)
```
Empty game UI window frame for a Roblox simulator, garage workshop theme: thick dark steel panel with rounded corners, bolts in the corners, a header bar on top with yellow-black hazard stripes on the right part, inner area plain dark slate (empty, for content), glossy bevel highlights, thick dark navy outline, no text, no icons, transparent background outside the frame, PNG, 16:9.
```

**btn_green.png / btn_red.png / btn_yellow.png** (3:1, прозрачный фон)
```
Empty glossy game UI button, pill-shaped with rounded corners, <COLOR> with a lighter top half and a shiny highlight stripe, darker bottom edge for depth, thick dark navy outline, no text, transparent background, PNG, 3:1.
```
`<COLOR>`: `bright green` / `bright red` / `golden yellow`.

## 5. Арты кейсов для карточек (по желанию, с референсом)

Приложи скриншот нужного кейса из Studio (`docs\reports\screens\3d-case-lineup-v2\`) и напиши:
```
Redraw the object from the attached screenshot as a glossy 3D cartoon game icon, keep its shape, colors and key details, make it look premium and appealing, + хвост.
```
Файлы: `case_junkcrate.png`, `case_toolbox.png`, `case_garagevault.png`, `case_nitroengine.png`, `case_crystalcore.png`, `case_dragonegg.png`, `case_goldentrophy.png`.

---

Порядок: 0 → 1 → 2 → 3 → 4 (раздел 5 — после утверждения стиля). Когда картинки лежат в папках, скажи лиду — UI-агент соберёт HUD и магазин кейсов из них.
