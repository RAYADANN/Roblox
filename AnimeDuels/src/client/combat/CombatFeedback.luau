--!strict
-- Отклик боя: звук (заглушки), временный HUD боя (прицел, хит-маркер, надписи, затемнение
-- Ink Veil), хит-стоп анимаций, вибрация. Финальный вид HUD делает ui — здесь простой
-- изолированный слой "CombatFeedbackGui", его можно выключить: CombatFeedback.setHudEnabled(false).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local SoundDatabase = require(ReplicatedStorage.shared.data.SoundDatabase)
local SoundManager = require(script.Parent.Parent.core.SoundManager)
local HapticsManager = require(script.Parent.Parent.core.HapticsManager)

local CombatFeedback = {}

-- Звуки боя — id "combat_*" в SoundDatabase (добавит sound после «да» Daniil):
-- combat_shot, combat_slash, combat_throw, combat_charge, combat_hit, combat_kill, combat_deflect,
-- combat_clash, combat_swap, combat_technique, combat_rejected, combat_reload.
-- Пока id нет в базе — тишина (стартовые vfx_* id в Studio не грузятся, не используем).

local rng = Random.new()
local gui: ScreenGui? = nil
local crosshair: Frame? = nil
local hitMarker: TextLabel? = nil
local callout: TextLabel? = nil
local blind: Frame? = nil
local hudEnabled = true

function CombatFeedback.sound(id: string, pitchJitter: number?)
	if SoundDatabase[id] == nil then
		return
	end
	local key = id
	local j = pitchJitter or 0.06
	SoundManager.playWithPitch(key, 1 + rng:NextNumber(-j, j))
end

function CombatFeedback.haptic(strength: number, duration: number?)
	HapticsManager.pulse(strength, duration)
end

local function label(name: string, parent: Instance, size: UDim2, pos: UDim2, textSize: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = size
	l.Position = pos
	l.Font = Enum.Font.GothamBlack
	l.TextSize = textSize
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.3
	l.TextTransparency = 1
	l.Text = ""
	l.Parent = parent
	return l
end

function CombatFeedback.mount()
	if gui then
		return
	end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local g = Instance.new("ScreenGui")
	g.Name = "CombatFeedbackGui"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 5
	g.Parent = pg
	gui = g

	local b = Instance.new("Frame")
	b.Name = "Blind"
	b.Size = UDim2.fromScale(1, 1)
	b.BackgroundColor3 = Color3.fromRGB(8, 4, 16)
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.Parent = g
	blind = b

	-- Прицел: маленькая точка в центре, ничего больше центр не закрывает (GDD §4.4).
	local c = Instance.new("Frame")
	c.Name = "Crosshair"
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Position = UDim2.fromScale(0.5, 0.5)
	c.Size = UDim2.fromOffset(6, 6)
	c.BackgroundColor3 = Color3.new(1, 1, 1)
	c.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = c
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1
	stroke.Transparency = 0.4
	stroke.Parent = c
	c.Parent = g
	crosshair = c

	hitMarker = label("HitMarker", g, UDim2.fromOffset(40, 40), UDim2.fromScale(0.5, 0.5), 30)
	callout = label("Callout", g, UDim2.fromOffset(400, 60), UDim2.fromScale(0.5, 0.36), 40)
end

function CombatFeedback.setHudEnabled(enabled: boolean)
	hudEnabled = enabled
	if gui then
		gui.Enabled = enabled
	end
end

function CombatFeedback.setCrosshairVisible(visible: boolean)
	if crosshair then
		crosshair.Visible = visible and hudEnabled
	end
end

local function popText(l: TextLabel?, text: string, color: Color3, hold: number)
	if l == nil then
		return
	end
	l.Text = text
	l.TextColor3 = color
	l.TextTransparency = 0
	l.Size = UDim2.fromOffset(l.Size.X.Offset, l.Size.Y.Offset)
	local scale = l:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = l
	scale.Scale = 1.35
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	local fade = TweenService:Create(
		l,
		TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, hold),
		{ TextTransparency = 1 }
	)
	fade:Play()
end

-- Хит-маркер: крестик в центре на подтверждённое попадание.
function CombatFeedback.hitMarker(kill: boolean)
	popText(
		hitMarker,
		"✕",
		if kill then Color3.fromRGB(255, 70, 70) else Color3.new(1, 1, 1),
		CombatConfig.Feel.hitMarkerTime
	)
	CombatFeedback.sound(if kill then "combat_kill" else "combat_hit", 0.03)
end

-- [ui-v2] Финальный вид надписи рисует UI (hud/Callout) — он подписывается сюда.
local calloutHandler: ((text: string, color: Color3?) -> ())? = nil
function CombatFeedback.setCalloutHandler(fn: ((text: string, color: Color3?) -> ())?)
	calloutHandler = fn
end

function CombatFeedback.callout(text: string, color: Color3?)
	if calloutHandler then
		calloutHandler(text, color)
		return
	end
	popText(callout, text, color or Color3.new(1, 1, 1), 0.6)
end

-- Ink Veil: затемнение экрана на duration (вход быстрый, выход плавный).
function CombatFeedback.blind(duration: number)
	local b = blind
	if b == nil then
		return
	end
	b.BackgroundTransparency = 0.05
	TweenService:Create(
		b,
		TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, math.max(0, duration - 0.6)),
		{ BackgroundTransparency = 1 }
	):Play()
end

-- Хит-стоп анимаций: замораживаем проигрываемые треки у переданных моделей на duration.
-- (Время в Roblox не остановить — замирают анимации и камера, см. ShoulderCamera.freeze.)
function CombatFeedback.freezeAnimations(models: { Model }, duration: number)
	local frozen: { { track: AnimationTrack, speed: number } } = {}
	for _, m in models do
		local hum = m:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			for _, track in animator:GetPlayingAnimationTracks() do
				table.insert(frozen, { track = track, speed = track.Speed })
				track:AdjustSpeed(0)
			end
		end
	end
	task.delay(duration, function()
		for _, f in frozen do
			if f.track.IsPlaying then
				f.track:AdjustSpeed(f.speed)
			end
		end
	end)
end

return CombatFeedback
