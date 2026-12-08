--!strict
-- 3D-звезда уровня (как в списке сервера RA) и значок устройства (ПК / телефон). Рендеры Blender: tools/blender/ui_icons/i_level.py,
-- загружены Open Cloud на аккаунт Daniil. Цвет по диапазонам A9: 1–9 белая, 10–29 зелёная, 30–49 синяя, 50–69 фиолетовая, 70+ оранжевая.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Txt = require(script.Parent.Txt)
local e = React.createElement

local LevelStar = {}

local STAR = {
	white = "rbxassetid://99330225191545",
	green = "rbxassetid://74239377518790",
	blue = "rbxassetid://85737611581381",
	purple = "rbxassetid://104315428262347",
	orange = "rbxassetid://132043437612514",
}
LevelStar.Device = {
	pc = "rbxassetid://122280736940884",
	phone = "rbxassetid://125122115799089",
}

function LevelStar.tier(lv: number): string
	if lv >= 70 then
		return "orange"
	elseif lv >= 50 then
		return "purple"
	elseif lv >= 30 then
		return "blue"
	elseif lv >= 10 then
		return "green"
	end
	return "white"
end

-- Звезда с числом поверх. props.size — сторона в px.
function LevelStar.Star(props: { level: number, size: number?, position: UDim2?, anchor: Vector2? })
	local s = props.size or 40
	local txt = tostring(props.level)
	return e("ImageLabel", {
		Name = "LevelStar",
		AnchorPoint = props.anchor,
		Position = props.position,
		Size = UDim2.fromOffset(s, s),
		BackgroundTransparency = 1,
		Image = STAR[LevelStar.tier(props.level)],
	}, {
		N = e(Txt.T, {
			text = txt,
			size = if #txt >= 3 then math.floor(s * 0.30) else math.floor(s * 0.38),
			stroke = 1.5,
			box = UDim2.fromScale(1, 1),
		}),
	})
end

function LevelStar.DeviceIcon(props: { device: string?, size: number?, position: UDim2?, anchor: Vector2? })
	local id = (LevelStar.Device :: any)[props.device or ""]
	if not id then
		return nil
	end
	local s = props.size or 26
	return e("ImageLabel", {
		Name = "Device",
		AnchorPoint = props.anchor,
		Position = props.position,
		Size = UDim2.fromOffset(s, s),
		BackgroundTransparency = 1,
		Image = id,
	})
end

return LevelStar
