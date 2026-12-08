# BladeArena — аудит экономики v1 против Revolver Arena (econ-audit, 30.11.2026)

Задача Daniil (30.11): «Не придумывай — повтори как в RA». Каждый параметр нашей экономики сверен с тем, что видно у RA.

## Источники RA
- **Скрины 22.11** `docs/references/ui/ra_full/01–27*.png` (открыты все 27; 20–26 Settings — экономики нет), кадры `ra_full/video/*` (k05–k23, anim_levelup_*, anim_xp_levelup, detail_quest_tracker, anim_kill_banner_in, detail_scoreboard), `docs/references/ra/loadout/killfx_*.jpg, guns_*.jpg` (20.11).
- `docs/references/ra/README.md` (разбор роликов V1/V2/V3, экран итогов V1 5:03).
- **Roblox API, 30.11** (живые цены): `games.roblox.com/v1/games?universeIds=10770504297` — игра «Revolver Arena», группа **demilian** (id 1018019223), 8 игроков; `apis.roblox.com/game-passes/v1/universes/10770504297/game-passes`; `apis.roblox.com/developer-products/v2/universes/10770504297/developerproducts` (93 продукта).
- Вики (revolver-arena.wiki, revolverarena.wiki, allthings.how): цифр экономики **нет** (только «смотрите в игре»). YouTube из README через WebFetch не открылся.

Важно: RA **подняли цены 23–27.11** (после наших скринов 22.11): 2× Coins 249→299, VIP 199→249, Case Stack 499→549, Dragon Set 499→349, Frost Set 399→449. В конфигах ставлю **живые цены 30.11** там, где товар — прямой аналог.

Статусы: **RA (точно)** — число видно у RA; **RA (по аналогии)** — у RA есть такой же механизм, но число/состав перенесены на наши предметы; **НЕТ ДАННЫХ RA — придумано**; **Решение Daniil** — не трогаю.
Колонка «Изм.»: ✎ — заменено в конфиге на RA в этом аудите.

## 1. Кейсы (CasesConfig)
| Параметр | У нас | У RA | Источник | Статус | Изм. |
|---|---|---|---|---|---|
| Rookie (Daily) цена | 1,200 / 12 гемов | 1,200 / 12 | 03_cases_daily, 17_shop_cases | RA (точно) | |
| Crown (Royal) цена | 4,000 / 40 | 4,000 / 40 | 03, 17 | RA (точно) | |
| Nebula (Holo) цена | 9,000 / 90 | 9,000 / 90 | 04, 17 | RA (точно) | |
| Ronin (Shogun) цена | 20,000 / 200 | 20,000 / 200 | 05, 17 | RA (точно) | |
| Редкость кейса (RARE / LEGENDARY / MYTHIC / MYTHIC) | так же | так же | 03 | RA (точно) | |
| Mythic % Daily / Holo / Shogun | 0.5 / 5 / 10 | 0.5 / 5 / 10 | 03 / 04 / 05 «What's inside» | RA (точно) | |
| Mythic % Royal | 2 | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| Common/Rare/Epic/Legendary % — Rookie | 40/40/15/4.5 | не видно (список прокручен до MYTHIC) | — | НЕТ ДАННЫХ RA — придумано | |
| Common/Rare/Epic/Legendary % — Crown | –/45/35/18 | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| Common/Rare/Epic/Legendary % — Nebula | –/–/45/50 | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| Common/Rare/Epic/Legendary % — Ronin | –/–/30/60 | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| Pity (Legendary+ на 30/10/4/3-м) | есть | у RA не видно ни в UI, ни в API | — | НЕТ ДАННЫХ RA — придумано | |
| Daily Case — «Every rarity inside» | Rookie со всеми 5 редкостями | да | 06_tasks_daily | RA (точно) | |
| Открытие ×1 / ×3 | да | да | 03 | RA (точно) | |
| Дубликат → монеты 150/400/800/1,500/4,000 | есть | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| Состав: только скины ножей | да | у RA револьверы + ножи + катаны | 03, Roblox API description | Решение Daniil | |
| Примечание: Mythic-список одинаков во всех 3 кейсах RA (Abyssal, Bloom, Celestial ×2, Demon, Frostbite), и Abyssal / Celestial Knife продаются ещё и в Limited за R$199 | у нас Robux-скины в кейсах НЕ падают | — | 03–05, 15 | Решение Daniil | |

## 2. Монеты, XP, уровни (MatchConfig, CombatConfig, LevelConfig)
| Параметр | У нас | У RA | Источник | Статус | Изм. |
|---|---|---|---|---|---|
| Монеты за убийство | 10 | 10 | README V1 5:03 (Elims ×56 = 560), k-кадры «+10» | RA (точно) | |
| Монеты за хедшот | +5 (итого 15) | +5 (Headshotted +15) | README, anim_kill_banner_in | RA (точно) | |
| Монеты за 1-е место | 50 | 50 | README V1 5:03 «Placement 50» | RA (точно) | |
| Монеты за 2-е / 3-е место | 30 / 15 | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| XP за убийство / хедшот | 10 / 5 | 10 / 5 | k07→k13: «5 / 470» → «20 / 470» после хедшот-килла | RA (точно) | |
| XP до следующего уровня | было 60+10L+3.5L² (L9 435, L10 510) | L9 380, L10 470, L12 680 | 27_match_hud, anim_xp_levelup, README V1 0:31 | RA (точно, 3 точки → 5L²−5L+20) | ✎ |
| XP за место 100 / 60 / 40, доиграл 20 | есть | у RA по итогам V1: +720 XP при 56 kill/24 HS → за 1-е место ≈ +40 (расчёт) | README V1 5:03 | НЕТ ДАННЫХ RA — придумано (расчёт ≈40 за 1-е, неточно) | |
| XP за квесты (уровень) 50/150/300/15 | есть | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| Награда уровня — рулетка | лента с монетами и кейсом | лента: монеты (Epic), Daily Case (Rare), револьвер (Epic) | anim_levelup_roulette | RA (по аналогии) | |
| Плитка 500 монет (Epic) | есть | «500 · LEVEL 10 REWARD» фиолетовая | anim_levelup_pop | RA (точно) | |
| Плитки 150 / 300 / 1,000 и веса рулетки | есть | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| «Витрина» уровня (цикл Rookie/Crown/Nebula) | цикл | у RA свои «Bronze / Gold Case» уровней (L9 → Gold, L10 → Bronze) | 27, anim_xp_levelup | RA (по аналогии) | |

## 3. Квесты (QuestConfig)
| Параметр | У нас | У RA | Источник | Статус | Изм. |
|---|---|---|---|---|---|
| Daily: 3 активных, замена после Claim, 5 claim → Daily Case | так же | так же | 06 | RA (точно) | |
| Daily «Eliminate N in one match» | было 15, +100 | 35, +100 | 06, 01 | RA (точно) | ✎ |
| Daily «Top 3 in 4 matches» | 4, +100 | 4, +100 | 06 | RA (точно) | |
| Daily «Knife 3 enemies» +60 | нет (у нас всё — нож) | 3, +60 | 06 | RA (по аналогии): ближайшие — d_hits/d_throws +60 | |
| Остальные 8 Daily (40 kills, streak 5, multi 3, HS 3, hits 60, throws 250, win 1, 3 matches, 20 min) | есть | не видно (у RA видны только 3) | — | НЕТ ДАННЫХ RA — придумано | |
| Weekly Win 20 / 1,200 elims / 4 days | +500 / +500 / +400 | так же | 08 | RA (точно) | |
| Weekly Headshots | 25, +500 | **600**, +500 | 08 | RA (точно) отличается — НЕ менял, вопрос Daniil (хедшот ножом редкий) | |
| Weekly «Throw 3,000 knives» +600 | есть | «Knife 60 players» +600 | 08 | RA (по аналогии) | |
| Weekly все 5 → Crown (Royal) | да | да | 08 | RA (точно) | |
| Monthly 8 h / Win 80 / 5,000 elims | +1,500 / +2,000 / +2,000 | так же | 09 | RA (точно) | |
| Monthly Headshots | 100, +2,000 | **2,500**, +2,000 | 09 | RA (точно) отличается — НЕ менял, вопрос Daniil | |
| Monthly 12 days → Crown; все 5 → Nebula | да | Royal Case; все 5 → Holo | 09 | RA (точно) | |
| Playtime 5/10/15/30/45/50 мин | 25/50/Rookie/100/150/Rookie | так же | 07 | RA (точно) | |

## 4. Battle Pass (PassConfig)
| Параметр | У нас | У RA | Источник | Статус | Изм. |
|---|---|---|---|---|---|
| Премиум / +1 тир / +10 тиров | R$399 / 29 / 199 | 399 / 29 / 199 | 10, API «Arena Pass», «+1/+10 Pass Tiers» | RA (точно) | |
| Тиров / XP на тир | 50 / 1,000 | TIER 50 FINALE / 1,000 | 10 | RA (точно) | |
| Pass XP за победу / задание | 80 / 120 | 80 / 120 | 10 | RA (точно) | |
| Pass XP за доигранный матч | 30 | у RA указаны только win и task | 10 | НЕТ ДАННЫХ RA — придумано (вопрос: убрать?) | |
| Финал — Mythic PASS ONLY | Kunai Galaxy | Mythic Karambit Galaxy PASS ONLY | 10 | RA (по аналогии) | |
| PASS тиры 1–7 | Common skin, 150, 200, Rookie, Crown, 200, skin | Karambit Comic, 150, 200, Daily, Royal, 200, Karambit Ranger | 10 | RA (точно) | |
| PASS тиры 8–49 | есть | не видно | — | НЕТ ДАННЫХ RA — придумано | |
| FREE тиры 2–7 | было 50,75,50,Rookie,**50,75** | 50,75,50,Daily,**75,50** | 10 | RA (точно) | ✎ |
| FREE тир 1 | 75 | закрыт кнопкой CLAIM | 10 | НЕТ ДАННЫХ RA — придумано | |
| FREE Rookie каждые 5 тиров, рост +25 за 10 тиров, тир 50 Crown | есть | виден только тир 5 = Daily Case | 10 | НЕТ ДАННЫХ RA — придумано | |
| Arena Pass+ R$699 | нет | есть (содержимое не видно) | API | НЕТ ДАННЫХ RA (у нас нет товара) | |

## 5. Ranked (RankedConfig)
| Параметр | У нас | У RA | Источник | Статус | Изм. |
|---|---|---|---|---|---|
| Elo за место 24/17/10/3/−2/−5/−9/−12, +0.25 за убийство | так же | так же | 11 | RA (точно) | |
| 100 Elo между дивизионами | да | «100 Elo to BRONZE II» | 11 | RA (точно) | |
| Ranked Pass цена | R$399 | 399 | 13, API | RA (точно) | |
| FREE 100/200/400/500 Elo | 150 / 5 гемов / 250 / 10 гемов | так же | 13 | RA (точно) | |
| FREE 600 Elo | было Rookie | 300 coins | 13 | RA (точно) | ✎ |
| FREE 300 Elo | Rookie | скин Sheriff Revolver | 13 | RA (по аналогии) — у нас нет ranked-скинов | |
| FREE 0 Elo | 100 | закрыт CLAIM | 13 | НЕТ ДАННЫХ RA — придумано | |
| PASS 0/100/300/400/600 Elo | 20 гемов / 400 / 25 гемов / 500 / 35 гемов | так же | 13 | RA (точно) | |
| PASS 200 / 500 Elo | Crown / Crown | скины Marble Revolver / Ivory Karambit | 13 | RA (по аналогии) | |
| Треки выше 600 Elo, финал Ethereal Katana | есть | не видно; API: «30 extra rewards, 8 exclusive skins + Ethereal Katana» | API | НЕТ ДАННЫХ RA — придумано (у нас 22 ступени, у RA 30) | |
| Ranked-квесты (4 шт.) | есть | вкладка есть, не снята | 11 | НЕТ ДАННЫХ RA — придумано | |

## 6. Robux / магазин (EconomyConfig, ShopConfig)
| Параметр | У нас | У RA | Источник | Статус | Изм. |
|---|---|---|---|---|---|
| Гемы: 25/130/220/500/800/2,000/5,000 за R$25/119/199/399/599/1,299/2,999 | так же | так же | 18, API | RA (точно) | |
| Бонус-% 0/9/11/25/34/54/67, стикеры | так же | так же | 18 | RA (точно) | |
| Курс 1 гем = 100 монет | да | кейсы 1,200 = 12, Kill FX 6,000 = 60 | 17, killfx_04/12 | RA (точно) | |
| 2× Coins | было R$249 | **299** (скрин 22.11: 249) | API 30.11, 19 | RA (точно) | ✎ |
| VIP | было R$199 | **249** (скрин: 199) | API, 19 | RA (точно) | ✎ |
| Подарок 2× / VIP | было 249 / 199 | 299 / 249 | API «(Gift)» | RA (точно) | ✎ |
| VIP +10 % гемов, тег, значок | да | да | 19 | RA (точно) | |
| 2× Coins: убийства, победы, Daily-квесты | у нас ×2 на ВСЕ квесты | «2× coins from daily quests» | 19 | RA (точно) отличается — нужна правка кода QuestServer, вопрос | |
| Limited: 3 карточки, Mythic R$199, Legendary R$79 | да | да | 15, API (Abyssal 199, Coven 79 …) | RA (точно) | |
| Limited период смены 600 с | 600 | «New skins in 3m 47s» — период не виден | 14 | НЕТ ДАННЫХ RA — придумано | |
| Case Stack (3 Holo + 2 Shogun) | было R$499 | **549** (скрин: 499) | API, 14 | RA (точно) | ✎ |
| Starter | было R$49 (5,000 + 50 гемов + 3 Rookie, 1 раз) | Starter Kit R$39, состав не виден | API | цена RA (точно), состав НЕТ ДАННЫХ | ✎ |
| Night Set (2 Mythic) R$299, SAVE | было 25 % | Starfall Set 299 «SAVE 24%» | 16, API | RA (точно) | ✎ |
| Winter Set 399 (2 Mythic + Nebula) | 399 | Prism Set 399 (2 Mythic + 1 Royal Case) | 16, API | RA (по аналогии) | |
| Storm Set 99 (2 Legendary) | 99 | Crown Set 99 (Legendary pair) | 16, API | RA (по аналогии) | |
| Frost Set 79 (+1,000 монет), Spooky Set 79 | 79 | Neon Set 79, Plague Set 49 | 16, 14, API | RA (по аналогии) | |
| Названия/состав наших сетов | свои | — | — | RA (по аналогии) | |
| Robux-скины на витринах лобби, только Robux | да | у RA витрины бандлов (Demon/Galaxy/Storm Bundle R$559/489/399) | 01, API | Решение Daniil | |

## 7. Loadout (LoadoutConfig)
| Параметр | У нас | У RA | Источник | Статус | Изм. |
|---|---|---|---|---|---|
| Kill FX Legendary | 6,000 / 60 | 6,000 / 60 (Meltdown) | killfx_12 | RA (точно) | |
| Kill FX Mythic | 12,000 / 120 | 12,000 / 120 (Prism) | killfx_04 | RA (точно) | |
| Kill FX не в кейсах | да | «Unlock it with coins or gems» | killfx_* | RA (точно) | |
| Базовые ножи Common 300–2,000 монет | есть | у RA оружие только из кейсов/сетов/пасса | guns_12 «Drops from the Daily Case» | Решение Daniil | |
| Редкости 62 скинов | наши | — | — | Решение Daniil | |

## Итог
- RA (точно): **50** строк (заменено в конфигах: **10**; ещё 3 отличаются от RA и ждут решения Daniil — см. «Вопросы»).
- RA (по аналогии): **11**.
- НЕТ ДАННЫХ RA — придумано: **21** (+ состав Starter Kit).
- Решение Daniil (не трогаю): 5.

### Что заменено (конфиги, копии до правок — `tools/econ_audit/_old_*.luau`)
1. `LevelConfig.Need` → 5L²−5L+20 (L9 380, L10 470, L12 680 как у RA).
2. `QuestConfig` d_matchkills: 15 → **35** в одном матче.
3. `PassConfig` FREE: чередование 75/50 по монетным тирам (тиры 6–7 = 75 / 50 как у RA).
4. `RankedConfig.FreeTrack[7]` (600 Elo): Rookie → 300 монет.
5. `EconomyConfig`: 2× Coins 299, VIP 249, подарки 299/249, Case Stack 549, Starter 39.
6. `ShopConfig` Night Set: SAVE 25 % → 24 %.

### Вопросы Daniil (RA есть, но не менял)
- Хедшоты Weekly/Monthly: у RA 600 / 2,500 (половина всех убийств — у револьвера хедшот частый). У нас 25 / 100, потому что хедшот ножом редкий. Ставить как у RA?
- 2× Coins у RA удваивает только Daily-квесты, у нас все квесты. Сделать как у RA? (правка кода QuestServer)
- Pass XP за доигранный матч (+30) у RA не указан — убрать?
- Цены: брать живые цены RA (30.11, подняли 23.11) или цены со скринов 22.11? Сейчас стоят живые.

## Что доснять в RA (закроет пробелы)
1. **Cases → каждый кейс → прокрутить «What's inside» до конца**: строки LEGENDARY / EPIC / RARE / COMMON с % (4 скрина: Daily, Royal, Holo, Shogun). Royal — особенно строку MYTHIC.
2. **Открыть кейс и получить дубликат** (Daily ×3) — экран «уже есть» и сколько монет за него.
3. **Экран итогов FFA** при 2-м и 3-м месте (Placement coins) и разбивка XP, если есть.
4. **Battle Pass**: пролистать Q/E все тиры 1–50 (≈7 скринов по 7 тиров), отдельно забрать FREE тир 1 (сумма). Нажать на Arena Pass+ (R$699) — что в нём.
5. **Ranked → Ranked Pass**: пролистать все 30 ступеней; **Ranked → Quests** — вкладка.
6. **Tasks → Daily**: после Claim новые квесты встают — заснять 5–6 разных Daily (пул).
7. **Level up**: 3–4 рулетки разных уровней (что на плитках: суммы монет, какие кейсы).
8. **Shop → Featured → Starter Kit** (R$39) — состав; **Limited** — заснять таймер сразу после смены (период ротации).
9. Есть ли pity: текст на экране кейса/Info (если у RA есть «guaranteed in N»).
