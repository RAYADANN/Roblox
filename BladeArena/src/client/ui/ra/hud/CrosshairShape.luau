--!strict
-- Форма прицела по настройкам игрока (Settings → Crosshair, ui-settings 22.11): стиль Cross / Cross + dot / Dot / T-shape,
-- цвет, длина / толщина / зазор / непрозрачность, обводка, точка в центре, отдача при броске (kick — binding px к зазору).
-- Один компонент и для HUD (Crosshair.luau), и для живого превью в окне Settings. Размеры — design px холста.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)

local e = React.createElement

export type Props = {
	cfg: any, -- SettingsSchema.Settings.crosshair
	kick: any?, -- React binding (number, px к зазору) или nil
	scale: number?,
	zIndex: number?,
}

local OUTLINE = Color3.fromHex("#14161C")

local function CrosshairShape(props: Props)
	local c = props.cfg
	local k = props.scale or 1
	local len = SettingsSchema.crossSize(c.size) * k
	local th = math.max(1, math.floor(SettingsSchema.crossThickness(c.thickness) * k + 0.5))
	local gap = SettingsSchema.crossGap(c.gap) * k
	local alpha = 1 - SettingsSchema.crossOpacity(c.opacity)
	local color = SettingsSchema.CrosshairColors[c.color] or Color3.new(1, 1, 1)
	local kick = props.kick
	local stroke = if c.outline then e("UIStroke", { Color = OUTLINE, Thickness = 1, Transparency = 0.25 + 0.75 * alpha }) else nil

	local function bar(name: string, dx: number, dy: number)
		-- dx/dy — направление штриха от центра; центр штриха на расстоянии gap + len/2
		local w = if dx ~= 0 then len else th
		local h = if dy ~= 0 then len else th
		local function pos(extra: number): UDim2
			local d = gap + extra + len / 2
			return UDim2.new(0.5, math.floor(dx * d + 0.5), 0.5, math.floor(dy * d + 0.5))
		end
		return e("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = if kick then kick:map(pos) else pos(0),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = color,
			BackgroundTransparency = alpha,
			BorderSizePixel = 0,
			ZIndex = props.zIndex,
		}, { S = stroke })
	end

	local kids: { [string]: any } = {}
	local style = c.style
	if style ~= "Dot" then
		if style ~= "T" then
			kids.Up = bar("Up", 0, -1)
		end
		kids.Down = bar("Down", 0, 1)
		kids.Left = bar("Left", -1, 0)
		kids.Right = bar("Right", 1, 0)
	end
	if style == "Dot" or style == "CrossDot" or c.dot then
		local d = if style == "Dot" then math.max(th + 2, math.floor(len * 0.4)) else th + 1
		kids.Dot = e("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(d, d),
			BackgroundColor3 = color,
			BackgroundTransparency = alpha,
			BorderSizePixel = 0,
			ZIndex = props.zIndex,
		}, {
			C = if style == "Dot" then e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) else nil,
			S = if c.outline then e("UIStroke", { Color = OUTLINE, Thickness = 1, Transparency = 0.25 + 0.75 * alpha }) else nil,
		})
	end
	return e("Frame", {
		Name = "CrosshairShape",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(2, 2),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, kids)
end

return CrosshairShape
