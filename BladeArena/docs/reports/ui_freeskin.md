# ui-freeskin — окно FREE EPIC SKIN (01.12)

Повтор окна RA «FREE EPIC SKIN» 1:1 по скрину Daniil. Скриншоты: `docs/reports/img/ui_freeskin.jpg` (ПК: шаг «лайк» в ожидании + тост; все шаги → CLAIM), `docs/reports/img/ui_freeskin_phone.jpg` (тач, BA_ForceTouch).

## Что сделано
- **Окно** `src/client/ui/ra/freeskin/FreeSkinWindow.luau`. Оранжевая шапка: 3D-лайк, FREE EPIC SKIN, «3 quick steps and Firework is yours, free.», красный X. Слева карточка Epic: лучи, свечение, бейдж FREE, 3D-модель (KnifeViewport), «EPIC · DRAGON», Firework. Справа 3 строки: LIKE THE GAME [CHECK], FAVORITE IT [FAVORITE], JOIN THE GROUP «Join J-inx Games on Roblox» [JOIN]. Выполненный шаг: серая кнопка с галочкой DONE и зелёная обводка строки. Внизу серая FINISH THE STEPS n/3 с замком, при 3/3 — жёлтая CLAIM с идл-бликом. Окно одно для ПК и телефона: design px по кадру RA, на маленьком холсте ужимается через UIScale. Затемнение под окном: клик по нему закрывает окно.
- **Иконки**: лайк и звезда — новые, из Blender (`tools/blender/ui_icons/i_freeskin.py`, PNG `assets/ui/icons/ic_thumbsup.png`, `ic_star.png`), загружены через Open Cloud (Decal 86906654119877 / 99008261058394, Approved) → `Tokens.Icon.thumbs_up` / `Tokens.Icon.star`. Группа — уже готовая `Tokens.Icon.friends`. Плитки под иконками — градиентные рамки кита, векторных украшений нет.
- **Как открыть**: (1) ProximityPrompt «Free Skin» [E] на подарке BladeHub (`Workspace.Lobby…Gift`, часть Box); (2) кнопка FREE SKIN справа над доком: подарок, подпись, бейдж «1». После получения награды кнопка пропадает, а подарок убирается у этого игрока (локально).
- **Логика** `src/client/lobby/FreeSkinClient.luau` (состояние, действия, подарок; запуск в `LobbyHubBoot`):
  - LIKE: у Roblox нет API для проверки лайка. CHECK показывает тост «Give the game a thumbs up on its Roblox page», кнопка переходит в «…», и через `EconomyConfig.FreeSkin.likeDelay` = 4 с шаг засчитывается. Это доверие к игроку, как в RA. Открыть страницу игры из игры нельзя: OpenBrowserWindow закрыт для разработчиков.
  - FAVORITE: `AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)`. Шаг засчитывается только по `PromptSetFavoriteCompleted == Success`. При открытии окна идёт тихая проверка `GetFavoriteAsync`; если Roblox её не разрешает, ничего не происходит.
  - JOIN: `GroupService:PromptJoinAsync(435795083)`. Шаг засчитывается при Joined или AlreadyMember, на JoinRequestPending показывается тост. При открытии окна — `Player:IsInGroupAsync` (у Daniil шаг сразу DONE).
- **Сервер** `src/server/freeskin/FreeSkinServer.luau`. Zap `FreeSkinClaim` → сервер проверяет флаг профиля `freeSkin` (одна награда на аккаунт), затем `Player:IsInGroupAsync`, затем выдаёт скин через `CaseLogic.grantItem`. Лимит запросов, защита от двойного клика. Атрибут `Player.BA_FreeSkin`, ответ — `ShopResult` action `freeSkin` (ok / group / claimed / busy / failed). Если скин уже выпал из кейса, игрок получает компенсацию монетами, как у кейсов.
- **Награда** `EconomyConfig.FreeSkin = { skin = "Dragon@Firework", groupId = 435795083, groupName = "J-inx Games", likeDelay = 4 }`. Firework — Epic, его нет в Robux-скинах, пассе и на витринах. По economy_v1 это самая богатая модель без эффекта: 15 деталей, 13 Neon, 11 анимаций. Legendary не брал: Epic по ТЗ, а Firework и так смотрится сильно.
- **Нож**: Dragon (Common, 2,000 монет) выдаётся вместе со скином (`EconomyConfig.GrantKnifeWithSkin = true`, как у кейсов и витрин), так что скин можно надеть сразу.
- **Профиль**: `PlayerData.freeSkin: boolean?` (nil — не получено, миграция не нужна).
- **Zap**: в `net.zap` добавлено событие `FreeSkinClaim` (Client→Server). Перегенерировано zap 0.6.29 в облаке, сверено: 52 события из 52 есть в обоих файлах.

## Проверка (Play, Studio)
- Окно открывается (тестовый хук и кнопка/подарок найдены), группа сразу DONE, CHECK → «…» → через 4 с DONE, при 3/3 — CLAIM.
- Claim: в логе сервера `[FreeSkin] MuraMitchiRAYA claimed Dragon@Firework`, атрибут true, окно закрылось, кнопка и подарок исчезли. Нож Dragon со скином Firework сервер дал надеть (KnifeId=Dragon, KnifeSkin=Firework).
- Тач (BA_ForceTouch): окно влезает. Новых ошибок в консоли нет (TexturePack — старые).
- **Не проверено**: настоящие окна Favorite и Join Group (в Studio они не работают) — проверить в опубликованной игре. Тост «Firework is yours!» глазами не видел.

## Studio-хуки
- `LocalPlayer.BA_FreeSkinTest:Invoke("open"|"close"|"like"|"done"|"claim"|"state")`
- `workspace:SetAttribute("BA_FreeSkinReset", true)` — сбросить награду (только Studio).

## Файлы
Новые: `src/client/lobby/FreeSkinClient.luau`, `src/client/ui/ra/freeskin/FreeSkinWindow.luau`, `src/server/freeskin/FreeSkinServer.luau`, `tools/blender/ui_icons/i_freeskin.py`, `assets/ui/icons/ic_thumbsup.png`, `ic_star.png`.
Изменены: `net.zap`, `src/server/net/NetServer.luau`, `src/client/net/NetClient.luau` (генерация), `EconomyConfig.luau`, `PlayerData.luau`, `Tokens.luau`, `LobbyHud.luau`, `LobbyRoot.luau`, `LobbyHubBoot.client.luau`, `server/init.server.luau`. Копии до правок — `tools/ui_freeskin/_old_*`. Place не сохранён.

## Вопросы Daniil
1. CLAIM жёлтая (главное действие окна, как GET PASS у кита), а не зелёная, чтобы не сливаться с кнопками шагов. Оставить так?
2. Подходит ли Firework как награда, или поставить Legendary?
