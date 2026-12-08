-- Edit-time builder for ReplicatedStorage.Assets.Vfx templates (owner: vfx).
-- Re-runnable: rebuilds Vfx templates. Run via MCP execute_luau in Edit.
local RS = game:GetService("ReplicatedStorage")
local Assets = RS.Assets
local Vfx = Assets:FindFirstChild("Vfx")
for _, c in Vfx:GetChildren() do
	if c.Name ~= "Cards" then c:Destroy() end -- Vfx.Cards belongs to tools/build_cards.luau
end

local T = {
	SPARK = "rbxasset://textures/particles/sparkles_main.dds",
	SMOKE = "rbxasset://textures/particles/smoke_main.dds",
	FIRE = "rbxasset://textures/particles/fire_main.dds",
	SHOCK = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	CORE = "rbxasset://textures/particles/explosion01_core_main.dds",
	GLOW = "rbxasset://textures/particles/forcefield_glow_main.dds",
	STAR = "rbxassetid://75774547395433",
	RING = "rbxassetid://1578101572",
	SQUARE = "rbxassetid://241685484",
}
Vfx:SetAttribute("TexStar", T.STAR)
Vfx:SetAttribute("TexRing", T.RING)
Vfx:SetAttribute("TexSquare", T.SQUARE)

local function NS(...)
	local a = { ... }
	local k = {}
	for i = 1, #a, 2 do
		table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(k)
end
local function CS(...)
	local a = { ... }
	if #a == 1 then return ColorSequence.new(a[1]) end
	local k = {}
	for i = 1, #a, 2 do
		table.insert(k, ColorSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return ColorSequence.new(k)
end
local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)

local function tmpl(name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = Vfx
	return a
end
-- emit = burst count used by Fx (0 = rate-driven emitter, toggled by Enabled)
local function pe(parent, name, emit, props)
	local p = Instance.new("ParticleEmitter")
	p.Name = name
	p.Enabled = false
	p.Rate = 0
	p.LightInfluence = 0
	p.Texture = T.SPARK
	for k, v in props do
		(p :: any)[k] = v
	end
	p:SetAttribute("Emit", emit)
	p.Parent = parent
	return p
end

-- 1. Drift sparks (rate-driven, colour set per level by Fx). Readability pass 03.11 (tuned in Play at game camera):
-- * everything LockedToPart: the kart moves ~70 st/s, world-space sparks were left behind past the camera;
-- * colour layers are NOT additive (LightEmission 0): additive purple on the bright green/yellow arena washed to
--   white — painted saturated colour reads like a toy; only the small core is additive white-hot;
-- * forcefield_glow texture is almost invisible from 12 studs — halo uses the sparkle (star-glow) texture;
-- * Fx places the emitters OUTSIDE/behind the rear tyres (inside they were hidden by the wheels).
do
	local a = tmpl("DriftSpark")
	-- streaky sparks spraying back/out/up from the wheel
	pe(a, "Sparks", 0, {
		Texture = T.SPARK, Rate = 60, Lifetime = NumberRange.new(0.18, 0.32),
		Speed = NumberRange.new(9, 16), SpreadAngle = Vector2.new(40, 55), EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -35, 0), Drag = 4, Size = NS(0, 1.5, 0.6, 1, 1, 0),
		Transparency = NS(0, 0, 0.7, 0.1, 1, 1), LightEmission = 0, Brightness = 1, LockedToPart = true,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 2, 1, 2), ZOffset = 1,
	})
	-- big saturated halo: carries the level colour
	pe(a, "Glow", 0, {
		Texture = T.SPARK, Rate = 30, Lifetime = NumberRange.new(0.16, 0.24), Speed = NumberRange.new(0),
		Size = NS(0, 3.5, 0.4, 5, 1, 2.5), Transparency = NS(0, 0, 0.6, 0.15, 1, 1), LightEmission = 0, Brightness = 1,
		LockedToPart = true, ZOffset = 0.6, Rotation = NumberRange.new(0, 360),
	})
	-- white-hot core right at the tyre contact (additive)
	pe(a, "Core", 0, {
		Texture = T.SPARK, Rate = 24, Lifetime = NumberRange.new(0.08, 0.12), Speed = NumberRange.new(0),
		Size = NS(0, 1.8, 1, 1), Transparency = NS(0, 0, 1, 0.6), LightEmission = 1, Brightness = 1.6,
		LockedToPart = true, ZOffset = 1.5, Color = CS(WHITE), Rotation = NumberRange.new(0, 360),
	})
	-- flicker stars: a few large crisp sparkles popping around the wheel (toy look)
	pe(a, "Flare", 0, {
		Texture = T.SPARK, Rate = 8, Lifetime = NumberRange.new(0.12, 0.2), Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180), Size = NS(0, 0.5, 0.3, 3, 1, 0), Transparency = NS(0, 0, 1, 0.3),
		LightEmission = 0, Brightness = 1, LockedToPart = true, ZOffset = 1.3,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-180, 180),
	})
	-- level-up: one hard additive flash + coloured ring + star burst
	pe(a, "LevelFlash", 1, {
		Texture = T.SPARK, Lifetime = NumberRange.new(0.18), Speed = NumberRange.new(0), LockedToPart = true,
		Size = NS(0, 3, 0.3, 9, 1, 10), Transparency = NS(0, 0, 0.4, 0.2, 1, 1), LightEmission = 1, Brightness = 1.6, ZOffset = 1.8,
	})
	pe(a, "LevelRing", 1, {
		Texture = T.RING, Lifetime = NumberRange.new(0.22), Speed = NumberRange.new(0), LockedToPart = true,
		Size = NS(0, 1, 1, 7), Transparency = NS(0, 0, 1, 1), LightEmission = 0, Brightness = 1, ZOffset = 1.6,
	})
	pe(a, "LevelBurst", 10, {
		Texture = T.STAR, Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(10, 18), LockedToPart = true,
		SpreadAngle = Vector2.new(180, 180), Drag = 6, Size = NS(0, 1.4, 1, 0),
		Transparency = NS(0, 0, 1, 1), LightEmission = 0, Brightness = 1, RotSpeed = NumberRange.new(-360, 360),
	})
end

-- 2. Boost / mini-turbo (flame rate-driven + flash burst). Locked to the kart so the flame stays a solid
-- exhaust plume (world-space flame was left 14+ studs behind at speed). Fx puts it on the ExhaustTip.
do
	local a = tmpl("Boost")
	pe(a, "Flame", 0, {
		Texture = T.FIRE, Rate = 90, Lifetime = NumberRange.new(0.16, 0.26), Speed = NumberRange.new(10, 16),
		EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(10, 10), LockedToPart = true,
		-- 03.11 v2: additive + smaller and shorter — the half-alpha fire_main read as smoky magenta on grass
		Size = NS(0, 1.3, 0.3, 2.4, 1, 0.5), Transparency = NS(0, 0, 0.5, 0.15, 1, 1),
		Color = CS(0, WHITE, 0.25, rgb(120, 220, 255), 1, rgb(40, 90, 255)), LightEmission = 1, Brightness = 1.4,
		RotSpeed = NumberRange.new(-200, 200), Rotation = NumberRange.new(0, 360), ZOffset = 2,
	})
	-- painted (non-additive) colour body so the tier colour survives on bright floors
	pe(a, "Plume", 0, {
		Texture = T.SPARK, Rate = 55, Lifetime = NumberRange.new(0.14, 0.22), Speed = NumberRange.new(8, 12),
		EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(6, 6), LockedToPart = true,
		Size = NS(0, 2, 0.4, 3, 1, 0.8), Transparency = NS(0, 0, 0.6, 0.2, 1, 1), LightEmission = 0, Brightness = 1,
		Rotation = NumberRange.new(0, 360), ZOffset = 1.8,
	})
	pe(a, "FlameCore", 0, {
		Texture = T.SPARK, Rate = 30, Lifetime = NumberRange.new(0.08, 0.12), Speed = NumberRange.new(4, 6),
		EmissionDirection = Enum.NormalId.Back, LockedToPart = true, Size = NS(0, 2, 1, 1),
		Transparency = NS(0, 0, 1, 0.7), Color = CS(WHITE), LightEmission = 1, Brightness = 1.5, ZOffset = 2.5,
	})
	pe(a, "Flash", 1, {
		Texture = T.SPARK, Lifetime = NumberRange.new(0.18), Speed = NumberRange.new(0), LockedToPart = true,
		Size = NS(0, 3, 0.3, 9, 1, 10), Transparency = NS(0, 0, 1, 1), Color = CS(rgb(200, 240, 255)),
		LightEmission = 1, Brightness = 1.6, ZOffset = 2,
	})
	pe(a, "Ring", 1, {
		Texture = T.RING, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0.01), LockedToPart = true,
		EmissionDirection = Enum.NormalId.Back, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS(0, 1, 1, 8), Transparency = NS(0, 0, 1, 1), Color = CS(rgb(150, 220, 255)), LightEmission = 0, Brightness = 1,
	})
	pe(a, "Sparks", 12, {
		Texture = T.SPARK, Lifetime = NumberRange.new(0.2, 0.35), Speed = NumberRange.new(16, 26), LockedToPart = true,
		EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(30, 30), Drag = 4,
		Size = NS(0, 1.2, 1, 0), Transparency = NS(0, 0, 1, 1), Color = CS(rgb(160, 230, 255)),
		LightEmission = 0, Brightness = 1, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 2, 1, 2),
	})
end

-- 2b. Speed lines around the local kart while boosting (Fx clones one per side, locked to the chassis)
do
	local a = tmpl("SpeedLines")
	pe(a, "Lines", 0, {
		Texture = T.SPARK, Rate = 10, Lifetime = NumberRange.new(0.14, 0.2), Speed = NumberRange.new(70, 90),
		EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(4, 25), LockedToPart = true,
		Size = NS(0, 0.25, 1, 0.1), Transparency = NS(0, 1, 0.2, 0.3, 1, 1), Color = CS(WHITE),
		LightEmission = 0.6, Brightness = 1.2, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(0, 6, 1, 6), ZOffset = 0.5,
	})
end

-- 3. Landing dust (attachment Up = ground normal)
do
	local a = tmpl("LandDust")
	pe(a, "Dust", 16, {
		Texture = T.SMOKE, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(10, 18),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(85, 85), Drag = 5,
		Acceleration = Vector3.new(0, 2, 0), Size = NS(0, 1.2, 0.3, 2.6, 1, 3.4),
		Transparency = NS(0, 0.25, 0.5, 0.5, 1, 1), Color = CS(rgb(235, 220, 195)), LightInfluence = 0.6,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
	})
	pe(a, "Pebbles", 8, {
		Texture = T.SQUARE, Lifetime = NumberRange.new(0.35, 0.55), Speed = NumberRange.new(12, 20),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -90, 0),
		Size = NS(0, 0.35, 1, 0.2), Transparency = NS(0, 0, 0.8, 0, 1, 1), Color = CS(rgb(170, 150, 120)),
		RotSpeed = NumberRange.new(-300, 300), Rotation = NumberRange.new(0, 360), LightInfluence = 0.8,
	})
end

-- 4. Wall hit (Up = wall normal)
do
	local a = tmpl("WallHit")
	pe(a, "Flash", 1, {
		Texture = T.GLOW, Lifetime = NumberRange.new(0.1), Speed = NumberRange.new(0), Size = NS(0, 2, 1, 4),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 240, 200)), LightEmission = 1, Brightness = 4, ZOffset = 1,
	})
	pe(a, "Sparks", 16, {
		Texture = T.SPARK, Lifetime = NumberRange.new(0.2, 0.4), Speed = NumberRange.new(20, 38),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(55, 55), Acceleration = Vector3.new(0, -70, 0),
		Drag = 3, Size = NS(0, 0.45, 1, 0), Transparency = NS(0, 0, 1, 1),
		Color = CS(0, WHITE, 0.3, rgb(255, 210, 80), 1, rgb(255, 120, 20)), LightEmission = 1, Brightness = 3,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 1.8, 1, 1.8),
	})
	pe(a, "Dust", 6, {
		Texture = T.SMOKE, Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(4, 8),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(60, 60), Drag = 4,
		Size = NS(0, 1, 1, 3), Transparency = NS(0, 0.4, 1, 1), Color = CS(rgb(225, 215, 200)), LightInfluence = 0.6,
		Rotation = NumberRange.new(0, 360),
	})
end

-- 5. Kart bump: cartoon "pow" stars
do
	local a = tmpl("Bump")
	pe(a, "Flash", 1, {
		Texture = T.GLOW, Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0), Size = NS(0, 3, 1, 6),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 250, 220)), LightEmission = 1, Brightness = 3, ZOffset = 1,
	})
	pe(a, "Stars", 7, {
		Texture = T.STAR, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(12, 20),
		SpreadAngle = Vector2.new(180, 180), Drag = 6, Size = NS(0, 1.4, 0.7, 1.1, 1, 0),
		Transparency = NS(0, 0, 0.7, 0, 1, 1), Color = CS(rgb(255, 225, 60)), LightEmission = 0.6, Brightness = 2,
		RotSpeed = NumberRange.new(-240, 240), Rotation = NumberRange.new(0, 360), ZOffset = 1,
	})
	pe(a, "Ring", 1, {
		Texture = T.RING, Lifetime = NumberRange.new(0.22), Speed = NumberRange.new(0), Size = NS(0, 1, 1, 8),
		Transparency = NS(0, 0, 1, 1), Color = CS(WHITE), LightEmission = 1, ZOffset = 1,
	})
end

-- 6. Balloon pop: flash + rubber shreds (balloon colour) + confetti + ring
do
	local a = tmpl("BalloonPop")
	pe(a, "Flash", 1, {
		Texture = T.GLOW, Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0), Size = NS(0, 3, 1, 7),
		Transparency = NS(0, 0, 1, 1), LightEmission = 1, Brightness = 4, ZOffset = 2,
	})
	pe(a, "Shreds", 12, {
		Texture = T.SQUARE, Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(16, 28),
		SpreadAngle = Vector2.new(180, 180), Drag = 4, Acceleration = Vector3.new(0, -30, 0),
		Size = NS(0, 0.9, 0.6, 0.7, 1, 0), Squash = NS(0, -0.6, 1, 0.6), Transparency = NS(0, 0, 0.8, 0, 1, 1),
		RotSpeed = NumberRange.new(-500, 500), Rotation = NumberRange.new(0, 360), LightInfluence = 0.3,
	})
	local conf = { rgb(255, 70, 90), rgb(255, 210, 40), rgb(60, 200, 255), rgb(110, 230, 90) }
	for i, c in conf do
		pe(a, "Confetti" .. i, 6, {
			Texture = T.SQUARE, Lifetime = NumberRange.new(1, 1.5), Speed = NumberRange.new(10, 22),
			SpreadAngle = Vector2.new(70, 70), EmissionDirection = Enum.NormalId.Top, Drag = 3,
			Acceleration = Vector3.new(0, -18, 0), Size = NS(0, 0.45, 1, 0.35), Squash = NS(0, -0.5, 0.5, 0.5, 1, -0.5),
			Transparency = NS(0, 0, 0.85, 0, 1, 1), Color = CS(c), RotSpeed = NumberRange.new(-400, 400),
			Rotation = NumberRange.new(0, 360), LightInfluence = 0.2,
		})
	end
	pe(a, "Ring", 1, {
		Texture = T.RING, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0), Size = NS(0, 1.5, 1, 11),
		Transparency = NS(0, 0, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 2, ZOffset = 1,
	})
end

-- 7. Dart hit
do
	local a = tmpl("DartHit")
	pe(a, "Flash", 1, {
		Texture = T.GLOW, Lifetime = NumberRange.new(0.1), Speed = NumberRange.new(0), Size = NS(0, 2, 1, 4.5),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 245, 210)), LightEmission = 1, Brightness = 4, ZOffset = 1,
	})
	pe(a, "Sparks", 10, {
		Texture = T.SPARK, Lifetime = NumberRange.new(0.15, 0.3), Speed = NumberRange.new(18, 30),
		SpreadAngle = Vector2.new(180, 180), Drag = 5, Size = NS(0, 0.5, 1, 0), Transparency = NS(0, 0, 1, 1),
		Color = CS(rgb(255, 230, 120)), LightEmission = 1, Brightness = 3,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 1.6, 1, 1.6),
	})
	pe(a, "Ring", 1, {
		Texture = T.RING, Lifetime = NumberRange.new(0.18), Speed = NumberRange.new(0), Size = NS(0, 1, 1, 6),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 240, 170)), LightEmission = 1, ZOffset = 1,
	})
end

-- 8. Rocket flight (rate-driven; attached to projectile, Back = exhaust direction)
do
	local a = tmpl("RocketFly")
	pe(a, "Fire", 0, {
		Texture = T.FIRE, Rate = 70, Lifetime = NumberRange.new(0.12, 0.2), Speed = NumberRange.new(10, 16),
		EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(10, 10),
		Size = NS(0, 1.4, 0.5, 1, 1, 0.2), Transparency = NS(0, 0, 1, 1),
		Color = CS(0, WHITE, 0.2, rgb(255, 220, 80), 0.6, rgb(255, 110, 20), 1, rgb(200, 40, 20)),
		LightEmission = 1, Brightness = 3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
	})
	pe(a, "Smoke", 0, {
		Texture = T.SMOKE, Rate = 22, Lifetime = NumberRange.new(0.7, 1.1), Speed = NumberRange.new(2, 4),
		EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(15, 15), Drag = 2,
		Acceleration = Vector3.new(0, 3, 0), Size = NS(0, 0.8, 1, 3.2), Transparency = NS(0, 0.35, 1, 1),
		Color = CS(0, rgb(120, 110, 105), 1, rgb(190, 185, 180)), LightInfluence = 0.7, Rotation = NumberRange.new(0, 360),
	})
	pe(a, "Glow", 0, {
		Texture = T.GLOW, Rate = 20, Lifetime = NumberRange.new(0.1), Speed = NumberRange.new(0), LockedToPart = true,
		Size = NS(0, 3, 1, 3.5), Transparency = NS(0, 0.3, 1, 1), Color = CS(rgb(255, 90, 60)), LightEmission = 1, Brightness = 2,
	})
end

-- 9. Rocket explosion (also used for elimination at larger scale)
do
	local a = tmpl("Explosion")
	pe(a, "Flash", 1, {
		Texture = T.GLOW, Lifetime = NumberRange.new(0.14), Speed = NumberRange.new(0), Size = NS(0, 6, 0.4, 16, 1, 18),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 250, 225)), LightEmission = 1, Brightness = 5, ZOffset = 3,
	})
	pe(a, "Fireball", 7, {
		Texture = T.FIRE, Lifetime = NumberRange.new(0.35, 0.55), Speed = NumberRange.new(6, 14),
		SpreadAngle = Vector2.new(180, 180), Drag = 5, Size = NS(0, 3, 0.3, 6.5, 1, 4),
		Transparency = NS(0, 0, 0.6, 0.2, 1, 1),
		Color = CS(0, WHITE, 0.15, rgb(255, 225, 90), 0.5, rgb(255, 120, 30), 1, rgb(160, 40, 20)),
		LightEmission = 0.9, Brightness = 3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), ZOffset = 2,
	})
	pe(a, "Smoke", 8, {
		Texture = T.SMOKE, Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, 6, 0),
		Size = NS(0, 3, 0.4, 6, 1, 8), Transparency = NS(0, 0.25, 0.6, 0.55, 1, 1),
		Color = CS(0, rgb(90, 80, 75), 1, rgb(170, 165, 160)), LightInfluence = 0.7,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
	})
	pe(a, "Shock", 1, {
		Texture = T.RING, Lifetime = NumberRange.new(0.35), Speed = NumberRange.new(0.01),
		EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS(0, 2, 1, 22), Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 230, 180)), LightEmission = 1, Brightness = 2,
	})
	pe(a, "Sparks", 18, {
		Texture = T.SPARK, Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(30, 50),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, -50, 0),
		Size = NS(0, 0.6, 1, 0), Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 210, 90)),
		LightEmission = 1, Brightness = 3, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NS(0, 2, 1, 2),
	})
end

-- 10. Banana drop puff
do
	local a = tmpl("BananaDrop")
	pe(a, "Puff", 6, {
		Texture = T.SMOKE, Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(5, 9),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(80, 80), Drag = 5,
		Size = NS(0, 0.8, 1, 2.2), Transparency = NS(0, 0.3, 1, 1), Color = CS(rgb(255, 250, 230)), LightInfluence = 0.5,
	})
	pe(a, "Sparkle", 5, {
		Texture = T.STAR, Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(5, 9),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(60, 60), Drag = 4,
		Size = NS(0, 0.7, 1, 0), Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 235, 80)),
		LightEmission = 1, Brightness = 2, RotSpeed = NumberRange.new(-300, 300),
	})
end

-- 11. Item box break: rainbow shards + sparkle
do
	local a = tmpl("ItemBox")
	pe(a, "Flash", 1, {
		Texture = T.GLOW, Lifetime = NumberRange.new(0.14), Speed = NumberRange.new(0), Size = NS(0, 3, 1, 7),
		Transparency = NS(0, 0, 1, 1), Color = CS(WHITE), LightEmission = 1, Brightness = 4, ZOffset = 1,
	})
	local cols = { rgb(255, 80, 80), rgb(255, 200, 40), rgb(80, 220, 120), rgb(70, 160, 255), rgb(200, 100, 255) }
	for i, c in cols do
		pe(a, "Shard" .. i, 4, {
			Texture = T.SQUARE, Lifetime = NumberRange.new(0.45, 0.7), Speed = NumberRange.new(14, 24),
			SpreadAngle = Vector2.new(180, 180), Drag = 3, Acceleration = Vector3.new(0, -60, 0),
			Size = NS(0, 0.8, 1, 0.3), Transparency = NS(0, 0.1, 0.8, 0.2, 1, 1), Color = CS(c),
			LightEmission = 0.4, RotSpeed = NumberRange.new(-500, 500), Rotation = NumberRange.new(0, 360),
		})
	end
	pe(a, "Sparkle", 8, {
		Texture = T.STAR, Lifetime = NumberRange.new(0.3, 0.5), Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(180, 180), Drag = 5, Size = NS(0, 1, 1, 0), Transparency = NS(0, 0, 1, 1),
		Color = CS(rgb(255, 250, 200)), LightEmission = 1, Brightness = 3, RotSpeed = NumberRange.new(-300, 300),
	})
end

-- 12. Firework burst (colour set at runtime) + victory confetti
do
	local a = tmpl("Firework")
	pe(a, "Burst", 30, {
		Texture = T.SPARK, Lifetime = NumberRange.new(0.8, 1.1), Speed = NumberRange.new(26, 32),
		SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = Vector3.new(0, -12, 0),
		Size = NS(0, 1, 0.7, 0.7, 1, 0), Transparency = NS(0, 0, 0.7, 0.1, 1, 1), LightEmission = 1, Brightness = 4,
	})
	pe(a, "Flash", 1, {
		Texture = T.GLOW, Lifetime = NumberRange.new(0.2), Speed = NumberRange.new(0), Size = NS(0, 6, 1, 12),
		Transparency = NS(0, 0, 1, 1), LightEmission = 1, Brightness = 3,
	})
	local v = tmpl("VictoryConfetti")
	local cols = { rgb(255, 70, 90), rgb(255, 210, 40), rgb(60, 200, 255), rgb(110, 230, 90), rgb(200, 110, 255) }
	for i, c in cols do
		pe(v, "Confetti" .. i, 14, {
			Texture = T.SQUARE, Lifetime = NumberRange.new(2.2, 3), Speed = NumberRange.new(30, 46),
			EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(30, 30), Drag = 2.2,
			Acceleration = Vector3.new(0, -14, 0), Size = NS(0, 0.7, 1, 0.55), Squash = NS(0, -0.6, 0.5, 0.6, 1, -0.6),
			Transparency = NS(0, 0, 0.85, 0, 1, 1), Color = CS(c), RotSpeed = NumberRange.new(-400, 400),
			Rotation = NumberRange.new(0, 360), LightInfluence = 0.2,
		})
	end
end

-- 13. Elimination smoke column (extra layer on top of Explosion)
do
	local a = tmpl("Wreck")
	pe(a, "Column", 0, {
		Texture = T.SMOKE, Rate = 10, Lifetime = NumberRange.new(1.5, 2.2), Speed = NumberRange.new(5, 8),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12), Acceleration = Vector3.new(0, 4, 0),
		Size = NS(0, 2, 1, 6), Transparency = NS(0, 0.35, 1, 1), Color = CS(0, rgb(70, 65, 60), 1, rgb(150, 145, 140)),
		LightInfluence = 0.7, Rotation = NumberRange.new(0, 360),
	})
	pe(a, "Embers", 0, {
		Texture = T.SPARK, Rate = 14, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(6, 10),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(40, 40), Size = NS(0, 0.35, 1, 0),
		Transparency = NS(0, 0, 1, 1), Color = CS(rgb(255, 150, 40)), LightEmission = 1, Brightness = 3,
	})
end

-- Relay remote (server-called Fx are replayed on clients)
if not Assets:FindFirstChild("FxRelay") then
	local r = Instance.new("RemoteEvent")
	r.Name = "FxRelay"
	r.Parent = Assets
end

local n = 0
for _, d in Vfx:GetDescendants() do
	if d:IsA("ParticleEmitter") then n += 1 end
end
return "Vfx templates: " .. #Vfx:GetChildren() .. ", emitters: " .. n
