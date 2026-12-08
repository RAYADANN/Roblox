# Референсы SKI (critic/refs, 15.11.2026) — на утверждение Daniil

Источники [Утверждено Daniil 15.11]: реальный фристайл (X Games, Olympics/YOG, World Cup, фото про-райдеров) + геймплей Riders Republic и Steep. Обложек и промо-арта нет: игровые кадры — стоп-кадры из записей геймплея на YouTube (720p), реальные — стоп-кадры трансляций и фото Wikimedia Commons (Olympics/YOG), предметы — студийные фото товаров (evo.com). Подробные ссылки на каждый кадр — в таблице внизу (`?t=` = секунда кадра).

## Листы (открывать их, по 7–12 кадров, каждый подписан)
| лист | что | для кого |
|---|---|---|
| `sheet_A.jpg` | 9 грэбов GDD §4.2 + 3 грэба в Riders Republic | coder-anim |
| `sheet_A2.jpg` | Cork / Rodeo / Misty / Bio (RR, с подписью трюка в кадре), реальные инверты и флэт-вращение, 50-50, Rail Slide, Press, бокс | coder-anim |
| `sheet_A3.jpg` | ангуляция, tuck, толчок палками, стоп, приземления, Yard Sale/крахи, поворот в Steep | coder-anim |
| `sheet_B.jpg` | реальные park twin-tip лыжи с яркими топшитами, крепления, палки | 3d |
| `sheet_B2.jpg` | лыжи в Riders Republic: витрина + фантазийные (Rocket Skis, сезонные награды) | 3d |
| `sheet_C.jpg` | слоупстайл-курсы, кикеры, пайп, перила, дропы + 3 настроения | level-designer, builder |
| `sheet_D.jpg` | шлемы, маски, лавинные рюкзаки, варежки, балаклава/бафф + как носят про | 3d |

Папки с отдельными кадрами: `A_tricks/`, `B_skis/`, `C_terrain/`, `D_gear/` (имя файла = номер на листе). `_work/` — черновики (контакт-листы видео, сырые картинки), можно удалить.

## Проверка названий грэбов GDD §4.2 (по глоссариям NBC Olympics, BCA, ski.com)
- **Safety** — верно (рука той же стороны, внешний край под ботинком).
- **Truck Driver**, **Tail**, **Daffy** — верно. Daffy — без руки, шпагат вперёд/назад.
- **Mute** — уточнить: в реальном фристайле это **лыжи скрещены**, противоположная рука держит лыжу **перед креплением** (не у самого носка).
- **Critical** — почти верно: противоположная рука на **внутренний край** противоположной лыжи, **перед креплением**. «Между ног» — не обязательно, рука идёт через корпус спереди.
- **Japan** — в GDD описан неточно («Mute + лыжи назад-вверх»). Реально: **одна нога вытянута, другая поджата за переднюю**; рука заходит под колено поджатой ноги и держит её лыжу (внутренний край под ботинком), лыжа уходит назад-вверх. Это одна-ногая поза, не «обе лыжи назад».
- **Blunt** — верно: хват за **самый конец хвоста**, лыжа почти вертикально.
- **Iron Cross** — название настоящее, но это **олд-скул (могул/акро)**, обычно **без грэба**: носы скрещены, хвосты врозь (по франц. термину — хвосты к спине), руки в стороны. «Рука на перекрестье» — наш вымысел; можно оставить как стилизацию или сделать без руки. [Решение Daniil]
- Офф-аксисы Cork/Double Cork/Rodeo/Misty/Bio/Flatspin, перила 50-50 / Rail Slide (поперёк — в лыжах так и называется) / Nose-Tail Press / 270 On-Off / Switch Up, а также «Yard Sale» — названия верные. Lincoln Loop — тоже реальный трюк (решение «не используем» — ок).
- В Riders Republic в HUD видны свои названия: «Blunt Grab», «Double Tailgrab», «Toxic Grab» (A 10–12), т.е. топ-игра тоже использует реальные имена.

## Выводы для ролей
**coder-anim (A, A2, A3)**
1. Лыжные грэбы читаются за счёт **колен к груди + одной-двух лыж, вынесенных из параллели** (крест, шпагат, вертикаль). Параллельные лыжи с рукой у ботинка (Safety) — самый «скучный» силуэт, его надо подчёркивать твиком (лыжи косо).
2. Mute/Iron Cross/Toxic — **крест лыж** главный узнаваемый мотив лыжного фристайла; нужен канал развода/скрещивания `LSki/RSki` с хорошим диапазоном (до ~40–60°).
3. Офф-аксисы: корпус «складывается» на бок, лыжи **над** головой только в Rodeo/Misty/Bio; в Cork ноги не выше головы. RR-кадры A2 01–04 — с подписью трюка, по ним сверять ось.
4. Поворот = ангуляция (A3 01–02): бёдра и колени внутрь дуги, плечи почти горизонтальны, внешняя рука вперёд. Tuck (A3 03): спина горизонтально, кисти перед лицом, палки под мышками назад.
5. Yard Sale: лыжи отщёлкиваются в момент удара, тело кувыркается отдельно (A3 08–10). Кадр стопа (A3 05) слабый — для финальной позы ориентироваться на веер снега у Steep (A3 11) и описание GDD §3.2.

**3d (B, B2, D)**
1. Park twin-tip: оба конца загнуты, **графика на весь топшит**, крупный логотип/паттерн, пары часто «зеркальные» по цвету (B 01–04). Крепления — массивные, с ярким акцентом (B 07–08), палки — тонкие, с яркой рукоятью (B 09).
2. Riders Republic показывает лыжи на тёмной витрине с ботинками и крупным топшитом (B2 01–03) — тот же приём, что наш лист превью (тёмный градиент).
3. Фантазийные: Rocket Skis — реактивные сопла на хвостах и **светящийся синий выхлоп**, читаются издали (B2 04–05); «леденцовая» раскраска (B2 06). Реальных «фантазийных» лыж в RR/Steep мало — для мификов шире брать идеи (стихии, свет, механика), но силуэт крепления оставлять настоящим.
4. Экипировка фристайлера: шлем гладкий матовый с козырьком-маской, **маска крупная, безрамочная, зеркальная** (D 03), варежки и «трёхпалки» (не перчатки), балаклава-худ/бафф — главный стилевой маркер; лавинный рюкзак — с ручкой-триггером на лямке (D 05).
5. Про-райдеры подбирают шлем+маску **в цвет костюма** (D 11) — хорошая тема для наборов.

**level-designer / builder (C)**
1. Слоупстайл-курс = **сначала рельсовая секция (2–3 параллельных линии перил/боксов), потом 3 кикера-«стола»** с плоской вершиной (C 01–03). Стол во много раз выше райдера (C 03, оценка на глаз — проверить метрики баллистикой генератора).
2. Riders Republic строит парки из ярких деревянных/металлических фигур с баннерами и делает **нестандартные фигуры** (деревянный спайн, дропы с конструкций) — C 06, 09, 12.
3. В отличие от Snowboard (бело-голубая SSX-зима) предлагаю 3 настроения [Решение Daniil]:
   - **Настроение 1 «Золотой час, охра»** (C 06, 07, 10, 12): тёплый низкий закат, оранжево-охристые скалы и склоны, длинные тени, лиственницы. Самое отличное от Snowboard и самое «дорогое». **Рекомендация.**
   - **Настроение 2 «Ночной биг-эйр»** (C 05): синие сумерки, прожекторы, огни посёлка внизу, освещённые фигуры как маяки. Эффектно, но риск хуже читаемости рельефа на телефоне.
   - **Настроение 3 «Холодный хай-альпин»** (C 11): глубокое синее небо, серые скальные пики, плотный снег, контрастные тени. Ближе всего к Snowboard — отличать скалами/цветом фигур.
4. Livigno 2026 (C 04–05) — актуальный олимпийский парк: пайп и огромная рампа биг-эйра как ориентир-«маяк» на карте.

## Честные оговорки
- Видео 720p, трансляции — райдер мелкий; для поз лучше подборки фото (PF, A 01–05), там фото профессионалов (видео-подборка с обрезками/надписями поверх).
- Кадр хоккей-стопа (A3 05) — инструктор, а не про-фристайл: хорошего чистого кадра найти не удалось.
- Flatspin реального кадра с подписью нет; A2 07 — плоское вращение «на глаз».
- Iron Cross (A 09) — фото олимпийца-могулиста (Patrick Deneen), не слоупстайл.
- Фото YOG 2020 (Lausanne) — олимпийский уровень, но юниоры; X Games 2025 и Livigno 2026 — взрослый топ.

## Все кадры и источники
| файл | что | источник | ссылка |
|---|---|---|---|
| `A_tricks/A1_01_safety.jpg` | Safety — рука той же стороны, внешний край под ботинком | Peak Force — All SKI GRABS (подборка фото про-райдеров) (t=4s) | https://youtu.be/65P4FN9pP_Q?t=4 |
| `A_tricks/A1_02_mute.jpg` | Mute — лыжи скрещены, противоположная рука перед креплением | Peak Force — All SKI GRABS (подборка фото про-райдеров) (t=80s) | https://youtu.be/65P4FN9pP_Q?t=80 |
| `A_tricks/A1_03_japan.jpg` | Japan — одна нога поджата, рука из-под колена на лыжу, лыжа назад | Peak Force — All SKI GRABS (подборка фото про-райдеров) (t=188s) | https://youtu.be/65P4FN9pP_Q?t=188 |
| `A_tricks/A1_04_tail.jpg` | Tail — рука на хвост лыжи | Peak Force — All SKI GRABS (подборка фото про-райдеров) (t=336s) | https://youtu.be/65P4FN9pP_Q?t=336 |
| `A_tricks/A1_05_truck_driver.jpg` | Truck Driver — обе руки на носы обеих лыж | Peak Force — All SKI GRABS (подборка фото про-райдеров) (t=404s) | https://youtu.be/65P4FN9pP_Q?t=404 |
| `A_tricks/A1_06_blunt.jpg` | Blunt — самый конец хвоста, лыжа почти вертикально (Dew Tour) | BCA blog — фото A. VanLaanen, Dew Tour | https://backcountryaccess.com/blog/p/backcountry-ski-tricks-101-stylish-freestyle-grabs |
| `A_tricks/A1_07_critical.jpg` | Critical — внутренний край противоположной лыжи (T. Wallisch, X Games) | all ski grabs (71) — нарезка клипов, вкл. X Games (t=157s) | https://youtu.be/WLMqwpYyR2U?t=157 |
| `A_tricks/A1_08_daffy.jpg` | Daffy — шпагат вперёд/назад, без руки | all ski grabs (71) — нарезка клипов, вкл. X Games (t=408s) | https://youtu.be/WLMqwpYyR2U?t=408 |
| `A_tricks/A1_09_iron_cross.jpg` | Iron Cross — носы скрещены, хвосты врозь, руки в стороны (Olympics, могул) | Patrick Deneen jump cr.jpg | https://commons.wikimedia.org/wiki/File:Patrick_Deneen_jump_cr.jpg |
| `A_tricks/A1_10_game_rr_grab1.jpg` | Riders Republic — «Blunt Grab» (подпись HUD), вид сзади | Steep vs Riders Republic — Ski Tricks (геймплей) (t=220s) | https://youtu.be/Oheg2qU7uAo?t=220 |
| `A_tricks/A1_11_game_rr_grab2.jpg` | Riders Republic — «Double Tailgrab», лыжи врозь | Steep vs Riders Republic — Ski Tricks (геймплей) (t=400s) | https://youtu.be/Oheg2qU7uAo?t=400 |
| `A_tricks/A1_12_game_rr_cross.jpg` | Riders Republic — «Toxic Grab», лыжи крестом | Steep vs Riders Republic — Ski Tricks (геймплей) (t=450s) | https://youtu.be/Oheg2qU7uAo?t=450 |
| `A_tricks/A2_01_cork_rr.jpg` | Cork (Riders Republic, подпись в кадре) | Riders Republic — ALL Ski Flips & Spins guide (геймплей) (t=60.5s) | https://youtu.be/t-hvNnAIRtU?t=60 |
| `A_tricks/A2_02_rodeo_rr.jpg` | Rodeo (Riders Republic) | Riders Republic — ALL Ski Flips & Spins guide (геймплей) (t=68.5s) | https://youtu.be/t-hvNnAIRtU?t=68 |
| `A_tricks/A2_03_misty_rr.jpg` | Misty (Riders Republic) | Riders Republic — ALL Ski Flips & Spins guide (геймплей) (t=101.5s) | https://youtu.be/t-hvNnAIRtU?t=101 |
| `A_tricks/A2_04_bio_rr.jpg` | Bio (Riders Republic) | Riders Republic — ALL Ski Flips & Spins guide (геймплей) (t=85.5s) | https://youtu.be/t-hvNnAIRtU?t=85 |
| `A_tricks/A2_05_offaxis_real1.jpg` | Офф-аксис, вниз головой (YOG 2020 slopestyle) | 2020-01-20 Freestyle skiing at the 2020 Winter Youth Olympics – Men's Freeski Slopestyle – Finale – 1st run (Martin Rulsch) 039.jpg | https://commons.wikimedia.org/wiki/File:2020-01-20_Freestyle_skiing_at_the_2020_Winter_Youth_Olympics_%E2%80%93_Men%27s_Freeski_Slopestyle_%E2%80%93_Finale_%E2%80%93_1st_run_(Martin_Rulsch)_039.jpg |
| `A_tricks/A2_06_offaxis_real2.jpg` | Инверт с крестом лыж (YOG 2020 slopestyle) | 2020-01-20 Freestyle skiing at the 2020 Winter Youth Olympics – Men's Freeski Slopestyle – Finale – 1st run (Martin Rulsch) 014.jpg | https://commons.wikimedia.org/wiki/File:2020-01-20_Freestyle_skiing_at_the_2020_Winter_Youth_Olympics_%E2%80%93_Men%27s_Freeski_Slopestyle_%E2%80%93_Finale_%E2%80%93_1st_run_(Martin_Rulsch)_014.jpg |
| `A_tricks/A2_07_flatspin_real.jpg` | Плоское вращение, корпус горизонтально (≈Flatspin) | 2020-01-20 Freestyle skiing at the 2020 Winter Youth Olympics – Men's Freeski Slopestyle – Finale – 1st run (Martin Rulsch) 006.jpg | https://commons.wikimedia.org/wiki/File:2020-01-20_Freestyle_skiing_at_the_2020_Winter_Youth_Olympics_%E2%80%93_Men%27s_Freeski_Slopestyle_%E2%80%93_Finale_%E2%80%93_1st_run_(Martin_Rulsch)_006.jpg |
| `A_tricks/A2_08_rail_5050.jpg` | 50-50 — лыжи вдоль перил (X Games 2025) | X Games Aspen 2025 — Men’s Ski Slopestyle Top 3 (t=150s) | https://youtu.be/z0DurcPjaYI?t=150 |
| `A_tricks/A2_09_rail_slide.jpg` | Rail Slide — лыжи поперёк перил (X Games 2025) | X Games Aspen 2025 — Men’s Ski Slopestyle Top 3 (t=228s) | https://youtu.be/z0DurcPjaYI?t=228 |
| `A_tricks/A2_10_box_press.jpg` | Nose Press на боксе (YOG 2020) | 2020-01-20 Freestyle skiing at the 2020 Winter Youth Olympics – Men's Freeski Slopestyle – Finale – 1st run (Martin Rulsch) 033.jpg | https://commons.wikimedia.org/wiki/File:2020-01-20_Freestyle_skiing_at_the_2020_Winter_Youth_Olympics_%E2%80%93_Men%27s_Freeski_Slopestyle_%E2%80%93_Finale_%E2%80%93_1st_run_(Martin_Rulsch)_033.jpg |
| `A_tricks/A2_11_box_slide.jpg` | Слайд по боксу поперёк (YOG 2020) | 2020-01-20 Freestyle skiing at the 2020 Winter Youth Olympics – Men's Freeski Slopestyle – Finale – 1st run (Martin Rulsch) 024.jpg | https://commons.wikimedia.org/wiki/File:2020-01-20_Freestyle_skiing_at_the_2020_Winter_Youth_Olympics_%E2%80%93_Men%27s_Freeski_Slopestyle_%E2%80%93_Finale_%E2%80%93_1st_run_(Martin_Rulsch)_024.jpg |
| `A_tricks/A2_12_rail_rr.jpg` | Riders Republic — перила в парке | Best Riders Republic snow parks (геймплей) (t=112s) | https://youtu.be/ZvqquC6iTuY?t=112 |
| `A_tricks/A3_01_angulation1.jpg` | Ангуляция: колени/бёдра внутрь дуги, плечи ровно (WC GS Sölden) | FIS World Cup GS Sölden — slow motion (t=108s) | https://youtu.be/BJNJefrItLU?t=108 |
| `A_tricks/A3_02_angulation2.jpg` | Ангуляция, вид спереди (WC GS Sölden) | FIS World Cup GS Sölden — slow motion (t=138s) | https://youtu.be/BJNJefrItLU?t=138 |
| `A_tricks/A3_03_tuck.jpg` | Скоростной присед (tuck): палки под мышками, руки вперёд (Olympics DH) | Andrej Šporn at the 2010 Winter Olympic downhill.jpg | https://commons.wikimedia.org/wiki/File:Andrej_%C5%A0porn_at_the_2010_Winter_Olympic_downhill.jpg |
| `A_tricks/A3_04_pole_push.jpg` | Толчок палками на старте (WC GS, стартовые ворота) | FIS World Cup GS Sölden — slow motion (t=0.5s) | https://youtu.be/BJNJefrItLU?t=0 |
| `A_tricks/A3_05_hockey_stop.jpg` | Параллельный стоп — лыжи поперёк склона (инструктор, слабый кадр) | SkiCoachingOnline — How to stop on skis (t=46s) | https://youtu.be/YJlKbXoTjm0?t=46 |
| `A_tricks/A3_06_landing1.jpg` | Приземление: амортизация, руки вперёд (YOG 2020) | 2020-01-20 Freestyle skiing at the 2020 Winter Youth Olympics – Men's Freeski Slopestyle – Finale – 1st run (Martin Rulsch) 011.jpg | https://commons.wikimedia.org/wiki/File:2020-01-20_Freestyle_skiing_at_the_2020_Winter_Youth_Olympics_%E2%80%93_Men%27s_Freeski_Slopestyle_%E2%80%93_Finale_%E2%80%93_1st_run_(Martin_Rulsch)_011.jpg |
| `A_tricks/A3_07_landing2.jpg` | Приземление, вид спереди, ширина стойки (YOG 2020) | 2020-01-20 Freestyle skiing at the 2020 Winter Youth Olympics – Men's Freeski Slopestyle – Finale – 1st run (Martin Rulsch) 030.jpg | https://commons.wikimedia.org/wiki/File:2020-01-20_Freestyle_skiing_at_the_2020_Winter_Youth_Olympics_%E2%80%93_Men%27s_Freeski_Slopestyle_%E2%80%93_Finale_%E2%80%93_1st_run_(Martin_Rulsch)_030.jpg |
| `A_tricks/A3_08_yardsale1.jpg` | Yard Sale — лыжа отстегнулась, веер снега (big air) | Big Air crash highlights (Toyota One Hit Wonder) (t=48s) | https://youtu.be/do3H0FyuJ_M?t=48 |
| `A_tricks/A3_09_yardsale2.jpg` | Yard Sale — тело кувыркается, лыжа/палка отдельно | Big Air crash highlights (Toyota One Hit Wonder) (t=81s) | https://youtu.be/do3H0FyuJ_M?t=81 |
| `A_tricks/A3_10_crash_air.jpg` | Потеря баланса в воздухе перед крахом (ноги врозь) | Big Air crash highlights (Toyota One Hit Wonder) (t=31s) | https://youtu.be/do3H0FyuJ_M?t=31 |
| `A_tricks/A3_11_carve_steep.jpg` | Steep — поворот с веером снега (игровая читаемость) | Steep vs Riders Republic — Ski Tricks (геймплей) (t=125s) | https://youtu.be/Oheg2qU7uAo?t=125 |
| `B_skis/B_01_ski_armada_arv106.jpg` | Armada ARV 106 — twin-tip, графика во весь топшит | evo.com — armada-arv-106 | https://www.evo.com/skis/armada-arv-106 |
| `B_skis/B_02_ski_faction_prodigy0.jpg` | Faction Prodigy 0 — яркий арт-топшит | evo.com — faction-prodigy-0 | https://www.evo.com/skis/faction-prodigy-0 |
| `B_skis/B_03_ski_line_blend.jpg` | Line Blend — комикс-графика, park twin-tip | evo.com — line-blend | https://www.evo.com/skis/line-blend |
| `B_skis/B_04_ski_line_chronic.jpg` | Line Chronic 101 — графичный узор | evo.com — line-chronic-101 | https://www.evo.com/skis/line-chronic-101 |
| `B_skis/B_05_ski_armada_arv96.jpg` | Armada ARV 96 — однотон + крупный логотип | evo.com — armada-arv-96 | https://www.evo.com/skis/armada-arv-96 |
| `B_skis/B_06_ski_k2_poacher.jpg` | K2 Poacher — светлая база, акценты | evo.com — k2-poacher | https://www.evo.com/skis/k2-poacher |
| `B_skis/B_07_bind_look.jpg` | Крепление Look Pivot 15 (поворотная пятка) | Look Pivot 2.0 15 GW Ski Bindings 2027 | https://www.evo.com/products/255477-look-pivot-2-0-15-gw-ski-bindings-2026 |
| `B_skis/B_08_bind_marker.jpg` | Крепление Marker Jester 16 | Marker Jester X MWerks 16 Ski Bindings 2027 | https://www.evo.com/products/269548-marker-jester-x-mwerks-16-ski-bindings-2026 |
| `B_skis/B_09_poles_line.jpg` | Палки Line Pin — яркая рукоять, кольцо | Line Pin Ski Poles 2027 | https://www.evo.com/products/266198-line-skis-pin-ski-poles-2026 |
| `B_skis/B_10_poles_faction.jpg` | Палки Faction Prodigy | Faction Prodigy Ski Poles 2026 | https://www.evo.com/products/208674-faction-prodigy-ski-poles-2026 |
| `B_skis/B2_01_rr_showroom_pink.jpg` | RR — витрина лыж: крупно топшит+крепление | Riders Republic — All Ski (витрина в игре) (t=192s) | https://youtu.be/dvRb1IFeJeU?t=192 |
| `B_skis/B2_02_rr_showroom_green.jpg` | RR — пара лыж с ботинками на витрине | Riders Republic — All Ski (витрина в игре) (t=42s) | https://youtu.be/dvRb1IFeJeU?t=42 |
| `B_skis/B2_03_rr_showroom_red.jpg` | RR — витрина, лыжи «elite» | Riders Republic — All Ski (витрина в игре) (t=264s) | https://youtu.be/dvRb1IFeJeU?t=264 |
| `B_skis/B2_04_rr_rocket1.jpg` | RR Rocket Skis — реактивные сопла, синее свечение | Riders Republic — Rocket Skis (геймплей PS5) (t=20s) | https://youtu.be/7VyfhL3A30c?t=20 |
| `B_skis/B2_05_rr_rocket2.jpg` | RR Rocket Skis в халфпайпе — свечение читается издали | Riders Republic — Rocket Skis (геймплей PS5) (t=100s) | https://youtu.be/7VyfhL3A30c?t=100 |
| `B_skis/B2_06_rr_rocket_pov.jpg` | RR Rocket Skis — «леденцовая» раскраска, вид от 1-го лица | Riders Republic — Rocket Skis (геймплей PS5) (t=40s) | https://youtu.be/7VyfhL3A30c?t=40 |
| `B_skis/B2_07_rr_season_items.jpg` | RR — сезонные награды: стилизованные доски/лыжи | Riders Republic — I Bought Everything (меню сезона) (t=128s) | https://youtu.be/EsjzylUiL5c?t=128 |
| `C_terrain/C_01_xg_course_aerial.jpg` | Слоупстайл-курс X Games 2025 сверху: перила → кикеры | X Games Aspen 2025 — Men’s Ski Slopestyle Top 3 (t=12s) | https://youtu.be/z0DurcPjaYI?t=12 |
| `C_terrain/C_02_xg_rail_section.jpg` | Рельсовая секция X Games: линии параллельно | X Games Aspen 2025 — Men’s Ski Slopestyle Top 3 (t=6s) | https://youtu.be/z0DurcPjaYI?t=6 |
| `C_terrain/C_03_xg_kicker.jpg` | Биг-кикер X Games: масштаб райдера к столу | X Games Aspen 2025 — Men’s Ski Slopestyle Top 3 (t=252s) | https://youtu.be/z0DurcPjaYI?t=252 |
| `C_terrain/C_04_livigno_halfpipe.jpg` | Livigno Snow Park, Olympics 2026: халфпайп днём | Die Halfpipe des Livigno Snow Park an den olympischen Spielen 2026.jpg | https://commons.wikimedia.org/wiki/File:Die_Halfpipe_des_Livigno_Snow_Park_an_den_olympischen_Spielen_2026.jpg |
| `C_terrain/C_05_livigno_bigair_dusk.jpg` | Livigno Big Air 2026 в сумерках — прожекторы (настроение 2) | Trampolino Big Air - Livigno - 01.jpg | https://commons.wikimedia.org/wiki/File:Trampolino_Big_Air_-_Livigno_-_01.jpg |
| `C_terrain/C_06_rr_park_sunset_rails.jpg` | RR парк на закате: перила, баннеры, охра (настроение 1) | Best Riders Republic snow parks (геймплей) (t=104s) | https://youtu.be/ZvqquC6iTuY?t=104 |
| `C_terrain/C_07_rr_park_kicker.jpg` | RR кикер над долиной в золотом свете | Best Riders Republic snow parks (геймплей) (t=128s) | https://youtu.be/ZvqquC6iTuY?t=128 |
| `C_terrain/C_08_rr_halfpipe_day.jpg` | RR халфпайп/квотерпайпы днём | Best Riders Republic snow parks (геймплей) (t=176s) | https://youtu.be/ZvqquC6iTuY?t=176 |
| `C_terrain/C_09_rr_wood_spine.jpg` | RR деревянный спайн/дроп — нестандартная фигура | Best Riders Republic snow parks (геймплей) (t=272s) | https://youtu.be/ZvqquC6iTuY?t=272 |
| `C_terrain/C_10_steep_golden.jpg` | Steep — фрирайд в лесу на закате | Steep vs Riders Republic — Ski Tricks (геймплей) (t=25s) | https://youtu.be/Oheg2qU7uAo?t=25 |
| `C_terrain/C_11_steep_cold_peak.jpg` | Steep — холодный голубой хай-альпин (настроение 3) | Steep vs Riders Republic — Ski Tricks (геймплей) (t=115s) | https://youtu.be/Oheg2qU7uAo?t=115 |
| `C_terrain/C_12_rr_ultranatural.jpg` | RR Red Bull Ultra Natural — дропы с деревянных конструкций | Riders Republic — Elite skis / Red Bull Ultra Natural (геймплей) (t=432s) | https://youtu.be/SCMip78YSvI?t=432 |
| `D_gear/D_01_helmet_smith.jpg` | Шлем Smith Summit — матовый, вентиляция | Smith Summit MIPS Helmet | https://www.evo.com/products/218180-smith-summit-mips-helmet |
| `D_gear/D_02_helmet_sweet.jpg` | Шлем Sweet Protection Trooper — рельефная оболочка | Sweet Protection Trooper 2Vi MIPS Helmet | https://www.evo.com/products/197235-sweet-protection-trooper-2vi-mips-helmet |
| `D_gear/D_03_goggles_oakley.jpg` | Маска Oakley Flight Deck — безрамочная, зеркальная | Oakley Flight Deck M Goggles | https://www.evo.com/products/91590-oakley-flight-deck-m-goggles |
| `D_gear/D_04_goggles_smith.jpg` | Маска Smith 4D MAG — тёмная линза, цветной ремень | Smith 4D MAG Goggles | https://www.evo.com/products/218130-smith-4d-mag-goggles |
| `D_gear/D_05_pack_bca.jpg` | Лавинный рюкзак BCA Float 22 — ручка триггера | BCA Float 22 Airbag Pack | https://www.evo.com/products/255144-bca-float-22-airbag-pack |
| `D_gear/D_06_pack_mammut.jpg` | Лавинный рюкзак Mammut Pro 35 | Mammut Pro 35 Airbag 3.0 Backpack (Set with Airbag) | https://www.evo.com/products/226903-mammut-pro-35-airbag-3-0-backpack-set-with-airbag |
| `D_gear/D_07_mitt_hestra.jpg` | Варежки Hestra Army Leather Heli — кожа, крага | Hestra Army Leather Heli Ski Mittens | https://www.evo.com/products/161089-hestra-army-leather-heli-ski-mittens |
| `D_gear/D_08_mitt_686.jpg` | Варежки-«трёхпалки» 686 Trigger | 686 GORE-TEX Linear Trigger Mittens | https://www.evo.com/products/261946-686-gore-tex-linear-trigger-mittens |
| `D_gear/D_09_balaclava.jpg` | Балаклава-худ BlackStrap | BlackStrap The Expedition Hood Balaclava | https://www.evo.com/products/96763-blackstrap-the-expedition-hood-balaclava |
| `D_gear/D_10_neck_tube.jpg` | Бафф/neck tube (мерино) | evo Outback Merino Neck Tube | https://www.evo.com/products/242524-evo-outback-merino-neck-tube |
| `D_gear/D_11_worn_pink.jpg` | На про-райдере: шлем+маска в цвет костюма (A. Ragettli, X Games) | X Games Aspen 2025 — Men’s Ski Slopestyle Top 3 (t=192s) | https://youtu.be/z0DurcPjaYI?t=192 |
| `D_gear/D_12_worn_redbull.jpg` | На про-райдере: шлем со спонсор-графикой + маска | X Games Aspen 2025 — Men’s Ski Slopestyle Top 3 (t=396s) | https://youtu.be/z0DurcPjaYI?t=396 |
