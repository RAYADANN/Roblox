--!strict
-- LightingPresets (owner: vfx / visual-fix) — per-zone lighting for client/Vfx/ZoneLighting.client.luau.
-- PEAK   = map C + lobby (snapshot of the place's Lighting on 11.11; at runtime the live values of the place are
--          taken as PEAK, so a lighting edit in the place stays the source of truth — this table is the fallback).
-- SUNSET = Zone 2 «SUNSET PINES»: low sun, warm pink-orange snow, violet shadows, warm haze. Not dark.
-- Sky: SUNSET uses a free Creator Store skybox (textures only, nothing uploaded by us); "" = keep the place's sky.
-- Which preset: player attribute Zone (during a run) → ZonePreset; otherwise by the X of the character / camera
-- (Regions, Zone 2 map is built at X 6464..9536), otherwise Default.
local LightingPresets = {}

export type Preset = {
	Lighting: { [string]: any },
	Atmosphere: { [string]: any },
	ColorCorrection: { [string]: any },
	Bloom: { [string]: any },
	SunRays: { [string]: any },
	Sky: { [string]: any }?, -- nil = the place's own Sky
}

LightingPresets.Default = "PEAK"
LightingPresets.Fade = 2.5 -- s, smooth switch
LightingPresets.ZonePreset = { [1] = "PEAK", [2] = "SUNSET", [3] = "PEAK" } :: { [number]: string }
LightingPresets.Regions = {
	{ Preset = "SUNSET", XMin = 6000, XMax = 10000 }, -- Zone 2 map (level_v5: X 6464..9536)
}

local rgb = Color3.fromRGB

LightingPresets.Presets = {
	PEAK = {
		Lighting = {
			ClockTime = 14.8,
			Brightness = 2.6,
			Ambient = rgb(138, 156, 190),
			OutdoorAmbient = rgb(160, 186, 228),
			ColorShift_Top = rgb(255, 236, 214),
			ColorShift_Bottom = rgb(150, 180, 230),
			EnvironmentDiffuseScale = 0.55,
			EnvironmentSpecularScale = 0.3,
			ExposureCompensation = 0.1,
			GeographicLatitude = 38,
		},
		Atmosphere = {
			Density = 0.32,
			Offset = 0.32,
			Color = rgb(206, 226, 246),
			Decay = rgb(150, 186, 228),
			Glare = 0.25,
			Haze = 1.6,
		},
		ColorCorrection = { Brightness = 0.01, Contrast = 0.06, Saturation = 0.12, TintColor = rgb(250, 252, 255) },
		Bloom = { Intensity = 0.35, Size = 24, Threshold = 1.4 },
		SunRays = { Intensity = 0.04, Spread = 0.6 },
		Sky = nil,
	},
	SUNSET = {
		-- tuned in Studio 11.11 on Zone 2 (frames docs/reports/shots/sunset_*.jpg). Sun from the west (−X), ~12° up.
		Lighting = {
			ClockTime = 17.2, -- low warm sun; later than ~17.6 the slopes facing away go flat lilac
			Brightness = 3.2,
			Ambient = rgb(140, 118, 150), -- violet shadows, light enough to read the relief
			OutdoorAmbient = rgb(158, 128, 162),
			ColorShift_Top = rgb(255, 150, 90), -- warm pink-orange sun on the snow
			ColorShift_Bottom = rgb(160, 115, 165),
			EnvironmentDiffuseScale = 0.5,
			EnvironmentSpecularScale = 0.35,
			ExposureCompensation = 0.15,
			GeographicLatitude = 38,
		},
		Atmosphere = {
			Density = 0.27,
			Offset = 0.1,
			Color = rgb(255, 196, 160),
			Decay = rgb(160, 110, 160),
			Glare = 0.5,
			Haze = 0.9, -- >1.2 turns the valley into a flat salmon wall
		},
		ColorCorrection = { Brightness = 0.02, Contrast = 0.14, Saturation = 0.2, TintColor = rgb(255, 240, 228) },
		Bloom = { Intensity = 0.5, Size = 28, Threshold = 1.25 },
		SunRays = { Intensity = 0.12, Spread = 0.7 },
		-- «orange sunset skybox», ZharX770, Creator Store asset 11681668931 (free) — its 6 textures (458016xxx)
		Sky = {
			SkyboxBk = "rbxassetid://458016711",
			SkyboxDn = "rbxassetid://458016826",
			SkyboxFt = "rbxassetid://458016532",
			SkyboxLf = "rbxassetid://458016655",
			SkyboxRt = "rbxassetid://458016782",
			SkyboxUp = "rbxassetid://458016792",
			CelestialBodiesShown = false, -- the sun is painted into the skybox; no second Roblox sun disc
			StarCount = 0,
		},
	},
} :: { [string]: Preset }

return LightingPresets
