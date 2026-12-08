# References — Crash (Roblox, 2026 only)

Rule (Daniil, 31.10): reference only top Roblox games released in 2026, adapted to Roblox Stud style. UI follows studio bible 02-ui-ux §2.6 theme "Living thematic" (stud/semi-stud shapes, setting decor around windows, spring animations, one icon style).

## Images (docs/references/)
- sheet26_1.jpg — Steal An Egg (1.55M CCU, Jul 2026), Break and Steal an Egg (Sep), Ride A Pet (Apr)
- sheet26_2.jpg — Bike For Egg! (Sep), Throw Food For Animals (Sep), Anime Dice (Aug)
- sheet26_3.jpg — Backseat Rally (Oct, vehicle detail), +1 Speed Keyboard Escape (Jan), DONT SPLASH (Oct)
- sheet26_4.jpg — Climb For Animals Eggs (Sep), Ragdoll Reality (Oct)
- SAP.jpg — Steal A Pet And Ride It! (Oct 2026) — picked by Daniil: lobby + UI + VFX
- AAA.jpg — Anime Ability Arena — picked by Daniil: VFX (stills only; motion clip needed)
- lobby_user_ref.png — lobby screenshot picked by Daniil: style, textures, detail

## Lobby (from lobby_user_ref.png, SAP, Steal An Egg, Bike For Egg)
- Compact square plaza on a raised stud island; lime-green stud ground with checker tiling and scattered small stud tufts/stones/grass blades — floor is never flat-empty.
- Wide brown stud dirt path from spawn with painted arrows on the ground to the main goal (for us: to the launch lanes).
- Buildings around the edge, each = one function, with a big colored sign on the roof (CHARM / PALS / SPELLS style) and a framed door icon with a level/number.
- Stations on grey stud plinths with colored pads (red/yellow/green) and a sign post next to them.
- Terraced sandstone/dirt stud cliffs and stairs around the plaza; water below; textured stud surfaces everywhere (Studs/Inlet/visible bevel), no smooth plastic.
- Card-boards on walls (shop cards), leaderboard panel, striped awning stalls, 3D "SELL" letters.

## HUD
- Minimal HUD, corner-anchored, fixed places: cash bottom-left (big green outlined numerals + stud cash icon), Shop/Index pills on the left with red badges, multiplier tag top-center (yellow "1.5x"), timer bottom-right, one big red action button bottom-center.
- World BillboardGuis: price pads on floor, "Lvl 22 > 23", floating "+$" popups.

## VFX
- Floating "+33.8" numbers, glow trails, hatch/reveal bursts (SAP). Need a 10–20 s clip from Daniil for Anime Ability Arena to pin down what exactly is liked.

## Adaptation to Crash
- HUD layout per above; windows in stud shape with junkyard/garage decor (bolts, tires, hazard stripes).
- Lobby: raised stud island, arrow path to CliffEdge launch lanes, garages as edge buildings with roof signs, case shop as awning stall.
- Vehicles: Backseat Rally detail level built from stud parts. Ragdoll: Roblox avatar.

---
# MASTER STYLE: Steal A Pet And Ride It! (Daniil, 31.10)
"Lobby, UI, items and VFX — everything in this style, adapted to our game."
Files: references/SAP_key_frames.jpg (4 full frames: lobby, trail stall, epic cage, full HUD), SAP_walkthrough.jpg (24 frames of the tutorial), SAP_reveal_escape.jpg, SAP.jpg.

## World / lobby
- Bright lime grass with soft stud texture, slightly varied green tiles; blue sky with big puffy clouds; bright, saturated lighting, soft shadows, light bloom.
- Paths: light beige/stone stud slabs; white animated chevron arrows on the ground lead the player to the next goal.
- Buildings: detailed blocky facades — red barn walls, white trims, wooden posts and beams, pitched roofs, lanterns, windows; white picket fences; every building looks hand-built, not a box.
- Stalls: striped awnings (red/white, blue/white, green/white) with NPC; above them big 3D chunky outlined letters (SELL, STEAL, TRAILS SHOP, TALISMANS), colored with gradient + dark outline.
- Wooden-framed leaderboard boards; seasonal decor (Halloween pumpkins, purple neon) as an event layer.
- Pads: green square "Stand here to collect" pad with cash icon; glowing rings (yellow/blue) for teleports/actions; neon accents on machines.
- Items: voxel models (chunky cubes with bevel, like the pets) — readable silhouettes, saturated colors.

## UI
- Font: chunky rounded bold (Roblox built-in, e.g. FredokaOne/LuckiestGuy family), white with dark outline; world hints as large outlined text.
- Top-center: tutorial/quest panel — dark translucent plate, 3D icon left, title + subtitle, progress bar ("TUTORIAL 1/9").
- Bottom-left: vertical currency stack, glossy 3D icon + outlined number per currency (gems, speed with x1.15 multiplier, cash green, event candy).
- Left: 2x2 grid of glossy 3D icon buttons with label below and red count badges (Rebirth, Store, Index, Daily); "Slow Mode" toggle; "Friend Boost +0%".
- Right: column of glossy 3D icons (Rewards, Teleport, Talismans, Skins, Pets) + green offer button "x2 Money ONLY 29 R$".
- Bottom-center: progress bar ("LUCKY CAGE 2/5") above a 3-slot hotbar. Bottom-right: event timer with icon "in 16s". Top-right: dark translucent leaderboard (People / Money/s / Speed / Rebirths).
- Windows (Trail Shop): colored header, item cards tinted by item color, 3D render of the item, green price button + R$ button.
- Icons: glossy 3D cartoon renders with dark outline — ONE style for all icons (bible 2.4).

## VFX
- Rarity glow: neon crystals/aura in rarity color on cages (pink/purple for Epic), sparkles around.
- Speed lines/white streaks while riding; glowing rings on pads; colored trails behind the pet.
- Steal moment: full-screen yellow vignette flash + "RUN HOME!" banner.
- Reveal: rarity word in rarity color ("UNCOMMON"), name, "Normal · 1 in 10", "Ready!" in green; popups "+5 💎 Successful escape!", floating "+$/s".

## Our adaptation (Crash)
- Lobby = SAP farm hub → car hub: same grass/paths/chevrons/fences/lighting; garages = detailed barn-like garage buildings (pitched roof, trims, lanterns, big doors); CASES / WEEKLY / SELL stalls with awnings and 3D letters; chevrons lead to the launch lanes; TOP DEPTH board in wooden frame.
- Vehicles = voxel-chunky like SAP pets; cases = crates with rarity neon crystals and sparkles (like cages).
- HUD = SAP layout: cash stack bottom-left, Store/Index/Rebirth/Daily grid left, Garage/Rewards column right, quest panel top-center, launch power/progress bar bottom-center.
- Launch = "RUN HOME!" style flash + banner; bones/crash = floating "+$" and rarity-colored callouts.

---
# VEHICLES (Daniil, 31.10: "current cars look like a schoolkid made them — they must look so attractive you want to buy them, with effects like Steal A Pet; WOW")
Image: references/vehicles_2026.jpg — Drive a Cart Downhill! (Oct 2026), Launch Your CAR! (Oct 2026), Realistic Car Destruction (Oct 2026), Bike For Egg! (Sep 2026), Steal A Pet And Ride It! (Oct 2026, master style).
What makes them desirable:
- Strong CONCEPT per item, not "a car in another colour": Cart Downhill has a shark car, a crocodile-plane car; SAP has a crystal dragon, a kraken, a UFO. Each higher rarity = a more fantastic idea.
- Voxel construction like SAP pets: many small bevelled cubes → rich detail, clean silhouette, saturated 2–3 colour palette + one accent.
- Glow: Neon emissive strips/crystals in rarity colour (SAP Epic cage = pink/purple crystals), headlights, underglow.
- Rarity aura VFX: sparkles, glowing ring under the item, colored trail when moving, reveal burst.
- Chunky toy proportions: big wheels, short body, oversized details (exhausts, spoilers, teeth, fins).

---
# CASE OPENING (lead/direction, 01.11) — рефы для катсцены открытия кейса
Картинка: `references/case_opening_refs.jpg` (16 кадров с подписями). Подробный разбор и варианты — `docs/case-opening-variants.md`.
Правило 2026: все Roblox-игры ниже созданы в 2026 году (проверено через games.roblox.com 01.11.2026, онлайн — на эту дату). Genshin Impact — исключение: это личный референс Daniil.

| # | Игра | Ссылка | Создана / онлайн | Что берём (конкретно) | Что НЕ берём |
|---|---|---|---|---|---|
| R1 | **Genshin Impact** — молитва (wish) | видео: youtu.be/ubmeP-K_Xk8 (первый 5★), youtu.be/NSY9ydT7ft0 (золотая звезда), youtu.be/a3Dew9RoNYU (все варианты) | реф Daniil | 1) **Цвет падающей звезды = редкость сразу** (синий 3★ / фиолетовый 4★ / золотой 5★), видно на 1-й секунде — игрок уже знает, радоваться или нет, и смотрит дальше ради «кто именно». 2) Золото = отдельная длинная версия: звезда толще, искры, радужное гало, свой звук. 3) **Чёрный силуэт → вспышка → карточка**: имя, звёзды загораются по одной со звуком, поза. 4) На мультиоткрытии цвет звезды = лучшая редкость в пачке. 5) Повтор (дубль) показывает конвертацию в валюту прямо на карточке. 6) Кнопка Skip сверху справа. | Аниме-сплэш, небо; 10–15 с на каждое открытие — у нас кейсов много, это утомит. |
| R2 | **Steal A Pet And Ride It!** (мастер-стиль) | roblox.com/games/95168737547508 | 04.10.2026 / ~49K | Клетка открывается **прямо в мире, на своём участке** — все вокруг видят. Неоновые **кристаллы цвета редкости** на клетке = подсказка редкости ещё до открытия. «!!» над клеткой в момент открытия. Полоска **LUCKY CAGE 2/5** (гарант/пити) под хотбаром. Табло «RAREST PULL: Eternal — 1 in 46,000,000,000» в хабе. Подпись редкости цветным словом + «1 in N». | Отсутствие настоящей катсцены (у них открытие почти мгновенное — для нас мало). |
| R3 | **Steal An Egg** | roblox.com/games/107778070777162 | 25.07.2026 / **1,24M** (топ-1 из 2026) | Яйцо **трескается в гнезде, столб белого света** до раскрытия; у высоких редкостей — **фиолетовые молнии вокруг яйца** (кадр 10) = эскалация по редкости заметна издалека. Питомец выходит в мире крупно. | Пиксельный хаос эффектов на всех редкостях одинаково. |
| R4 | **Anime Dice** | roblox.com/games/113290951185459 | 15.08.2026 / ~55K | Редкое выпадение — **огромная сфера/кокон цвета редкости в мире** + крупная подпись **«1 in 400,000»** по центру экрана: шанс как гордость. | Кубики/RNG-оформление. |
| R5 | **Tap Simulator REBORN** | roblox.com/games/72858262610964 | 04.08.2026 / ~46K | **Мультиоткрытие**: все яйца пачки показаны сразу сеткой и раскрываются почти одновременно (кадр 12). **Панель шансов над яйцом** (58% / 33% / 6.5% / 1 in 2,500 / 1 in 6,000) с силуэтами наград. Auto-Delete для мусорных редкостей. | Перегруз цифрами и текстом. |
| R6 | **Sniper Arena** (и клон-собрат **Deagle Arena**, «[🔥NEW CASE]») | roblox.com/games/122446657157717 · roblox.com/games/84556640895285 | 10.01.2026 / ~20K · 19.04.2026 / ~25K | CS-лента предметов, **замедляется к остановке** + кнопка **SKIP**. Потом **витрина на чистом фоне**: предмет медленно крутится, блики; кнопки **SELL / NEXT 1/5 / REROLL** — быстрый проход по пачке и продажа мусора прямо из витрины. | Сама лента-рулетка (выглядит как казино, ломает «событие в мире»). |

**Принципы, которые мы берём из всех рефов вместе:** ранняя подсказка редкости цветом (R1, R2, R3) → нагнетание с эскалацией (R1 золото, R3 молнии) → силуэт и вспышка (R1) → крупная карточка: имя, редкость, «1 in N» (R1, R2, R4) → быстрый проход по пачке и SELL (R5, R6) → гордость на сервере: объявление и табло лучшего выпадения (R2).
