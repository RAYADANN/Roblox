--!strict
-- RA C5, адаптация под ножи: ОДИН слот — карточка надетого ножа/скина (активный слот RA).
-- Тёмный градиент цвета редкости, белая рамка 3, keycap «1» слева сверху, НАСТОЯЩАЯ 3D-модель (KnifeViewport,
-- медленное покачивание), имя КАПС 16 ExtraBold, полоса редкости 4 px внизу. Смена скина — pop 0,12 Back Out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens

local W, H = 176, 112 -- RA: слот 10,4 % высоты экрана

local LoadoutConfig: any = nil
pcall(function()
	LoadoutConfig = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("config"):WaitForChild("LoadoutConfig"))
end)

-- Имя и редкость по ключу ножа ("Kunai" / "Kunai@Grave")
local function describe(knife: string, skin: string?): (string, string)
	local name, rarity = knife, "Common"
	if LoadoutConfig then
		local k = LoadoutConfig.get("Knife", knife)
		if k then
			name, rarity = k.name, k.rarity
		end
		if skin then
			local s = LoadoutConfig.get("Skin", LoadoutConfig.skinItemId(knife, skin))
			if s then
				name, rarity = s.name, s.rarity
			end
		end
	end
	return name, rarity
end

export type Props = { weapon: ArenaTypes.Weapon?, position: UDim2, anchor: Vector2 }

local function WeaponSlot(props: Props)
	local w = props.weapon or { knife = "Kunai", skin = nil }
	local key = if w.skin then `{w.knife}@{w.skin}` else w.knife
	local name, rarity = describe(w.knife, w.skin)
	local st = Tokens.Rarity[rarity] or Tokens.Rarity.Common

	local sc, scM = Kit.Motion.useMotor(1)
	React.useEffect(function()
		Kit.Motion.set(scM, 0.88)
		Kit.Motion.to(scM, 1, 0.12, Enum.EasingStyle.Back)
	end, { key })

	return e("Frame", {
		Name = "WeaponSlot",
		AnchorPoint = props.anchor,
		Position = props.position,
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, {
		Scale = e("UIScale", { Scale = sc }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Grad = e("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(st.artBot:Lerp(Color3.new(0, 0, 0), 0.25), st.dark), -- RA: тёмный градиент цвета редкости
		}),
		Stroke = e("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		Glow = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.55, 0.42),
			Size = UDim2.fromOffset(W * 1.1, H * 1.1),
			BackgroundTransparency = 1,
			Image = Tokens.Tex.glow,
			ImageColor3 = st.artTop,
			ImageTransparency = 0.55,
		}),
		Knife = e(Kit.KnifeViewport, {
			knife = key,
			size = UDim2.new(1, -16, 1, -30),
			position = UDim2.fromOffset(12, 4),
			zIndex = 2,
			sway = 18,
			zoom = 1.3,
		}),
		Key = e("Frame", { Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 4 }, {
			K = e(Kit.KeyHint, { label = "1", height = 26, textSize = 14, position = UDim2.fromOffset(8, 8) }),
		}),
		Name = e(HudKit.Text, {
			text = string.upper(name),
			size = 16,
			stroke = 2,
			anchor = Vector2.new(0, 1),
			position = UDim2.new(0, 10, 1, -10),
			z = 3,
		}),
		Bar = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, -16, 0, 4),
			BackgroundColor3 = st.label,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
	})
end

return WeaponSlot
