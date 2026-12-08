--!strict
-- Loading.Overlay (cutscene 18.11): the only UI over the lobby flyover — sticker logo SNOWBOARD / UNIVERSE (same as
-- variant D) at the top and a thin progress bar with the percent at the bottom. No background, no art.
-- Owns its own Heartbeat: pulls (progress, elapsed) from a getter, smooths it like Screen (soft floor, never goes back).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)
local new, rgb, WHITE = Kit.new, Kit.rgb, Kit.WHITE

local INK = rgb(30, 10, 60) -- variant D ink
local BAR_W, BAR_H = 520, 8 -- design px

local Overlay = {}
Overlay.__index = Overlay

function Overlay.new(shown: number, getter: () -> (number, number, string?))
	local self = setmetatable({}, Overlay) :: any
	self.shown = shown
	self.getter = getter
	local gui = new("ScreenGui", {
		Name = "SnowLoadingCut", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.None,
	})
	self.gui = gui
	local group = new("CanvasGroup", { Name = "Fade", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	self.group = group
	local content = new("Frame", {
		Name = "Content", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), Parent = group,
	})
	self.content = content
	self.scale = new("UIScale", { Parent = content })
	self.k = 1
	-- logo (variant D stickers, a bit smaller: the lobby is the hero here)
	self.t1 = Kit.sticker(content, "SNOWBOARD", 84, { rgb(170, 245, 255), rgb(70, 190, 255), rgb(40, 110, 240) }, INK, 30)
	self.t2 = Kit.sticker(content, "UNIVERSE", 58, { rgb(255, 245, 140), rgb(255, 190, 50), rgb(255, 110, 60) }, INK, 30)
	-- thin bar + percent
	local track = new("Frame", {
		Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.fromOffset(BAR_W, BAR_H),
		BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 40, Parent = content,
	}, { Kit.corner(), new("UIStroke", { Color = WHITE, Transparency = 0.25, Thickness = 2 }) })
	self.fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 41, Parent = track }, {
		Kit.corner(), new("UIGradient", { Color = Kit.spread({ rgb(150, 255, 230), rgb(70, 220, 255), rgb(40, 150, 255) }) }),
	})
	self.percent = Kit.label("0%", 22, Kit.FREDOKA, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6), ZIndex = 42, Parent = track })
	;(self.percent:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
	-- loading-dataready: profile message over the bar (empty normally; getter's 3rd value)
	self.status = Kit.label("", 22, Kit.FREDOKA, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -34), ZIndex = 42, Parent = track })
	;(self.status:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = INK
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	self.conn = RunService.Heartbeat:Connect(function()
		self:_step()
	end)
	self:_step()
	return self
end

function Overlay._step(self: any)
	local cam = workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local k = math.clamp(vp.Y / Config.DesignHeight, Config.ScaleMin, Config.ScaleMax)
	if k ~= self.k then
		self.k = k
		self.scale.Scale = k
		self.content.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	local t = os.clock()
	self.t1.Position = UDim2.new(0.5, 0, 0.11, math.sin(t * 1.4) * 3)
	self.t2.Position = UDim2.new(0.5, 26, 0.215, math.sin(t * 1.4 + 0.7) * 3)
	self.t1.Rotation = -3 + math.sin(t * 1.1) * 1.2
	self.t2.Rotation = -3 + math.sin(t * 1.1 + 0.5) * 1.2
	if not self.done then
		local p, elapsed, msg = self.getter()
		self.status.Text = msg or ""
		local target = math.max(p, Config.SoftCap * (1 - math.exp(-elapsed / Config.SoftTime)))
		self.shown = math.max(self.shown, self.shown + (target - self.shown) * 0.12)
	end
	local v = math.clamp(self.shown, 0, 1)
	self.fill.Size = UDim2.fromScale(v, 1)
	self.percent.Text = string.format("%d%%", math.floor(v * 100 + 0.5))
end

function Overlay.Complete(self: any)
	self.done = true
	self.shown = 1
	self.status.Text = ""
	self:_step()
end

-- time-based fade, then destroy (never waits on Tween.Completed)
function Overlay.FadeOut(self: any, t: number)
	TweenService:Create(self.group, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 }):Play()
	task.delay(t + 0.05, function()
		self:Destroy()
	end)
end

function Overlay.Destroy(self: any)
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	self.gui:Destroy()
end

return Overlay
