# Награда за группу — FREE BOARD (coder group-reward, 11.11)

Daniil: «как во всех играх — Rare-доска за вступление в нашу группу и лайк игре. Специальное окно. В лобби около магазина стойка FREE: подходит, ProximityPrompt, открывается окно…».
Доска — `Community` «Snow Crew» (Rare, BoardConfig `Source = "Group"`, модель 3d community). Стойку `Lobby.FreeKiosk` поставил builder (тег на `Structure.KioskStand`).

## Как работает
1. Игрок подходит к стойке FREE → ProximityPrompt **«FREE BOARD» / Snow Crew** (E, геймпад X, тап; без удержания; 12 studs; только в лобби).
2. Окно **FREE BOARD!**: слева крупно вращается Snow Crew (настоящая модель), свечение Rare, SNOW CREW + плашка RARE; справа «RARE BOARD - yours forever!», шаги:
   - **1. JOIN OUR GROUP** — кнопка JOIN → `GroupService:PromptJoinAsync(id)` (API есть в документации Roblox: клиентский, yields, возвращает `GroupMembershipStatus`). Вступил → галочка «JOINED!». Если API недоступен — название группы + **копируемый ID** (TextBox только для чтения). ID = 0 → «Group link coming soon».
   - **2. LIKE THE GAME 👍** — «Tap 👍 on the game page - it helps a lot!» (лайк проверить нельзя, API нет — не условие).
   - **CLAIM** (золотая, с бликом) → «CHECKING...» → сервер проверяет → **конфетти** + тост «Snow Crew is yours!» + кнопка **EQUIP** (→ EQUIPPED); не в группе → красная строка и тост «Join the group first, then press CLAIM again».
3. Получено → промпт стойки «CLAIMED», окно больше не открывается (тост «Already claimed - it's in your boards»).

## Сервер (`src/server/Services/GroupRewardService.luau`)
- Zap `ClaimGroupReward` (C→S). Проверки: профиль; уже получал → `Owned`; `GROUP_ID = 0` → Studio выдаёт с warn, живая игра → `NotConfigured`.
- Членство: `Player:IsInGroupAsync` (pcall; есть фолбэк на `IsInGroup`). Важно: по документации серверный кэш IsInGroupAsync живёт всю сессию игрока — вступил после первой проверки → сервер видел бы false до перезахода. Поэтому при false — свежая проверка `GroupService:GetGroupsAsync(userId)`. Свой кэш: «состоит» 10 с (`CACHE_TTL`), чаще 1.5 с не дёргаем Roblox (спам CLAIM), один запрос на игрока за раз. Ошибка API → `Busy` («Roblox is busy - press CLAIM again»).
- Выдача: `OwnedBoards.Community = true`, `GroupRewardClaimed = true` (доску не надевает — в окне EQUIP).

## Файлы
- Новые: `src/shared/GroupConfig.luau` (**GROUP_ID = 0, GROUP_NAME = ""** — заполнит Daniil), `src/server/Services/GroupRewardService.luau`, `src/client/GroupReward.luau` (= `Bridge.Group`), `src/client/ui/windows/FreeReward/init.luau`, `src/client/ui/world/FreeRewardKiosk.luau`, `src/client/ui/components/Confetti.luau`, 6 сторис `src/ui/stories/FreeReward_*.story.luau`.
- Правки: `net.zap` (+ `ClaimGroupReward`, ShopReply `Group` / `NotInGroup` / `NotConfigured`, PlayerDataSync `groupReward`) → NetServer/NetClient пересобраны; DataService (поле `GroupRewardClaimed`, шаблон + миграция → false, sync); EconomyService (типы); Boot (+сервис); RunClient (`ClaimGroupReward`), Store (тип); UiRoot (тосты, запуск стойки); Bridge (`Bridge.Group`); Theme (`Windows.FreeReward`, ледяной синий); Registry; MockBridge / Screens (мок `Bridge.Group`, фабрика `Screens.FreeReward`).
- Снимок до правок: `docs/snapshots/group_reward/`.
- Контракт: раздел «Награда за группу» в `docs/contracts.md`.
- Dev-хук (только Studio + Play): атрибут LocalPlayer `DevGroupClaim = true` → то же, что CLAIM.

## Сторис (+6)
`FreeReward_PC`, `FreeReward_Phone`, `FreeReward_NotInGroup` (CLAIM без группы), `FreeReward_Success` (конфетти + EQUIP), `FreeReward_Claimed_Phone`, `FreeReward_NoPrompt_Phone` (нет PromptJoinAsync → копируемый ID).

## Проверка
- `luau-compile` всех новых/изменённых файлов — OK; Zap пересобран.
- Edit: 6 сторис смонтированы на свежем клоне Shared и stories — 0 ошибок/варнингов; в превью настоящая модель Community (4 MeshPart); конфетти 69 частиц; телефон 844×390: CLAIM 283×57 px; переполнение текста проверено по TextBounds (одна строка-подсказка была на 11 px шире — укорочена).
- Play (~40 с, SkipLoading): промпт на `KioskStand` создан — «FREE BOARD», Enabled; окно открыто (dev `UiDevWindow`), CLAIM (dev-хук) → сервер `[GroupReward] … got Community (group 0)` (Studio-ветка, warn), окно → «It's yours…» + EQUIP, промпт → **CLAIMED**; повторный CLAIM → `Owned`, тост «Already claimed». Ошибок скриптов нет (в консоли только SslConnectFail / DataStore Studio).
- **Не проверено:** нажатие самого ProximityPrompt (в Studio вьюпорт свёрнут — промпты не показываются, `InputHoldBegin` не срабатывает; обработчик простой: открыть окно / тост) и `PromptJoinAsync` (нужен реальный GROUP_ID). Кадров нет — `screen_capture` недоступен (таймаут / «Target is not reachable»), `docs/reports/shots/free_reward_*.jpg` не созданы: смотреть в Hoarcekat `FreeReward_*`.
- SkipLoading / RideDevAutoStart / Armed = nil, временная тестовая Part не понадобилась (стойку builder уже поставил), Place не сохранён, ничего не загружено.

## Инцидент со Shared (Studio)
Rojo не синкает `ReplicatedStorage.Shared` — GroupConfig и строку Community в BoardConfig вписал вручную. Пока монтировал сторис, offers-onboarding параллельно возвращал свой клон Shared; при моей уборке пропали их ручные правки в Edit → восстановил: EconomyConfig / ProductConfig / BoardConfig в Studio = файлы на диске (сверено по длине и построчно). `SfxConfig` в Studio тоже отличается от диска (14987 vs 14174) — не мой, не трогал.

## Для Daniil
- Дай **ID группы** (число из ссылки `roblox.com/communities/<ID>/...`) и название — впишу в `GroupConfig` (2 строки). До этого в живой игре CLAIM отвечает «Coming soon».
- Проверь в игре сам: подойти к стойке FREE → E → JOIN (окно Roblox «вступить») → CLAIM.
