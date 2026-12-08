--!strict
-- Серверный анти-чит скорости (мягкий). Владелец: coder-systems.
-- Лимиты выводятся из MovementConfig (слайд, стена, прыжок, подъём) и умножаются на запас:
-- тюнинг паркура coder-feel не даёт ложных срабатываний, пока не превышает эти формулы.
-- Модель — «бюджет пути» (leaky bucket): бюджет копится со скоростью лимита и ограничен окном Burst,
-- поэтому рваная репликация физики (пачки пакетов, лаг) не считается нарушением.

local MovementConfig = require(script.Parent.MovementConfig)

local AntiCheatConfig = {}

AntiCheatConfig.Enabled = true
AntiCheatConfig.SampleInterval = 0.1 -- с между замерами позиции персонажа
AntiCheatConfig.Tolerance = 1.3 -- × к теоретическому максимуму (запас под физику и сеть)
AntiCheatConfig.BurstWindow = 1.0 -- с: сколько «накопленного» пути можно пройти рывком
AntiCheatConfig.GraceAfterTeleport = 1.0 -- с после спавна/телепорта сервером — не проверяем
AntiCheatConfig.LogInterval = 2 -- с: не чаще одного предупреждения на игрока

-- Горизонталь: потолок слайда + прыжок из слайда (или потолок бхопа), сложенные с отталкиванием от стены (векторно).
local slideTop = math.max(MovementConfig.Slide.MaxSpeed + MovementConfig.Slide.JumpBoost, MovementConfig.BHop.MaxSpeed)
AntiCheatConfig.HorizontalMax = math.sqrt(slideTop * slideTop + MovementConfig.WallRun.JumpOut ^ 2)

-- Вертикаль вверх: скорость прыжка считается от workspace.Gravity на сервере (SpeedGuard),
-- бюджет подъёма за окно — самый высокий подъём + прыжок с него + прыжок от стены.
AntiCheatConfig.UpBurst = MovementConfig.Climb.TaggedMaxHeight + MovementConfig.JumpHeight * 2
AntiCheatConfig.WallJumpUp = MovementConfig.WallRun.JumpUp

return AntiCheatConfig
