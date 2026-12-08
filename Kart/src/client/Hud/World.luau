--!nonstrict
-- World (client, ui 05.11): where the combat HUD reads the match from. Game = workspace attributes, workspace.Karts
-- and the LocalPlayer (exactly what the HUD modules read before). Hoarcekat stories (ReplicatedStorage.UI.stories
-- .CombatHud*) call World.Use(mock) to drive the same HUD from MockData without a match; World.Use(nil) = game again.
-- mock = { attrs = { MatchPhase, MatchEndsAt, BossKart, … }, karts = { Model with kart attributes }, me = kart name,
--          player = { InLobby, Deck, … } }
local Players = game:GetService("Players")

local World = {}
local mock = nil

function World.Use(m)
	mock = m
end

function World.IsMock(): boolean
	return mock ~= nil
end

function World.Attr(name: string): any
	if mock then
		return mock.attrs and mock.attrs[name]
	end
	return workspace:GetAttribute(name)
end

function World.PlayerAttr(name: string): any
	if mock then
		return mock.player and mock.player[name]
	end
	local p = Players.LocalPlayer
	return p and p:GetAttribute(name)
end

function World.Karts(): { Instance }
	if mock then
		return table.clone(mock.karts or {})
	end
	local f = workspace:FindFirstChild("Karts")
	local list = {}
	if f then
		for _, k in f:GetChildren() do
			if k:IsA("Model") then
				table.insert(list, k)
			end
		end
	end
	return list
end

function World.Kart(name: string?): Instance?
	if not name then
		return nil
	end
	if mock then
		for _, k in mock.karts or {} do
			if k.Name == name then
				return k
			end
		end
		return nil
	end
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(name)
end

function World.MeName(): string?
	if mock then
		return mock.me
	end
	local p = Players.LocalPlayer
	return p and tostring(p.UserId)
end

function World.MyKart(): Instance?
	return World.Kart(World.MeName())
end

return World
