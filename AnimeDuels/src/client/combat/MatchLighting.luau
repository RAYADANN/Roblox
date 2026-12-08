--!strict
-- Свет по фазе матча (builder_arena_v1: формат LightingPreset). Сервер копирует пресеты в
-- ReplicatedStorage.LightingPresets.<ArenaId> / .Lobby (ArenaLoader.publishLightingPresets).
-- Арена: атрибут игрока MatchState ∈ ARENA_STATES и есть ArenaId. Иначе (Lobby/Queued/Results) — лобби.
-- Переход: числа и цвета Lighting и пост-эффектов твинятся за FADE_TIME, Sky и булевы — сразу.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Logger = require(ReplicatedStorage.shared.util.Logger)

local MatchLighting = {}

local FADE_TIME = 0.5
local LOBBY = "Lobby"
local ARENA_STATES = { Countdown = true, Round = true, Dead = true, RoundEnd = true }
-- Классы детей пресета, которые мы заменяем в Lighting, и их твинящиеся свойства.
local TWEEN_PROPS: { [string]: { string } } = {
	Atmosphere = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" },
	ColorCorrectionEffect = { "Brightness", "Contrast", "Saturation", "TintColor" },
	BloomEffect = { "Intensity", "Size", "Threshold" },
	SunRaysEffect = { "Intensity", "Spread" },
	BlurEffect = { "Size" },
	DepthOfFieldEffect = { "FarIntensity", "FocusDistance", "InFocusRadius", "NearIntensity" },
}

local player = Players.LocalPlayer
local current: string? = nil
local tweens: { Tween } = {}

local function isManaged(inst: Instance): boolean
	return inst:IsA("Sky") or inst:IsA("Atmosphere") or inst:IsA("PostEffect")
end

local function tweenable(v: any): boolean
	local t = typeof(v)
	return t == "number" or t == "Color3"
end

local function play(target: Instance, goal: { [string]: any })
	if next(goal) == nil then
		return
	end
	local tw = TweenService:Create(target, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal)
	table.insert(tweens, tw)
	tw:Play()
end

local function applyChild(src: Instance, used: { [Instance]: boolean })
	local props = TWEEN_PROPS[src.ClassName]
	local existing: Instance? = nil
	if props then
		for _, c in Lighting:GetChildren() do
			if c.ClassName == src.ClassName and not used[c] then
				existing = c
				break
			end
		end
	end
	if existing == nil then
		local copy = src:Clone()
		copy.Parent = Lighting
		used[copy] = true
		return
	end
	used[existing] = true
	local goal = {}
	for _, prop in props :: { string } do
		local ok, v = pcall(function()
			return (src :: any)[prop]
		end)
		if ok then
			goal[prop] = v
		end
	end
	if src:IsA("PostEffect") then
		(existing :: any).Enabled = (src :: any).Enabled
	end
	existing.Name = src.Name
	play(existing, goal)
end

local function apply(preset: Instance)
	for _, tw in tweens do
		tw:Cancel()
	end
	table.clear(tweens)
	local goal = {}
	for k, v in preset:GetAttributes() do
		if string.sub(k, 1, 1) ~= "_" then
			if tweenable(v) then
				goal[k] = v
			else
				local ok, err = pcall(function()
					(Lighting :: any)[k] = v
				end)
				if not ok then
					Logger.warn("MatchLighting", `{preset.Name}.{k}: {err}`)
				end
			end
		end
	end
	local ok, err = pcall(function()
		play(Lighting, goal)
	end)
	if not ok then
		Logger.warn("MatchLighting", `tween {preset.Name}: {err}`)
	end
	local used: { [Instance]: boolean } = {}
	for _, src in preset:GetChildren() do
		applyChild(src, used)
	end
	for _, c in Lighting:GetChildren() do
		if isManaged(c) and not used[c] then
			c:Destroy()
		end
	end
end

local function wanted(): string
	local state = player:GetAttribute("MatchState")
	local arena = player:GetAttribute("ArenaId")
	if typeof(state) == "string" and ARENA_STATES[state] and typeof(arena) == "string" and arena ~= "" then
		return arena
	end
	return LOBBY
end

local function refresh()
	local name = wanted()
	if name == current then
		return
	end
	local folder = ReplicatedStorage:FindFirstChild("LightingPresets")
	local preset = folder and folder:FindFirstChild(name)
	if preset == nil then
		if folder ~= nil then
			Logger.warn("MatchLighting", `no preset "{name}" in ReplicatedStorage.LightingPresets`)
		end
		return
	end
	current = name
	apply(preset)
end

function MatchLighting.start()
	player:GetAttributeChangedSignal("MatchState"):Connect(refresh)
	player:GetAttributeChangedSignal("ArenaId"):Connect(refresh)
	task.spawn(function()
		-- Пресеты публикует сервер на старте MatchManager; ждём папку, но не вечно.
		ReplicatedStorage:WaitForChild("LightingPresets", 30)
		refresh()
	end)
end

return MatchLighting
