# Steal a Door — референсы из реального геймплея (refs v1)

17.11.2026 · агент refs. Все кадры — стоп-кадры из **самих видео геймплея** (YouTube), снятые в 1080p в нужную секунду. Превью, обложек, промо-артов и иконок игр нет.
Ссылка у каждого кадра ведёт прямо на этот момент видео (`&t=…s`).

**Как читать:** «Берём» — что именно хорошо сделано и что переносим (принцип, а не копию). «Не берём» — только где важно.
**Оговорки:**
- На части кадров есть веб-камера ютубера (прямоугольник в углу) или подписи автора (MH Stories 3 — японские субтитры). Смотреть на игру, не на оверлей.
- Все видео сняты в 2026 (одно — 28.12.2025, одно — официальное Hytale 18.11.2025, это пре-релизная сборка игры 2026). Сами Steal a Brainrot и Bubble Gum Simulator Infinity вышли в 2025, но в 2026 остаются в топе по онлайну — взяты по брифу lead, в кадрах их состояние 2026 года.
- Не-Roblox игры (Hytale, Pokémon Pokopia, Monster Hunter Stories 3 — все релизы 2026) взяты только для леса, порталов и хранителей, где Roblox-топы слабые.

Источники (видео):
| Код | Игра | Видео | Дата |
|---|---|---|---|
| SAE | Steal An Egg | https://www.youtube.com/watch?v=W7PpUDhjtBA (no commentary) | 29.08.2026 |
| LB | Be a Lucky Block | https://www.youtube.com/watch?v=IE_oU7X4S_c | 24.03.2026 |
| SAB1 | Steal a Brainrot | https://www.youtube.com/watch?v=ufkHgcjM5Vw (без вебкамеры) | 07.01.2026 |
| SAB2 | Steal a Brainrot | https://www.youtube.com/watch?v=DOz56wG22Mo | 28.12.2025 |
| SAB3 | Steal a Brainrot | https://www.youtube.com/watch?v=6uaQls3KoBw | 04.10.2026 |
| BSE | Break and Steal an Egg | https://www.youtube.com/watch?v=KAjZpqVVgPs | 14.11.2026 |
| SPA | +1 Spider Arm | https://www.youtube.com/watch?v=8Vh5sEsvkwU | 11.11.2026 |
| GAG2 | Grow a Garden 2 | https://www.youtube.com/watch?v=A-Ywmw1bU80 | 02.07.2026 |
| BGSI | Bubble Gum Simulator Infinity (новые анимации вылупления) | https://www.youtube.com/watch?v=DeThVmlJrMw | 10.10.2026 |
| HY1 | Hytale (порталы) | https://www.youtube.com/watch?v=7f1Z38lhHDA | 16.01.2026 |
| HY2 | Hytale (медведь) | https://www.youtube.com/watch?v=ZXQrJMn1rr8 | 15.01.2026 |
| HY3 | Hytale (офиц. геймплей) | https://www.youtube.com/watch?v=rhaqjb_S2X8 | 18.11.2025 |
| MHS1 | Monster Hunter Stories 3 (Nergigante) | https://www.youtube.com/watch?v=--_mWXYo6PI | 27.06.2026 |
| MHS2 | Monster Hunter Stories 3 (Canalta Deep Forest) | https://www.youtube.com/watch?v=3AO1BBzfDck | 14.03.2026 |
| PKP | Pokémon Pokopia (4K, no commentary) | https://www.youtube.com/watch?v=9gojb6ewyRU | 07.03.2026 |

---

## 1. lobby_tunnel — лобби с базами по бокам (6)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `StealABrainrot_lobby_night_wide.png` | SAB1 [6:34](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=394s) | Главный эталон компоновки: длинный коридор, базы-«коробки» стеной по обеим сторонам, по центру красные дорожки. Тёмное ночное небо с событием делает лобби «вайбовым» без лишнего декора — небо и свет работают за всех. |
| `StealABrainrot_lobby_night.png` | SAB1 [3:22](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=202s) | Табличка «YOUR BASE» над своей базой + неоновые фасады баз: игрок за 1 с находит свою. Таблички с именами владельцев над каждой базой. |
| `StealABrainrot_lobby_bases.png` | SAB3 [6:09](https://www.youtube.com/watch?v=6uaQls3KoBw&t=369s) | Вид изнутри базы на лобби: пьедесталы с ценой/доходом над каждым питомцем, плашки Collect, вдали ряд чужих баз — плотность и читаемость. |
| `LuckyBlock_lobby_street.png` | LB [0:54](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=54s) | Самое чистое и светлое лобби: яркие базы-домики с вывесками, красная дорожка по центру, надпись SAFE ZONE прямо на полу, далёкая перспектива ряда баз. Насыщенные, но ограниченные цвета. |
| `StealAnEgg_lobby_gift.png` | SAE [3:18](https://www.youtube.com/watch?v=W7PpUDhjtBA&t=198s) | Лобби Steal An Egg: стены туннеля без крыши, лидерборд-тотем, «FREE!» подарок как точка притяжения. Не берём: голые однотонные стены — наше лобби должно быть богаче (GDD §2). |
| `SpiderArm_neon_hub.png` | SPA [4:06](https://www.youtube.com/watch?v=8Vh5sEsvkwU&t=246s) | Неоновый тренировочный хаб: светящиеся кольца на полу, эмиссив-панели, «+800» всплывашки. Идея для беговых дорожек в лобби — светящийся пол как отклик. |

## 2. base — база игрока (7)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `LuckyBlock_base_slots.png` | LB [4:18](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=258s) | Места под питомцев — серые плиты в рамке на тёплом оранжевом полу; над питомцем имя, редкость цветом и $/s. Большая зелёная кнопка-цена на полу. Очень читаемо. |
| `LuckyBlock_upgrade_sign.png` | LB [5:18](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=318s) | Табличка улучшения прямо в мире: жёлтая плашка «Level 5 → Level 6», стрелка вверх, цена на зелёной кнопке. Ровно наш SurfaceGui «+1 место». |
| `LuckyBlock_safe_zone.png` | LB [2:30](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=150s) | Огромные буквы SAFE ZONE на полу — сейф-зона читается без UI. Берём для сейф-зоны мира (GDD §4.5). |
| `StealABrainrot_base_interior.png` | SAB2 [1:54](https://www.youtube.com/watch?v=DOz56wG22Mo&t=114s) | База как «гараж»: тёмные стены с белыми рамками-окнами, зелёные слоты по бокам, красная дорожка внутрь. Простая модульная геометрия. |
| `StealABrainrot_base_pets.png` | SAB2 [3:06](https://www.youtube.com/watch?v=DOz56wG22Mo&t=186s) | Питомцы стоят на слотах, над ними плашки имени/дохода; таймер «35s» на полу у кнопки блокировки. |
| `StealABrainrot_base_lockbase.png` | SAB1 [12:10](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=730s) | Плотно заставленная база + кнопка-плита «Lock Base» на полу с подписью. Наш аналог — кнопка защиты на базе. |
| `StealABrainrot_collect_pad.png` | SAB2 [4:30](https://www.youtube.com/watch?v=DOz56wG22Mo&t=270s) | Сбор денег: наступил на плиту — крупное всплывающее «Collect $84K». Берём сочный отклик сбора. |

## 3. protection — защита/лазеры (3)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `StealABrainrot_laser_bars.png` | SAB2 [1:30](https://www.youtube.com/watch?v=DOz56wG22Mo&t=90s) | Защита — вертикальные красные полупрозрачные лучи-прутья от пола до потолка. Цвет угрозы, видно с любого угла. У нас то же, но **под каждым предметом**, а не стеной (GDD §7). |
| `StealABrainrot_laser_collect.png` | SAB2 [11:30](https://www.youtube.com/watch?v=DOz56wG22Mo&t=690s) | Лучи крупно: ритм прутьев, мягкое свечение, «COLLECT ZONE» на полу за ними. |
| `StealABrainrot_lock_bat.png` | SAB2 [4:06](https://www.youtube.com/watch?v=DOz56wG22Mo&t=246s) | Вор с битой у защищённой базы: защищённые предметы видны, но недоступны — ровно наш принцип «видно, но не взять». |

## 4. conveyor — конвейер/«красная дорожка» и витрины (4)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `StealABrainrot_carpet_pets_walk.png` | SAB1 [7:06](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=426s) | Товар едет по красной дорожке через всё лобби, над каждым — имя/редкость/цена. Наш конвейер дверей = эта дорожка, но с лентой и дверями. |
| `StealABrainrot_carpet_rainbow_item.png` | SAB1 [3:06](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=186s) | Редкий (радужный) товар на дорожке выделяется свечением и цветом — сразу видно, за чем бежать. |
| `StealABrainrot_red_carpet_walk.png` | SAB2 [5:06](https://www.youtube.com/watch?v=DOz56wG22Mo&t=306s) | Дорожка от уровня глаз игрока: ширина, ритм, бордюры. |
| `BreakStealEgg_free_gift_shop.png` | BSE [13:18](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=798s) | Ряд витрин-автоматов (Top Money / Top Speed) + «FREE!» подарок с зелёным свечением — образец витрины за Robux у конвейера. |

## 5. door — двери/порталы, таблички (8)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `Hytale_portal_view_through.png` | HY1 [2:50](https://www.youtube.com/watch?v=7f1Z38lhHDA&t=170s) | **Лучший кадр портала:** каменная рама + бирюзовая светящаяся кромка + сквозь проём виден другой мир. Ровно наш момент «за дверью — мир». |
| `Hytale_portal_purple_base.png` | HY1 [3:10](https://www.youtube.com/watch?v=7f1Z38lhHDA&t=190s) | Портал подсвечивает пол вокруг (розовое пятно света) — дверь «живёт» и видна издалека. Берём световое пятно у двери на базе. |
| `Hytale_ruins_lightbeam.png` | HY1 [0:25](https://www.youtube.com/watch?v=7f1Z38lhHDA&t=25s) | Луч света в небо над входом в храм + парящие обломки: ориентир, видный отовсюду. Идея для пьедестала/выхода мира. |
| `SpiderArm_lobby_portals.png` | SPA [8:42](https://www.youtube.com/watch?v=8Vh5sEsvkwU&t=522s) | Хаб с порталами-мирами (Volcano, Cosmic, Rainbow, Kraken): каждый портал — своя тема и цвет, над ним табличка с названием и требованием. |
| `SpiderArm_world2_reveal.png` | SPA [7:30](https://www.youtube.com/watch?v=8Vh5sEsvkwU&t=450s) | Открытие нового мира: сразу виден весь масштаб, яркие ориентиры. |
| `BreakStealEgg_zone_banner_speed.png` | BSE [5:42](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=342s) | Баннер зоны «Desert Zone · Recommended: 1K Speed» — точь-в-точь наша «рекомендуемая скорость» на табличке двери. |
| `BreakStealEgg_ocean_zone.png` | BSE [9:18](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=558s) | Тот же баннер в другом мире + хранитель-краб на фоне — у каждого мира своя палитра. |
| `StealAnEgg_world_route_volcano.png` | SAE [4:54](https://www.youtube.com/watch?v=W7PpUDhjtBA&t=294s) | Маршрут мира — туннель, лавовые трещины светятся на стенах. Минимализм, но свет даёт тему. Не берём: пустой пол — нам нужно богаче. |

## 6. lootbox — яйца/лутбоксы (7)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `LuckyBlock_pedestal.png` | LB [1:06](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=66s) | Пьедестал со светящейся белой кромкой — предмет «ждёт, когда его возьмут». Наш пьедестал с лутбоксом. |
| `BreakStealEgg_starry_egg_run.png` | BSE [14:54](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=894s) | Несёшь яйцо над головой, «RUN!» сверху, светящийся след за игроком — момент погони. |
| `BreakStealEgg_frozen_egg_label.png` | BSE [6:42](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=402s) | Над яйцом крупно название + редкость цветом («Frozen Egg · Rare»). |
| `BreakStealEgg_lake_egg.png` | BSE [11:06](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=666s) | Яйца разной редкости рядом: свечение и цвет подписи растут с редкостью. |
| `StealABrainrot_festive_block.png` | SAB2 [11:42](https://www.youtube.com/watch?v=DOz56wG22Mo&t=702s) | Лутбокс на базе с таймером/«READY!» и ценой — наш лутбокс на распаковке. |
| `SpiderArm_free_gift_box.png` | SPA [1:30](https://www.youtube.com/watch?v=8Vh5sEsvkwU&t=90s) | Подарок-кейс в центре экрана, затемнение фона, «OPEN IT IN BOXES!» — подача награды. |
| `BGSI_egg_world.png` | BGSI [0:11](https://www.youtube.com/watch?v=DeThVmlJrMw&t=11s) | Огромное светящееся яйцо-ивент в мире с неоновой обводкой — лутбокс высокой редкости. |

## 7. pets — питомцы (5)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `GrowAGarden2_black_dragon.png` | GAG2 [1:10](https://www.youtube.com/watch?v=A-Ywmw1bU80&t=70s) | Крупный блочный питомец с читаемым силуэтом (крылья, хвост) рядом с аватаром — масштаб «редкого» питомца. |
| `GrowAGarden2_mutation_dragons.png` | GAG2 [9:55](https://www.youtube.com/watch?v=A-Ywmw1bU80&t=595s) | Мутации: «галактическая» текстура со звёздами, ледяная, лавовая с эмиссивом — мутация видна материалом, а не только цветом. Наши Gold/Rainbow/Crystal. |
| `StealABrainrot_owl_pet.png` | SAB1 [5:14](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=314s) | Простая круглая модель, огромные глаза — дружелюбный читаемый образ. |
| `StealABrainrot_secret_pet_label.png` | SAB1 [11:22](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=682s) | Подпись над питомцем: мутация («Radioactive»), имя, редкость («Brainrot God») цветом, $/s. Шаблон нашей плашки. |
| `LuckyBlock_pet_label.png` | LB [5:54](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=354s) | «Candy … Epic $10.9K/s» — крупный жирный шрифт с обводкой, редкость цветом, частицы мутации вокруг. |

## 8. guardian — хранители, которые гонятся (8)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `StealAnEgg_bear_sleeping.png` | SAE [2:06](https://www.youtube.com/watch?v=W7PpUDhjtBA&t=126s) | Хранитель-медведь спит у гнезда с яйцом, над ним «Z» — состояние «ожидание» понятно без текста. Прямой аналог нашего сценария. |
| `StealAnEgg_whale_sleeping.png` | SAE [1:30](https://www.youtube.com/watch?v=W7PpUDhjtBA&t=90s) | Хранитель другого мира (кит) — у каждого мира свой хранитель в теме мира. |
| `StealAnEgg_run_volcano.png` | SAE [1:06](https://www.youtube.com/watch?v=W7PpUDhjtBA&t=66s) | Погоня: красная виньетка по краям экрана + «RUN!!» + кнопка Drop. Дешёвый и сильный приём тревоги. |
| `BreakStealEgg_run_guardian.png` | BSE [8:06](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=486s) | Хранитель (пёс) гонится вплотную, красная рамка, «RUN!». |
| `Hytale_bear_forest.png` | HY2 [0:05](https://www.youtube.com/watch?v=ZXQrJMn1rr8&t=5s) | Медведь в воксельном стиле в лесу — пропорции, массивный силуэт, близко к Stud-стилю. База для медведя-друида. |
| `Hytale_bear_close.png` | HY2 [0:11](https://www.youtube.com/watch?v=ZXQrJMn1rr8&t=11s) | Медведь вблизи: детализация морды и меха блоками. |
| `MHStories3_nergigante_roar.png` | MHS1 [0:25](https://www.youtube.com/watch?v=--_mWXYo6PI&t=25s) | Рык босса: низкая камера, пасть к камере, шипы — эталон «пробуждения хранителя» для кат-сцены. |
| `MHStories3_nergigante_strange.png` | MHS1 [5:55](https://www.youtube.com/watch?v=--_mWXYo6PI&t=355s) | Босс на фоне, светящиеся глаза — «хранитель заметил тебя». Не берём: реализм шерсти/чешуи. |

## 9. forest_world — сказочный лес (7)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `Hytale_glow_mushrooms.png` | HY3 [9:00](https://www.youtube.com/watch?v=rhaqjb_S2X8&t=540s) | Светящиеся голубые грибы и кристаллы в тёмном лесу — главный «волшебный» акцент, тёплый факел против холодного свечения. |
| `Hytale_forest_day.png` | HY3 [1:20](https://www.youtube.com/watch?v=rhaqjb_S2X8&t=80s) | Дневной воксельный лес: слои планов, кроны разных оттенков зелёного, цветы у земли (нет голых стыков). |
| `Hytale_forest_path.png` | HY3 [0:20](https://www.youtube.com/watch?v=rhaqjb_S2X8&t=20s) | Тропа уходит в дымку — воздушная перспектива и ведущая линия к цели. |
| `MHStories3_canalta_forest3.png` | MHS2 [15:45](https://www.youtube.com/watch?v=3AO1BBzfDck&t=945s) | Глубокий лес: синие светящиеся частицы-светлячки в тени, контровой свет на кронах. Ближе всего к нашей формуле «светлячки + лучи + свечение». |
| `MHStories3_canalta_forest_monster.png` | MHS2 [7:15](https://www.youtube.com/watch?v=3AO1BBzfDck&t=435s) | Поляна в лесу, лучи сквозь кроны, мягкий туман — место для пьедестала и хранителя. |
| `Pokopia_flower_garden.png` | PKP [3:40:00](https://www.youtube.com/watch?v=9gojb6ewyRU&t=13200s) | Блочный мир, но «мягкий»: скруглённые блоки, плотные клумбы, тёплый свет. Пример как блочная геометрия выглядит дорого. |
| `Pokopia_habitat_mushrooms.png` | PKP [11:00:00](https://www.youtube.com/watch?v=9gojb6ewyRU&t=39600s) | Красные грибы, кувшинки, ёлки — кластеры декора по 3, вариативность размеров. |

## 10. vfx — распаковка, вспышки (6)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `BGSI_hatch_burst.png` | BGSI [0:20](https://www.youtube.com/watch?v=DeThVmlJrMw&t=20s) | Распаковка: яйцо в центре, многослойные кольца-сферы, лучи-звезда, частицы. Слои: вспышка → кольца → искры. |
| `BGSI_hatch_celestial.png` | BGSI [0:27](https://www.youtube.com/watch?v=DeThVmlJrMw&t=27s) | Выпадение Celestial: огненная капсула, «1 in 10,000,000,000», лучи по экрану — масштаб эффекта = редкость. |
| `BGSI_hatch_void_rings.png` | BGSI [0:46](https://www.youtube.com/watch?v=DeThVmlJrMw&t=46s) | Другая редкость — другой цвет и форма (красно-фиолетовые кольца-разлом). Разные распаковки по редкостям. |
| `BGSI_hatch_voidseeker.png` | BGSI [0:52](https://www.youtube.com/watch?v=DeThVmlJrMw&t=52s) | Высшая редкость: зелёные неоновые руки/глаз, глитч-квадраты — отдельный «кат-сцен» уровень. |
| `BreakStealEgg_hatch_burst.png` | BSE [14:06](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=846s) | Вылупление в мире: огненный шар + белые сферы — распаковка прямо на базе, не в UI. |
| `StealABrainrot_carpet_burst.png` | SAB1 [7:38](https://www.youtube.com/watch?v=ufkHgcjM5Vw&t=458s) | Белая вспышка-облако + шлейф по дорожке — дешёвый, но видный издалека эффект появления товара. |

## 11. ui — HUD, магазины, попапы (8)
| Файл | Игра · момент | Что берём |
|---|---|---|
| `LuckyBlock_shop_featured.png` | LB [9:54](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=594s) | Магазин: тёплая коричнево-оранжевая панель, вкладки-пилюли, зелёные кнопки с ценой в Robux, «Limited Time Only!» красным. Толстые обводки, крупный шрифт. |
| `LuckyBlock_exclusive_shop.png` | LB [3:42](https://www.youtube.com/watch?v=IE_oU7X4S_c&t=222s) | Тот же стиль в другом окне: Ultra Pack (товары + «=»), кнопка GIFT. Единая дизайн-система. |
| `SpiderArm_rebirth_popup.png` | SPA [1:42](https://www.youtube.com/watch?v=8Vh5sEsvkwU&t=102s) | Попап перерождения «До → После» (XP Boost x2 → x2.5, Level 30 → 1), большая зелёная кнопка. Шаблон нашего окна перерождения. |
| `GrowAGarden2_pet_info.png` | GAG2 [1:25](https://www.youtube.com/watch?v=A-Ywmw1bU80&t=85s) | Карточка питомца: иконка, имя, описание с цветными ключевыми словами, радужная плашка редкости «Super». |
| `GrowAGarden2_seed_shop.png` | GAG2 [4:10](https://www.youtube.com/watch?v=A-Ywmw1bU80&t=250s) | Список товаров с остатком, «NO STOCK» красным, радужные теги редкости, таймер restock. |
| `StealABrainrot_shop.png` | SAB2 [6:42](https://www.youtube.com/watch?v=DOz56wG22Mo&t=402s) | Тёмный магазин: Server Luck 2x→4x с таймером, VIP, 2X Money — набор продуктов как у нас (GDD §9). |
| `StealAnEgg_speed_shop.png` | SAE [3:42](https://www.youtube.com/watch?v=W7PpUDhjtBA&t=222s) | Сетка 3×2 карточек скорости с ценой — простой понятный магазин скорости. |
| `BreakStealEgg_pickaxe_shop.png` | BSE [10:18](https://www.youtube.com/watch?v=KAjZpqVVgPs&t=618s) | Карточки предметов с оранжевой шапкой, цена и Robux-цена рядом, рост силы читается по числам. |

---

## Рекомендация: главный эталон стиля

**Лобби и базы — Steal a Brainrot (кадры SAB1, без вебкамеры) + Be a Lucky Block.**
- Steal a Brainrot даёт **компоновку и механику-визуал**: коридор с базами стеной по бокам, дорожка с товаром по центру, таблички владельцев, лучи защиты, плиты Collect/Lock. Это доказанная топ-формула, игрок её узнаёт.
- Be a Lucky Block даёт **чистоту и цвет**: светлее, меньше визуального шума, тёплый оранжевый пол баз, внятные таблички улучшения в мире, SAFE ZONE на полу. Steal a Brainrot сам по себе слишком шумный (игроки красят базы как хотят).
- Чтобы пройти наш «вау»-барьер (GDD §0), свет и атмосферу берём **не из Roblox-топов** (они визуально простые), а из Hytale/MH Stories 3: светящиеся порталы с видом сквозь проём, светлячки, лучи сквозь кроны, цветной ambient.

**UI — Be a Lucky Block** (тёплые панели, толстые обводки, крупные зелёные кнопки цены) + приёмы из Grow a Garden 2 (радужный тег редкости) и +1 Spider Arm (попап «до/после»). Один стиль, а не смесь: основа — Lucky Block.
