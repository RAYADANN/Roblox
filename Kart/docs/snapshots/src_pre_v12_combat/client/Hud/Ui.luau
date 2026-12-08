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

return Ui
