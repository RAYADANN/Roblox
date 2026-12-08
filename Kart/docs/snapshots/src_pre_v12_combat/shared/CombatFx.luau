--!nonstrict
-- CombatFx: call an Fx function by name only if vfx has shipped it (Fx v2 is built in parallel).
-- fx("CardHit", "Harpoon", pos, victim) — never errors, never yields. Owner: coder-combat.
local Fx = require(script.Parent:WaitForChild("Fx"))

local missing: { [string]: boolean } = {}

return function(name: string, ...)
	local f = Fx[name]
	if type(f) == "function" then
		f(...)
	elseif not missing[name] then
		missing[name] = true
		print("[CombatFx] not in Fx yet:", name) -- one line per missing effect, for vfx
	end
end
