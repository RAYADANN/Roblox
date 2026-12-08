--!strict
-- Theme (Steal a Door ui v1, 17.11): ONE source of the UI look. Style = Be a Lucky Block [Утверждено Daniil]:
-- warm brown/orange panels, thick dark outlines, big FredokaOne text, juicy green price buttons, coloured pill tabs;
-- + rainbow rarity tag (Grow a Garden 2) and the «before → after» popup (+1 Spider Arm). Colours picked from
-- docs/references/ui/LuckyBlock_*.png. Pure data + tiny helpers; no screen knows its own colours.
-- Design space: 1280 × 720 (util/Layout turns it into screen px with one UIScale per cluster / window).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RarityConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RarityConfig"))

local rgb = Color3.fromRGB
local T = {}

-- fonts: accent (titles, numbers, buttons) + readable body; both built-in (no uploads)
T.Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
T.FontBody = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

-- text scale (design px @ 720p) — only these sizes
T.Size = { Hero = 64, Title = 40, Big = 30, Body = 22, Small = 17 }
-- spacing grid (×8)
T.Gap = { S = 8, M = 16, L = 24, XL = 32 }
T.Radius = { S = 8, M = 12, L = 18 }
T.Stroke = { Text = 3, Thin = 2.5, Panel = 4, Thick = 5 }

T.Color = {
	White = rgb(255, 255, 255),
	Ink = rgb(40, 20, 8), -- text outline / panel edges (dark brown, never pure black)
	InkSoft = rgb(70, 38, 16),
	Dim = rgb(24, 14, 8), -- screen dim behind windows
	-- panels (Lucky Block shop): orange header, brown body, orange cards
	HeaderTop = rgb(255, 214, 72),
	HeaderBot = rgb(255, 150, 28),
	BodyTop = rgb(132, 78, 36),
	BodyBot = rgb(98, 54, 24),
	BodyEdge = rgb(58, 30, 10),
	Inset = rgb(78, 42, 18), -- darker well inside the body (lists)
	CardTop = rgb(255, 186, 64),
	CardBot = rgb(236, 126, 34),
	CardEdge = rgb(120, 58, 14),
	CardTitleBar = rgb(110, 60, 26),
	Muted = rgb(255, 226, 180), -- secondary text on brown
	Cash = rgb(120, 236, 70), -- money green ($ and /s)
	CashStroke = rgb(22, 70, 14),
	SpeedBlue = rgb(90, 200, 255),
	Gold = rgb(255, 214, 60),
	Red = rgb(255, 72, 72),
	RedDeep = rgb(150, 20, 24),
	Safe = rgb(110, 255, 140),
	Limited = rgb(255, 64, 64), -- «Limited Time Only!»
}

-- juicy buttons: fill top → bottom, edge (outline + bottom thickness), text stroke
export type ButtonStyle = { Top: Color3, Bot: Color3, Edge: Color3, Light: Color3 }
T.Button = {
	Green = { Top = rgb(150, 240, 60), Bot = rgb(76, 190, 24), Edge = rgb(28, 84, 12), Light = rgb(205, 255, 150) },
	Blue = { Top = rgb(110, 214, 255), Bot = rgb(30, 140, 230), Edge = rgb(10, 52, 110), Light = rgb(190, 238, 255) },
	Red = { Top = rgb(255, 110, 100), Bot = rgb(214, 40, 48), Edge = rgb(100, 12, 20), Light = rgb(255, 180, 170) },
	Purple = { Top = rgb(206, 140, 255), Bot = rgb(134, 66, 232), Edge = rgb(56, 20, 112), Light = rgb(232, 200, 255) },
	Orange = { Top = rgb(255, 200, 70), Bot = rgb(240, 128, 26), Edge = rgb(116, 52, 8), Light = rgb(255, 232, 160) },
	Pink = { Top = rgb(255, 120, 186), Bot = rgb(230, 46, 126), Edge = rgb(110, 14, 60), Light = rgb(255, 190, 222) },
	Cyan = { Top = rgb(110, 240, 255), Bot = rgb(30, 186, 230), Edge = rgb(10, 80, 110), Light = rgb(190, 250, 255) },
	Gray = { Top = rgb(170, 160, 150), Bot = rgb(120, 110, 100), Edge = rgb(60, 52, 46), Light = rgb(210, 204, 198) },
} :: { [string]: ButtonStyle }

-- pill tabs of the shop (Featured pink / Gamepasses cyan / Codes green)
T.TabColors = { "Pink", "Cyan", "Green", "Orange", "Purple" }

-- rarity: colour from RarityConfig (one source with vfx); rainbow tag for the top tiers (Grow a Garden 2)
T.RainbowTiers = { Godly = true, Secret = true } :: { [string]: boolean }
T.Rainbow = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 70, 70)),
	ColorSequenceKeypoint.new(0.17, rgb(255, 170, 40)),
	ColorSequenceKeypoint.new(0.34, rgb(255, 240, 60)),
	ColorSequenceKeypoint.new(0.5, rgb(80, 230, 90)),
	ColorSequenceKeypoint.new(0.67, rgb(60, 190, 255)),
	ColorSequenceKeypoint.new(0.84, rgb(170, 90, 255)),
	ColorSequenceKeypoint.new(1, rgb(255, 70, 70)),
})

function T.RarityColor(id: string?): Color3
	local r = id and RarityConfig.ById[id]
	if not r then
		return rgb(200, 200, 200)
	end
	if id == "Secret" then
		return rgb(60, 60, 80) -- RarityConfig black is unreadable as text: the rainbow gradient carries it
	end
	return r.Color
end

function T.IsRainbow(id: string?): boolean
	return id ~= nil and T.RainbowTiers[id] == true
end

T.Mutation = {
	Gold = { Color = rgb(255, 205, 40), Rainbow = false },
	Rainbow = { Color = rgb(255, 255, 255), Rainbow = true },
	Crystal = { Color = rgb(150, 236, 255), Rainbow = false },
} :: { [string]: { Color: Color3, Rainbow: boolean } }

-- motion (studio-ui §4): open 0.26 s ease-out back from 0.85, close 0.14 s ease-in, press 0.93
T.Motion = {
	OpenTime = 0.28,
	OpenFrom = 0.85,
	CloseTime = 0.14,
	DimTime = 0.2,
	PressScale = 0.93,
	HoverScale = 1.05,
	Stagger = 0.04,
	ToastTime = 3.2,
}

-- helpers ------------------------------------------------------------------------------------------------------
function T.Seq(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new(a, b)
end

function T.Darken(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end

function T.Lighten(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end

return T
