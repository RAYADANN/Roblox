--!nonstrict
-- TrickLook (Snowboard ui v2, 10.11): shared constants of the trick HUD (combo meter, trick callouts, JUMP charge).
-- Numbers come from shared/TrickConfig when coder-ride has it (pcall, optional fields), else the GDD §3-bis defaults.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = script.Parent.Parent
local Theme = require(ui.Theme)

local H = Theme.Hud
local rgb = Color3.fromRGB

local cfg = nil
do
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local m = shared and shared:FindFirstChild("TrickConfig")
	if m then
		local ok, res = pcall(require, m)
		if ok and type(res) == "table" then
			cfg = res
		end
	end
end
local function num(keys, default)
	if cfg then
		for _, k in keys do
			local v = cfg[k]
			if type(v) == "number" then
				return v
			end
			local c = cfg.Combo
			if type(c) == "table" and type(c[k]) == "number" then
				return c[k]
			end
		end
	end
	return default
end

local L = {}
L.Window = num({ "ComboWindow", "Window" }, 2.5) -- s: a combo lives this long after landing
L.MaxMult = num({ "MaxMultiplier", "MaxMult" }, 10)
L.Charge = num({ "OllieChargeTime", "JumpChargeTime", "ChargeTime" }, 0.6) -- s to a full ollie charge

L.Fire = { fill = { rgb(255, 226, 150), rgb(255, 150, 60), rgb(225, 80, 30) }, edge = rgb(100, 38, 10) }
L.Purple = { fill = H.Tile.Daily.fill, edge = H.Tile.Daily.edge }

-- multiplier badge look: ×1–3 ice, ×4–6 gold, ×7–9 fire, ×10 red MAX
function L.MultLook(m: number)
	if m >= L.MaxMult then
		return H.Red
	elseif m >= 7 then
		return L.Fire
	elseif m >= 4 then
		return H.Gold
	end
	return H.Ice
end

-- bonus / grind chips (Ride.Trick kind "Bonus" | "Grind"): look by name
local BONUS = {
	{ match = "NEAR", look = L.Fire },
	{ match = "SPEED", look = H.Ice },
	{ match = "AIR", look = L.Purple },
	{ match = "CARVE", look = H.Green },
	{ match = "GRIND", look = H.Gold },
	{ match = "SLIDE", look = H.Gold },
}
function L.BonusLook(name: string)
	local up = string.upper(name or "")
	for _, b in BONUS do
		if string.find(up, b.match, 1, true) then
			return b.look
		end
	end
	return H.Gold
end

return L
