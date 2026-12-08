--!nonstrict
-- CombatClient: boots the HUD and ItemClient (coder-combat).
-- coder-kart's test pad has no rounds and no combat Remotes: do not start (was an infinite yield on UseItem)
if workspace:GetAttribute("KartTestSpawn") == true then
	return
end
local Hud = require(script.Parent:WaitForChild("Hud"))
local ItemClient = require(script.Parent:WaitForChild("ItemClient"))
Hud.Start()
ItemClient.Start(Hud)
