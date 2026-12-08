--!strict
-- Battle Pass на клиенте (UI v4 этап 7): состояние PassClient для окна Pass и бейджа дока.

local pass = script.Parent:WaitForChild("pass")
require(pass:WaitForChild("PassClient")).start()
