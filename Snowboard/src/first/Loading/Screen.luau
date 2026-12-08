--!strict
-- Loading.Screen (loading v3 12.11, v4 17.11): base of the 2D loading screen + one look (Config.VARIANT = "A".."F").
-- Base owns: ScreenGui, content scaled to the screen height (design height Config.DesignHeight), the progress block
-- (status · % · bar with a board slider · one tip), the loop (one Heartbeat), Complete / FadeOut / Destroy.
-- A variant module (Loading/Variants/<X>) owns everything else: background, hero art, title, its own motion:
--   V.theme = { font, ink, status, percent, tip, barBg, barStroke, fill = {3 colours}, slider = {colours}, pos, width, rot }
--   V.build(self, root, content)  — make the art (root = full screen layer, content = scaled design-px layer)
--   V.step(self, t, dt, W, H)      — animate (W, H = content size in design px)
--   V.complete(self)?              — optional flourish at 100 %
-- No images, no ViewportFrame: Frames + UIGradient + UIStroke + text only. Everything time-based (never waits on tweens).
-- Preview (Studio Edit, screenshots): Screen.new({ parent = <Frame>, variant = "B", preview = true }) builds into that
-- frame instead of PlayerGui (size of that frame = the "screen").
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)
local new, rgb = Kit.new, Kit.rgb

local Screen = {}
Screen.__index = Screen

local function tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props):Play()
end
Screen.tween = tween

export type Opts = { parent: Instance?, variant: string?, preview: boolean?, viewport: Vector2? }

function Screen.new(opts: Opts?)
	local o: Opts = opts or {}
	local self = setmetatable({}, Screen) :: any
	local variants = script.Parent:WaitForChild("Variants")
	local mod = variants:FindFirstChild(o.variant or Config.VARIANT) or variants:FindFirstChild("A")
	local V = require(mod :: ModuleScript) :: any
	self.V = V
	self.preview = o.preview == true
	self.vpOverride = o.viewport -- preview: logical screen size when the preview frame sits under a UIScale
	local th = V.theme

	local root
	if o.parent then
		root = new("Frame", { Name = "LoadingPreview", BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Parent = o.parent })
		self.gui = root
	else
		local gui = new("ScreenGui", {
			Name = "SnowLoading", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None,
		})
		self.gui = gui
		root = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	end
	self.root = root

	-- content: size 1/k of the screen, scaled by k → equals the screen; offsets are design px, scale = screen fraction
	local content = new("Frame", {
		Name = "Content", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = root,
	})
	self.k = 1
	self.scale = new("UIScale", { Parent = content })
	self.content = content
	self.shake = Vector2.zero -- variants may set a screen-shake offset (design px)
	self.born = os.clock()

	V.build(self, root, content)

	-- progress block: status · % · bar · tip
	local W = th.width
	-- v4 (17.11): optional theme sizes (defaults = v3 look): barH, barPad, barStrokeT, barCorner, statusSize, percentSize,
	-- tipSize, percentFmt ("%d%%"), readyText (shown in the % label at 100 %); V.layout(self, block)? repositions parts.
	local barH, pad = th.barH or 26, th.barPad or 4
	self.pad = pad
	local block = new("Frame", {
		Name = "Progress", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = th.pos, Rotation = th.rot or 0,
		Size = UDim2.fromOffset(W, 120), ZIndex = 60, Parent = content,
	})
	self.block = block
	self.status = Kit.label("WARMING UP", th.statusSize or 22, th.font, { Name = "Status", Position = UDim2.fromOffset(2, 0), ZIndex = 61, TextColor3 = th.status, Parent = block })
	self.percent = Kit.label(string.format(th.percentFmt or "%d%%", 0), th.percentSize or 30, th.font, { Name = "Percent", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, -6), ZIndex = 61, TextColor3 = th.percent, Parent = block })
	for _, l in { self.status, self.percent } do
		(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = th.ink
	end
	local track = new("Frame", {
		Name = "Bar", Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, barH), BackgroundColor3 = th.barBg, BackgroundTransparency = th.barBgT or 0.15,
		ZIndex = 61, Parent = block,
	}, { Kit.corner(th.barCorner), new("UIStroke", { Color = th.barStroke, Transparency = 0.1, Thickness = th.barStrokeT or 3 }) })
	self.track = track
	self.fill = new("Frame", { Name = "Fill", Position = UDim2.fromOffset(pad, pad), Size = UDim2.new(0, 0, 1, -2 * pad), BackgroundColor3 = Kit.WHITE, ZIndex = 62, Parent = track }, {
		Kit.corner(if th.barCorner then math.max(0, th.barCorner - pad) else nil), new("UIGradient", { Rotation = 90, Color = Kit.spread(th.fill) }),
	})
	-- moving shine on the fill
	self.fillShine = new("UIGradient", {
		Transparency = Kit.numSeq({ { 0, 1 }, { 0.42, 1 }, { 0.5, 0.55 }, { 0.58, 1 }, { 1, 1 } }), Parent = new("Frame", {
			Name = "Shine", BackgroundColor3 = Kit.WHITE, BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 63, Parent = self.fill,
		}, { Kit.corner(if th.barCorner then math.max(0, th.barCorner - pad) else nil) }),
	})
	if Config.BarSlider then -- ui-phone v2: off (Daniil: «убери сноуборд на линии загрузки»)
		local slider = Kit.board(58, 15, th.slider, th.ink, 2.5)
		slider.Name = "Slider"
		slider.AnchorPoint = Vector2.new(0.5, 1)
		slider.ZIndex = 64
		slider.Parent = track
		self.slider = slider
	end
	self.tipText = Kit.label("", th.tipSize or 21, th.font, {
		Name = "Tip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(math.max(W, 520), 0),
		AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, ZIndex = 61, TextColor3 = th.tip, Parent = block,
	})
	;(self.tipText:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = th.ink
	self.tipIndex = math.random(1, #Config.Tips)
	self.tipText.Text = Config.Tips[self.tipIndex]
	self.tipAt = os.clock()
	self.shown = 0
	if V.layout then
		V.layout(self, block)
	end

	if not o.parent then
		self.gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	if not self.preview then
		self.conn = RunService.Heartbeat:Connect(function(dt)
			self:_step(math.min(dt, 0.1))
		end)
	end
	self:_step(0)
	return self
end

function Screen._step(self: any, dt: number, tOverride: number?)
	local vp = self.vpOverride or self.root.AbsoluteSize
	if vp.Y < 1 then
		local cam = workspace.CurrentCamera
		vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	end
	local k = math.clamp(vp.Y / Config.DesignHeight, Config.ScaleMin, Config.ScaleMax)
	if k ~= self.k then
		self.k = k
		self.scale.Scale = k
		self.content.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	local t = tOverride or os.clock()
	self.t = t
	self.V.step(self, t, dt, vp.X / k, vp.Y / k)
	self.content.Position = UDim2.new(0.5, self.shake.X * k, 0.5, self.shake.Y * k)

	-- bar slider bobs at the fill end, shine runs along the fill
	local v = math.clamp(self.shown, 0, 1)
	if self.slider then
		self.slider.Position = UDim2.new(v, 4 - 8 * v, 0, 4 + math.sin(t * 6) * 1.5)
		self.slider.Rotation = -8 + math.sin(t * 3) * 4
	end
	self.fillShine.Offset = Vector2.new(((t * 0.6) % 1.6) - 0.8, 0)
	-- tip crossfade
	if t - self.tipAt > Config.TipTime then
		self.tipAt = t
		self.tipIndex = self.tipIndex % #Config.Tips + 1
		local l = self.tipText :: TextLabel
		l.Text = Config.Tips[self.tipIndex]
		if not self.preview then
			l.TextTransparency = 1
			tween(l, 0.3, { TextTransparency = 0 })
		end
	end
end

function Screen.SetProgress(self: any, p: number, status: string, elapsed: number)
	-- big models finish in bursts: a soft time floor keeps the bar moving (never above SoftCap until really loaded);
	-- displayed value chases the target smoothly and never goes back
	local target = math.max(p, Config.SoftCap * (1 - math.exp(-elapsed / Config.SoftTime)))
	self.shown = math.max(self.shown, self.shown + (target - self.shown) * 0.12)
	self:_bar()
	self.status.Text = status
end

function Screen._bar(self: any)
	local v = math.clamp(self.shown, 0, 1)
	self.fill.Size = UDim2.new(v, -2 * self.pad * v, 1, -2 * self.pad)
	self.percent.Text = string.format(self.V.theme.percentFmt or "%d%%", math.floor(v * 100 + 0.5))
end

function Screen.Complete(self: any)
	self.shown = 1
	self:_bar()
	self.status.Text = "READY!"
	if self.V.theme.readyText then
		self.percent.Text = self.V.theme.readyText
	end
	if self.V.complete then
		self.V.complete(self)
	end
end

-- fades the whole screen out over t seconds, then destroys it (time-based, never waits on a tween)
function Screen.FadeOut(self: any, t: number)
	local group = new("CanvasGroup", { Name = "Fade", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = self.gui })
	self.root.Parent = group
	tween(group, t, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(t + 0.05, function()
		self:Destroy()
	end)
end

function Screen.Destroy(self: any)
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	self.gui:Destroy()
end

return Screen
