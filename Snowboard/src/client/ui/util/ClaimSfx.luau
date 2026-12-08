--!strict
-- ClaimSfx (fix-1119 19.11, Daniil: «звук награды с задержкой после CLAIM»): the RewardClaim «ding» right on the press
-- of an active CLAIM (the client already knows the reward is ready), not after the server reply. Audio/Sfx.Claim marks
-- the kind, so its ShopReply / PlaytimeChanged fallback does not play it a second time.
--   ClaimSfx.play(kind)  kind = "ClaimDaily" | "Group" | "Playtime"
local ClaimSfx = {}

local mod: any = false -- false = not looked up yet, nil = missing
local function sfx(): any
	if mod == false then
		mod = nil
		local client = script:FindFirstAncestor("Client")
		local au = client and client:FindFirstChild("Audio")
		local sf = au and au:FindFirstChild("Sfx")
		if sf and sf:IsA("ModuleScript") then
			local ok, m = pcall(require, sf)
			mod = if ok then m else nil
		end
	end
	return mod
end

function ClaimSfx.play(kind: string)
	local m = sfx()
	if m and m.Claim then
		pcall(m.Claim, kind)
	end
end

return ClaimSfx
