--!strict
-- Вспышка краёв экрана при СВОЁМ убийстве (ui-sfx 01.12, референс — Revolver Arena): тёплое золото по краям,
-- центр чистый, быстрый вход и плавный уход. Один ScreenGui на всю сессию, 4 полосы-края с UIGradient
-- (прозрачность к центру) — без нарисованных кодом фигур. Ввод не блокирует (Active = false, ниже HUD).
-- Числа — UiConfig.KillFlash. Подписка: KillFlash.start(CombatClient) из CombatFxBoot.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UiConfig = require(script.Parent.Parent.Parent.arena.UiConfig)

local KillFlash = {}

local GUI_NAME = "BA_KillFlash"
local FALLOFF = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.35, 0.45),
	NumberSequenceKeypoint.new(0.7, 0.85),
	NumberSequenceKeypoint.new(1, 1),
})

type Edge = { frame: Frame, side: string }

local edges: { Edge } = {}
local tweens: { Tween } = {}
local gui: ScreenGui? = nil
local started = false

local function cfg(): any
	return (UiConfig :: any).KillFlash or {}
end

local function layout()
	local g = gui
	if not g then
		return
	end
	local size = g.AbsoluteSize
	local t = math.floor(math.min(size.X, size.Y) * (cfg().Thickness or 0.26))
	for _, ed in edges do
		local f = ed.frame
		if ed.side == "Top" then
			f.Position, f.Size = UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, t)
		elseif ed.side == "Bottom" then
			f.Position, f.Size = UDim2.new(0, 0, 1, -t), UDim2.new(1, 0, 0, t)
		elseif ed.side == "Left" then
			f.Position, f.Size = UDim2.fromOffset(0, 0), UDim2.new(0, t, 1, 0)
		else
			f.Position, f.Size = UDim2.new(1, -t, 0, 0), UDim2.new(0, t, 1, 0)
		end
	end
end

-- Градиент идёт слева направо; поворот направляет «0» (плотный край) к своей стороне экрана.
local ROTATION = { Top = 90, Bottom = -90, Left = 0, Right = 180 }

local function ensureGui(): ScreenGui?
	if gui and gui.Parent then
		return gui
	end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local old = pg:FindFirstChild(GUI_NAME)
	if old and old:IsA("ScreenGui") then
		old:Destroy() -- пересоздаём своё (на случай второй копии модуля)
	end
	local g = Instance.new("ScreenGui")
	g.Name = GUI_NAME
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 17 -- под числами урона (18) и HUD (19)
	g.Enabled = false -- включается только на время вспышки (0 стоимости в покое)
	table.clear(edges)
	for _, side in { "Top", "Bottom", "Left", "Right" } do
		local f = Instance.new("Frame")
		f.Name = side
		f.Active = false
		f.BorderSizePixel = 0
		f.BackgroundColor3 = cfg().Color or Color3.fromRGB(255, 196, 64)
		f.BackgroundTransparency = 1
		f.Selectable = false
		local grad = Instance.new("UIGradient")
		grad.Rotation = ROTATION[side]
		grad.Transparency = FALLOFF
		grad.Parent = f
		f.Parent = g
		table.insert(edges, { frame = f, side = side })
	end
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	g.Parent = pg
	gui = g
	layout()
	return g
end

local function cancel()
	for _, tw in tweens do
		tw:Cancel()
	end
	table.clear(tweens)
end

local function tweenAll(target: number, time: number, style: Enum.EasingStyle, dir: Enum.EasingDirection, delay: number): Tween?
	local last: Tween? = nil
	for _, ed in edges do
		local tw = TweenService:Create(ed.frame, TweenInfo.new(time, style, dir, 0, false, delay), { BackgroundTransparency = target })
		table.insert(tweens, tw)
		tw:Play()
		last = tw
	end
	return last
end

-- Вспышка (можно вызывать подряд: новая перезапускает с текущей яркости, не складывается).
function KillFlash.flash()
	local c = cfg()
	if c.Enabled == false then
		return
	end
	local g = ensureGui()
	if not g then
		return
	end
	cancel()
	local color = c.Color or Color3.fromRGB(255, 196, 64)
	for _, ed in edges do
		ed.frame.BackgroundColor3 = color
	end
	g.Enabled = true
	local peak = 1 - math.clamp(c.Strength or 0.6, 0, 1)
	local fin = c.FadeIn or 0.06
	-- Уход — отдельным твином ПОСЛЕ входа: твин с задержкой на то же свойство сразу отменил бы вход.
	local inTw = tweenAll(peak, fin, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0)
	if not inTw then
		return
	end
	inTw.Completed:Once(function(st: Enum.PlaybackState)
		if st ~= Enum.PlaybackState.Completed then
			return -- перезапущено новой вспышкой
		end
		table.clear(tweens)
		local out = tweenAll(1, c.FadeOut or 0.36, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, c.Hold or 0.04)
		if out then
			out.Completed:Once(function(st2: Enum.PlaybackState)
				if st2 == Enum.PlaybackState.Completed and gui then
					gui.Enabled = false
				end
			end)
		end
	end)
end

local function isLocal(model: any): boolean
	return model ~= nil and model == Players.LocalPlayer.Character
end

function KillFlash.start(combat: any)
	if started or not combat or not combat.Kill then
		return
	end
	started = true
	ensureGui()
	combat.Kill:Connect(function(killer: Model?, victim: Model?)
		if isLocal(killer) and not isLocal(victim) then
			KillFlash.flash()
		end
	end)
	-- Studio-проверка без боя: LocalPlayer:SetAttribute("BA_KillFlashTest", os.clock())
	if game:GetService("RunService"):IsStudio() then
		Players.LocalPlayer:GetAttributeChangedSignal("BA_KillFlashTest"):Connect(KillFlash.flash)
	end
end

return KillFlash
