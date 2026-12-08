# Offers + onboarding (offers_onboarding, 11.11) — правки Daniil 19:39
Снимок до правок: `docs/snapshots/offers_onboarding/` (все изменённые файлы `*_before` по имени; удалённые сторис — `removed/`).

## 1. DAILY не открывается новичку (`ui/UiRoot.luau`)
- Авто-открытие DAILY при входе — только если профиль: `TutorialDone = true` (атрибут `Setting_TutorialDone` из SettingsSync — ждём его, а не дефолт) **и** `totalRuns ≥ 1` на момент входа. Решение принимается один раз за сессию.
- Новичок: в первую сессию DAILY сам не открывается вообще (после первого заезда показывается оффер, два окна подряд не нужны). Красный бейдж «!» на плитке DAILY остаётся.

## 2. Обучение = 3 шага (`client/Tutorial.luau`, `ui/hud/TutorialHint.luau`)
- Шаг 4 «[E] BOOST» удалён: нет условия Hype/Boost/Uber, `STEPS = 3`, `TutorialDone` ставится после TURN, JUMP, TRICK. Точек прогресса 3. `TutorialDevStep` = 1..3.
- Подсказку «E — Boost / Uber» в RideHud и саму механику не трогал.
- Сторис `Tutorial_Boost`, `Tutorial_Phone_Boost` → `docs/snapshots/offers_onboarding/removed/`; `Tutorial_Loop` крутит 1→3.

## 3. Limited Offer: Neon Viper R$ 99 (−50 %) на 24 ч
**Сервер**
- `EconomyConfig.Robux.LimitedOffer = { Id = 0, Board = "NeonViper", PriceR = 99, Duration = 86400 }` — **Id заполнит Daniil** (developer product 99 R$).
- `ProductConfig`: ключ **`Offer.NeonViper`** (Product, разовый). `ProductService`: выдача доски как у других (уже есть → Cash-компенсация); оплачено после конца таймера → всё равно выдаётся.
- Профиль: `Data.OfferStart` (os.time() первого входа; ставится при загрузке, если 0 — у старых игроков таймер стартует со следующего входа), `Data.OfferSeen` (окно показано). `DataService.OfferEndsAt(d)` → unix-конец или 0 (истёк / доска есть). `DevReset` перезапускает таймер.
- Zap: `PlayerDataSync.offerEndsAt: f64`, `Settings.offerSeen: boolean` (сервер только взводит в true). Zap пересобран.
**Клиент**: `RunClient.OfferSecondsLeft()` (от `workspace:GetServerTimeNow()`, 0 если доска есть), `RunClient.BuyOffer()`.
**UI**
- ROBUX SHOP → FEATURED: карточка «LIMITED OFFER» сверху (фиолетовая Epic, 3D Neon Viper, плашка EPIC, «ENDS IN 23:59:12» красным, зачёркнутая 199 + «−50%», кнопка R$ 99 с бликом, лента «24H ONLY!»). Есть доска / истёк → карточки нет.
- Окно `Offer` (`windows/Offer`, Registry): крупная вращающаяся доска + EPIC, «NEON VIPER», «EPIC BOARD - yours forever», большой таймер ENDS IN, 199 зачёркнуто, −50%, BUY R$ 99, NO THANKS и X. Само закрывается при покупке / истечении. Телефон: fit 1000×620 (×0.63).
- Показ один раз: при возврате в лобби после заезда (`totalRuns ≥ 1`, `OfferSeen = false`, оффер активен, окон нет) через 1.2 с; флаг сохраняется в профиль.
- HUD лобби (`hud/OfferPill`): плашка слева под плитками — мини-доска, «LIMITED OFFER», таймер, «R$ 99 -50%», мягко пульсирующая рамка; тап → окно. Скрыта, если оффера нет.

## 4. VIP-доска Aurora → Legendary
- `BoardConfig`: Aurora `Rarity = "Legendary"`, статы **130 / 1.38 / 1.40** (Comet 130/1.35/1.45, Hover 128/1.40/1.30; ≤ Dragon).
- `BoardAura.Aurora` (Legendary, Approved = true): 1 слой — зелёно-голубо-фиолетовые ленты-всполохи (Streak вдоль скорости) поднимаются над декой + зелёное свечение + блик. Новых текстур нет.
- Магазин: VIP-карточка «+VIP Board Aurora LEGENDARY» (строка цветом Legendary) + плашка LEGENDARY под доской. Карточки LOCKER/BOARDS берут редкость из BoardConfig — обновились сами. `docs/economy.md` дописан.

## Stories (+6)
`Shop_Offer`, `Shop_Offer_Phone`, `Offer_Popup`, `Offer_Popup_Phone`, `Shop_Vip_Phone`, `LobbyHud_Offer_Phone`. Моки: `Mocks.player.offerEndsAt`, `Run.OfferSecondsLeft/BuyOffer`, `BuyProduct("Offer.*")`.

## Срочный фикс (по сообщению lead)
- `windows/Offer/init.luau`: путь `local ui = script.Parent.Parent.Parent` → `script.Parent.Parent` (у init.luau `script` = сам модуль Offer). Из-за этого Registry падал → не стартовали UiBoot/ProgressionBoot. После фикса UI в Play поднимается (SnowLobby/SnowRide/SnowToast… есть, ошибок нет).
- Плюс защита: если в `EconomyConfig.Robux` нет `LimitedOffer` (старый Shared в Studio), FEATURED/плашка/окно просто не показывают оффер, без ошибок.

## Проверка
- `~/luau-compile`: все изменённые/новые файлы + NetServer/NetClient — OK. Zap пересобран (`offerEndsAt`, `offerSeen`).
- **Rojo не синкает `ReplicatedStorage.Shared`** (в Studio нет `GroupConfig`, старые EconomyConfig/BoardConfig/ProductConfig/BoardAura/SfxConfig; coder-ride-v10 видел то же с RideConfig). Свои 4 файла я вписал в Edit-исходники вручную (точно как на диске: LimitedOffer, Offer-товар, Aurora Legendary, аура Aurora). **Нужно переподключить Rojo** (lead/Daniil), иначе чужие правки Shared в Studio не видны.
- Edit, сторис на свежем клоне Shared + клоне stories (монтаж в CoreGui, в Play не попадает): `Shop_Offer_Phone` (LIMITED OFFER · ENDS IN 23:59:11 · −50% · 99), `Offer_Popup_Phone`/`Offer_Popup` (NEON VIPER · EPIC BOARD - yours forever · ENDS IN 23:59:11 · −50% · 99 · NO THANKS), `LobbyHud_Offer_Phone` (LIMITED OFFER · 23:59:11 · R$ 99 -50%), `Shop_Vip_Phone` (+VIP Board Aurora LEGENDARY, плашка LEGENDARY) — 0 ошибок/варнингов скриптов. Кадров нет: `screen_capture` — «Target is not reachable».
- Play ~25 с (свежий MOCK-профиль, SkipLoading): `Setting_TutorialDone = false`, `Setting_OfferSeen = false`; **DAILY не открылся** (календаря нет на экране); плашка LIMITED OFFER в лобби, **таймер идёт** 23:59:38 → 23:59:35; окно Offer (через `UiDevWindow`) рисуется: NEON VIPER / NO THANKS. Ошибок клиента и сервера 0 (без шума ассетов/DataStore).
- Не проверено в Play: всплытие окна после первого заезда (агент не может проехать заезд) и реальная покупка (Id = 0 → в Studio выдаётся бесплатно через DevAction `Buy.Offer.NeonViper`). Аура Aurora в заезде глазами не смотрена.
- RideDevAutoStart/Armed/SkipLoading = nil, Place не сохранён, ничего не загружено.

## Для Daniil
- Создать developer product **«Limited Offer: Neon Viper» 99 R$** → Id в `EconomyConfig.Robux.LimitedOffer.Id`.
- Таймер у уже игравших стартует с их следующего входа (поля OfferStart раньше не было).
- Проверить руками: свежий профиль → 1 заезд → в лобби через ~1 с окно оффера (один раз); DAILY в первую сессию сам не открывается.
