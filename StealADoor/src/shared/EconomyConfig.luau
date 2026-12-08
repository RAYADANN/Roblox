--!strict
-- EconomyConfig (coder-systems): деньги, доход, офлайн, сохранения. Все числа — [Решение coder, тюнит Daniil].
-- Цены дверей живут в DoorConfig (coder-core); предложение по ним — docs/reports/coder-systems_v1.md.
local EconomyConfig = {}

-- Стартовые деньги = цена одной Common-двери: первая дверь сразу (онбординг), вторая — через ~1 мин дохода.
EconomyConfig.StartCash = 100
EconomyConfig.IncomeTick = 1 -- с, пассивный доход с питомцев на базе
-- Офлайн-доход (GDD §7): доля обычного дохода и потолок времени.
EconomyConfig.OfflineRate = 0.5
EconomyConfig.OfflineCapHours = 8
EconomyConfig.OfflineMinSeconds = 60 -- меньше — не начисляем и не показываем

EconomyConfig.MaxCash = 1e15 -- потолок (f64 в net.zap, но держим разумно)
EconomyConfig.PurchaseCacheSize = 50 -- последних PurchaseId в профиле (идемпотентность ProcessReceipt)
EconomyConfig.SaveTries = 3 -- ожидание сохранения покупки (как в Snowboard)
EconomyConfig.SaveWait = 6

-- Анти-спам C→S: минимальный интервал между одинаковыми запросами игрока, с.
EconomyConfig.RequestInterval = 0.25

return EconomyConfig
