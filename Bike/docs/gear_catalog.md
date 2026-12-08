# Каталог экипировки велосипедиста (3d-gear, 13.11)

Утверждено Daniil 13.11 22:31: экипировка велосипедиста вместо зимней. Количество по слотам — как в `src/shared/CosmeticConfig.luau`
(Head 12, Face 8, Neck 6, Back 7, Hands 3 = 36). **Цены, редкости, Source/Level/Case взяты 1:1 по позиции** у текущей записи
CosmeticConfig (столбец «Было»). src не менялся — CosmeticConfig правит coder по этой таблице (Slot/Rarity/Source/Cash/Level/Case
как в строке; Id/Name/Set — новые; старые Id → `LegacyIds` на новые той же позиции).

Ассеты: `assets/models/gear/<Id>/` (`<Id>.fbx`, `<Id>.blend`, карты 1024 `<Id>_Color/Metalness/Roughness/Emissive[/EmissiveMask].png`),
мета `assets/models/gear/gear_meta.json` (слот, папка Assets.Gear, Attachment R15, смещение Handle от точки крепления, поворот, масштаб).
Папки Assets.Gear не меняются: Head→Helmets, Face→Goggles, Neck→Neck, Back→Backpacks, Hands→Gloves (Folder из Left/Right).
Set: A = стиль A (реализм-премиум, стандарт), F = фантазийные (смелые). Свечение (Emissive) — только вставки, только Uncommon «неон» и Epic+.
Реальных брендов нет.

## Head — 13 (шлем — главная вещь; №13 добавлен 14.11)
| # | Id | Name | Rarity | Source | Цена/уровень | Set | Концепт | Было |
|---|---|---|---|---|---|---|---|---|
| 1 | Helmet_TrailRookie | Trail Rookie | Common | Level | Level 3 | A | открытый трейл-шлем, серый/белый, маленький козырёк, вентиляция | Helmet_Rookie |
| 2 | Helmet_BMXClassic | BMX Classic | Common | Shop | 4000 Cash, Level 2 | A | круглый BMX-«горшок» с коротким козырьком, глянцевый синий, белая полоса | Helmet_Pine |
| 3 | Helmet_Enduro | Ridge Enduro | Uncommon | Shop + Case Gear | 10000 Cash, Level 8 | A | открытый эндуро: глубокий затылок, большой козырёк, оливковый матовый + оранжевый кант | Helmet_Glacier |
| 4 | Helmet_DHRedline | Redline DH | Rare | Level | Level 20 | A | фулфейс даунхилл, покраска 1: белый, красные гоночные полосы, чёрная челюсть | Helmet_Thunder |
| 5 | Helmet_DHInferno | Inferno DH | Epic | Case Gear | — | A | фулфейс, покраска 2: чёрный глянец с языками пламени, тлеющие кончики (Emissive) | Helmet_Phoenix |
| 6 | Helmet_DHGalaxy | Galaxy DH | Legendary | Case Gear | — | A | фулфейс, покраска 3: тёмно-фиолетовая туманность со звёздами, неоновый кант по краю | Helmet_Comet |
| 7 | Helmet_Mohawk | Punk Mohawk | Common | Shop | 3000 Cash | F | BMX-шлем с ярким ирокезом-гребнем | Beanie_Bunny |
| 8 | Helmet_NeonPulse | Neon Pulse | Uncommon | Shop + Case Gear | 9000 Cash, Level 6 | F | чёрный глянцевый трейл-шлем с неоновыми линиями (циан) | Beanie_Cat |
| 9 | Helmet_Viking | Viking Horns | Rare | Level | Level 22 | F | рогатый шлем: кованый металл, бронзовые полосы, заклёпки, два рога | Helmet_Shark |
| 10 | Helmet_Dragon | Dragon Skull | Epic | Case Gear | — | F | драконий фулфейс: чешуя, рога назад, шипы по гребню, клыки на челюсти, горящие глаза | Helmet_Horns |
| 11 | Helmet_Astro | Astro Dome | Legendary | Case Gear | — | F | космический шлем: белый корпус, золотое зеркальное стекло, антенна и огни | Crown_Frost |
| 12 | Helmet_Crown | Royal Crown | Legendary | Case Gear | — | F | корона-шлем: золото, зубцы короны, светящиеся камни | Halo_Gold |
| 13 | Helmet_DHVolthorn | Volthorn DH | Epic | Shop + Case Gear | 45000 Cash, Level 25 | A | фулфейс, покраска 4 «командная ливрея» вымышленного энергетика VOLTHORN (14.11, «как Red Bull» по палитре, без чужих знаков): тёмно-синий матовый, серебряная полоса по гребню с красным/жёлтым кантом, диагональные красная/жёлтая/серебряная полосы на боках, логотип VOLTHORN с собственной молнией на обоих боках, красный кант, серебряная решётка | — (новая) |

## Face — 8 (очки-маски, баффы, маски)
| # | Id | Name | Rarity | Source | Цена/уровень | Set | Концепт | Было |
|---|---|---|---|---|---|---|---|---|
| 1 | Goggles_MXClear | Clear MX Goggles | Common | Level | Level 5 | A | MX-очки, белая рамка, прозрачно-голубая линза, ремень | Goggles_Rookie |
| 2 | Goggles_MXAmber | Amber MX Goggles | Common | Shop | 4000 Cash, Level 2 | A | MX-очки, чёрная рамка, янтарная линза | Goggles_Pine |
| 3 | Buff_Camo | Camo Buff | Uncommon | Shop + Case Gear | 9000 Cash, Level 6 | A | бафф на нос и рот, лесной камуфляж | Goggles_Sunset |
| 4 | Goggles_Iridium | Iridium Goggles | Rare | Case Gear | — | A | MX-очки, радужное зеркало, красная рамка | Goggles_Aurora |
| 5 | Mask_Skull | Skull Mask | Epic | Case Gear | — | F | маска-череп на лицо, глазницы с красным свечением | Goggles_Phoenix |
| 6 | Goggles_Plasma | Plasma Goggles | Legendary | Case Gear | — | F | большие очки, зеркало-хамелеон, неоновый контур рамки | Goggles_Comet |
| 7 | Mask_Oni | Oni Mask | Rare | Shop + Case Gear | 25000 Cash, Level 15 | F | красная маска демона они: рожки, клыки, золотые брови | Mask_Fox |
| 8 | Visor_Holo | Holo Visor | Epic | Level | Level 45 | F | голо-визор поперёк глаз, светящееся стекло циан | Visor_Cyber |

## Neck — 6 (шейный протектор, банданы)
| # | Id | Name | Rarity | Source | Цена/уровень | Set | Концепт | Было |
|---|---|---|---|---|---|---|---|---|
| 1 | Bandana_Red | Red Bandana | Common | Level | Level 10 | A | красная бандана на шее, треугольник на груди, белый узор | Buff_Pine |
| 2 | Brace_Pro | Pro Neck Brace | Uncommon | Case Gear | — | A | шейный протектор на плечах: чёрный + оранжевый, грудная и спинная пластины | Buff_Glacier |
| 3 | Brace_Gold | VIP Gold Brace | Rare | VIP | — | A | шейный протектор, золото + чёрный карбон | Scarf_Aurora |
| 4 | Bandana_Checker | Checker Bandana | Common | Shop | 3000 Cash | A | бандана в чёрно-белую клетку | Scarf_Candy |
| 5 | Bandana_Flame | Flame Bandana | Uncommon | Level | Level 16 | F | чёрная бандана с огнём | Scarf_Hero |
| 6 | Brace_Mecha | Mecha Collar | Epic | Case Gear | — | F | бронированный меха-воротник, светящиеся швы циан | Cape_Royal |

## Back — 7 (гидрорюкзак, крылья, ракеты)
| # | Id | Name | Rarity | Source | Цена/уровень | Set | Концепт | Было |
|---|---|---|---|---|---|---|---|---|
| 1 | Hydro_Basic | Hydro Pack | Common | Shop | 5000 Cash | A | тонкий гидрорюкзак, лямки, трубка через плечо | Backpack_Rookie |
| 2 | Hydro_Pro | Trail Hydro Pro | Uncommon | Shop + Case Gear | 12000 Cash, Level 10 | A | крупный гидрорюкзак: карманы, светоотражающие полосы, грудная стяжка | Backpack_Glacier |
| 3 | Pack_Turbo | Turbo Fan | Rare | Level | Level 30 | F | рюкзак с пропеллером в защитном кольце | Backpack_Thunder |
| 4 | Wings_Angel | Angel Wings | Epic | Level | Level 50 | F | рюкзак с белыми крыльями, золотые перья-кромки | Backpack_Phoenix |
| 5 | Pack_Rocket | Rocket Pack | Rare | Level | Level 28 | F | ракетный ранец: одна ракета, стабилизаторы, сопло с огнём | Backpack_Rocket |
| 6 | Wings_Dragon | Dragon Wings | Epic | Case Gear | — | F | перепончатые драконьи крылья, светящиеся жилы | Wings_Ice |
| 7 | Jetpack_Twin | Twin Turbine | Legendary | Case Gear | — | F | двухтурбинный реактивный ранец, хром + оранжевый, неоновое выхлопное кольцо | Jetpack |

## Hands — 4 (перчатки; Folder из Left/Right; №4 добавлен 14.11)
| # | Id | Name | Rarity | Source | Цена/уровень | Set | Концепт | Было |
|---|---|---|---|---|---|---|---|---|
| 1 | Gloves_Trail | Trail Gloves | Common | Level | Level 12 | A | вело-перчатки: серые, накладка на костяшки, манжета на липучке | Mitts_Rookie |
| 2 | Gloves_Neon | Neon Gloves | Uncommon | Case Gear | — | F | чёрные перчатки с неоновыми линиями (лайм) | Mitts_Sunset |
| 3 | Gloves_Claw | Dragon Claws | Legendary | Case Gear | — | F | драконьи перчатки-когти: пластины, 4 когтя, светящийся камень | Mitts_Comet |
| 4 | Gloves_Volthorn | Volthorn Gloves | Rare | Shop + Case Gear | 25000 Cash, Level 15 | A | перчатки в ливрее VOLTHORN: тёмно-синие, красная манжета, жёлтая липучка, серебряная накладка на костяшки | — (новая) |

## Для coder (CosmeticConfig)
- 14.11: две НОВЫЕ строки сверх 36 (без «Было», без LegacyIds): Helmet_DHVolthorn (Head, Epic, Shop + Case Gear, 45000 Cash, Level 25) и Gloves_Volthorn (Hands, Rare, Shop + Case Gear, 25000 Cash, Level 15). Цены — по сетке: Rare-магазин = 25000/L15 как Mask_Oni, Epic-магазин выше Rare (45000/L25). VOLTHORN — вымышленный бренд.
- Заменить 36 строк райдера на эти (порядок тот же). `Set` — "A" или "Fantasy". Остальные поля — как у строки «Было».
- `LegacyIds`: старый Id из «Было» → новый Id той же строки (у купленных вещей сохранится редкость и цена).
- Фитинг головы — меши уже подогнаны под стандартную голову R15 и заранее поделены на коэффициент Roblox (см. отчёт `docs/reports/3d_gear.md`); HeadFit работает как прежде.
