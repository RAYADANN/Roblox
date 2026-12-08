--!strict
-- Тексты Loadout (ключи через shared.loc.Localization, нет перевода — английский как в RA).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Localization = require(ReplicatedStorage.shared.loc.Localization)

local EN: { [string]: string } = {
	["loadout.title"] = "Loadout",
	["loadout.subtitle"] = "Your knife, your skin and your kill effect",
	["loadout.preview"] = "PREVIEW",
	["loadout.tab.Knife"] = "KNIVES",
	["loadout.tab.Skin"] = "SKINS",
	["loadout.tab.KillFx"] = "KILL FX",
	["loadout.head.Knife"] = "Knives",
	["loadout.head.Skin"] = "Skins",
	["loadout.head.KillFx"] = "Kill Effects",
	["loadout.owned"] = "owned",
	["loadout.filter.All"] = "All",
	["loadout.filter.Knife"] = "Knife",
	["loadout.filter.Skin"] = "Skin",
	["loadout.filter.Event"] = "Event",
	["loadout.unobtainable"] = "UNOBTAINABLE",
	["loadout.openCases"] = "OPEN CASES",
	["loadout.enter"] = "ENTER",
	["loadout.equipped"] = "EQUIPPED",
	["loadout.equip"] = "EQUIP",
	["loadout.replay"] = "REPLAY",
	["loadout.rarity.Common"] = "COMMON",
	["loadout.rarity.Rare"] = "RARE",
	["loadout.rarity.Epic"] = "EPIC",
	["loadout.rarity.Legendary"] = "LEGENDARY",
	["loadout.rarity.Mythic"] = "MYTHIC",
	["loadout.dock.Leave"] = "Leave",
	["loadout.dock.Loadout"] = "Loadout",
	["loadout.dock.Cases"] = "Cases",
	["loadout.dock.Tasks"] = "Tasks",
	["loadout.dock.Pass"] = "Pass",
	["loadout.dock.Ranked"] = "Ranked",
	["loadout.dock.Shop"] = "Shop",
	-- ui-snowstyle 20.11
	["loadout.status.owned"] = "OWNED",
	["loadout.status.case"] = "CASE",
	["loadout.status.event"] = "EVENT",
}

local Strings = {}

function Strings.t(key: string): string
	local ok, value = pcall(function()
		return (Localization :: any).t(key)
	end)
	if ok and type(value) == "string" and value ~= key and value ~= "" then
		return value
	end
	return EN[key] or key
end

-- 12000 → «12,000» (как в RA).
function Strings.num(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

return Strings
