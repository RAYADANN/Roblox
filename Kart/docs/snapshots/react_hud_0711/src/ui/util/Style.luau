--!strict
-- Style (ui-react 07.11): small shared constants of the React UI that are not colours (colours = Shared.UiTheme):
-- font, rarity order / colours (= Hud/Theme, one palette for the whole game), Mythic rainbow, button looks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local HudTheme = require(script.Parent.Parent.Parent:WaitForChild("Hud"):WaitForChild("Theme"))

local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local Style = {}

Style.Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
Style.Ink = UiTheme.Text.Stroke

-- rarity: order low → high, colour, display name (Hud/Theme.Rarity — the HUD card slot uses the same)
Style.RarityOrder = HudTheme.RarityOrder
Style.RarityRank = {} :: { [string]: number }
for i, r in HudTheme.RarityOrder do
	Style.RarityRank[r] = i
end
function Style.RarityColor(r: string): Color3
	local t = HudTheme.Rarity[r]
	return t and t.Color or HudTheme.Rarity.Common.Color
end
function Style.RarityName(r: string): string
	local t = HudTheme.Rarity[r]
	return t and t.Name or r
end
-- card / panel fill of a rarity: lighter → colour → darker (top → bottom), dark rim of the same hue
function Style.RarityFill(r: string): { Color3 }
	local c = Style.RarityColor(r)
	return { c:Lerp(WHITE, 0.5), c, c:Lerp(BLACK, 0.32) }
end
function Style.RarityEdge(r: string): Color3
	return Style.RarityColor(r):Lerp(BLACK, 0.55)
end
Style.Rainbow = UiTheme.Seq({ rgb(255, 80, 60), rgb(255, 200, 60), rgb(130, 226, 86), rgb(90, 160, 255), rgb(205, 90, 255), rgb(255, 80, 60) })

-- button looks (fill top → bottom, dark rim, text outline, default label)
Style.Button = {
	buy = { fill = UiTheme.Button.Buy.Fill, edge = UiTheme.Button.Buy.Edge, ts = UiTheme.Button.Buy.TextStroke, text = "BUY" },
	equip = { fill = UiTheme.Button.Buy.Fill, edge = UiTheme.Button.Buy.Edge, ts = UiTheme.Button.Buy.TextStroke, text = "EQUIP" },
	equipped = { fill = { rgb(150, 165, 215), rgb(95, 108, 170) }, edge = rgb(35, 40, 85), ts = rgb(35, 40, 85), text = "EQUIPPED" },
	locked = { fill = { rgb(120, 122, 140), rgb(75, 77, 95) }, edge = rgb(30, 30, 45), ts = rgb(30, 30, 45), text = "LOCKED" },
	shop = { fill = UiTheme.Section.Orange.Card, edge = rgb(110, 45, 15), ts = rgb(110, 45, 15), text = "GET IN SHOP" },
	close = { fill = UiTheme.Button.Close.Fill, edge = UiTheme.Button.Close.Edge, ts = UiTheme.Button.Close.TextStroke, text = "X" },
	gift = { fill = UiTheme.Button.Gift.Fill, edge = UiTheme.Button.Gift.Edge, ts = UiTheme.Button.Gift.Edge, text = "GIFT" },
}
-- the green EQUIPPED tag / glow
Style.Equipped = { fill = { rgb(140, 240, 90), rgb(60, 180, 60) }, edge = rgb(25, 70, 25), glow = rgb(150, 255, 110) }

Style.Lock = "rbxassetid://91544679228500" -- Daniil's lock icon (AnimeTycoon index.lock)

function Style.Spaced(id: string): string
	return (id:gsub("(%u)(%u%l)", "%1 %2"):gsub("(%l)(%u)", "%1 %2"))
end

return Style
