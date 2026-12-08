--!nonstrict
-- MapLighting (server, coder 07.11): every map brings its own light and sky. ServerStorage.Maps.<Id>.LightingPreset
-- (Configuration, builder contract) is applied when the map is loaded into workspace.Arena. The lobby island hangs
-- over the same arena, so the light is shared by everyone (Lighting replicates to all clients).
-- Preset attributes:
--   <Prop>          → Lighting.<Prop>          (Ambient, Brightness, ClockTime, ShadowSoftness, ExposureCompensation…)
--   Atmosphere_<X>  → Lighting Atmosphere.<X>  (a child Atmosphere in the preset replaces Lighting's one first)
--   Bloom_<X>       → BloomEffect, CC_<X> → ColorCorrectionEffect, SunRays_<X> → SunRaysEffect, DOF_<X> → DepthOfFieldEffect
--   Clouds_<X>      → workspace.Terrain Clouds (created when missing)
--   Sky_Mode        → "Default" = the preset's child Sky (or the original one), "None" = no Sky (Roblox default sky)
-- Children Sky / Atmosphere are cloned into Lighting. Every apply starts from the snapshot of the original Lighting
-- (taken once at server start), so a map without a preset (the old "Arena") gets the original light back.
local Lighting = game:GetService("Lighting")

local MapLighting = {}

local LIGHTING_PROPS = { "Ambient", "Brightness", "ClockTime", "ColorShift_Bottom", "ColorShift_Top",
	"EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ExposureCompensation", "GeographicLatitude",
	"OutdoorAmbient", "ShadowSoftness", "FogColor", "FogEnd", "FogStart", "GlobalShadows" }
local DIRECT = {} -- Lighting props whose names contain "_" (not a prefix)
for _, p in LIGHTING_PROPS do
	DIRECT[p] = true
end
local PREFIX_CLASS = { Atmosphere = "Atmosphere", Bloom = "BloomEffect", CC = "ColorCorrectionEffect",
	SunRays = "SunRaysEffect", DOF = "DepthOfFieldEffect" }
local MANAGED = { "Sky", "Atmosphere", "BloomEffect", "ColorCorrectionEffect", "SunRaysEffect", "DepthOfFieldEffect" }

local snapshot = nil :: { props: { [string]: any }, kids: { Instance }, clouds: Clouds? }?

function MapLighting.Snapshot()
	if snapshot then
		return
	end
	local props = {}
	for _, p in LIGHTING_PROPS do
		local ok, v = pcall(function()
			return (Lighting :: any)[p]
		end)
		if ok then
			props[p] = v
		end
	end
	local kids = {}
	for _, c in Lighting:GetChildren() do
		if table.find(MANAGED, c.ClassName) then
			local was = c.Archivable
			c.Archivable = true
			table.insert(kids, c:Clone())
			c.Archivable = was
		end
	end
	local cl = workspace.Terrain:FindFirstChildOfClass("Clouds")
	snapshot = { props = props, kids = kids, clouds = cl and cl:Clone() or nil }
end

local function clearManaged()
	for _, c in Lighting:GetChildren() do
		if table.find(MANAGED, c.ClassName) then
			c:Destroy()
		end
	end
	local cl = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if cl then
		cl:Destroy()
	end
end

local function restore()
	if not snapshot then
		return
	end
	clearManaged()
	for p, v in snapshot.props do
		pcall(function()
			(Lighting :: any)[p] = v
		end)
	end
	for _, c in snapshot.kids do
		c:Clone().Parent = Lighting
	end
	if snapshot.clouds then
		snapshot.clouds:Clone().Parent = workspace.Terrain
	end
end

local function ensure(className: string, parent: Instance): Instance
	return parent:FindFirstChildOfClass(className) or (function()
		local o = Instance.new(className)
		o.Parent = parent
		return o
	end)()
end

local function setProp(obj: Instance, prop: string, v: any, key: string)
	local ok = pcall(function()
		(obj :: any)[prop] = v
	end)
	if not ok then
		warn("[MapLighting] cannot set", key, "=", v)
	end
end

-- preset children: Sky / Atmosphere replace Lighting's ones (Sky_Mode "None" = no skybox at all)
local function applyChildren(preset: Instance)
	for _, c in preset:GetChildren() do
		if c:IsA("Sky") or c:IsA("Atmosphere") then
			local old = Lighting:FindFirstChildOfClass(c.ClassName)
			if old then
				old:Destroy()
			end
			c:Clone().Parent = Lighting
		end
	end
	if preset:GetAttribute("Sky_Mode") == "None" then
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			sky:Destroy()
		end
	end
end

function MapLighting.Apply(preset: Instance?, mapId: string?)
	MapLighting.Snapshot()
	restore()
	if not preset then
		print("[MapLighting] original light for", mapId)
		return
	end
	applyChildren(preset)
	for key, v in preset:GetAttributes() do
		local pre, rest = string.match(key, "^(%a+)_(.+)$")
		if DIRECT[key] or not pre then
			setProp(Lighting, key, v, key)
		elseif PREFIX_CLASS[pre] then
			setProp(ensure(PREFIX_CLASS[pre], Lighting), rest, v, key)
		elseif pre == "Clouds" then
			setProp(ensure("Clouds", workspace.Terrain), rest, v, key)
		elseif pre ~= "Sky" then
			warn("[MapLighting] unknown preset attribute", key)
		end
	end
	print("[MapLighting] applied", mapId)
end

return MapLighting
