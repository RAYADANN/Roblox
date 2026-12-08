# coder-integration v01 (записано lead со слов агента — связь с ПК оборвалась в конце задачи)
1. origin: клиент шлёт origin = грудь (корень +1.2), dir = к точке прицела камеры (WeaponActions.aim). Swap шлёт грудь+LookVector. ShadowStep: dir единичный, защита от NaN; origin техник = грудь. Сервер не менялся.
2. UI: GameRoot — временная заглушка (Folder UiPlaceholder, подписка только на ProfileSync). ResourceChip — исправлены require, в дерево не монтируется.
3. Проверка: 2 Play, ошибок нет (кроме стартового звука 203785492 — не звук). DevBotMatch → Round, бот появляется; выстрел/удар/Swap/техника без Rejected origin/vector; атрибут Weapon ставится. Контроль: origin от камеры +30 отклоняется (origin).
Для sound: id 203785492 — не звуковой ассет. Для ui: точка входа — заглушка GameRoot, профиль — ProfileSync.
