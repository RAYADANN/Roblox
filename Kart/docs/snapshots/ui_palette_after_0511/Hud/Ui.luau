--!nonstrict
-- Ui (client, ui): builders + tweens for HUD v2 and the dev menu. Shapes and text only: nothing uploaded.
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)

local Ui = {}
Ui.Theme = Theme
Ui.White = Theme.White
Ui.Dark = Theme.Ink

function Ui.Frame(parent: Instance, name: string, size: UDim2, pos: UDim2, color: Color3?, alpha: number?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = color or Theme.Panel
	f.BackgroundTransparency = alpha or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

function Ui.Round(gui: GuiObject, r: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = r and UDim.new(0, r) or UDim.new(0.5, 0)
	c.Parent = gui
	return c
end

function Ui.Stroke(gui: GuiObject, thick: number?, color: Color3?, alpha: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thick or Theme.Stroke.Panel
	s.Color = color or Theme.Ink
	s.Transparency = alpha or 0
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = gui:IsA("TextLabel") and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border
	s.Parent = gui
	return s
end

-- vertical "toy" shading: light top, darker bottom
function Ui.Shade(gui: GuiObject, top: number?, bottom: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 1, 1):Lerp(Color3.new(0, 0, 0), bottom or 0.28))
	g.Transparency = NumberSequence.new(top or 0)
	g.Parent = gui
	return g
end

-- chunky panel: fill + thick ink outline + shading
function Ui.Panel(parent: Instance, name: string, size: UDim2, pos: UDim2, color: Color3?, radius: number?, alpha: number?): Frame
	local f = Ui.Frame(parent, name, size, pos, color or Theme.Panel, alpha or 0)
	Ui.Round(f, radius or 14)
	Ui.Stroke(f, Theme.Stroke.Panel, Theme.Ink)
	Ui.Shade(f)
	return f
end

-- text: fixed design size (scaled by the root UIScale); `fit` = shrink long text to the box
function Ui.Text(parent: Instance, name: string, text: string, size: UDim2, pos: UDim2, color: Color3?, textSize: number?, fit: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Text = text
	t.FontFace = Theme.Font
	t.TextColor3 = color or Theme.White
	t.TextSize = textSize or Theme.Size.Small
	if fit then
		t.TextScaled = true
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = textSize or Theme.Size.Small
		c.MinTextSize = 10
		c.Parent = t
	end
	t.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = (textSize or 24) >= 40 and 4 or Theme.Stroke.Text
	s.Color = Theme.Ink
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = t
	return t
end

function Ui.Circle(parent: Instance, name: string, d: number, pos: UDim2, color: Color3?, stroke: number?): Frame
	local f = Ui.Frame(parent, name, UDim2.fromOffset(d, d), pos, color or Theme.Panel, 0)
	Ui.Round(f)
	if stroke and stroke > 0 then
		Ui.Stroke(f, stroke, Theme.Ink)
	end
	return f
end

-- drawn coin (no image): gold disc, darker rim, inner face, shine
function Ui.Coin(parent: Instance, d: number, pos: UDim2): Frame
	local c = Ui.Circle(parent, "Coin", d, pos, Theme.Coin, math.max(2, d / 18))
	local face = Ui.Circle(c, "Face", d * 0.62, UDim2.fromScale(0.5, 0.5), Theme.CoinDark, 0)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	local inner = Ui.Circle(face, "Inner", d * 0.46, UDim2.fromScale(0.5, 0.56), Theme.Coin, 0)
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	local shine = Ui.Frame(c, "Shine", UDim2.fromScale(0.26, 0.16), UDim2.fromScale(0.2, 0.18), Theme.White, 0.25)
	shine.Rotation = -35
	Ui.Round(shine)
	return c
end

function Ui.Scale(gui: GuiObject): UIScale
	local s = gui:FindFirstChild("PopScale") :: UIScale?
	if not s then
		s = Instance.new("UIScale")
		s.Name = "PopScale"
		s.Parent = gui
	end
	return s
end

function Ui.Tween(obj: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- punchy appear: from → 1 with a back ease
function Ui.Pop(gui: GuiObject, from: number?, t: number?)
	local s = Ui.Scale(gui)
	s.Scale = from or 1.4
	Ui.Tween(s, t or 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- press squash: 0.92 then spring back
function Ui.Squash(gui: GuiObject)
	local s = Ui.Scale(gui)
	s.Scale = 0.9
	Ui.Tween(s, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- horizontal shake (loss / damage)
function Ui.Shake(gui: GuiObject, amp: number?, t: number?)
	local base = gui:GetAttribute("ShakeBase") or gui.Position
	gui:SetAttribute("ShakeBase", base)
	local token = os.clock()
	gui:SetAttribute("ShakeToken", token)
	task.spawn(function()
		local dur, a = t or 0.3, amp or 8
		local t0 = os.clock()
		while os.clock() - t0 < dur and gui:GetAttribute("ShakeToken") == token do
			local k = 1 - (os.clock() - t0) / dur
			gui.Position = base + UDim2.fromOffset(math.sin((os.clock() - t0) * 70) * a * k, 0)
			task.wait()
		end
		if gui:GetAttribute("ShakeToken") == token then
			gui.Position = base
			gui:SetAttribute("ShakeBase", nil)
		end
	end)
end

-- Big words: show / fade out. A TextLabel's UIStroke does NOT follow TextTransparency: fade both, then hide.
function Ui.ShowWord(t: TextLabel)
	t.Visible = true
	t.TextTransparency = 0
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then
		s.Transparency = 0
	end
end

function Ui.FadeWord(t: TextLabel, time: number, isCurrent: (() -> boolean)?)
	Ui.Tween(t, time, { TextTransparency = 1 })
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then
		Ui.Tween(s, time, { Transparency = 1 })
	end
	task.delay(time, function()
		if not isCurrent or isCurrent() then
			t.Visible = false
		end
	end)
end

-- fade a whole group (frames, text, strokes, images, viewports) then optionally destroy
function Ui.FadeGroup(root: GuiObject, time: number, destroy: boolean?)
	local function fade(o: Instance)
		if o:IsA("TextLabel") then
			Ui.Tween(o, time, { TextTransparency = 1 })
		elseif o:IsA("ImageLabel") then
			Ui.Tween(o, time, { ImageTransparency = 1 })
		elseif o:IsA("ViewportFrame") then
			Ui.Tween(o, time, { ImageTransparency = 1 })
		elseif o:IsA("UIStroke") then
			Ui.Tween(o, time, { Transparency = 1 })
		end
		if o:IsA("GuiObject") and o.BackgroundTransparency < 1 then
			Ui.Tween(o, time, { BackgroundTransparency = 1 })
		end
	end
	fade(root)
	for _, d in root:GetDescendants() do
		fade(d)
	end
	if destroy then
		task.delay(time + 0.05, function()
			root:Destroy()
		end)
	end
end

-- ============================================================================================================
-- AnimeTycoon style builders (05.11). HUD modules use these; the builders above stay for the dev menu.
-- Look = AnimeTycoon HUD: FredokaOne white text with a pure black outline, money green with a dark green
-- outline, dark navy chips with thin borders (theme.luau), stud tiles/buttons, black 50 % windows with the purple
-- stud title bar (ShopWindow), hover 1.06 / press 0.94, pop 1.14, modal in 0.28 s Back.
-- ============================================================================================================
local AT = Theme.AT
Ui.AT = AT

local function strokeFor(textSize: number): number
	return math.max(1.5, math.floor(textSize * AT.Hud.strokeShare * 2 + 0.5) / 2)
end
Ui.StrokeFor = strokeFor

-- HUD label: FredokaOne + black Bevel outline (StrokeText / HudIcon label)
function Ui.Label(parent: Instance, name: string, text: string, size: UDim2, pos: UDim2, color: Color3?, textSize: number?, fit: boolean?, strokeColor: Color3?): TextLabel
	local ts = textSize or AT.Text.Small
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Text = text
	t.FontFace = AT.Font.hud
	t.TextColor3 = color or AT.Hud.titleWhite
	t.TextSize = ts
	if fit then
		t.TextScaled = true
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = ts
		c.MinTextSize = 8
		c.Parent = t
	end
	local s = Instance.new("UIStroke")
	s.Thickness = strokeFor(ts)
	s.Color = strokeColor or AT.Hud.titleShadow
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = t
	t.Parent = parent
	return t
end

-- money text: green with the dark green outline (MoneyDisplay)
function Ui.Money(t: TextLabel): TextLabel
	t.TextColor3 = AT.Hud.titleWhite
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then
		s.Color = AT.Hud.moneyStroke
	end
	local g = t:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Color = ColorSequence.new(AT.Hud.moneyGreen, AT.Hud.moneyGreen2 or AT.Hud.moneyGreen) -- shop «Cash» green (UiTheme)
	g.Rotation = 90
	g.Parent = t
	return t
end

-- title with the black drop shadow (ShopHeader: Shadow text under Title). Returns holder, main label.
function Ui.Title(parent: Instance, name: string, text: string, size: UDim2, pos: UDim2, color: Color3?, textSize: number?): (Frame, TextLabel)
	local ts = textSize or AT.Text.Big
	local holder = Ui.Frame(parent, name, size, pos, nil, 1)
	local off = math.max(2, math.floor(ts * AT.Hud.shadowShare + 0.5))
	local sh = Ui.Label(holder, "Shadow", text, UDim2.fromScale(1, 1), UDim2.fromOffset(0, off), AT.Hud.titleShadow, ts, true)
	sh:FindFirstChildOfClass("UIStroke").Thickness = strokeFor(ts) + 1
	local t = Ui.Label(holder, "Main", text, UDim2.fromScale(1, 1), UDim2.new(), color, ts, true)
	t.ZIndex = 2
	t:GetPropertyChangedSignal("Text"):Connect(function()
		sh.Text = t.Text
	end)
	return holder, t
end

-- dark navy chip (ResourceChip / Toast): bgChip, radius 10, thin dockBorder outline
function Ui.Chip(parent: Instance, name: string, size: UDim2, pos: UDim2, color: Color3?, alpha: number?, radius: number?): Frame
	local f = Ui.Frame(parent, name, size, pos, color or AT.Colors.bgChip, alpha or 0)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or AT.Radius.chip)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Name = "Border"
	s.Color = AT.Colors.dockBorder
	s.Transparency = AT.EdgeT or 0 -- light rim like the shop pill (UiTheme.Alpha.Edge)
	s.Thickness = AT.Stroke.medium
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	return f
end

-- thin vertical accent bar on the left of a chip (ResourceChip Bar)
function Ui.AccentBar(chip: Frame, color: Color3): Frame
	local b = Ui.Frame(chip, "Accent", UDim2.new(0, 3, 1, -10), UDim2.new(0, 7, 0.5, 0), color, 0)
	b.AnchorPoint = Vector2.new(0, 0.5)
	Ui.Round(b)
	return b
end

-- stud tile (AnimeTycoon stud buttons: buttonFace / buyMoney / buyYellow …) in any colour:
-- fill + tiled studs + darker bottom + black outline
function Ui.Stud(parent: Instance, name: string, size: UDim2, pos: UDim2, color: Color3, radius: number?, tile: number?): Frame
	local f = Ui.Frame(parent, name, size, pos, color, 0)
	local r = radius or AT.Radius.stud
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = f
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.82, Color3.fromRGB(222, 222, 222)),
		ColorSequenceKeypoint.new(0.83, Color3.fromRGB(165, 165, 165)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 150, 150)),
	})
	g.Parent = f
	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Image = AT.Assets.studs
	studs.ScaleType = Enum.ScaleType.Tile
	local ts = (tile or 20) * (AT.StudTileK or 1) -- Daniil's tile holds 4×4 studs (UiTheme.Assets.Dots)
	studs.TileSize = UDim2.fromOffset(ts, ts)
	studs.ImageTransparency = 0.1
	studs.Size = UDim2.fromScale(1, 1)
	studs.Parent = f
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, r)
	sc.Parent = studs
	local s = Instance.new("UIStroke")
	s.Name = "Outline"
	s.Color = AT.Hud.titleShadow
	s.Thickness = AT.Stroke.tile
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	return f
end

-- image of one of Daniil's AnimeTycoon assets
function Ui.Image(parent: Instance, name: string, image: string, size: UDim2, pos: UDim2, scaleType: Enum.ScaleType?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.Image = image
	i.ScaleType = scaleType or Enum.ScaleType.Fit
	i.Size = size
	i.Position = pos
	i.Parent = parent
	return i
end

-- AnimeTycoon window (ShopWindow): black 50 % body, black outline, purple stud title bar with a shadowed title.
-- Returns window, body frame (under the bar), title label.
function Ui.Window(parent: Instance, name: string, size: UDim2, pos: UDim2, title: string, barH: number?): (Frame, Frame, TextLabel)
	local h = barH or 52
	local w = Ui.Frame(parent, name, size, pos, AT.Hud.windowBg, AT.Hud.windowBgTransparency)
	local s = Instance.new("UIStroke")
	s.Color = AT.Hud.titleShadow
	s.Thickness = AT.Stroke.thick + 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = w
	local bar = Ui.Image(w, "Bar", AT.Assets.titleBar, UDim2.new(1, 0, 0, h), UDim2.new(), Enum.ScaleType.Stretch)
	local bs = Instance.new("UIStroke")
	bs.Color = AT.Hud.titleShadow
	bs.Thickness = AT.Stroke.thick + 1
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Parent = bar
	local _, t = Ui.Title(bar, "Title", title, UDim2.new(1, -24, 1, -10), UDim2.fromOffset(12, 2), AT.Hud.titleWhite, math.floor(h * 0.62))
	local body = Ui.Frame(w, "Body", UDim2.new(1, 0, 1, -h), UDim2.fromOffset(0, h), nil, 1)
	return w, body, t
end

-- hover 1.06 / press 0.94 (useHoverPress) on `target`'s own UIScale "Hover"
function Ui.HoverPress(button: GuiButton, target: GuiObject)
	local s = target:FindFirstChild("Hover") :: UIScale?
	if not s then
		s = Instance.new("UIScale")
		s.Name = "Hover"
		s.Parent = target
	end
	local hovering = false
	local function go(v: number, info: TweenInfo)
		TweenService:Create(s, info, { Scale = v }):Play()
	end
	button.MouseEnter:Connect(function()
		hovering = true
		go(AT.Motion.HOVER_SCALE, AT.Motion.HOVER)
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		go(1, AT.Motion.HOVER)
	end)
	button.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			go(AT.Motion.PRESS_SCALE, AT.Motion.PRESS)
		end
	end)
	button.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			go(hovering and AT.Motion.HOVER_SCALE or 1, AT.Motion.PRESS)
		end
	end)
end

-- modal / panel appear (MODAL_IN 0.28 s Back from 0.6)
-- 05.11: the shop's open — fade + scale 0.92 → 1 Back (Shared.UiTheme.Appear)
function Ui.Appear(gui: GuiObject)
	Theme.UiTheme.Appear(gui)
end

return Ui
