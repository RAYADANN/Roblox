--!strict
-- HudStyle (ui-hud 07.11): colours of the lobby / match HUD / death screen in the shop style (Shared.UiTheme): light
-- top → colour → dark bottom gradients, dark rims of the same hue, white FredokaOne text with a dark outline.
-- Lobby tiles keep the colours Daniil approved from Kart Arena (docs/reports/ui_lobby_hud.md), death buttons the
-- REVENGE red / RESPAWN green (docs/reports/ui_death.md) — now as shop gradients with dots and a shine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))

local rgb = Color3.fromRGB

local S = {}

S.White = rgb(255, 255, 255)
S.Ink = UiTheme.Text.Stroke
S.Muted = UiTheme.Text.Muted

-- dark navy plates (timer, portraits, feed rows, HP track): the shop's dim colour, light rim like the shop pills
S.Dark = { fill = { rgb(64, 84, 160), UiTheme.Color.Panel, rgb(14, 22, 56) }, edge = rgb(255, 255, 255), edgeT = 0.55 }
S.DarkT = 0.15 -- feed rows / chips over the scene
S.Me = rgb(110, 170, 255) -- my portrait rim / my rows
S.Gold = { fill = { rgb(255, 242, 150), rgb(255, 205, 60), rgb(238, 140, 28) }, edge = rgb(110, 55, 10) }
S.Red = { fill = { rgb(255, 130, 120), rgb(232, 46, 52), rgb(150, 10, 18) }, edge = rgb(70, 5, 10) }
S.Green = { fill = { rgb(170, 255, 150), rgb(105, 240, 100), rgb(36, 180, 40) }, edge = rgb(0, 45, 0), text = rgb(6, 58, 0) }
S.Badge = { fill = { rgb(255, 130, 130), rgb(236, 40, 40), rgb(170, 8, 8) }, edge = rgb(80, 0, 0) }
S.HotRed = rgb(255, 70, 70)
S.Yellow = rgb(255, 222, 60)
S.Money = { text = rgb(120, 255, 90), stroke = rgb(0, 50, 0) } -- BUCKS green

-- HP bar look (ui-hud2 07.11, Daniil picks from stories HP_A / HP_B / HP_C): "A" segments | "B" badge | "C" chunks
S.HpVariant = "B"

-- lobby tiles (Kart Arena colours, docs/reports/ui_lobby_hud.md)
S.Tile = {
	Inventory = { fill = { rgb(252, 200, 110), rgb(251, 140, 30), rgb(225, 100, 10) }, edge = rgb(110, 45, 10) },
	Shop = { fill = { rgb(252, 140, 195), rgb(250, 60, 140), rgb(215, 30, 110) }, edge = rgb(100, 15, 50) },
	Settings = { fill = { rgb(130, 200, 255), rgb(50, 140, 251), rgb(25, 100, 220) }, edge = rgb(10, 40, 100) },
	Rewards = { fill = { rgb(205, 155, 255), rgb(156, 75, 250), rgb(120, 48, 214) }, edge = rgb(50, 20, 100) },
}
S.Offer = { fill = { rgb(255, 225, 120), rgb(255, 170, 60), rgb(232, 100, 40) }, edge = rgb(100, 40, 10) }
S.LevelBar = { fill = { rgb(150, 225, 255), rgb(40, 165, 235), rgb(12, 120, 190) }, edge = rgb(10, 40, 80) }

-- death buttons
S.Revenge = { fill = { rgb(255, 120, 110), rgb(222, 30, 34), rgb(140, 6, 8) }, edge = rgb(55, 0, 0), text = rgb(70, 0, 0) }
S.Respawn = { fill = { rgb(160, 255, 160), rgb(90, 240, 95), rgb(25, 190, 30) }, edge = rgb(0, 38, 0), text = rgb(0, 58, 0) }

-- podium places
S.Place = {
	{ fill = { rgb(255, 242, 150), rgb(255, 205, 60), rgb(238, 140, 28) }, edge = rgb(110, 55, 10) },
	{ fill = { rgb(240, 248, 255), rgb(196, 206, 226), rgb(130, 145, 175) }, edge = rgb(50, 60, 90) },
	{ fill = { rgb(255, 200, 150), rgb(226, 136, 70), rgb(160, 80, 30) }, edge = rgb(80, 35, 10) },
}
S.Confetti = { rgb(255, 212, 38), rgb(82, 126, 255), rgb(255, 60, 60), rgb(44, 210, 108), rgb(180, 100, 255), rgb(255, 255, 255) }

-- Daniil's own assets (AnimeTycoon) + free Toolbox ones already used in Kart; nothing new uploaded
S.Img = {
	Money = "rbxassetid://139435282900609", -- BUCKS: one bill (AnimeTycoon moneyIcon)
	MoneyStack = "rbxassetid://138510376717252", -- BUCKS: stack of bills (AnimeTycoon moneyX2)
	Robux = "rbxassetid://88261939855261",
	Shop = "rbxassetid://119325325993830",
	Rewards = "rbxassetid://75637736664555",
	OfferBucks = "rbxassetid://138510376717252",
	Crown = "rbxassetid://11322089611",
	Skull = "rbxassetid://9583486345",
}

-- width of a FredokaOne line in design px (plates that hug their text: KING, feed rows, podium line). AutomaticSize
-- is not used on Plates — the crawling dots layer would stretch it.
local widthCache = {}
function S.TextWidth(text: string, size: number): number
	local k = size .. "|" .. text
	local w = widthCache[k]
	if not w then
		local ok, v = pcall(function()
			return TextService:GetTextSize(text, size, Enum.Font.FredokaOne, Vector2.new(10000, 1000)).X
		end)
		w = ok and v or #text * size * 0.55
		widthCache[k] = w
	end
	return w
end

return S
