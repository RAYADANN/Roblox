--!strict
-- RA C4 для ножей: 8 золотых 3D-ножей вместо капсул + «8» Heavy 50 и «/8» 28.
-- Бросок: крайний левый полный нож становится пустым (только обводка), цифра пульсирует 1,15 → 1 за 0,08 с.
-- Пусто: «0» красный, над блоком «RELOADING» (fade 0,1 с). Перезарядка: ножи заполняются по одному
-- справа налево (шаг ≈0,17 с, последний — к концу CombatConfig.ReloadTime), каждый вспыхивает; в конце «0 → 8».

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

local KW, KH, KGAP = 14, 44, 3
local STEP = 0.17

local reloadTime = 1.5
pcall(function()
	local cfg = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("config"):WaitForChild("CombatConfig")) :: any
	reloadTime = cfg.ReloadTime or reloadTime
end)

export type Props = {
	knives: number,
	capacity: number,
	reloading: boolean,
	clock: any,
	position: UDim2,
	anchor: Vector2,
}

local function AmmoKnives(props: Props)
	local cap = math.max(1, props.capacity)
	local reloadStart = React.useRef(nil :: number?)
	local reloadFrom = React.useRef(props.knives)
	local lastShot = React.useRef(-math.huge)
	local prevKnives = React.useRef(props.knives)
	local prevReload = React.useRef(props.reloading)
	if props.reloading and not prevReload.current then
		reloadStart.current = os.clock()
		reloadFrom.current = props.knives
	elseif not props.reloading then
		reloadStart.current = nil
	end
	if props.knives < prevKnives.current then
		lastShot.current = os.clock()
	end
	prevKnives.current = props.knives
	prevReload.current = props.reloading

	-- сколько ножей показать полными сейчас (во время перезарядки — по одному)
	local function shownAt(now: number): (number, number)
		local rs = reloadStart.current
		if not rs then
			return props.knives, -math.huge
		end
		local missing = cap - reloadFrom.current
		if missing <= 0 then
			return props.knives, -math.huge
		end
		local step = math.min(STEP, reloadTime / missing)
		local t0 = rs + reloadTime - missing * step -- последний нож — к концу перезарядки
		local filled = math.clamp(math.floor((now - t0) / step) + 1, 0, missing)
		if now < t0 then
			filled = 0
		end
		local lastFillAt = t0 + (filled - 1) * step
		return reloadFrom.current + filled, lastFillAt
	end

	local knives: { [string]: any } = {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, KGAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i = 1, cap do
		-- пустеют слева: нож i полный, если i > cap − shown
		local full = props.clock:map(function(now: number)
			local shown = shownAt(now)
			return i > cap - shown
		end)
		knives["k" .. i] = e("Frame", {
			Size = UDim2.fromOffset(KW, KH),
			BackgroundTransparency = 1,
			LayoutOrder = i,
		}, {
			Empty = e("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.ammo_empty,
				ImageTransparency = 0.1,
				Visible = full:map(function(f: boolean)
					return not f
				end),
			}),
			Full = e("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.ammo,
				Visible = full,
			}),
			Flash = e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(KW * 3, KH * 1.4),
				BackgroundTransparency = 1,
				Image = Tokens.Tex.glow,
				ImageColor3 = Color3.fromHex("#FFE27A"),
				ImageTransparency = props.clock:map(function(now: number)
					local shown, at = shownAt(now)
					if reloadStart.current and i == cap - shown + 1 then
						local a = (now - at) / 0.12
						if a >= 0 and a < 1 then
							return 0.3 + 0.7 * a
						end
					end
					return 1
				end),
				ZIndex = 2,
			}),
		})
	end

	local empty = props.knives <= 0
	local pulse = props.clock:map(function(now: number)
		local a = now - lastShot.current
		if a >= 0 and a < 0.08 then
			return 1.15 - 0.15 * HudKit.ease(a / 0.08)
		end
		return 1
	end)
	local reloadVis = props.clock:map(function(now: number)
		local rs = reloadStart.current
		if rs then
			return HudKit.ease((now - rs) / 0.1)
		end
		return if empty then 1 else 0
	end)

	return e("Frame", {
		Name = "Ammo",
		AnchorPoint = props.anchor,
		Position = props.position,
		Size = UDim2.fromOffset(0, 60),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 18),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Knives = e("Frame", {
			Size = UDim2.fromOffset(cap * (KW + KGAP), KH + 8),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
		}, knives),
		Count = e("Frame", {
			Size = UDim2.fromOffset(96, 60),
			BackgroundTransparency = 1,
			LayoutOrder = 2,
		}, {
			N = e("TextLabel", {
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(0, 52, 1, 6),
				Size = UDim2.fromOffset(60, 60),
				BackgroundTransparency = 1,
				FontFace = Tokens.Font.Heavy,
				Text = tostring(props.knives),
				TextSize = 54,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = if empty then C.red else C.white,
			}, {
				S = e("UIStroke", { Thickness = 3.5, Color = C.outline, LineJoinMode = Enum.LineJoinMode.Round }),
				Scale = e("UIScale", { Scale = pulse }),
			}),
			Of = e(HudKit.Text, {
				text = "/" .. tostring(cap),
				size = 28,
				font = Tokens.Font.Heavy,
				stroke = 2.5,
				anchor = Vector2.new(0, 1),
				position = UDim2.new(0, 56, 1, -2),
			}),
			Reloading = e(HudKit.Text, {
				text = "RELOADING",
				size = 13,
				stroke = 2,
				vis = reloadVis,
				anchor = Vector2.new(1, 1),
				position = UDim2.new(1, 0, 0, -2),
			}),
		}),
	})
end

return AmmoKnives
