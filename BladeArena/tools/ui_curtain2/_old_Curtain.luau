--!strict
-- Переход-«шторки» (ui-victory 27.11, Daniil: не затемнение, а панели съезжаются и раздвигаются).
-- Две тёмные панели кита (Tokens.C.panel) с косым стыком съезжаются к центру (Back Out — лёгкий «удар»),
-- в стыке — наша иконка ножа и подпись; раздвигаются (Quint InOut). Работа идёт ПОД закрытыми шторками:
-- запрос на сервер уходит одновременно с закрытием — переход не добавляет ожидания, а прячет его.
-- API: close(label?) / open() / cover(fn, label?) / isClosed(). Свой ScreenGui поверх всего UI.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Tokens = require(script.Parent.Parent.kit.Tokens)
local Sfx = require(script.Parent.Parent.kit.Sfx)

local Curtain = {}

Curtain.CloseTime = 0.26 -- с: съезжаются (Back Out)
Curtain.OpenTime = 0.34 -- с: раздвигаются (Quint InOut)
Curtain.MinHold = 0.08 -- с: минимум закрытыми (стык читается, не мигает)
local SLANT = 14 -- град: наклон стыка
local OVER = 1.8 -- панели выше экрана в OVER раз (наклон не открывает углы на 4:3 … 21:9)

type Gui = {
	gui: ScreenGui,
	left: Frame,
	right: Frame,
	center: Frame,
	icon: TextLabel,
	logoStroke: UIStroke,
	label: TextLabel,
	scale: UIScale,
}

local g: Gui? = nil
local closed = false
local closedAt = 0
local seq = 0
local tweens: { Tween } = {}

local function panel(name: string, side: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
	f.Size = UDim2.fromScale(0.75, OVER)
	f.BackgroundColor3 = Tokens.C.panel
	f.BorderSizePixel = 0
	f.Rotation = SLANT
	f.ZIndex = 1
	-- глубина: к стыку панель светлее (фактура кита: panel → row), край стыка — зелёная кромка кита
	local grad = Instance.new("UIGradient")
	grad.Rotation = if side < 0 then 0 else 180
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Tokens.C.panel),
		ColorSequenceKeypoint.new(0.7, Tokens.C.row),
		ColorSequenceKeypoint.new(0.968, Tokens.C.rowStroke),
		ColorSequenceKeypoint.new(0.972, Tokens.C.tabBar),
		ColorSequenceKeypoint.new(1, Tokens.C.tabBar),
	})
	grad.Parent = f
	return f
end

local function ensure(): Gui?
	if g and g.gui.Parent then
		return g
	end
	local player = Players.LocalPlayer
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "BA_Curtain"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1000
	gui.Enabled = false

	local left = panel("Left", -1)
	local right = panel("Right", 1)
	left.Parent = gui
	right.Parent = gui

	-- центр: крупная надпись BLADE ARENA (ExtraBold кита) + мелкая подпись (ARENA / LOBBY / RESULTS) под ней
	local center = Instance.new("Frame")
	center.Name = "Center"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromScale(0.86, 0.4)
	center.BackgroundTransparency = 1
	center.ZIndex = 5
	local scale = Instance.new("UIScale")
	scale.Parent = center
	center.Parent = gui

	local icon = Instance.new("TextLabel")
	icon.Name = "Logo"
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.42)
	icon.Size = UDim2.fromScale(1, 0.56)
	icon.BackgroundTransparency = 1
	icon.FontFace = Tokens.Font.ExtraBold
	icon.TextScaled = true
	icon.TextColor3 = Tokens.C.textMain
	icon.Text = Tokens.spaced("BLADE ARENA")
	icon.Rotation = -SLANT * 0.35
	icon.ZIndex = 6
	local logoStroke = Instance.new("UIStroke")
	logoStroke.Name = "LogoStroke"
	logoStroke.Thickness = 5
	logoStroke.Color = Tokens.C.outline
	logoStroke.Parent = icon
	icon.Parent = center

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromScale(0.5, 0.74)
	label.Size = UDim2.fromScale(0.5, 0.12)
	label.BackgroundTransparency = 1
	label.FontFace = Tokens.Font.ExtraBold
	label.TextScaled = true
	label.TextColor3 = Tokens.C.textSecondary
	label.Text = ""
	label.ZIndex = 6
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Tokens.C.outline
	stroke.Parent = label
	label.Parent = center

	gui.Parent = pg
	g = { gui = gui, left = left, right = right, center = center, icon = icon, logoStroke = logoStroke, label = label, scale = scale }
	return g
end

local function stopAll()
	for _, t in tweens do
		t:Cancel()
	end
	table.clear(tweens)
end

local function tween(obj: Instance, info: TweenInfo, props: { [string]: any })
	local t = TweenService:Create(obj, info, props)
	table.insert(tweens, t)
	t:Play()
end

-- Положения: открыто — панели за краями экрана, закрыто — стык в центре.
local OPEN_L = UDim2.fromScale(-0.32, 0.5)
local OPEN_R = UDim2.fromScale(1.32, 0.5)
local SHUT_L = UDim2.fromScale(0.505, 0.5)
local SHUT_R = UDim2.fromScale(0.495, 0.5)

-- Закрыть шторки. label — подпись в стыке (капс, напр. «ARENA» / «LOBBY»).
function Curtain.close(label: string?)
	local c = ensure()
	if not c then
		return
	end
	seq += 1
	stopAll()
	if not closed then
		c.left.Position = OPEN_L
		c.right.Position = OPEN_R
		c.scale.Scale = 0.6
		c.icon.TextTransparency = 1
		c.logoStroke.Transparency = 1
		c.label.TextTransparency = 1
		local st = c.label:FindFirstChildOfClass("UIStroke")
		if st then
			st.Transparency = 1
		end
		Sfx.play("vfx_whoosh", 1.15)
	end
	c.label.Text = Tokens.spaced(string.upper(label or ""))
	c.gui.Enabled = true
	closed = true
	closedAt = os.clock()
	local inT = TweenInfo.new(Curtain.CloseTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0)
	tween(c.left, inT, { Position = SHUT_L })
	tween(c.right, TweenInfo.new(Curtain.CloseTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.03), { Position = SHUT_R })
	local popT = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, Curtain.CloseTime * 0.6)
	tween(c.scale, popT, { Scale = 1 })
	tween(c.icon, popT, { TextTransparency = 0 })
	tween(c.logoStroke, popT, { Transparency = 0 })
	tween(c.label, popT, { TextTransparency = 0 })
	local st = c.label:FindFirstChildOfClass("UIStroke")
	if st then
		tween(st, popT, { Transparency = 0 })
	end
	task.delay(Curtain.CloseTime * 0.85, function()
		if closed then
			Sfx.play("blade_draw", 1.1)
		end
	end)
end

-- Раздвинуть (не раньше MinHold после полного закрытия).
function Curtain.open()
	local c = g
	if not c or not closed then
		return
	end
	closed = false
	seq += 1
	local my = seq
	local wait = math.max(0, closedAt + Curtain.CloseTime + Curtain.MinHold - os.clock())
	task.delay(wait, function()
		if seq ~= my then
			return
		end
		stopAll()
		Sfx.play("vfx_whoosh", 1.35)
		local outT = TweenInfo.new(Curtain.OpenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
		tween(c.left, outT, { Position = OPEN_L })
		tween(c.right, outT, { Position = OPEN_R })
		local fade = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(c.scale, fade, { Scale = 0.85 })
		tween(c.icon, fade, { TextTransparency = 1 })
		tween(c.logoStroke, fade, { Transparency = 1 })
		tween(c.label, fade, { TextTransparency = 1 })
		local st = c.label:FindFirstChildOfClass("UIStroke")
		if st then
			tween(st, fade, { Transparency = 1 })
		end
		task.delay(Curtain.OpenTime + 0.02, function()
			if seq == my and not closed then
				c.gui.Enabled = false
			end
		end)
	end)
end

function Curtain.isClosed(): boolean
	return closed
end

-- Закрыть → (когда закрылись) fn() → открыть. Для смены кадра без затемнения (подиум ↔ матч).
function Curtain.cover(fn: () -> (), label: string?)
	Curtain.close(label)
	local my = seq
	task.delay(Curtain.CloseTime + 0.02, function()
		if seq ~= my then
			fn()
			return
		end
		local ok, err = pcall(fn)
		if not ok then
			warn("[Curtain] cover: " .. tostring(err))
		end
		Curtain.open()
	end)
end

return Curtain
