--!strict
-- Этап 7 UI: витрина финальной награды (RA B5: x 5,2–28,1 %, 440×709) и мини-карта сезона (скраббер внизу).
-- Витрина: лучи + свечение цвета редкости, настоящая 3D-модель (KnifeViewport), искры, чип «TIER 50 · FINALE»,
-- радужный разделитель, «… · PASS ONLY», имя, описание, GET PASS (R$) + подарок.
-- Мини-карта: [Q] — рамка видимой страницы — ромбы-вехи цвета редкости PASS-награды — большой ромб финала — [E].

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local EcoData = require(script.Parent.Parent.eco.EcoData)
local Fx = require(script.Parent.Parent.eco.Fx)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local PassData = require(script.Parent.PassData)
local PassParts = require(script.Parent.PassParts)
local e = React.createElement
local C = PassData.Color
local TX = PassData.Text
local CFG = PassData.Config

local Promo = {}

Promo.W, Promo.H = 440, 709
local ART_H = 437

function Promo.Card(p: { premium: boolean, earned: number, onBuy: () -> (), onGift: () -> (), position: UDim2 })
	local fin = CFG.Track[CFG.Tiers].prem
	local v = PassData.view(fin)
	local st = PassData.rarityStyle(v.rarity)
	local desc = if not p.premium and p.earned > 0 then string.format(CFG.FinaleText.desc, p.earned) else CFG.FinaleText.descNone
	return e("Frame", { Name = "Promo", Position = p.position, Size = UDim2.fromOffset(Promo.W, Promo.H), BackgroundColor3 = C.xpBg, BorderSizePixel = 0, ClipsDescendants = true }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		Art = e("Frame", { Size = UDim2.new(1, 0, 0, ART_H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true }, {
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(st.artTop:Lerp(Color3.new(1, 1, 1), 0.12), st.artBot) }),
			Rays = e(Fx.Rays, { color = st.artTop:Lerp(Color3.new(1, 1, 1), 0.45), size = 1300, position = UDim2.fromScale(0.5, 0.52), spin = 3, transparency = 0.72 }),
			Glow = e(Fx.Glow, { color = st.artTop:Lerp(Color3.new(1, 1, 1), 0.6), size = 640, position = UDim2.fromScale(0.5, 0.52), transparency = 0.45 }),
			Sparks = e(Fx.Emitter, { kind = "sparks", color = Color3.new(1, 1, 1), size = Vector2.new(Promo.W, ART_H), active = true, rate = 2.5, zIndex = 3 }),
			Knife = if v.knife then e(Kit.KnifeViewport, { knife = v.knife, size = UDim2.new(1, -30, 1, -70), position = UDim2.fromOffset(15, 60), fit = true, zoom = 1.08, sway = 26, zIndex = 2 }) else nil,
			Icon = if v.icon then e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1, Image = v.icon, ZIndex = 2 }) else nil,
			Vfx = if v.fx then e(Kit.VfxBadge.Badge, { position = UDim2.new(0, 18, 1, -16), height = 32, zIndex = 4 }) else nil, -- ui-fix4
			Chip = e("Frame", { Position = UDim2.fromOffset(18, 17), Size = UDim2.fromOffset(226, 41), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
				G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(T.Button.yellow.top, T.Button.yellow.bot) }),
				S = e("UIStroke", { Color = T.Button.yellow.lip, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
				I = e("ImageLabel", { Position = UDim2.fromOffset(8, 2), Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1, Image = T.Icon.crown, ZIndex = 5 }),
				T = e(Txt.T, { text = string.format(TX.finale, CFG.Tiers), size = 18, color = C.passText, position = UDim2.fromOffset(50, 0), box = UDim2.new(1, -56, 1, 0), align = Enum.TextXAlignment.Left, z = 5 }),
			}),
		}),
		Rainbow = e("Frame", { Position = UDim2.fromOffset(0, ART_H), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3 }, {
			G = e("UIGradient", { Color = T.Rainbow }),
		}),
		Tag = e(Txt.T, { text = string.upper(v.rarity .. " " .. v.typeLabel) .. "  ·  " .. CFG.FinaleText.tag, size = 18, color = C.promoTag, box = UDim2.new(1, -20, 0, 22), position = UDim2.new(0.5, 0, 0, 468), anchor = Vector2.new(0.5, 0.5) }),
		Name = e(Txt.T, { text = v.name, size = 54, box = UDim2.new(1, -20, 0, 60), position = UDim2.new(0.5, 0, 0, 512), anchor = Vector2.new(0.5, 0.5) }),
		Desc = e("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 568),
			Size = UDim2.new(1, -40, 0, 46),
			BackgroundTransparency = 1,
			FontFace = T.Font.Bold,
			Text = desc,
			TextSize = 17,
			TextWrapped = true,
			TextColor3 = T.C.white,
		}),
		Buy = if p.premium
			then e(Kit.Button, { variant = "grey", disabled = true, size = Vector2.new(313, 73), text = TX.passActive, textSize = 30, icon = EcoData.Icon.check, iconSize = 40, position = UDim2.fromOffset(22, 612) })
			else e(PassParts.PriceButton, {
				variant = "yellow",
				size = Vector2.new(313, 73),
				text = TX.getPass,
				textSize = 30,
				robux = PassData.robux(CFG.Products.Premium),
				pillW = 120,
				position = UDim2.fromOffset(22, 612),
				onClick = p.onBuy,
			}),
		Gift = e(Kit.Button, { variant = "blue", size = Vector2.new(73, 73), icon = EcoData.Icon.gift, iconSize = 54, position = UDim2.fromOffset(345, 612), onClick = p.onGift }),
	})
end

-- ===== Мини-карта сезона =====
export type MapProps = {
	width: number,
	first: number,
	cards: number,
	scroll: any, -- binding первого видимого тира (анимируется вместе с лентой)
	tier: number,
	premium: boolean,
	position: UDim2,
	onJump: (t: number) -> (),
	onPrev: () -> (),
	onNext: () -> (),
}

local X0 = 162 -- RA: рамка окна с x 724 при метке SEASON на 562
local H = 36

local function Key(p: { label: string, x: number, anchor: Vector2, onClick: () -> () })
	return e("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = p.anchor, Position = UDim2.new(0, p.x, 0.5, 0), Size = UDim2.fromOffset(40, 34), [React.Event.Activated] = p.onClick }, {
		K = e(Kit.KeyHint, { label = p.label, anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromScale(0.5, 0.5) }),
	})
end

function Promo.SeasonMap(p: MapProps)
	local x1 = p.width - 50
	local span = x1 - X0
	local per = span / CFG.Tiers
	local function xOf(t: number): number
		return X0 + (t - 1) * per
	end
	local kids: { [string]: any } = {
		Label = e(Txt.T, { text = TX.season, size = 18, font = T.Font.ExtraBold, color = T.C.textSecondary, position = UDim2.new(0, 0, 0.5, 0), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
		Q = e(Key, { label = "Q", x = X0 - 26, anchor = Vector2.new(0.5, 0.5), onClick = p.onPrev }),
		E = e(Key, { label = "E", x = p.width - 18, anchor = Vector2.new(0.5, 0.5), onClick = p.onNext }),
		Line = e("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, X0, 0.5, 0), Size = UDim2.fromOffset(span, 6), BackgroundColor3 = C.mapLine, BorderSizePixel = 0 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Fill = e("Frame", { Size = UDim2.fromScale(math.clamp((p.tier - 0.5) / CFG.Tiers, 0, 1), 1), BackgroundColor3 = C.mapFill, BorderSizePixel = 0 }, {
				C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			}),
		}),
		Window = e("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = p.scroll:map(function(s: number)
				return UDim2.new(0, xOf(s), 0.5, 0)
			end),
			Size = UDim2.fromOffset(per * p.cards, H),
			BackgroundColor3 = T.C.white,
			BackgroundTransparency = 0.9,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			S = e("UIStroke", { Color = T.C.white, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		}),
		Here = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, xOf(p.tier) + per / 2, 0.5, 0),
			Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1,
			Image = PassData.Icon.diamond,
			ImageColor3 = if PassData.Icon.diamondTint then C.mapFill else Color3.new(1, 1, 1),
			ZIndex = 4,
		}),
	}
	for _, t in CFG.Milestones do
		local fin = t == CFG.Tiers
		local r = CFG.Track[t].prem or CFG.Track[t].free
		local col = if fin then C.finale else PassData.rarityStyle(PassData.view(r).rarity).label
		local sz = if fin then 46 else 32
		kids["M" .. t] = e("ImageButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, xOf(t) + per / 2, 0.5, 0),
			Size = UDim2.fromOffset(sz, sz),
			BackgroundTransparency = 1,
			Image = PassData.Icon.diamond,
			ImageColor3 = if PassData.Icon.diamondTint then col else Color3.new(1, 1, 1),
			ZIndex = 2,
			[React.Event.Activated] = function()
				p.onJump(t)
			end,
		})
	end
	return e("Frame", { Name = "SeasonMap", Position = p.position, Size = UDim2.fromOffset(p.width, H), BackgroundTransparency = 1 }, kids)
end

return Promo
