--!strict
-- ВРЕМЕННО для Ride (src/client/Ride/init.luau читает Shared.BoardConfig) — удалит coder-ride после переезда на SkiConfig.
-- Каталог лыж: SkiConfig.luau (SKI каркас 15.11, coder-systems).
return require(script.Parent.SkiConfig)
