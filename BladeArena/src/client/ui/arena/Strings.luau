--!strict
-- Тексты экранов матча. Ключи идут через shared.loc.Localization; нет перевода — английский как в RA.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Localization = require(ReplicatedStorage.shared.loc.Localization)

local EN: { [string]: string } = {
	["arena.mode"] = "Free for all",
	["arena.eliminated"] = "ELIMINATED",
	["arena.eliminatedLine"] = "Eliminated",
	["arena.elimination"] = "Elimination",
	["arena.reloading"] = "RELOADING",
	["arena.respawn"] = "RESPAWN",
	["arena.lobby"] = "LOBBY",
	["arena.space"] = "Space",
	["arena.victory"] = "VICTORY",
	["arena.eliminations"] = "Eliminations",
	["arena.bestStreak"] = "Best Streak",
	["arena.deaths"] = "Deaths",
	["arena.streak"] = "Streak",
	["arena.player"] = "Player",
	["arena.mapVoteIn"] = "Map vote in",
	["arena.voteTitle"] = "VOTE FOR THE NEXT MAP",
	["arena.voted"] = "VOTED",
	["arena.nextMap"] = "NEXT MAP",
	["arena.close"] = "CLOSE",
	["arena.loadout"] = "LOADOUT",
	["arena.editControls"] = "EDIT CONTROLS",
	["arena.editHint"] = "Drag buttons to move · tap one to resize",
	["arena.reset"] = "RESET",
	["arena.done"] = "DONE",
	["arena.holdTab"] = "Hold Tab",
	["arena.btn.throw"] = "THROW",
	["arena.btn.aim"] = "AIM",
	["arena.btn.jump"] = "JUMP",
	["arena.btn.slide"] = "SLIDE",
	["arena.btn.reload"] = "R",
	["arena.btn.scoreboard"] = "TAB",
}

local Strings = {}

function Strings.t(key: string): string
	local value = Localization.t(key)
	if value == key then
		return EN[key] or key
	end
	return value
end

-- 1 → "1st", 2 → "2nd", 11 → "11th"
function Strings.ordinal(n: number): string
	local mod100 = n % 100
	local suffix = "th"
	if mod100 < 11 or mod100 > 13 then
		local mod10 = n % 10
		suffix = if mod10 == 1 then "st" elseif mod10 == 2 then "nd" elseif mod10 == 3 then "rd" else "th"
	end
	return `{n}{suffix}`
end

-- 297 → "04:57"
function Strings.clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%02d:%02d", s // 60, s % 60)
end

return Strings
