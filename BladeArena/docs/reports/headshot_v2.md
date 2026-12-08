# Хедшот v2 (coder-hs2, 28.11)

Одобрено Daniil 28.11: бонус как в RA, тег на карточке смерти, числа урона, квесты и HS в итогах.

## Что сделано
1. **Бонус за хедшот (RA C6).** `CombatConfig.HeadshotCoins = 5` (сервер кладёт в `KnifeKill.coins`: 10 + 5 = 15, пасс 2× умножает всю сумму → 30), `LevelConfig.Xp.headshot = 5` (QuestServer: XP за убийство 10 + 5). У прицела столбиком «+10 Elimination» / «+5 Headshot», монета под прицелом «+15», в баннере «Headshotted <имя> +15». Долю бонуса в сумме считает `ArenaBridge` (`headshotCoins`), сеть не менялась.
2. **DeathCard:** красный тег HEADSHOT (Heavy 20, обводка `#8A1020`) под названием оружия убийцы, pop 1,6 → 1 вместе с ярлыком редкости (0,45 с). Поле `Death.headshot`.
3. **Числа урона** — `ui/ra/hud/DamageNumbers.luau` (новый): тело «100» белое, хедшот «999» золото `#FFD84A`, ExtraBold кита + тёмная обводка, без нарисованных кодом украшений. Тело: pop 1,3 → 1 за 0,07 с; хедшот: pop 1,7 → 1 за 0,12 с (Back) + наклон ±9° → 0; дрейф вверх-вправо 26 px, fade 0,25 с, жизнь 0,75 с; издалека мельче (52 → 32 px). Мгновенно по `HitPredicted` (локальная проверка «в голову» по стандартному хитбоксу Head), сервер поправляет по `KnifeKill.headshot` (перекраска + новый pop). Настройка Settings → HUD → Damage numbers подключена (метка «скоро» снята). Все числа — `UiConfig.DamageNumbers`.
   - Перф: пул 8 TextLabel в одном ScreenGui `BA_DamageNumbers` (DisplayOrder 18, под HUD), новых инстансов в бою нет; RenderStepped подключён, только пока числа на экране; размер текста ставится один раз при спавне, в кадре меняются только позиция/UIScale/прозрачность.
4. **Квесты:** stat `headshots`. Daily «Land 3 Headshots» (в пуле, 100 монет); Weekly «Land 25 Headshots» **вместо** «Get 40 multi-kills» (как в RA; мультикиллы остались в Daily); Monthly «Land 100 Headshots» **вместо** «Land 6,000 knife hits» (как в RA). Карточек по-прежнему 5 — раскладка не меняется.
   **Итоги матча:** `ScoreLogic.Entry.headshots` (+`recordHeadshot`), `ResultEntry.headshots` (net.zap) → в MatchEnd колонка HS (мишень `Tokens.Icon.target` в заголовке; число золотое, если > 0). Размеры строк/шрифтов не менялись: колонки 164/100/36 px от правого края, имя ужато на 64 px (312 px). XP в наградах MatchEnd учитывает хедшоты.

## Сеть
`net.zap`: `ResultEntry.headshots: u16`. Перегенерировано zap 0.6.29 в облаке. Сверено: все 48 событий net.zap есть и в NetClient, и в NetServer; `RankedSync` и `headshot`/`headshots` на месте; md5 на диске = md5 генерации (NetClient `72ce9798…`, NetServer `0f6f356b…`; копии `tools/coder_hs2/gen_Net*.luau`).

## Проверка (Studio Play, коротко)
- Сервер: `ScoreLogic.recordHeadshot` → hs=1; QuestDev `stat headshots 2` → w_headshots 2, m_headshots 2.
- Клиент (хук `BA_HudTest`, своё убийство в голову с coins 15): «+10 Elimination», «+5 Headshot», «+15» под прицелом, чип HEADSHOT и «Headshotted … +15» в баннере; смерть в голову — тег HEADSHOT на DeathCard.
- Числа урона (Studio-хук `LocalPlayer.BA_DmgTest`: `hit`/`kill`/`step`): тело «100» #ffffff; удар в голову — предсказание «999» #ffd84a; сервер «тело» — перекраска в «100»; убийство без попадания — число у головы; 12 попаданий подряд — видно 8, инстансов 8; через 1 с всё скрыто.
- Ошибок от моих изменений нет. **Не моё:** `client/lobby/LobbyScene:251 attempt to call a nil value` (`fillBoards`, файл правлен 19:30 мск другим агентом — лобби/перф) — спамит каждый кадр в лобби.
- Не проверено: колонку HS в MatchEnd визуально (окно Studio не рендерит, F6/BA_DevResults не дал экран) — Daniil: F6 в Studio или конец матча. RenderStepped в Studio-окне без рендера не крутится — в игре работает обычно.

## Для агента оптимизации (perf-v3)
Его файлы не трогал (LobbyClient, MatchEndPreview, init.server, HeldKnives, ShowcaseCuller). `MatchEndPreview` строит итоги без `headshots` — MatchEnd показывает 0 (`or 0`), можно добавить поле при желании.

## Вопросы Daniil
1. Числа «100»/«999» как в RA — или показывать что-то своё (например, «+15» монет)?
2. Колонку HS добавить и в Scoreboard (Tab) как в RA? Нужно поле в `ScoreEntry` (net.zap).
3. Цели квестов 3 / 25 / 100 — подкрутим после твоего плейтеста.

Копии до правок: `tools/coder_hs2/_old_*`. Place не сохранён.
