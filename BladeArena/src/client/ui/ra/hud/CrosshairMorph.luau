--!strict
-- Морф прицела для превью Settings (ui-polish 22.11). Форма та же, что у CrosshairShape (HUD), но анимированная.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)
local e = React.createElement
local OUTLINE = Color3.fromHex("#14161C")
type Props = { cfg: any, kick: any?, scale: number?, zIndex: number? }
local CrosshairShape = {}
-- ===== Morph (ui-polish 22.11): тот же прицел, но КАЖДЫЙ параметр плавно перетекает к новому значению =====
-- Длина, толщина, зазор, непрозрачность, цвет, наличие штрихов (Cross → T: верхний штрих втягивается к центру и гаснет;
-- → Dot: штрихи втягиваются, точка растёт и скругляется). Тайминг — Motion.D.morph, Quint Out (kit/Motion).
-- Используется в превью окна Settings; HUD рисует CrosshairShape (мгновенно, в бою анимация не нужна).
local Motion = require(script.Parent.Parent.kit.Motion)

local function targets(c: any)
	local len = SettingsSchema.crossSize(c.size)
	local th = SettingsSchema.crossThickness(c.thickness)
	local style = c.style
	local dot = 0
	if style == "Dot" then
		dot = math.max(th + 2, math.floor(len * 0.4))
	elseif style == "CrossDot" or c.dot then
		dot = th + 1
	end
	return {
		len = len,
		th = th,
		gap = SettingsSchema.crossGap(c.gap),
		alpha = 1 - SettingsSchema.crossOpacity(c.opacity),
		arms = if style == "Dot" then 0 else 1,
		up = if style == "Dot" or style == "T" then 0 else 1,
		dot = dot,
		round = if style == "Dot" then 1 else 0,
		outline = if c.outline then 1 else 0,
	}
end

local function Morph(props: Props)
	local c = props.cfg
	local t = targets(c)
	local D = Motion.D.morph
	local len = Motion.useAnimated(t.len, D)
	local th = Motion.useAnimated(t.th, D)
	local gap = Motion.useAnimated(t.gap, D)
	local alpha = Motion.useAnimated(t.alpha, D)
	local arms = Motion.useAnimated(t.arms, D)
	local up = Motion.useAnimated(t.up, D)
	local dot = Motion.useAnimated(t.dot, D)
	local round = Motion.useAnimated(t.round, D)
	local outline = Motion.useAnimated(t.outline, D)
	local color = Motion.useAnimatedColor(SettingsSchema.CrosshairColors[c.color] or Color3.new(1, 1, 1), D)
	local k = props.scale or 1
	local kick = props.kick or React.createBinding(0)
	local all = React.joinBindings({ len = len, th = th, gap = gap, arms = arms, up = up, kick = kick })

	local function bar(name: string, dx: number, dy: number, isUp: boolean)
		local geo = all:map(function(v: any)
			local pres = math.clamp(v.arms, 0, 1) * (if isUp then math.clamp(v.up, 0, 1) else 1)
			local L = v.len * k * pres
			local T = math.max(1, v.th * k)
			local d = (v.gap * k + v.kick) + L / 2
			return {
				pos = UDim2.new(0.5, dx * d, 0.5, dy * d),
				size = UDim2.fromOffset(if dx ~= 0 then L else T, if dy ~= 0 then L else T),
				pres = pres,
			}
		end)
		return e("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = geo:map(function(g: any)
				return g.pos
			end),
			Size = geo:map(function(g: any)
				return g.size
			end),
			BackgroundColor3 = color,
			BackgroundTransparency = React.joinBindings({ a = alpha, g = geo }):map(function(v: any)
				return 1 - (1 - v.a) * math.clamp(v.g.pres * 1.6, 0, 1)
			end),
			BorderSizePixel = 0,
			ZIndex = props.zIndex,
		}, {
			S = e("UIStroke", {
				Color = OUTLINE,
				Thickness = 1,
				Transparency = React.joinBindings({ a = alpha, o = outline, g = geo }):map(function(v: any)
					local vis = math.clamp(v.o, 0, 1) * math.clamp(v.g.pres * 1.6, 0, 1)
					return 1 - vis * (1 - (0.25 + 0.75 * v.a))
				end),
			}),
		})
	end

	return e("Frame", {
		Name = "CrosshairShape",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(2, 2),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		Up = bar("Up", 0, -1, true),
		Down = bar("Down", 0, 1, false),
		Left = bar("Left", -1, 0, false),
		Right = bar("Right", 1, 0, false),
		Dot = e("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = dot:map(function(v: number)
				local d = math.max(0, v * k)
				return UDim2.fromOffset(d, d)
			end),
			BackgroundColor3 = color,
			BackgroundTransparency = React.joinBindings({ a = alpha, d = dot }):map(function(v: any)
				return 1 - (1 - v.a) * math.clamp(v.d / 2, 0, 1)
			end),
			BorderSizePixel = 0,
			ZIndex = props.zIndex,
		}, {
			C = e("UICorner", {
				CornerRadius = round:map(function(v: number)
					return UDim.new(0.5 * math.clamp(v, 0, 1), 0)
				end),
			}),
			S = e("UIStroke", {
				Color = OUTLINE,
				Thickness = 1,
				Transparency = React.joinBindings({ a = alpha, o = outline, d = dot }):map(function(v: any)
					local vis = math.clamp(v.o, 0, 1) * math.clamp(v.d / 2, 0, 1)
					return 1 - vis * (1 - (0.25 + 0.75 * v.a))
				end),
			}),
		}),
	})
end

return Morph
