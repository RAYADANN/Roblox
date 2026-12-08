--!strict
-- Моки для сторис: правьте числа здесь, чтобы посмотреть разные состояния без Play.

local Types = require(script.Parent.Parent.types)

local Mocks = {}

function Mocks.profile(): Types.Profile
	return {
		gems = 1840,
		level = 7,
		xp = 230,
		xpToNext = 400,
		vip = false,
		ownedTechniques = { ShadowStep = true, WindLeap = true },
		ownedSkins = { BladeBase = true, GunBase = true, SeriesA_Blade = true, SeriesB_Gun = true },
		equipped = { Technique = "ShadowStep", BladeSkin = "SeriesA_Blade", GunSkin = "GunBase" },
	}
end

function Mocks.match(state: string?, extra: { [string]: any }?): Types.MatchView
	local m: any = {
		state = state or "Round",
		mode = "1v1",
		team = "A",
		scoreA = 3,
		scoreB = 2,
		round = 6,
		aliveA = 1,
		aliveB = 1,
		endsAt = workspace:GetServerTimeNow() + 42,
		result = nil,
	}
	for k, v in extra or {} do
		m[k] = v
	end
	return m
end

function Mocks.combat(extra: { [string]: any }?): Types.CombatView
	local c: any = {
		alive = true,
		weapon = "Gun",
		gunCd = 0.4,
		bladeAway = 0,
		charge = nil,
		techId = "ShadowStep",
		techCd = 0.55,
		techLeft = 3.3,
	}
	for k, v in extra or {} do
		c[k] = v
	end
	return c
end

function Mocks.feed(): { Types.FeedEntry }
	return {
		{ id = 1, killer = "Daniil", victim = "Bot_Kaito", cause = "Slash", killerAlly = true, victimAlly = false, mine = true },
		{ id = 2, killer = "Bot_Kaito", victim = "Daniil", cause = "Shot", killerAlly = false, victimAlly = true, mine = true },
		{ id = 3, killer = "Daniil", victim = "Bot_Kaito", cause = "Ricochet", killerAlly = true, victimAlly = false, mine = true },
	}
end

function Mocks.reward(): Types.Reward
	return { gems = 64, xp = 135, won = true, mvp = true, kills = 7, levelUp = 1, vsBot = false }
end

return Mocks
