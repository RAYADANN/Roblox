--!strict
-- Lighting (coder-core, клиент): смена света при входе в мир / выходе (формат builder_v1: Configuration
-- `LightingPreset` с атрибутами + дочерний Sky). Мир: workspace.WorldCopies.Copy<N>.LightingPreset;
-- лобби: workspace.Lobby.LightingPreset, а если он не застримился — снимок Lighting на старте клиента
-- (в place применён пресет лобби). Твин ~0.4 с под вспышку портала; Sky меняется клоном. Сервер Lighting не трогает.
local LightingService = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local LightingFx = {}

local DURATION = 0.4
local INFO = TweenInfo.new(DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

type Preset = { attrs: { [string]: any }, sky: Sky? }

-- атрибут пресета → (класс эффекта или "" для Lighting, свойство)
local MAP: { [string]: { string } } = {
	ClockTime = { "", "ClockTime" },
	Brightness = { "", "Brightness" },
	GeographicLatitude = { "", "GeographicLatitude" },
	Ambient = { "", "Ambient" },
	OutdoorAmbient = { "", "OutdoorAmbient" },
	ColorShift_Top = { "", "ColorShift_Top" },
	ColorShift_Bottom = { "", "ColorShift_Bottom" },
	ExposureCompensation = { "", "ExposureCompensation" },
	EnvironmentDiffuseScale = { "", "EnvironmentDiffuseScale" },
	EnvironmentSpecularScale = { "", "EnvironmentSpecularScale" },
	ShadowSoftness = { "", "ShadowSoftness" },
	Atmo_Density = { "Atmosphere", "Density" },
	Atmo_Offset = { "Atmosphere", "Offset" },
	Atmo_Color = { "Atmosphere", "Color" },
	Atmo_Decay = { "Atmosphere", "Decay" },
	Atmo_Glare = { "Atmosphere", "Glare" },
	Atmo_Haze = { "Atmosphere", "Haze" },
	Bloom_Intensity = { "BloomEffect", "Intensity" },
	Bloom_Size = { "BloomEffect", "Size" },
	Bloom_Threshold = { "BloomEffect", "Threshold" },
	SunRays_Intensity = { "SunRaysEffect", "Intensity" },
	SunRays_Spread = { "SunRaysEffect", "Spread" },
	CC_Brightness = { "ColorCorrectionEffect", "Brightness" },
	CC_Contrast = { "ColorCorrectionEffect", "Contrast" },
	CC_Saturation = { "ColorCorrectionEffect", "Saturation" },
	CC_TintColor = { "ColorCorrectionEffect", "TintColor" },
}

local lobbySnapshot: Preset? = nil
local active: { Tween } = {}

local function target(class: string, create: boolean): Instance?
	if class == "" then
		return LightingService
	end
	local inst = LightingService:FindFirstChildOfClass(class)
	if not inst and create then
		inst = Instance.new(class :: any)
		inst.Parent = LightingService
	end
	return inst
end

local function fromInstance(cfg: Instance): Preset
	local sky = cfg:FindFirstChildOfClass("Sky")
	return { attrs = cfg:GetAttributes(), sky = sky }
end

local function snapshot(): Preset
	local attrs: { [string]: any } = {}
	for attr, m in MAP do
		local inst = target(m[1], false)
		if inst then
			local ok, v = pcall(function()
				return (inst :: any)[m[2]]
			end)
			if ok then
				attrs[attr] = v
			end
		end
	end
	local sky = LightingService:FindFirstChildOfClass("Sky")
	return { attrs = attrs, sky = if sky then sky:Clone() else nil }
end

local function apply(p: Preset, instant: boolean?)
	for _, t in active do
		t:Cancel()
	end
	table.clear(active)
	-- по эффекту/Lighting — один твин со всеми свойствами
	local goals: { [Instance]: { [string]: any } } = {}
	for attr, value in p.attrs do
		local m = MAP[attr]
		local inst = m and target(m[1], true)
		if inst then
			goals[inst] = goals[inst] or {}
			goals[inst][m[2]] = value
		end
	end
	for inst, goal in goals do
		if instant then -- живой портал: свет мира в тот же кадр, что и переход (GDD §21)
			for prop, value in goal do
				pcall(function()
					(inst :: any)[prop] = value
				end)
			end
			continue
		end
		local ok, tw = pcall(TweenService.Create, TweenService, inst, INFO, goal)
		if ok then
			tw:Play()
			table.insert(active, tw)
		else
			warn("[Lighting] tween failed:", inst:GetFullName(), tw)
		end
	end
	if p.sky then
		local old = LightingService:FindFirstChildOfClass("Sky")
		if old then
			old:Destroy()
		end
		p.sky:Clone().Parent = LightingService
	end
end

-- Свет копии мира (нет пресета — свет не меняем: мир-заглушка).
-- instant = true — без твина (переход сквозь портал).
function LightingFx.EnterWorld(copy: Instance, instant: boolean?)
	local cfg = copy:FindFirstChild("LightingPreset")
	if cfg then
		apply(fromInstance(cfg), instant)
	end
end

function LightingFx.EnterLobby(instant: boolean?)
	local lobby = workspace:FindFirstChild("Lobby")
	local cfg = lobby and lobby:FindFirstChild("LightingPreset")
	if cfg then
		apply(fromInstance(cfg), instant)
	elseif lobbySnapshot then
		apply(lobbySnapshot, instant)
	end
end

-- Атрибуты пресета (вид сквозь портал берёт из них небо/свет). nil — лобби.
function LightingFx.PresetAttrs(copy: Instance?): { [string]: any }?
	local src = copy or workspace:FindFirstChild("Lobby")
	local cfg = src and src:FindFirstChild("LightingPreset")
	return if cfg then cfg:GetAttributes() elseif lobbySnapshot then lobbySnapshot.attrs else nil
end

function LightingFx.Start()
	lobbySnapshot = snapshot()
end

return LightingFx
