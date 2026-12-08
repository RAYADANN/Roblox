# coder-systems v1.4 — без VIP-двери, 3 эксклюзива (GDD §18)
17.11.2026 · coder-systems. luau-lsp strict — 0 ошибок; Play не запускался; только моя зона.
- Промпт «Get VIP» на VipDoor удалён. VIP-пропуск остался: +10 с защиты, атрибут игрока `Vip`. Других бонусов у VIP в коде нет.
- Третий эксклюзив: **CrystalUnicorn** («Crystal Unicorn», Legendary, $150/с, товар `Pet.CrystalUnicorn`, Id 0 = заглушка, ориентир 249 R$). Порядок на витрине: Pedestal1 = CrystalUnicorn, Pedestal2 = NeonUnicorn, Pedestal3 = CrownDragon. Промпт «Buy» стоит на каждом пьедестале.
- Модель `Assets.Pets.<Id>` ставит клиент на `Pedestal<N>.PetPoint` (Part или Attachment), под ним появляется `ShowcasePet`. Нет модели или точки — ничего не ставится.
- **Для coder-core:** в `src/server/Doors/Conveyor.luau:97` осталось поле `vip = false` (ConveyorDoor.vip в net.zap). Сейчас это безвредно. Убирать ли поле `vip` из net.zap — решает lead; если да, coder-core уберёт строку у себя, я перегенерирую сеть.
