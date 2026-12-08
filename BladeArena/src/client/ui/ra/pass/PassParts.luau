--!strict
-- Этап 7 UI: детали окна Battle Pass (RA B5, скрин 10): карточка награды (PASS 150×232 / FREE 150×190),
-- метки рядов (ARENA PASS / FREE), таблетка номера тира с прогрессом, билет тира, полоса Pass XP,
-- кнопка цены с тёмной таблеткой R$. Размеры — px RA (кадр 1009 = design px окна).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local M = Kit.Motion
local EcoData = require(script.Parent.Parent.eco.EcoData)
local Fx = require(script.Parent.Parent.eco.Fx)
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local PassData = require(script.Parent.PassData)
local e = React.createElement
local C = PassData.Color
local TX = PassData.Text

local P = {}

P.CARD_W = 150
P.STEP = 161 -- шаг колонок (RA: 697, 858, 1019 …)
P.PASS_H = 232
P.FREE_H = 190
P.LABEL_W = 122
P.NUM_H = 55

-- ===== Карточка награды =====
export type CardProps = {
	tier: number,
	track: string, -- "prem" | "free"
	reward: any,
	cell: string, -- claimed | claimable | locked | pass | none
	pending: boolean?,
	popKey: number?, -- меняется — карточка «подпрыгивает» (Claim)
	onClaim: () -> (),
	register: (key: string, f: Frame?) -> (),
	position: UDim2,
}

local function Art(p: { v: PassData.RewardView, h: number, dim: boolean })
	local st = PassData.rarityStyle(p.v.rarity)
	local size = math.floor(p.h * 0.74)
	local dimB = M.useAnimated(if p.dim then 0.45 else 0, M.D.color) -- ui-fix4: забранная награда гаснет плавно
	return e("Frame", { Name = "Art", Size = UDim2.new(1, 0, 0, p.h), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 1 }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
		G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(st.artTop, st.artBot) }),
		Rays = if st.rays then e(Fx.Rays, { color = st.artTop:Lerp(Color3.new(1, 1, 1), 0.35), size = 420, position = UDim2.fromScale(0.5, 0.5), spin = 2, transparency = 0.78, zIndex = 1 }) else nil,
		Glow = e(Fx.Glow, { color = st.artTop:Lerp(Color3.new(1, 1, 1), 0.55), size = 220, position = UDim2.fromScale(0.5, 0.5), transparency = 0.55, zIndex = 1 }),
		Knife = if p.v.knife
			then e(Kit.KnifeViewport, { knife = p.v.knife, size = UDim2.fromScale(1, 1), fit = true, zoom = 1.05, zIndex = 2, transparency = if p.dim then 0.45 else 0 })
			else nil,
		Icon = if p.v.icon
			then e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52),
				Size = UDim2.fromOffset(size, size),
				BackgroundTransparency = 1,
				Image = p.v.icon,
				ImageTransparency = dimB,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 2,
			})
			else nil,
		-- ui-fix4: «+VFX» у скина со своим эффектом
		Vfx = if p.v.fx then e(Kit.VfxBadge.Badge, { position = UDim2.new(0, 8, 1, -8), height = 24, zIndex = 3, transparency = if p.dim then 0.45 else 0 }) else nil,
		-- нижние углы арта прямые (стык с подписью)
		Square = e("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, T.R.card), BackgroundTransparency = 1, BorderSizePixel = 0 }),
	})
end

function P.Card(p: CardProps)
	local v = PassData.view(p.reward)
	local st = PassData.rarityStyle(v.rarity)
	local prem = p.track == "prem"
	local H = if prem then P.PASS_H else P.FREE_H
	local artH = if prem then 170 else 132
	local claimable = p.cell == "claimable"
	local claimed = p.cell == "claimed"
	local lift, liftM = M.useMotor(0)
	local pop, popM = M.useMotor(1)
	local ref = React.useRef(nil :: Frame?)
	local key = p.track .. ":" .. p.tier
	React.useEffect(function()
		p.register(key, ref.current)
		return function()
			p.register(key, nil)
		end
	end, {})
	React.useEffect(function()
		if p.popKey and p.popKey > 0 then
			M.springFrom(popM, 1.12, 1, "pop")
		end
	end, { p.popKey })
	local glowT = M.useAnimated(if claimable then 0.35 else 1, M.D.color)
	local claimB = M.useAnimated(if claimable then 1 else 0, M.D.color)
	return e("Frame", { Name = "Card_" .. key, ref = ref, Position = p.position, Size = UDim2.fromOffset(P.CARD_W, H), BackgroundTransparency = 1 }, {
		Body = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = lift:map(function(l: number)
				return UDim2.new(0.5, 0, 0.5, -4 * l)
			end),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = T.C.cardBottom,
			BorderSizePixel = 0,
		}, {
			Sc = e("UIScale", { Scale = pop }),
			C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
			S = e("UIStroke", {
				-- ui-fix4: CLAIM-рамка проявляется/гаснет (раньше цвет и толщина щёлкали)
				Color = claimB:map(function(c: number)
					return st.frame:Lerp(C.claimGlow, c)
				end),
				Thickness = claimB:map(function(c: number)
					return 2 + 2 * c
				end),
				Transparency = claimB:map(function(c: number)
					return 0.25 * (1 - c)
				end),
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Glow = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, 90, 1, 90),
				BackgroundTransparency = 1,
				Image = T.Tex.glow,
				ImageColor3 = C.claimGlow,
				ImageTransparency = glowT,
				ZIndex = 0,
			}),
			Art = e(Art, { v = v, h = artH, dim = claimed }),
			Type = e(Txt.T, { text = T.spaced(v.typeLabel), size = 15, color = st.labelHi, box = UDim2.new(1, -8, 0, 18), position = UDim2.new(0.5, 0, 0, artH + (if prem then 15 else 13)), anchor = Vector2.new(0.5, 0.5), truncate = true, z = 3 }),
			Name = e(Txt.T, { text = v.name, size = if prem then 22 else 20, box = UDim2.new(1, -10, 0, 26), position = UDim2.new(0.5, 0, 0, artH + (if prem then 42 else 37)), anchor = Vector2.new(0.5, 0.5), truncate = true, z = 3 }),
			Lock = if p.cell == "pass"
				then e("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = T.C.outline, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 4 }, {
					C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					I = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Image = T.Icon.lock, ZIndex = 5 }),
				})
				else nil,
			Check = if claimed
				then e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, artH / 2), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Image = EcoData.Icon.check, ZIndex = 4 })
				else nil,
			Claim = if claimable
				then e(Kit.Button, {
					variant = "green",
					size = Vector2.new(P.CARD_W - 12, if prem then 48 else 44),
					text = TX.claim,
					textSize = 24,
					disabled = p.pending,
					anchorPoint = Vector2.new(0.5, 1),
					position = UDim2.new(0.5, 0, 1, -6),
					zIndex = 6,
					onClick = p.onClaim,
				})
				else nil,
			Hit = e("TextButton", {
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, artH),
				ZIndex = 5,
				[React.Event.MouseEnter] = function()
					M.hover(liftM, 1)
				end,
				[React.Event.MouseLeave] = function()
					M.hover(liftM, 0)
				end,
				[React.Event.Activated] = function()
					if claimable and not p.pending and not Kit.Scroll.clickBlocked() then
						p.onClaim()
					end
				end,
			}),
		}),
	})
end

-- ===== Метки рядов =====
function P.PassLabel(p: { premium: boolean, position: UDim2 })
	return e("Frame", { Name = "PassLabel", Position = p.position, Size = UDim2.fromOffset(P.LABEL_W, P.PASS_H), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
		G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.passTop, C.passBot) }),
		S = e("UIStroke", { Color = C.tierLip, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Crown = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(78, 78), BackgroundTransparency = 1, Image = T.Icon.crown }),
		A = e(Txt.T, { text = TX.arena, size = 25, color = T.C.white, stroke = 2.5, strokeColor = C.tierLip, box = UDim2.new(1, 0, 0, 28), position = UDim2.fromOffset(0, 98) }),
		B = e(Txt.T, { text = TX.pass, size = 32, color = T.C.white, stroke = 3, strokeColor = C.tierLip, box = UDim2.new(1, 0, 0, 36), position = UDim2.fromOffset(0, 126) }),
		Lock = e("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 170), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = T.C.outline, BackgroundTransparency = 0.15, BorderSizePixel = 0 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			I = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1, Image = if p.premium then EcoData.Icon.check else T.Icon.lock }),
		}),
	})
end

function P.FreeLabel(p: { position: UDim2 })
	return e("Frame", { Name = "FreeLabel", Position = p.position, Size = UDim2.fromOffset(P.LABEL_W, P.FREE_H), BackgroundColor3 = T.C.panel, BackgroundTransparency = 0.08, BorderSizePixel = 0 }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.card) }),
		Coin = e("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(62, 62), BackgroundTransparency = 1, Image = T.Icon.coin }),
		F = e(Txt.T, { text = TX.free, size = 30, box = UDim2.new(1, 0, 0, 34), position = UDim2.fromOffset(0, 120) }),
	})
end

-- ===== Таблетка номера тира: пройдено — зелёная с белой рамкой; следующий — заливка + «44%»; дальше — тёмная =====
function P.Number(p: { tier: number, xp: any, position: UDim2 })
	local per = PassData.Config.XpPerTier
	local fill = p.xp:map(function(x: number): number
		return math.clamp((x - (p.tier - 2) * per) / per, 0, 1)
	end)
	return e("Frame", { Name = "Num" .. p.tier, Position = p.position, Size = UDim2.fromOffset(P.CARD_W, P.NUM_H), BackgroundColor3 = C.numIdle, BorderSizePixel = 0, ClipsDescendants = false }, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
		S = e("UIStroke", {
			Color = fill:map(function(f: number)
				return if f >= 1 then T.C.white else C.numIdleStroke
			end),
			Thickness = fill:map(function(f: number)
				return if f >= 1 then 3 else 2
			end),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Clip = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Fill = e("Frame", {
				Size = fill:map(function(f: number)
					return UDim2.fromScale(f, 1)
				end),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 12) }),
				G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.numDoneTop, C.numDone) }),
			}),
		}),
		N = e(Txt.T, { text = tostring(p.tier), size = 30, stroke = 2.5, box = UDim2.fromScale(1, 1), z = 2 }),
		Pct = e(Txt.T, {
			text = fill:map(function(f: number)
				return if f > 0 and f < 1 then string.format("%d%%", math.floor(f * 100)) else ""
			end),
			size = 16,
			stroke = 2,
			box = UDim2.new(0, 50, 1, 0),
			position = UDim2.new(1, -8, 0, 0),
			anchor = Vector2.new(1, 0),
			align = Enum.TextXAlignment.Right,
			z = 2,
		}),
	})
end

-- ===== Кнопка с ценой в тёмной таблетке справа (GET PASS / +10 TIERS / +1 TIER) =====
function P.PriceButton(p: { variant: string, size: Vector2, text: string, textSize: number, robux: number, pillW: number, disabled: boolean?, onClick: () -> (), position: UDim2?, anchor: Vector2?, children: any? })
	local st = T.Button[if p.disabled then "disabled" else p.variant]
	local lip = if p.size.Y >= 56 then 5 else 4
	local bodyH = p.size.Y - lip
	return e(Kit.Button, {
		variant = p.variant :: any,
		size = p.size,
		text = p.text,
		textSize = p.textSize,
		textXAlign = Enum.TextXAlignment.Left,
		disabled = p.disabled,
		position = p.position,
		anchorPoint = p.anchor,
		onClick = p.onClick,
	}, {
		Pill = e("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0, bodyH / 2), Size = UDim2.fromOffset(p.pillW, bodyH - 14), BackgroundColor3 = C.pillDark, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 5 }, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }),
			I = e("ImageLabel", { Size = UDim2.fromOffset(p.textSize * 0.85, p.textSize * 0.85), BackgroundTransparency = 1, Image = EcoData.Icon.robux, ImageColor3 = st.text, LayoutOrder = 1, ZIndex = 6 }),
			T = e(Txt.T, { text = T.comma(p.robux), size = p.textSize, color = st.text, stroke = if st.stroke then 2 else nil, strokeColor = st.lip, order = 2, z = 6 }),
		}),
		Extra = p.children,
	})
end

return P
