# Secret Case: гарантия Seraph, вход в магазин, ауры на витрине (coder, 11.11, правки Daniil 16:44)
Снимок файлов до правок: `docs/snapshots/secret_pity_auras/`.

## 1. Ауры на досках витрины лобби
**Причина:** у досок витрин (`workspace.Lobby.PremiumBoards.Item_*.Board_*`, `Lobby.Showcase.Item_*.Board_*`) стоял только атрибут `AuraMode = "Showcase"`: **не было тега `BoardAura`** (клиент обслуживает только тег) и **не было `BoardId`**, а модели названы `Board_Comet` → id «Board_Comet» не находился в конфиге аур. Стриминг: модели были `ModelStreamingMode = Default` (детали приходят по одной).
**Починка (код, работает и без правок place):**
- `src/shared/BoardAura.luau`: `BoardAura.IdOf(model)` — `BoardId` → имя модели → имя без «Board_»; `Apply` использует его.
- `src/client/Vfx/BoardAura.client.luau`: модель в workspace с атрибутом `AuraMode` без тега получает тег локально — при старте и через `workspace.DescendantAdded` (стриминг/респавн витрины, пересборка builder).
**Place (Edit, не сохранён):** 9 досок витрин — `BoardId`, тег `BoardAura`, `ModelStreamingMode = Atomic`.
Ауры: Comet, Phantom, Celestial, Seraph (PREMIUM BOARDS) и Dragon (BOARDS). NeonViper, Glacier, Thunder, Phoenix — конфига нет, ничего не навешивается.

## 2. Secret Case на витрине → ROBUX SHOP / CASES
- `src/client/ui/world/LobbyInteract.luau`: `Product = "Case.*"` больше не прямая покупка — вход в зону открывает `Opens="Shop"` с `Section="Cases"`, `product="Case.Secret.1"` (карточка Secret Case подсвечена, как в v7). Промпта нет. Доски — прямая покупка как раньше.
- Табличка зоны Seraph: `Label = "OPEN CASES"` (было «TAP TO BUY»).

## 3. Гарантия Secret Case: каждые 10 открытий = Prism Seraph
- `src/shared/CaseConfig.luau`: у Secret `Guarantee = "Seraph"`, `PityKey = "SecretSeraph"`, `PityMin = "Secret"` (было Mythic; **Odds не менялись**: 1 / 7.5 / 7.5 / 42 / 42 %). Новые `CaseConfig.Next(case, streak, x, owns)` (одно открытие + новый счётчик — единственная логика pity) и `CaseConfig.GuaranteeItem`.
- Правила: 9 открытий без Seraph → 10-е = Seraph 100 %; Seraph выпал по шансу → счётчик 0; срабатывание гарантии → 0. Seraph уже есть → гарантия даёт самую редкую недостающую доску (GalaxyWhale → VoidReaper → Kraken → Mecha); есть всё → Seraph-дубль → 80 000 Cash (как раньше для дублей). x10 всегда содержит гарантию. Считаются все открытия, вкл. бесплатные кейсы из наград/квестов.
- `src/server/Services/CaseService.luau` — сервер источник правды, ролл через `CaseConfig.Next` внутри `DataService.Mutate`.
- `src/server/Services/DataService.luau`: счётчик `Data.CasePity.SecretSeraph` (нет → 0); migrate чистит значения до целых ≥ 0 и удаляет старый `CasePity.Secret` (стрик «без Mythic+»). `CasePityNet` по `PityKey` — Zap не менялся.
- UI: `Shop/Sections.luau` — строка «SECRET GUARANTEED in N» / «… on the NEXT open!», лента x10 «SECRET GUARANTEED»; `Shop/Contents.luau` — «SECRET GUARANTEED in N - every 10 opens = Prism Seraph (owned: rarest missing board)» (TextScaled, макс. 24); `CaseOpening.luau` — x10 «SECRET GUARANTEED». Кейсы косметики без изменений («Epic+ in N»).
- Витрина лобби: билборд `Item_Seraph.SignAnchor.PriceSign` — строка под «SECRET CASE»: «1% SECRET» → **«10 OPENS = SECRET»** (Edit, не сохранён).
- Документы: `docs/economy.md` (абзац Secret Case), `docs/contracts.md` (раздел «Secret Case v10 + ауры витрины», строка v10 в «Зоны лобби»).

## Проверка
- `luau-compile`: 9 изменённых модулей — OK.
- Юнит-прогон гарантии (Studio Edit, клон Shared, `CaseConfig.Next`): 1000 игроков × 10 открытий — **Seraph к 10-му у 1000/1000** (85 — раньше по шансу, позже 10-го — ни разу); x10 со случайного счётчика 0..9 — Seraph в 1000/1000; Seraph есть → GalaxyWhale; Seraph+GalaxyWhale → VoidReaper; нет только Mecha → Mecha; всё есть → Seraph (дубль → Cash); сброс по шансу 0.94 % (ожидалось ~1 %); кейс Gear — без изменений.
- Play (1 заход): все 9 досок витрин с тегом; эмиттеры аур: Comet 2, Phantom 3, Celestial 3, Seraph 4, Dragon 3 — **все включены**, когда камера рядом (дальше 220 studs отсечение — так задумано). Вход в Zone_Seraph → открылся ROBUX SHOP, секция Cases, «SECRET GUARANTEED in 10», лента x10 «SECRET GUARANTEED»; промпта у Seraph нет, у 4 досок — есть. Табличка «OPEN CASES». Ошибок `[BoardAura]` / `[LobbyInteract]` нет.
- **Кадр `docs/reports/shots/lobby_auras.jpg` не снят**: Studio в этой сессии не рендерит (RenderStepped = 0, камера стоит в (0, 8, 5)), screen_capture завис по таймауту 80 с. Посмотреть: Play → витрина PREMIUM BOARDS у спавна.
- Play вышел дольше 60 с (~3–4 мин) из-за зависшего screen_capture — геймплей не тестировал.
- RideDevAutoStart/Armed = nil. Place не сохранён (теги/BoardId/Atomic/тексты витрины — в открытом place, нужно сохранить Daniil). Ничего не загружено.
