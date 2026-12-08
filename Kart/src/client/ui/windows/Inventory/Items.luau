--!nonstrict
-- Items (ui-react 07.11): inventory items of one tab from PlayerData + configs (KartConfig.Cars[*].Rarity, CardConfig
-- via Hud/Theme.Card, KillFxConfig). Sort: everything owned first, then everything not owned.
-- Inside each group, rarer first (Mythic → Legendary → Epic → Rare → Common), then by name.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local KartConfig = require(Shared:WaitForChild("KartConfig"))
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))
local HudTheme = require(script.Parent.Parent.Parent.Parent:WaitForChild("Hud"):WaitForChild("Theme"))
local Style = require(script.Parent.Parent.Parent.util.Style)

local Items = {}

Items.Tabs = {
	{ id = "Karts", label = "Karts", kind = "Kart" },
	{ id = "Skills", label = "Skills", kind = "Skill" },
	{ id = "KillFx", label = "Kill Effects", kind = "KillFx" },
}
Items.DeckSize = 4

local function has(list, id)
	return list ~= nil and table.find(list, id) ~= nil
end

function Items.equippedKart(d): string
	return (d.equippedKart and d.equippedKart ~= "") and d.equippedKart or KartConfig.DefaultCar
end

function Items.sort(list)
	table.sort(list, function(a, b)
		if a.owned ~= b.owned then
			return a.owned
		end
		local ra, rb = Style.RarityRank[a.rarity] or 0, Style.RarityRank[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.name < b.name
	end)
	return list
end

-- one item: { kind, id, name, rarity, sub, desc, owned, equipped, slot? }
function Items.skill(id: string, d)
	local info = HudTheme.Card(id) or { Name = id, Rarity = "Common", Description = "" }
	local slot = table.find(d.deck, id)
	return {
		kind = "Skill", id = id, name = info.Name, rarity = info.Rarity, sub = "Skill card", desc = info.Description,
		owned = has(d.ownedCards, id) or has(CardConfig.DefaultDeck, id), equipped = slot ~= nil, slot = slot,
	}
end

function Items.list(tab: string, d)
	local out = {}
	if tab == "Karts" then
		local eq = Items.equippedKart(d)
		for _, id in KartConfig.CarOrder do
			local car = KartConfig.Cars[id]
			local perk = KartConfig.PerksEnabled and HudTheme.PerkText[car.Perk or ""] or nil
			table.insert(out, {
				kind = "Kart", id = id, name = Style.Spaced(id), rarity = car.Rarity or "Common",
				sub = (HudTheme.ClassName[car.Class] or car.Class or "") .. " kart",
				desc = perk or "Every kart drives the same - pick the one you like the most",
				owned = id == KartConfig.DefaultCar or has(d.ownedKarts, id), equipped = id == eq,
			})
		end
	elseif tab == "Skills" then
		for _, id in CardConfig.Order do
			table.insert(out, Items.skill(id, d))
		end
	else
		local eq = (d.equippedKillFx and d.equippedKillFx ~= "") and d.equippedKillFx or KillFxConfig.Default
		for _, fx in KillFxConfig.List do
			table.insert(out, {
				kind = "KillFx", id = fx.id, name = fx.name, rarity = fx.rarity, sub = "Kill effect", desc = fx.desc,
				owned = fx.id == KillFxConfig.Default or has(d.ownedKillFx, fx.id), equipped = eq == fx.id,
			})
		end
	end
	return Items.sort(out)
end

-- the item the preview shows when a tab opens: the equipped one (Skills: deck slot 1)
function Items.defaultId(tab: string, d): string?
	if tab == "Karts" then
		return Items.equippedKart(d)
	elseif tab == "Skills" then
		return d.deck[1]
	end
	return (d.equippedKillFx and d.equippedKillFx ~= "") and d.equippedKillFx or KillFxConfig.Default
end

function Items.find(list, id: string?)
	for _, it in list do
		if it.id == id then
			return it
		end
	end
	return list[1]
end

return Items
