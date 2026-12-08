--!nonstrict
-- CombatClient: boots the HUD and ItemClient (coder-combat).
-- coder-kart's test pad has no rounds (no Hit / RoundState / ItemRoll events): do not start the combat HUD
if workspace:GetAttribute("KartTestSpawn") == true then
	return
end
local Hud = require(script.Parent:WaitForChild("Hud"))
local ItemClient = require(script.Parent:WaitForChild("ItemClient"))
Hud.Start()
ItemClient.Start(Hud)
