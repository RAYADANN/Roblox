# Anim pack v1 — пак анимаций тела 3-го лица (27.11)

## Где переключать
`src/shared/config/BotConfig.luau` → `BotConfig.AnimPack = "Ninja"` (варианты: `"Ninja"` | `"Standard"` | `"Rthro"` | `"Stylish"`).
Одно значение меняет и ботов, и игроков (как их видят другие). Неизвестное имя → Standard.
Таблица id — `BotConfig.AnimPacks` (Idle, Idle2, Walk, Run, Jump, Fall, Climb); `BotConfig.Animations` = текущий набор.

## Что сделано
- **Боты:** `BotAnimator` (сервер) берёт `BotConfig.Animations` — как раньше, теперь из выбранного пака.
- **Игроки:** новый `src/server/match/CharacterAnimPack.luau` — на CharacterAdded (и повтор через 0,5 с, после загрузки внешности) подменяет AnimationId в стандартном скрипте `Animate` (idle×2, walk, run, jump, fall, climb). Сервер → реплицируется в Animate → треки игрока видят все. Свой пак анимаций аватара игрока перекрывается — все бойцы одинаковые. Подключён одной строкой в `src/server/init.server.luau` (после MoveStateServer.start()).
- **Слой ножей / слайд / бросок:** ThirdPersonAnims → BodyAnimator процедурный: в PreSimulation берёт позу Animator-а как основу и накладывает свои клипы (руки — замена с весом). От приоритетов AnimationTrack не зависит, работает поверх любого пака. Не трогал.
- Хитбокс, ThirdPersonAnims, HeldKnives, файлы UI-агента и художника — не трогал. VictoryStage (свои анимации подиума) — не трогал.

## Проверка (Play)
- Все 28 id 4 паков грузятся (LoadAnimation, Length > 0) — ни одного битого.
- 8 ботов: играет Ninja Run `10921157929` @ Movement / Idle `10921155160`; у ботов 16 ножей в руках (HeldKnives работает).
- Игрок: Animate.run = Ninja, свой трек idle = `10921155160`.
- Новых ошибок в консоли нет (TexturePack «Asset 3» и `203785492` — старые, не от этой задачи).
- Не смотрел глазами связку «Ninja + ножи наготове» в бою — это проверит Daniil.

## Откат
- На стандарт: `BotConfig.AnimPack = "Standard"`. Rthro: `"Rthro"`.
- Полный откат кода: копии в `tools/anim_ninja/_old_*` (BotConfig, BotAnimator, init.server); `CharacterAnimPack.luau` — новый файл.

Place НЕ сохранён.
