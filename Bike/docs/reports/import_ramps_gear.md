# Импорт рамп v2 + экипировки (import-ramps-gear, 14.11 11:53–12:32 мск)

## Итог
- Open Cloud работал (401 не было). Загружено: 19 FBX рамп A + 19 B + 19 C + 16 масок C, 38 FBX экипировки + 16 масок. Все Approved.
- `ReplicatedStorage.Assets.Ramps.<Id>` — 19 моделей стиля A. `Assets.RampSkins.{B,C}.<Id>` — по 19 Folder, только SurfaceAppearance. `Assets.Gear.<Helmets|Goggles|Neck|Backpacks|Gloves>.<Id>` — 38 вещей.
- Place НЕ сохранён, Play не запускался — **сохранить place должен Daniil/lead**. Блокаут на карте не трогал. src не менял.

## Рампы (стиль A)
- Сборка как у байков: MeshParts из FBX → чистая Model, **поворот 180° по Y** (проверено: центры bbox совпали с метой, NS_TurnL x=−1.03 как в мете).
- `<Id>_Mesh`: Anchored, CanCollide/CanQuery/CanTouch=false, PrimaryPart, pivot (0,0,0) = низ-центр на земле. `*_Col`: Transparency=1, CanCollide/Query/Touch=true, без SurfaceAppearance.
- Attachments из `points_roblox` в `<Id>_Mesh` (Lip/Entry/Landing/RailStart/RailEnd/Start/End/DropEdge/DeckTop/Top/DropIn/Deck/Exit). Битая маска `rbxassetid://5` очищается (у A её не было).
- Теги на `*_Col` по мете: Ramp(+атрибут Size=S/M/L), Quarter, Step (Step_ColKick и Step_ColLand), Rail, NS-настилы — Step + Kind=NorthShore. Опоры и антураж — без тегов. Атрибуты модели: AssetId, Group, Style, MetaTag.
- **StartTower: тег DropIn НЕ ставил** (только MetaTag). В коде `DropIn` — точка старта заезда (PlayService/TrackService/RunClient.DropIn), шаблон в ReplicatedStorage попал бы в GetTagged. Решить coder'у.
- **⚠ CollisionFidelity не выставлен — у всех *_Col сейчас Default** (кроме StartTower_ColRail = PreciseConvexDecomposition). Прямое присваивание в Edit игнорируется; правильный путь `CreateMeshPartAsync + ApplyMesh` падал `Failed to load mesh asset` (сеть ПК, как SslConnectFail в прошлый раз). Скрипт для повтора: `tools/studio/fix_ramp_fidelity.luau` (вставить в командную строку Studio). До этого коллизия дуг грубая.

## Скины B/C
- `RampSkins.<S>.<Id>` = Folder (атрибуты AssetId, Style) с одним SurfaceAppearance, имя = имя целевой части (`<Id>_Mesh`). Подмена на клиенте: заменить SA у `<Id>_Mesh` клоном.
- Меши B/C совпали с A (Roblox дедуплицировал mesh id) — геометрия не дублируется. Исключение **Banner**: у B/C свой меш → атрибут `MeshId` на Folder (клиенту нужен ApplyMesh/подмена меша).
- C: EmissiveMaskContent = маска, EmissiveStrength=3, Tint белый; атрибут EmissiveMaskId. У NS_Straight/TurnL/TurnR масок нет (по мете без неона).

## Экипировка
- 38 вещей (36 + новые Helmet_DHVolthorn, Gloves_Volthorn — `.blender_lock` уже «свободно» в 12:02, файлы и мета готовы, взял).
- Accessory `<Id>` → Handle (MeshPart, Massless, CanCollide/Query/Touch=false, unanchored) + SurfaceAppearance + Attachment R15 из меты; поворот 180° по Y; позиция Handle от HRP совпала с метой (Δ<0.01 у всех 38). AccessoryType: Hat/Face/Neck/Back. Prescale из меты уже в меше — дополнительно не масштабировал.
- Перчатки: Folder `<Id>` с Accessory `<Id>_Left`/`<Id>_Right` (Left/RightGripAttachment, rot −90° X). Свечение: маска + EmissiveStrength из меты у 16 вещей; у остальных битая маска «5» очищена.
- Атрибуты: AssetId, DisplayName, Rarity, Slot, EmissiveMaskId.

## Несовпадения с кодом (src не менял — для coder)
1. **CosmeticConfig.List содержит старые Id** (Helmet_Rookie, Goggles_Sunset, Backpack_Rocket, Mitts_*, Scarf_* …) — ни одного из 38 новых Id там нет. `Util/Gear.asset()` ищет `it.Asset or id` → новые ассеты не найдутся, будет warn и пустой слот. Нужно перенести каталог из `docs/gear_catalog.md` (+LegacyIds старых → новых).
2. Папки совпадают с `CosmeticConfig.GearFolder` (Helmets/Goggles/Backpacks/Gloves/Neck); бафф/маски лежат в Goggles (слот Face), банданы/протекторы в Neck. Бриф просил `Assets.Gear.<Id>` — сделал по коду (по папкам); fallback `FindFirstChild(name, true)` всё равно найдёт.
3. HeadFit.Prepare на шлемах отработал без ошибок (проверено на манекене). AddAccessory в Edit не варит — на манекенах сварил вручную WeldConstraint; в игре это делает Humanoid сам.
4. `Tutorial.luau` ищет `Lip` как прямого ребёнка модели (`m:FindFirstChild("Lip")` и `.Lip.Position` как мировую) — у новых рамп Lip это Attachment внутри `<Id>_Mesh` (`.WorldPosition`). Builder/coder: либо кодом искать Attachment, либо добавить точку на уровне модели.
5. Шаблоны в ReplicatedStorage с тегами Ramp/Step/Quarter/Rail попадут в `GetTagged` (Tutorial/Progression); Track фильтрует по workspace, Tutorial/Progression — нет (вреда сейчас нет: у шаблона нет Lip на уровне модели, Size≠XL). Если мешает — снять теги с шаблонов и ставить при установке на карту.

## Проверка и витрина
- Манекены R15 (стандартный, из HumanoidDescription) у `workspace._BikeShowcase`: `GearDummy_A` (x −14, z −3150): Redline DH + MX Amber + Pro Brace + Hydro Pro + Trail Gloves; `GearDummy_B` (x −21): Trail Rookie + Plasma Goggles + Red Bandana + Angel Wings + Neon Gloves. Старый `R15_Dummy` на витрине — без Attachments, для экипировки непригоден.
- Рампы: `_BikeShowcase.RampsV2` — все 19 A в ряд по X (−10…290), z −3205, земля y 2522, Lip к −Z; копии без игровых тегов.
- **Скриншоты не сняты**: `screen_capture` 5 раз не ответил за 80 с (Studio жив, камера двигалась; похоже, ПК заблокирован — в списке окон LockApp). Где смотреть: экипировка — камера (−17.5, 2526.5, −3160.5) → (−17.5, 2525.3, −3150) спереди, 3/4 — (−11, 2527, −3157); рампы — (60, 2550, −3270) → (60, 2526, −3205) и (200, 2550, −3270) → (200, 2526, −3205).

## Asset id
| Id | A | B | C | маска C |
|---|---|---|---|---|
| RampS | 105829023027803 | 86996751482859 | 79490339049054 | 105744056739205 |
| RampM | 139437178874474 | 108133515815554 | 117563740897722 | 124207702294290 |
| RampL | 78502541969122 | 77461473068055 | 123768637374450 | 105185823350657 |
| Quarter | 137368311557042 | 89947885090023 | 110479628803271 | 104267861041542 |
| Step | 84710915492878 | 112798267964551 | 84444474588498 | 88145249859404 |
| Rail | 75871223524410 | 103733865280759 | 86712049786692 | 137920318515024 |
| NS_Straight | 124147229853521 | 87825355580638 | 73279992157226 | — |
| NS_TurnL | 85227870159015 | 86174784584548 | 89882720635013 | — |
| NS_TurnR | 129785076236822 | 76208085320953 | 127953583982171 | — |
| NS_Drop | 119222735421456 | 109978551585692 | 130976672908641 | 103469830598562 |
| NS_Support4 | 81247585871254 | 114308225041660 | 104351292316861 | 71549771944138 |
| NS_Support7 | 82414854561244 | 132371061416617 | 129969983933985 | 110893436162544 |
| NS_Support10 | 86548236369027 | 131855917473669 | 127704080298345 | 100985453311907 |
| StartTower | 80537077542406 | 88628244210875 | 86032206239950 | 80703605058229 |
| Banner | 133739307323249 | 136668285249033 | 99808666753764 | 92678655317025 |
| Bunting | 109355747637552 | 121575222100745 | 106003201469430 | 137925116801471 |
| HayBales | 74989787671911 | 124888119853428 | 71470240953596 | 97413490039323 |
| TireStack | 87602071194760 | 132370671885830 | 108923789450136 | 89281198995938 |
| Rocks | 84179392650446 | 97935797568209 | 76708528375617 | 99639428532740 |

| Gear Id | модель | маска |
|---|---|---|
| Bandana_Checker | 94470886917603 | — |
| Bandana_Flame | 78987978204230 | — |
| Bandana_Red | 85174095862085 | — |
| Brace_Gold | 98432798372534 | — |
| Brace_Mecha | 111589957772204 | 130829729455188 |
| Brace_Pro | 73343972574795 | — |
| Buff_Camo | 127072681340732 | — |
| Gloves_Claw | 90045532377543 | 89241037669099 |
| Gloves_Neon | 131312651206852 | 99938774959511 |
| Gloves_Trail | 126396068400326 | — |
| Gloves_Volthorn | 134083115015136 | — |
| Goggles_Iridium | 76903279496613 | — |
| Goggles_MXAmber | 139418405532573 | — |
| Goggles_MXClear | 128403020561440 | — |
| Goggles_Plasma | 79326928010245 | 102617482701846 |
| Helmet_Astro | 119385310929568 | 132712109672508 |
| Helmet_BMXClassic | 121107285244240 | — |
| Helmet_Crown | 94417341048207 | 104893705815010 |
| Helmet_DHGalaxy | 101391110089567 | 118545841533054 |
| Helmet_DHInferno | 84241347795728 | 134392299443212 |
| Helmet_DHRedline | 94165257077806 | — |
| Helmet_DHVolthorn | 139549608108405 | — |
| Helmet_Dragon | 104625783171274 | 85773617684387 |
| Helmet_Enduro | 100006828677188 | — |
| Helmet_Mohawk | 126320041880699 | — |
| Helmet_NeonPulse | 71762294926636 | 85079117695971 |
| Helmet_TrailRookie | 116845834383193 | — |
| Helmet_Viking | 71118162109499 | — |
| Hydro_Basic | 101126158453792 | — |
| Hydro_Pro | 77330640630831 | — |
| Jetpack_Twin | 127419325191881 | 135431043825796 |
| Mask_Oni | 127895185837255 | — |
| Mask_Skull | 84834026190556 | 127624189064565 |
| Pack_Rocket | 103284164156929 | 139161583503425 |
| Pack_Turbo | 138408387693019 | — |
| Visor_Holo | 90815499557133 | 121351749792696 |
| Wings_Angel | 126936641474245 | 113256122245393 |
| Wings_Dragon | 137477094662705 | 123050205331028 |

Операции: `docs/reports/import_ramps_gear_ops.txt`, id: `docs/reports/import_ramps_gear_ids.json`.
