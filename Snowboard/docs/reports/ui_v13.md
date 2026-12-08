# ui v13 (17.11) — правки Daniil: баланс, экран Revive, меню PLAY, Daily-кейсы, «Cloud»

Studio «Snowboard Universe»: 1 Play ~35 с (SkipLoading=true → nil), RideDevAutoStart/Armed = nil, Shared не трогал,
профиль Daniil не менял (Daily не забирал), временный клон `workspace.__CloudShot` удалён, **Place не сохранён**.
Компиляция `~/luau-compile`: все 9 файлов OK. Output в Play — без ошибок от правок.

## 1. Шкала баланса FWD/BACK — скрыта
- Новый `src/client/ui/hud/HudConfig.luau`: `ShowBalanceGauge = false` (код `Balance` в RideHud не удалён; `true` — вернуть).

## 2. Экран краха (Revive) — только REVIVE / NO THANKS / таймер
- `HudConfig.CrashShowsStats = false`: в фазе Crashed не рисуются RideHud (прогресс, скорость, STYLE, комбо, Cash, стойка),
  BonePopups (кости, счётчик), список заданий (ProgressionHost). Touch-кнопки и так скрыты.
- `HudConfig.ReviveTitle = false`: убрана строка «KEEP RIDING FROM HERE?». «No thanks» → «NO THANKS».
- Окно итогов (windows/Results) не трогал. Музыкальный плеер (компактный ♪) в краше остался — это не статистика.
- Визуально экран краха не снят (нужен заезд + крах, лимит Play) — Daniil проверит при игре.

## 3. Меню PLAY — проще и крупнее (`windows/Play/init.luau`)
- Карточка карты: название (52, до 2 строк) + мини-хребет (иконка) + замок/цена/LVL. Убраны: строка Sub
  («Cove · cliffs · ice»), чип «N START ZONES», рекорд («No record yet»), звезда. У будущей карты — только «COMING SOON».
- Старты: номер (значок трассы) + название (38) + замок/цена/LVL. Убраны EASY/MEDIUM/HARD и RECOMMENDED.
- Заголовок карты крупнее (60), подстрока «5 START ZONES · unlock them with Cash» убрана; строка над GO — только
  «Unlock X first»; у SOON-панели убрана вторая строка. Кадр: `shots/ui_v13_play.jpg`.

## 4. Daily: дни 2 / 4 / 6 — бесплатные кейсы
- `EconomyConfig.Daily.Cases = { [2] = "Gear", [4] = "Style", [6] = "Secret" }`; Rewards этих дней — запас Cash, если
  кейса нет в CaseConfig или выдача не прошла.
- Сервер `EconomyService.claimDaily`: день с кейсом → серия/время в профиль, затем `CaseService.GrantRobuxCase(player, id, 1)`
  (тот же путь, что Playtime: счётчик гарантии двигается, клиент играет CaseOpening); ответ `ClaimDaily` id = `Case.<Id>`
  → тост «Free Gear Case!» (UiRoot). Без цикла require (CaseService берётся лениво).
- UI клеток: иконка кейса (CaseConfig Icon), подпись «GEAR CASE / STYLE CASE / SECRET CASE», цвет как в Playtime
  (Gear Epic, Style Legendary, Secret — Secret). День 7 не трогал. Кадр: `shots/ui_v13_daily.jpg`.
- Выдачу не нажимал (профиль Daniil, сохранения включены) — проверено компиляцией и чтением кода.
- `docs/economy.md` — строка «Ежедневный вход» дополнена.

## 5. «Клод графика» — кандидаты (ничего не удалял)
1. **Доска Cloud Nine** (`BoardConfig` Id `Cloud`, Uncommon, L5, 12 000 Cash; модель `ReplicatedStorage.Assets.Boards.Cloud.Cloud_Board`,
   Mesh 98231842056968, Texture 88448204763370). Её «графика» — запечённая текстура: голубая дека с белыми облаками,
   синие крепления с розовым. Кадр: `shots/cloud_candidates_board.jpg`. Своих график (Deck_Cloud_*) во вкладке
   GRAPHIC инвентаря у неё **нет** — там надпись «No graphics for this board» (графики есть только у Rookie/Pine/
   Glacier/Sunset/Thunder/Aurora/Phoenix/Comet). Самый вероятный кандидат.
2. **Облака Roblox (`Terrain.Clouds`)** — объекта нет, облаков-Clouds в игре нет.
3. **Небо** `Lighting.Sky` (скайбокс 6444884337) + `Atmosphere` (Density 0.32, Haze 1.6) — дымка/облачный горизонт (виден на том же кадре).
4. **Экран загрузки, вариант B «UNIVERSE»** — «nebula clouds» (мягкие диски-туманности). Сейчас активен вариант A (`Loading/Config` VARIANT = "A").
5. **VFX-библиотеки** `ServerStorage._VfxLib_v3` — эмиттеры облаков (realistic_clouds, glowycloud, CloudFadeRough, cloudsdust,
   Waterfall Clouds) — склад, в игре не показываются.
6. Взрыв снега при крахе (`Shared/Fx.luau` «powder cloud») — снежное облако при падении.
7. Текстов «Cloud» в UI нет, кроме названия доски «Cloud Nine» (магазин BOARDS / инвентарь). Настроек графики (качество) в игре нет.
Если «клод графика» = «графика от Claude» (наши процедурные UI-рисунки/доски из Blender) — уточнить у Daniil.

## Заметки
- Rojo пропустил последнюю из нескольких быстрых записей RideHud.luau (в Studio была промежуточная версия) — помогла
  повторная запись с изменением. Урок: правки файла одной записью; сверять Source в Studio перед Play.

## ui v14 (19.11) — HUD на экране краха: скрыт только низ
- RideHud: на фазе Crashed больше не прячется весь HUD. Низ (Speed, Tuck, Stance, Balance, KeyHints) в одном контейнере `Low` уезжает вниз на 220 px за 0.22 с (Quad In) и снимается (Visible через unmount) — он делил низ экрана с REVIVE / NO THANKS / таймером. Остаётся виден верх: Progress, Cash, STYLE, Combo, Hype, BonePopups, квесты справа.
- HudConfig: CrashShowsStats = true (теперь возвращает верх/Bones/квесты), новый флаг CrashHidesBottom = true (прячет низ). Tricks/Tutorial/UberHint — только Riding, как раньше. Мобильные кнопки на краше остаются скрытыми (UiRoot без изменений).
- Пересечения: ПК — BonePopups x28..~300 при кнопке REVIVE от x≈431, квесты справа; телефон — popups ×0.5 (≈16..160 из 844) против кнопки от x≈232. Проверено Play (ForceCrash, ПК): кадр shots/crash_hud_pc.jpg. Кадра телефона нет (эмуляции нет) — по геометрии.
- luau-compile ok, Rojo синкнул; dev-атрибуты → nil, Place не сохранялся.
