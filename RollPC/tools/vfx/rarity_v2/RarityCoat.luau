--!nocheck
-- RarityCoat — the "mutation skin" layer for RarityVfx2 (VFX artist, 26.11.2026, pass B after the Steal a Brainrot study).
-- Brainrot lesson #1: a mutation reads at distance because the WHOLE SURFACE of the model changes (pattern + colour),
-- particles only decorate it. Here every visible mesh of a rarity part gets a thin shell clone (+2.5 %) with a
-- SurfaceAppearance: ColorMap = a white pattern with alpha (Blender-made, rc_*.png), AlphaMode = Transparency,
-- tinted by the rarity colour, and the same pattern as an emissive mask. One driver animates EmissiveStrength /
-- tint per rarity (pulse, heartbeat, alarm, sweep, flicker...). Zero particles, ~1 extra draw per mesh.
-- Plus "Bloom": big soft glow blobs that sit on the silhouette (Brainrot Radioactive look), 1-2 live per side.
-- Preload the rc_* textures on the loading screen (ContentProvider) — an unloaded SA renders as a solid tint for a frame.
local CollectionService = game:GetService("CollectionService")
local C = {}
local function id(n) return "rbxassetid://" .. n end
C.TEX = {
	hex = id(73708335699997), circuit = id(77030838395819), stripes = id(119962732179590), pixels = id(136632347607984),
	scan = id(74467565544550), glitter = id(131203284333627), veins = id(133393382425771), binary = id(138749575601264),
	stars = id(136745454190897), lava = id(75339855329683), crack = id(95064837522842),
}
local rgb = Color3.fromRGB
-- rank -> { pattern, tint, mode, strength, alt colour, extra }
C.SPEC = {
	[2] = { "glitter", rgb(90, 160, 255), "breathe", 0.8 },
	[3] = { "glitter", rgb(170, 90, 255), "breathe", 1.0 },
	[4] = { "glitter", rgb(255, 200, 70), "breathe", 1.4 },
	[5] = { "veins", rgb(255, 150, 60), "sweep", 3.0, rgb(255, 245, 200) },        -- current climbs the part
	[6] = { "crack", rgb(255, 110, 190), "breathe", 2.2 },
	[7] = { "binary", rgb(60, 255, 140), "glitch", 2.6 },
	[8] = { "hex", rgb(255, 50, 90), "lock", 2.6 },                               -- hex cells lock: 3 quick pulses, hold
	[9] = { "pixels", rgb(170, 255, 40), "fill", 2.4 },                           -- fills bottom->top then spills
	[10] = { "circuit", rgb(170, 90, 255), "type", 2.2 },                          -- typing cadence
	[11] = { "stripes", rgb(255, 225, 40), "alarm", 2.4, rgb(255, 40, 30) },        -- yellow <-> red siren
	[12] = { "circuit", rgb(60, 255, 120), "heart", 3.0 },                          -- core heartbeat
	[13] = { "hex", rgb(255, 100, 40), "flicker", 2.4 },                            -- breach: cells flicker
	[14] = { "stars", rgb(150, 160, 190), "breathe", 1.2, nil, { darken = 0.45 } },  -- cloak: part dims, cold stars
	[15] = { "glitter", rgb(200, 150, 255), "mind", 2.6 },                          -- slow psychic wave
	[16] = { "scan", rgb(255, 255, 255), "snap", 3.0, rgb(255, 30, 40) },           -- white -> SNAP red
	[17] = { "veins", rgb(255, 40, 220), "blink", 3.4 },                            -- hard power on/off
	[18] = { "circuit", rgb(90, 200, 255), "sweep", 2.6, rgb(220, 250, 255) },       -- flash progress
	[19] = { "binary", rgb(255, 90, 170), "dropout", 2.4 },                         -- pieces drop out (null)
	[20] = { "scan", rgb(40, 110, 255), "crt", 2.8 },                               -- CRT flicker
	[21] = { "crack", rgb(255, 60, 160), "dead", 2.4 },                             -- dead, rare twitch
	[22] = { "pixels", rgb(140, 255, 40), "rgb", 2.8, rgb(255, 40, 220) },          -- RGB split swap
	[23] = { "lava", rgb(255, 140, 30), "throb", 3.4, rgb(255, 40, 10), { tintBase = 0.35 } }, -- molten seams
	[24] = { "binary", rgb(40, 240, 255), "stream", 3.0 },                          -- data streaming upward
	[25] = { "stars", rgb(235, 235, 255), "eclipse", 2.6, nil, { darken = 0.92 } },  -- light swallowed: part goes black, stars
}
C.MAXMESH, C.MAXMESH_LITE = 9, 5

local function gauss(x) return math.exp(-x * x) end
local rng = Random.new()

local function tagI(M, i) i.Archivable = M.ARCHIVABLE; CollectionService:AddTag(i, M.TAG); return i end

local function shellOf(M, mesh, tex, tint)
	-- MeshId is not scriptable on a new MeshPart: clone the mesh and strip it
	local c = mesh:Clone()
	for _, ch in c:GetChildren() do ch:Destroy() end
	c.Name = "V2Coat_" .. mesh.Name
	c.Material = Enum.Material.SmoothPlastic
	c.TextureID = ""
	c.Transparency = 0
	c.CastShadow = false; c.CanCollide = false; c.CanQuery = false; c.CanTouch = false; c.Massless = true
	c.Size = mesh.Size * 1.025 + Vector3.new(0.025, 0.025, 0.025)
	c.CFrame = mesh.CFrame
	c.Anchored = mesh.Anchored
	local sa = Instance.new("SurfaceAppearance")
	sa.ColorMap = tex
	sa.AlphaMode = Enum.AlphaMode.Transparency
	pcall(function() sa.EmissiveMaskContent = Content.fromUri(tex) end)
	sa.Color = tint
	pcall(function() sa.EmissiveTint = tint; sa.EmissiveStrength = 1 end)
	sa.Parent = c
	if not mesh.Anchored then
		local w = Instance.new("WeldConstraint"); w.Part0 = mesh; w.Part1 = c; w.Parent = c
	end
	tagI(M, c)
	return c, sa
end

function C.apply(M, h)
	local spec = C.SPEC[h.rank]
	if not spec then return end
	local pat, tint, mode, str, alt, ex = spec[1], spec[2], spec[3], spec[4], spec[5], spec[6] or {}
	local tex = C.TEX[pat]
	local coat = { spec = spec, list = {}, darken = {}, t = rng:NextNumber() * 10, acc = 0 }
	local maxN = h.lite and C.MAXMESH_LITE or C.MAXMESH
	for _, sd in h.sides do
		local meshes = {}
		for _, m in sd.meshes do if m.Material ~= Enum.Material.Neon then table.insert(meshes, m) end end
		table.sort(meshes, function(a, b) return a.Size.Magnitude > b.Size.Magnitude end)
		for i = 1, math.min(maxN, #meshes) do
			local m = meshes[i]
			local c, sa = shellOf(M, m, tex, tint)
			c.Parent = m.Parent
			local y = math.clamp((m.Position.Y - sd.min.Y) / math.max(0.01, sd.size.Y), 0, 1)
			table.insert(coat.list, { p = c, sa = sa, y = y, ph = rng:NextNumber(), on = 1 })
			if ex.darken then
				local osa = m:FindFirstChildOfClass("SurfaceAppearance")
				if osa then
					table.insert(coat.darken, { sa = osa, c = osa.Color })
					osa.Color = osa.Color:Lerp(Color3.fromRGB(14, 14, 24), ex.darken)
				else
					table.insert(coat.darken, { p = m, c = m.Color })
					m.Color = m.Color:Lerp(Color3.fromRGB(14, 14, 24), ex.darken)
				end
			end
		end
		-- Bloom: soft glow blobs on the silhouette (not for the dark ranks)
		if not ex.darken and h.rank >= 5 and sd.vol then
			local e = tagI(M, Instance.new("ParticleEmitter"))
			e.Name = "V2_Bloom"
			e.Texture = id(1075864321)
			local d = sd.diag
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, d * 0.12), NumberSequenceKeypoint.new(0.35, d * 0.3), NumberSequenceKeypoint.new(1, d * 0.22) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 1) })
			e.Color = ColorSequence.new(tint:Lerp(Color3.new(1, 1, 1), 0.35), tint)
			e.LightEmission = 1; e.LightInfluence = 0; e.Brightness = 1.3
			e.Lifetime = NumberRange.new(0.9, 1.3)
			e.Rate = (h.lite and 0.7 or 1.4) * (h.k or 1)
			e.Speed = NumberRange.new(0, 0); e.LockedToPart = true; e.ZOffset = 0.3
			e.Shape = Enum.ParticleEmitterShape.Box; e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			e.Rotation = NumberRange.new(0, 360)
			e.Parent = sd.vol
			coat.bloom = coat.bloom or {}
			table.insert(coat.bloom, e)
		end
	end
	coat.base = str
	h.coat = coat
	C.step(M, h, 0)
end

function C.restore(M, h)
	local coat = h.coat
	if not coat then return end
	for _, d in coat.darken do
		if d.sa and d.sa.Parent then d.sa.Color = d.c elseif d.p and d.p.Parent then d.p.Color = d.c end
	end
	h.coat = nil
end

local function set(it, s, col)
	if it.s ~= s then it.s = s; it.sa.EmissiveStrength = s end
	if col and it.col ~= col then it.col = col; it.sa.EmissiveTint = col; it.sa.Color = col end
end

-- 20 Hz animation
function C.step(M, h, dt)
	local coat = h.coat
	if not coat then return end
	coat.t += dt
	coat.acc += dt
	if dt > 0 and coat.acc < 0.05 then return end
	coat.acc = 0
	local t, B = coat.t, coat.base
	local spec = coat.spec
	local mode, tint, alt = spec[3], spec[2], spec[5]
	for _, it in coat.list do
		local s, col = B, nil
		if mode == "breathe" then s = B * (0.6 + 0.4 * math.sin(t * 2 + it.ph * 2))
		elseif mode == "sweep" then
			local u = (t * 0.7) % 1.4 - 0.2
			local k = gauss((it.y - u) / 0.18)
			s = B * (0.35 + 1.4 * k); col = tint:Lerp(alt or tint, k)
		elseif mode == "glitch" then
			if rng:NextNumber() < 0.12 then it.on = rng:NextNumber() < 0.5 and 0.15 or 1.6 end
			s = B * it.on
		elseif mode == "lock" then
			local u = t % 2.6
			s = B * (u < 0.9 and (0.5 + 0.9 * math.max(0, math.sin(u / 0.9 * math.pi * 3))) or 1.0)
		elseif mode == "fill" then
			local u = (t % 2.4) / 2.0
			s = B * ((it.y <= u) and 1.3 or 0.3)
		elseif mode == "type" then
			s = B * ((math.floor(t * 9 + it.ph * 5) % 4 == 0) and 1.5 or 0.7)
		elseif mode == "alarm" then
			local on = math.floor(t * 2.5) % 2 == 0
			s = B * (on and 1.4 or 0.6); col = on and tint or alt
		elseif mode == "heart" then
			local u = t % 1.1
			s = B * (0.35 + 1.4 * (gauss(u / 0.07) + 0.7 * gauss((u - 0.22) / 0.07) + gauss((u - 1.1) / 0.07)))
		elseif mode == "flicker" then
			s = B * (rng:NextNumber() < 0.25 and rng:NextNumber(0.2, 1.8) or (it.s and it.s / B or 1))
		elseif mode == "mind" then
			s = B * (0.4 + 1.0 * (0.5 + 0.5 * math.sin(t * 2.4 - it.y * 6)))
		elseif mode == "snap" then
			local u = t % 2.2
			local red = u > 1.6 and u < 1.95
			s = B * (red and 1.8 or 0.8); col = red and alt or tint
		elseif mode == "blink" then
			local u = t % 1.6
			s = (u < 0.7 or (u > 0.85 and u < 0.95)) and B * 1.3 or 0.05
		elseif mode == "dropout" then
			if rng:NextNumber() < 0.06 then it.on = it.on > 0.5 and 0.05 or 1 end
			s = B * it.on
		elseif mode == "crt" then
			s = B * (0.85 + 0.25 * math.sin(t * 40) + (rng:NextNumber() < 0.04 and 0.8 or 0))
		elseif mode == "dead" then
			s = B * ((rng:NextNumber() < 0.035) and 1.4 or 0.25)
		elseif mode == "rgb" then
			local sw = (math.floor(t * 3 + it.ph * 3) % 2 == 0)
			s = B * (sw and 1.2 or 0.9) ; col = sw and tint or alt
		elseif mode == "throb" then
			local k = 0.5 + 0.5 * math.sin(t * 2.2 + it.y * 2)
			s = B * (0.6 + 0.8 * k); col = alt:Lerp(tint, k)
		elseif mode == "stream" then
			local u = (t * 1.6 + it.ph) % 1
			s = B * (0.4 + 1.2 * gauss((it.y - u) / 0.2))
		elseif mode == "eclipse" then
			s = B * (0.5 + 0.5 * math.sin(t * 1.3 + it.ph * 6) ^ 2)
		end
		set(it, s, col)
	end
end

return C
