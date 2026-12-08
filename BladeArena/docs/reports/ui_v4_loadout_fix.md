# UI v4: правки Loadout — цены, подписи, модели, FX скинов, pity (ui-loadfix, 22.11)

Studio: только «Blade Arena». Лок `ui-loadfix 20:17 мск` снят. Place не сохранял, ничего не удалял. Файлы ui-shop (`ra/eco/*`) не трогал. Общие файлы кита (`RarityCard`, `KnifeViewport`) перечитывал с диска прямо перед правкой: правки точечные, через замену строк.

## 1. Ценники крупнее (RarityCard, действует везде)
- Цена под замком: текст **16 → 25** (как цена на кнопке RA 03: прописная 14 px на кадре 1009 → 25), монета **24 → 30**, обводка 2,5.
- У закрытой карточки с ценой замок поднят (центр 0,36 → 0,20 высоты), цена стоит сразу под ним. Иначе она наезжала на нижнюю полосу и на «+ FX».

## 2. Подписи как в RA (RarityCard, действует везде: Loadout, Cases → What's inside, витрина кита)
- Маленькое слово редкости цветом редкости (`LEGENDARY`), под ним имя скина. Тип ножа («· KUNAI») больше не пишется. Проп `kind` оставлен, чтобы не ломать вызовы, но не выводится.
- Проверено в Play: `Card_Grave | LEGENDARY | fx=true`, `Card_Galaxy | LEGENDARY | fx=true | 6,000@25` и т. д.

## 3. Модели ножей в карточках крупнее
- Карточки переведены на `fit = true`: нож вписывается в кадр арта по габаритам с учётом пропорций рамки.
- `KnifeViewport` (fit): запас 1,12 → 1,08, поправка на глубину 0,15 → 0,10. Остаётся запас под покачивание ±22° (кончик ближе к камере крупнее примерно на 6 %).

## 4. VFX скинов, как в RA
- **Бейдж «+ FX»** — как у RA: тёмная полупрозрачная плашка, белые «+ FX» 15, слева внизу арта, поверх 3D-ножа (раньше был внутри арта и прятался под ножом). В Loadout ставится у скинов, у которых есть эффект KnifeFxV5 (`KnifeFxBind.variantFor`: `SKIN_FX` или атрибут на модели скина). Сейчас это Grave, Galaxy, Whirlwind, Unicorn.
- **Большое превью — настоящая модель в мире** (новый `src/client/loadout/KnifeWorldPreview.luau`), как у RA: револьвер стоит в сцене за UI.
  - Модель клонируется в `Workspace.LoadoutPreview` и каждый кадр ставится перед камерой в экранный прямоугольник превью. Камера не важна: лобби или матч.
  - Модель заполняет прямоугольник по габаритам (92 %, запас 1,1 под поворот). Наклон 20°, покачивание ±20° за 6 с.
  - **Drag to turn и F inspect сохранены**: та же таблица `drag.yaw`, прозрачная кнопка поверх.
  - Эффект: `KnifeFxBind.attach(model, нож, скин, lite = false)`, полный режим. Атрибут `FxMine` нужен, чтобы при настройке Skin effects = Mine эффект тоже был виден. При смене скина и закрытии вызывается detach.
  - Фон: размытие страницы (BlurEffect) у Loadout выключено. Лобби размывает `DepthOfField` (`RAKit_KnifeDOF`, фокус на ноже), поэтому нож и частицы резкие. Так же уже работал манекен Kill FX. Префикс `RAKit_` значит, что настройка Screen effects его не выключает.
  - Мягкий заполняющий PointLight перед ножом (1,2, радиус 10).
  - Выключатель `LobbyConfig.LoadoutWorldPreview = false` возвращает прежний ViewportFrame.
- Проверено в Play (Grave куплен и надет): в `Workspace.LoadoutPreview` есть `LoadoutKnife`, **6 из 6 эмиттеров Grave включены**, DOF создан, blur страницы 0. Ошибок от кода нет.

## 5. Гарантия (pity) Legendary+
- Логика уже была в `CaseLogic.roll` и `EconomyServer`: счётчик `cases.pity[caseId]` в профиле, сброс при выпадении редкости ≥ гарантии, на after-м открытии бросок только среди Legendary+.
- Изменён только конфиг `CasesConfig`: у всех кейсов гарантия **Legendary+**. N — предложение:

| Кейс | Шанс Legendary+ | N (гарантия на N-м) | Без гарантии N−1 промахов подряд |
|---|---|---|---|
| Rookie | 5 % | 30 | ≈ 23 % |
| Crown | 20 % | 10 | ≈ 13 % |
| Nebula | 55 % | 4 | ≈ 9 % |
| Ronin | 70 % | 3 | ≈ 9 % |

- Прежние Mythic-гарантии (Nebula 50, Ronin 25) заменены на Legendary+, как одобрил Daniil. Счётчик у профилей из Studio-тестов считал «без Mythic». В худшем случае одна гарантия придёт раньше. Игра не выпущена, миграция не нужна.
- Тесты Lune: +2 теста (Mythic тоже сбрасывает счётчик; на 20k бросков каждого кейса из конфига серия без Legendary+ ≤ N−1). **CaseLogic + ShopLogic: 20 / 20** (lune 0.8.9, в контейнере).
- Клиенту счётчик не уходит. Для надписи «Legendary гарантирован через N» нужно поле в `EconomySync` (Zap). Отдельная задача, если нужна.

## Проверка
- 2 Play-сессии: короткие, 0 ошибок от кода. В логе только прежние TexturePack, DataStore и Analytics.
- **Скринов `loadfix_*.jpg` нет.** Окно Studio сейчас не рисует кадр: `Camera.ViewportSize = 1×1`, `RenderStepped` = 0 кадров/с, `screen_capture` и `user_mouse_input` отвечают «Target is not reachable». Скорее всего, окно Studio свёрнуто. Проверял через состояние экземпляров (тексты, бейджи, эмиттеры, DOF). **Положение и размер ножа в мире глазами не проверены**, потому что без RenderStepped модель не двигается. Нужен один Play с видимым окном.
- Для агентов добавлен Studio-only хук: атрибут игрока `BA_DevLoadout` = `open|Skin`, `buy|Skin|Kunai@Grave`, `equip|Skin|Kunai@Grave`, `close`. Модули из command bar грузятся отдельной копией, поэтому управлять Loadout иначе нельзя. Вне Studio хук не подключается.

## Файлы
- новый: `src/client/loadout/KnifeWorldPreview.luau`;
- кит: `src/client/ui/ra/kit/RarityCard.luau`, `src/client/ui/ra/kit/KnifeViewport.luau`;
- лобби: `src/client/ui/ra/lobby/LoadoutPage.luau`, `src/client/ui/ra/lobby/LobbyConfig.luau`;
- контроллер: `src/client/loadout/LoadoutController.luau` (dev-хук);
- экономика: `src/shared/config/CasesConfig.luau`, `tests/CaseLogic.test.luau`.

## Вопросы Daniil
1. N для гарантии: 30 / 10 / 4 / 3. Подходит?
2. Показывать ли в Cases счётчик «Legendary+ через N»? Нужно поле в Zap.
