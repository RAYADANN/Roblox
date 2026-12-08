--!nonstrict
-- Vfx/ZoneLighting (owner: vfx / visual-fix) — per-zone lighting on the client (presets: Shared.LightingPresets).
-- Zone 2 «SUNSET PINES» → SUNSET (low sun, warm pink-orange snow, violet shadows); lobby / map C → PEAK.
-- PEAK = the live values of the place at start (so the place's Lighting stays the source of truth).
-- Which preset: player attribute Zone (set by the server during a run) → LightingPresets.ZonePreset; otherwise
-- by the X of the camera (what is on screen: ride, crash cam, replay) → LightingPresets.Regions; else Default.
-- Switch: numbers / colours tween over Fade s (ease in-out); the sky textures swap at once (the travel to a zone
-- happens under the blackout of RunClient.Return, so the swap is not seen).
-- Only touches Lighting props + Lighting.Atmosphere / Sky / SnowCC / Bloom / SunRays (the FxPro / FxShapes
-- «punch» ColorCorrections are their own instances). Nothing here touches gameplay.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Presets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LightingPresets"))
local player = Players.LocalPlayer

local function find(class: string, name: string?): Instance?
	if name then
		local x = Lighting:FindFirstChild(name)
		if x and x:IsA(class) then
			return x
		end
	end
	return Lighting:FindFirstChildWhichIsA(class)
end

local targets = {
	Lighting = Lighting,
	Atmosphere = find("Atmosphere"),
	ColorCorrection = find("ColorCorrectionEffect", "SnowCC"),
	Bloom = find("BloomEffect"),
	SunRays = find("SunRaysEffect"),
}
local sky = find("Sky") :: Sky?
if not sky then
	sky = Instance.new("Sky")
	sky.Parent = Lighting
end

local SKY_KEYS = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "CelestialBodiesShown", "StarCount", "SunAngularSize" }

-- PEAK = live snapshot of the place (fallback: the table in LightingPresets)
local live = {}
do
	local base = Presets.Presets.PEAK
	for group, inst in targets do
		live[group] = {}
		for k, v in base[group] or {} do
			local ok, cur = pcall(function()
				return (inst :: any)[k]
			end)
			live[group][k] = if inst and ok then cur else v
		end
	end
	live.Sky = {}
	for _, k in SKY_KEYS do
		live.Sky[k] = (sky :: any)[k]
	end
end

local function presetValues(name: string)
	if name == "PEAK" then
		return live, live.Sky
	end
	local p = Presets.Presets[name]
	if not p then
		return live, live.Sky
	end
	local s = live.Sky
	if p.Sky and p.Sky.SkyboxBk ~= "" then
		s = table.clone(live.Sky)
		for k, v in p.Sky do
			s[k] = v
		end
	end
	return p, s
end

local function lerp(a, b, u)
	local ta = typeof(a)
	if ta == "number" then
		return a + (b - a) * u
	elseif ta == "Color3" then
		return a:Lerp(b, u)
	end
	return if u >= 1 then b else a
end

local current = "PEAK"
local tweenId = 0

local function apply(name: string, instant: boolean?)
	if name == current and not instant then
		return
	end
	current = name
	tweenId += 1
	local my = tweenId
	local vals, skyVals = presetValues(name)
	-- sky swaps at once
	for k, v in skyVals do
		pcall(function()
			(sky :: any)[k] = v
		end)
	end
	-- from = what is on screen now
	local from = {}
	for group, inst in targets do
		if inst then
			from[group] = {}
			for k in vals[group] or {} do
				from[group][k] = (inst :: any)[k]
			end
		end
	end
	local dur = if instant then 0 else Presets.Fade
	task.spawn(function()
		local t0 = os.clock()
		while tweenId == my do
			local u = if dur > 0 then math.clamp((os.clock() - t0) / dur, 0, 1) else 1
			local e = u * u * (3 - 2 * u)
			for group, inst in targets do
				if inst and from[group] then
					for k, v in vals[group] do
						local a = from[group][k]
						if a ~= nil then
							pcall(function()
								(inst :: any)[k] = lerp(a, v, e)
							end)
						end
					end
				end
			end
			if u >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
end

local function pick(): string
	local z = player:GetAttribute("Zone")
	if type(z) == "number" and Presets.ZonePreset[z] then
		return Presets.ZonePreset[z]
	end
	-- what the player SEES: camera position (crash cam / replay / results of a Zone 2 run stay SUNSET even when the
	-- character is already respawned in the lobby; travel happens under the blackout)
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = if cam then cam.CFrame.Position elseif root then root.Position else nil
	if pos then
		for _, r in Presets.Regions do
			if pos.X >= r.XMin and pos.X <= r.XMax then
				return r.Preset
			end
		end
	end
	return Presets.Default
end

player:GetAttributeChangedSignal("Zone"):Connect(function()
	apply(pick())
end)
task.spawn(function()
	while true do
		local ok, name = pcall(pick)
		if ok then
			apply(name)
		end
		task.wait(0.25)
	end
end)
