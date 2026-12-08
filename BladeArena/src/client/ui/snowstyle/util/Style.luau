--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/util/Style.luau, unchanged.
-- Style (Snowboard ui 09.11, = Kart ui/util/Style): font, rarity order / colours (ui/Theme.Rarity — one palette for the
-- whole game, = boards_sheet), button looks.
local ui = script.Parent.Parent
local UiTheme = require(ui.Theme)

local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local Style = {}

Style.Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
Style.Ink = UiTheme.Text.Stroke

Style.RarityOrder = UiTheme.RarityOrder
Style.RarityRank = {} :: { [string]: number }
for i, r in UiTheme.RarityOrder do
	Style.RarityRank[r] = i
end
function Style.RarityColor(r: string): Color3
	local t = UiTheme.Rarity[r]
	return t and t.Color or UiTheme.Rarity.Common.Color
end
function Style.RarityName(r: string): string
	local t = UiTheme.Rarity[r]
	return t and t.Name or r
end
function Style.RarityFill(r: string): { Color3 }
	if r == "Secret" then -- v7: dark violet → black (the rim / text carry the rainbow)
		return { rgb(92, 64, 140), rgb(40, 26, 62), rgb(10, 6, 18) }
	end
	local c = Style.RarityColor(r)
	return { c:Lerp(WHITE, 0.5), c, c:Lerp(BLACK, 0.32) }
end
function Style.RarityEdge(r: string): Color3
	if r == "Secret" then
		return rgb(6, 4, 12)
	end
	return Style.RarityColor(r):Lerp(BLACK, 0.55)
end
-- v6: Mythic is #FF3B5C (not a rainbow any more): the turning rim / plate sweep runs red -> hot pink -> white glint -> red
Style.MythicSweep = UiTheme.Seq({ rgb(255, 59, 92), rgb(255, 59, 92), rgb(255, 150, 170), rgb(255, 236, 240), rgb(255, 150, 170), rgb(255, 59, 92) })
-- v7: Secret (black-rainbow shimmer) — see Theme.SecretSweep / SecretText
Style.SecretSweep = UiTheme.SecretSweep
Style.SecretText = UiTheme.SecretText
function Style.IsShimmer(r: string?): boolean
	return r == "Mythic" or r == "Secret"
end
Style.Rainbow = UiTheme.Seq({ rgb(255, 80, 60), rgb(255, 200, 60), rgb(130, 226, 86), rgb(90, 160, 255), rgb(205, 90, 255), rgb(255, 80, 60) })

Style.Button = {
	buy = { fill = UiTheme.Button.Buy.Fill, edge = UiTheme.Button.Buy.Edge, ts = UiTheme.Button.Buy.TextStroke, text = "BUY" },
	equip = { fill = UiTheme.Button.Buy.Fill, edge = UiTheme.Button.Buy.Edge, ts = UiTheme.Button.Buy.TextStroke, text = "EQUIP" },
	equipped = { fill = { rgb(150, 165, 215), rgb(95, 108, 170) }, edge = rgb(35, 40, 85), ts = rgb(35, 40, 85), text = "EQUIPPED" },
	locked = { fill = { rgb(120, 122, 140), rgb(75, 77, 95) }, edge = rgb(30, 30, 45), ts = rgb(30, 30, 45), text = "LOCKED" },
	shop = { fill = UiTheme.Section.Orange.Card, edge = rgb(110, 45, 15), ts = rgb(110, 45, 15), text = "GET IN SHOP" },
	close = { fill = UiTheme.Button.Close.Fill, edge = UiTheme.Button.Close.Edge, ts = UiTheme.Button.Close.TextStroke, text = "X" },
	gift = { fill = UiTheme.Button.Gift.Fill, edge = UiTheme.Button.Gift.Edge, ts = UiTheme.Button.Gift.Edge, text = "GIFT" },
	blue = { fill = { rgb(130, 210, 255), rgb(50, 150, 245), rgb(25, 95, 210) }, edge = rgb(10, 40, 100), ts = rgb(10, 40, 100), text = "" },
	gold = { fill = { rgb(255, 242, 150), rgb(255, 205, 60), rgb(238, 140, 28) }, edge = rgb(110, 55, 10), ts = rgb(110, 55, 10), text = "" },
}
Style.Equipped = { fill = { rgb(140, 240, 90), rgb(60, 180, 60) }, edge = rgb(25, 70, 25), glow = rgb(150, 255, 110) }

Style.Lock = UiTheme.Img.Lock

function Style.Spaced(id: string): string
	return (id:gsub("(%u)(%u%l)", "%1 %2"):gsub("(%l)(%u)", "%1 %2"))
end

function Style.Commas(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- "1:05.3" / "42.7"
function Style.Time(t: number): string
	t = math.max(0, t)
	local m = math.floor(t / 60)
	local s = t - m * 60
	if m > 0 then
		return ("%d:%04.1f"):format(m, s)
	end
	return ("%.1f"):format(s)
end

local TextService = game:GetService("TextService")
local widthCache: { [string]: number } = {}
function Style.TextWidth(text: string, size: number): number
	local k = size .. "|" .. text
	local w = widthCache[k]
	if not w then
		local ok, v = pcall(function()
			return TextService:GetTextSize(text, size, Enum.Font.FredokaOne, Vector2.new(10000, 1000)).X
		end)
		w = if ok then v else #text * size * 0.55
		widthCache[k] = w
	end
	return w :: number
end

return table.freeze(Style)
