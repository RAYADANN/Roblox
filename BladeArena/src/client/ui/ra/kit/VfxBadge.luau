--!strict
-- ui-fix4 (Daniil): бейдж «+VFX» — у скина есть свой эффект (KnifeFxV5). Тёмная полупрозрачная плашка как в RA,
-- слева 3D-искра (Tokens.Icon.vfx, Blender-рендер), справа «+VFX». Один компонент на все окна:
-- RarityCard (Loadout, Cases, открытие кейса), Shop (Limited), Battle Pass (карточки ленты, витрина финала).
-- VfxBadge.has(key) — есть ли у скина эффект (раньше жил в LoadoutPage.hasFx).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Tokens = require(script.Parent.Tokens)
local e = React.createElement

local KnifeFxBind: any = nil
do
	local ok, m = pcall(function()
		return require((ReplicatedStorage :: any).shared.vfx.KnifeFxBind)
	end)
	if ok then
		KnifeFxBind = m
	end
end

local cache: { [string]: boolean } = {}

local VfxBadge = {}

-- key: "Kunai@Grave" (скин). Ножи без скина и всё остальное — false.
function VfxBadge.has(key: string?): boolean
	if not key or not KnifeFxBind then
		return false
	end
	local c = cache[key]
	if c ~= nil then
		return c
	end
	local id, skin = string.match(key, "^([^@]+)@(.+)$")
	local res = false
	if id then
		local ok, v = pcall(KnifeFxBind.variantFor, nil :: any, id, skin)
		res = ok and v ~= nil
	end
	cache[key] = res
	return res
end

export type Props = {
	height: number?, -- высота плашки, design px (по умолчанию 24: карточка 150 px)
	position: UDim2?,
	anchorPoint: Vector2?,
	zIndex: number?,
	transparency: any?, -- число или binding 0..1 (гаснет вместе с карточкой)
}

function VfxBadge.Badge(p: Props)
	local h = p.height or 24
	local z = p.zIndex or 3
	local tr = p.transparency or 0
	local function mix(base: number)
		if type(tr) == "number" then
			return base + (1 - base) * tr
		end
		return (tr :: any):map(function(v: number)
			return base + (1 - base) * v
		end)
	end
	return e("Frame", {
		Name = "VfxBadge",
		AnchorPoint = p.anchorPoint or Vector2.new(0, 1),
		Position = p.position,
		Size = UDim2.fromOffset(0, h),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Color3.fromHex("#0B0D12"),
		BackgroundTransparency = mix(0.35),
		BorderSizePixel = 0,
		ZIndex = z,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, math.floor(h * 0.25 + 0.5)) }),
		Pad = e("UIPadding", { PaddingLeft = UDim.new(0, math.floor(h * 0.12)), PaddingRight = UDim.new(0, math.floor(h * 0.3)) }),
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, math.floor(h * 0.1)),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Icon = e("ImageLabel", {
			LayoutOrder = 1,
			Size = UDim2.fromOffset(math.floor(h * 0.92), math.floor(h * 0.92)),
			BackgroundTransparency = 1,
			Image = Tokens.Icon.vfx,
			ImageTransparency = mix(0),
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = z,
		}),
		T = e("TextLabel", {
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, h),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = "+VFX",
			TextSize = math.floor(h * 0.63 + 0.5),
			TextColor3 = Tokens.C.white,
			TextTransparency = mix(0),
			ZIndex = z,
		}),
	})
end

return VfxBadge
