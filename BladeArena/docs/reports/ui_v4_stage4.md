# UI v4 — этап 4: окно Settings (ui-settings, 22.11)

Источник: `RA_UI_SPEC.md` B8 и D, скрины `ra_full/20–26_settings_*.png`, `docs/ui_plan.md`.
Studio: только «Blade Arena». Лок `ui-settings 18:37 мск`, снят. Place не сохранял, ничего не удалял. Кит `ra/kit/*` не менял.

## Скрины (окно Studio 1243×602, поэтому мелко)
- `docs/reports/img/settings_friends.jpg` — Friends: 31 друг Daniil, счётчик «31 of 31», поиск, ALL / NONE, галочки.
- `docs/reports/img/settings_crosshair.jpg` — Crosshair: выбран Cross + dot, зелёный, Size 14; справа живое превью Plus Yard с тем же прицелом.
- `docs/reports/img/settings_keybinds.jpg` — Keybinds: Jump переназначен на Space + G прямо в игре.
- `docs/reports/img/settings_hud.jpg` — HUD: тумблеры, у несделанного серый чип SOON.
- `docs/reports/img/settings_match.jpg` — матч после P → вкладки → Bksp: HUD вернулся, на подсказках клавиши из привязок.

## 1. Окно (повтор RA)
- Слева сверху тумблеры + «Settings» + «Changes save on their own.», по центру валюта, под ней [Q] 8 вкладок [E] (3D-иконки), справа [Bksp] + красный X. Дока нет. Лобби размыто (Backdrop), открытие лесенкой (Appear), смена вкладки = появление заново.
- Открывается: док лобби → Settings (заготовка «Coming soon» заменена), клавиша **P** (переназначается), **в матче тоже**. Закрывается: X, Bksp, P. В матче, пока окно открыто, бег и бросок выключены, мышь свободна.
- Один адаптивный UI: холст лобби (`Canvas`), тело вкладки дополнительно ужимается UIScale, если не влезает (телефон / 4:3).
- Код: `src/client/ui/ra/settings/` (SettingsRoot, SettingsPage, SettingsConfig, RowsTab, FriendsTab, CrosshairTab, KeybindsTab, Bridge), ScreenGui `SettingsUI` (DisplayOrder 40). В `LobbyRoot` одна строка: для страницы Settings больше не рисуется заготовка.

## 2. Вкладки — что работает
| Вкладка | Что | В игре |
|---|---|---|
| Friends | Who can join me (All / Chosen / Nobody), Join my friends, список друзей: поиск, ALL/NONE, галочки | **Работает в пределах одного place.** Сервер кикает зашедшего по Join (`Player.FollowUserId`), если у друга Nobody или Chosen без галочки. Join my friends: при входе клиент телепортирует к другу на другом сервере этого place (`TeleportToPlaceInstance`). В Studio телепорт не проверить — только в опубликованной игре |
| General | Чувствительность мыши и тача (0,1–2,0), FOV 70–100°, Invert look, язык EN/RU | Камера применяет всё (в `LookInput` добавлен `setInvertY`). **Язык — заготовка, сохраняется** (SOON) |
| Crosshair | Style ×4, 7 цветов, Size / Thickness / Gap / Opacity (14 делений), Outline, Centre dot, Kick when firing, RESET, превью | Прицел HUD v4 рисует тот же `ra/hud/CrosshairShape` по настройкам. Kick: зазор +6 px на 0,15 с при броске. Превью — копия карты во ViewportFrame с точки спавна. Карта стримится, поэтому из лобби её область подгружается `RequestStreamAroundAsync`. Клик по превью — тестовый бросок (отдача + хитмаркер) |
| Keybinds | MOVEMENT (Jump, Slide), INTERFACE (Scoreboard, Back to lobby, Settings, Loadout), COMBAT (Throw, Aim, Reload, Inspect), RESET ALL | Общий модуль `client/settings/Keybinds`. Подключён: MovementInput, CombatInput, Viewmodel (Inspect), ArenaBridge (Tab/L), LoadoutController (B), Settings (P), подсказки клавиш HUD. Клик по клавише → «...» → новая клавиша или кнопка мыши; Bksp/Esc — отмена; одна клавиша = одно действие. Revolver / Knife / Quick swap из RA убраны: у нас один нож. Геймпад не переназначается |
| HUD | Hit markers, Damage numbers, Kill feed, Hit indicator, Key hints, FPS + ping | Hit markers, Kill feed и Key hints работают. FPS + ping — новый счётчик `ra/hud/FpsPing` слева сверху под монетами (цвет по порогам). **Damage numbers и Hit indicator в игре нет — тумблеры на будущее (SOON)** |
| Sound | Master, Effects, Hit sounds, Music (20 делений, 5 %) | SoundGroups: `BladeSfx`/`BladeUi` = Master×Effects; новая группа `BladeHit` = Master×Hit sounds (CombatAudio кладёт туда звуки попадания и убийства); `BladeMusic` = Master×Music. **Музыки в игре нет — группа готова (SOON)** |
| Graphics | Quality Low/Medium/High, Shadows, Particles, Tracers, Screen effects, Ragdolls | Quality, как в RA, ставит и другие тумблеры, и вкладку Effects, плюс меняет отражения окружения и атрибут `workspace.BA_Quality`. Shadows → `GlobalShadows`. Particles → все ParticleEmitter скрыты (`LocalTransparencyModifier`). Tracers → след ножа в полёте. Screen effects → Bloom/SunRays/ColorCorrection/DoF в Lighting (размытие меню не трогается). Ragdolls OFF → тело погибшего исчезает локально через 1,5 с, после Kill FX |
| Effects | Skin effects All/Mine/Off, Kill effects All/Mine/Simple, Case openings | Skin effects подключены к `KnifeFxBind.setMode`: «свой» нож — во вьюмодели или свой бросок (атрибут `FxMine`). Kill effects → `CombatFx.playKill`: Simple — всегда простой, Mine — полный только там, где я убийца или жертва. **Case openings — кейсов ещё нет (SOON)** |

## 3. Сохранение (ProfileStore, по контракту)
- Профиль `PlayerData.settings`. Форма, значения по умолчанию и проверка — `shared/settings/SettingsSchema` (sanitize: неизвестное отбрасывается, числа зажаты, клавиши проверены).
- Zap, раздел `-- settings`: `SettingsRequest`, `SettingsSync { json }`, `SettingsSave { json ≤ 6000 }`. Перегенерировано zap 0.6.29 (Linux-бинарь). Сервер `server/settings/SettingsServer`: лимит 6 сохранений / 4 с. Клиент `client/settings/SettingsClient` шлёт изменения с дебаунсом 0,6 с.
- **В Studio профиль не пишется** (DataStore API выключен, это прежнее предупреждение). Значит, в Studio после перезапуска будут значения по умолчанию, а в опубликованной игре настройки сохраняются.
- `docs/contracts.md` — новый раздел «Настройки игрока»: API, Keybinds, SoundGroups, правило по `ParticleEmitter.LocalTransparencyModifier`, `KnifeFxBind.setMode`, `CombatFx.killFxMode`.

## 4. Правки чужих файлов (минимальные, всё в контракте)
MovementInput (Jump/Slide из привязок), CombatInput, Viewmodel (Inspect), ArenaBridge (Tab/L), LoadoutController (B), LobbyClient (Bksp не закрывает страницу во время выбора клавиши), LobbyRoot (без заготовки для Settings), LookInput + FirstPersonCamera (`setInvertY`), KnifeFxBind (`setMode`), KnifePool (`tracers`), KnifeFlights (`FxMine`), CombatFx (`killFxMode`), CombatAudio (группа `BladeHit`), HUD v4: `init`, `Crosshair`, `KeyHints`. Плюс PlayerData, `net.zap`, NetServer/NetClient (сгенерированы), `server/init`, `client/init`.

## 5. Иконки (3D, Blender → Open Cloud, все Approved)
`tools/blender/ui_icons/i_settings.py`, PNG `assets/ui/icons/set_*.png`. Image id лежат в `SettingsConfig.Icon`, а не в `Tokens.Icon`: кит в этот момент правил ui-lobbyfix. **При следующей правке кита их стоит перенести в Tokens.Icon.**
hud 108886956400489 · arrow 113392384462665 · music 109599332431853 · mouse 140662670769570 · eye 85774378421304 · globe 122819491361048 · check 107020616372832 · sun 107585484202037 · moon 108114621464405 (перерисован светлее: тёмный не читался на тёмном квадрате) · sparkle 97694255242724 · comet 122773681972712 · invert 91214384273901 · phone 140480895595723.
Остальные иконки — из кита: friends, toggles, target, lightning, speaker, fire, skull, gear, close_x, clock, knife, case_daily, gamepad.

## 6. Проверка
- 6 коротких Play-сессий. Первая упала на загрузке: модуль-функция с полями (`RowsTab.ROW_H`), исправлено — модули вкладок отдают `{ Component, … }`. После этого **ошибок от кода 0** (клиент и сервер). В логе только прежние TexturePack, DataStore в Studio и звук 203785492.
- Проверено вживую: P открывает окно, Q/E листают вкладки, Bksp закрывает (в лобби и в матче). Список друзей грузится, снятие галочки меняет счётчик (30 of 31). Цвет, стиль и Size прицела сразу видны в превью. Ребинд Jump на G работает. PLAY → матч → P → Bksp: HUD, руки и мышь вернулись.
- Не дольше 30 с удержать не вышло в 2 сессиях из 6 (≈1 мин): разбирался со стримингом карты в превью и с первой ошибкой загрузки.
- **Не проверено вживую:** телепорт к другу и кик по Who can join me (нужна опубликованная игра и второй аккаунт); сохранение между сессиями (DataStore в Studio выключен); телефонная раскладка окна (масштаб тела по высоте есть, эмулятор не запускал).

## 7. Отличия от RA и вопросы Daniil
1. В Keybinds нет Revolver / Knife / Quick swap: у нас один нож. Зато добавлена клавиша Loadout (B).
2. В превью прицела копия карты освещена плоско (ViewportFrame), а не как в мире. Если нужно 1:1, как в RA, нужен снимок карты: загрузку скриншотов Studio я не делал без разрешения.
3. Язык RU — пока заготовка (локализации нет).
4. Иконки строк — наши 3D, не плоские глифы RA (по решению 22.11).
