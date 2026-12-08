--!strict
-- Fx/Templates (vfx v1): ВСЕ шаблоны эффектов как данные. Look + тайминг живут здесь; Fx только клонирует, ставит,
-- красит (атрибут Tint) и выпускает (атрибуты Emit / Delay / MinTier).
-- В Studio: tools/vfx/build_vfx.luau вызывает Templates.Build() и кладёт результат в ReplicatedStorage.Assets.Vfx —
-- Daniil/vfx правят эмиттеры прямо там. Если в place нет Assets.Vfx нужной версии — Fx строит то же самое в коде.
-- Текстуры — бесплатные картинки художников из Creator Store (те же, что в Snowboard; ничего не загружали):
--   DOT    242109931        soft round dot (JDLENL)            FLARE  122000198974865  4-point shine (Galaxydude1134)
--   BURST  6490035152       star sparkle flash (Vupatu)        RING   70668101542387   ring shockwave (vulcanicoo_684)
--   CONF   100372830113463  confetti 8x8 flipbook (Vallinologia)  PUFF8 11632052078 cartoony smoke 8x8 (kirbyzaz)
--   SMOKE4 13346862770      smoke 4x4 flipbook (kirbyzaz)      LEAF   289092576        leaf particle (dragonome)
local Templates = {}

Templates.VERSION = 1

Templates.T = {
	DOT = "rbxassetid://242109931",
	FLARE = "rbxassetid://122000198974865",
	BURST = "rbxassetid://6490035152",
	RING = "rbxassetid://70668101542387",
	CONF = "rbxassetid://100372830113463",
	PUFF8 = "rbxassetid://11632052078",
	SMOKE4 = "rbxassetid://13346862770",
	LEAF = "rbxassetid://289092576",
}
local T = Templates.T

local W = Color3.new(1, 1, 1)
local C = {
	Dust = Color3.fromRGB(196, 178, 150),
	DustDark = Color3.fromRGB(150, 132, 108),
	Hit = Color3.fromRGB(255, 226, 120),
	Star = Color3.fromRGB(255, 220, 90),
	Safe = Color3.fromRGB(110, 255, 140),
	Gold = Color3.fromRGB(255, 205, 70),
	Laser = Color3.fromRGB(255, 60, 70),
	Firefly = Color3.fromRGB(215, 255, 120),
	Pollen = Color3.fromRGB(255, 250, 220),
}
Templates.C = C

local NS, CS = NumberSequence.new, ColorSequence.new
local function ns(t: { { number } }): NumberSequence
	local k = {}
	for _, p in t do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NS(k)
end
local function cs(t: { { any } }): ColorSequence
	local k = {}
	for _, p in t do
		table.insert(k, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return CS(k)
end
local NR = NumberRange.new
local G8 = Enum.ParticleFlipbookLayout.Grid8x8
local RANDOM = Enum.ParticleFlipbookMode.Random
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local PAR = Enum.ParticleOrientation.VelocityParallel

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function att(name: string, parent: Instance, attrs: { [string]: any }?): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	if attrs then
		for k, v in attrs do
			a:SetAttribute(k, v)
		end
	end
	a.Parent = parent
	return a
end
-- Part-держатель для эмиттеров с объёмом (Shape/ShapeInOut работают только у эмиттера в BasePart)
local function holder(name: string, parent: Instance, size: Vector3, attrs: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	if attrs then
		for k, v in attrs do
			p:SetAttribute(k, v)
		end
	end
	p.Parent = parent
	return p
end

-- эмиттер: никаких дефолтных точек; Enabled=false (код задаёт Rate/Emit). p.A — атрибуты:
--   Emit (кол-во разово), Delay (с), Tint (true — перекрасить в цвет редкости), MinTier (1..8), MaxRate (для петель)
local function pe(name: string, parent: Instance, p: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Enabled = false
	e.Rate = p.Rate or 0
	e.Texture = p.Tex
	e.Color = p.Color or CS(W)
	e.Size = p.Size
	e.Transparency = p.Transp or ns({ { 0, 0 }, { 1, 1 } })
	e.Lifetime = p.Life
	e.Speed = p.Speed or NR(0)
	e.SpreadAngle = p.Spread or Vector2.zero
	e.Acceleration = p.Accel or Vector3.zero
	e.Drag = p.Drag or 0
	e.Rotation = p.Rot or NR(0, 360)
	e.RotSpeed = p.RotSpeed or NR(0)
	e.LightEmission = p.LE or 0
	e.LightInfluence = p.LI or 0
	e.Brightness = p.Bright or 1
	e.EmissionDirection = p.Dir or Enum.NormalId.Top
	e.ZOffset = p.Z or 0
	e.Orientation = p.Orient or Enum.ParticleOrientation.FacingCamera
	e.LockedToPart = p.Locked or false
	e.Squash = p.Squash or NS(0)
	e.TimeScale = 1
	if p.Shape then
		e.Shape = p.Shape
		e.ShapeInOut = p.InOut or Enum.ParticleEmitterShapeInOut.Outward
		e.ShapeStyle = p.Style or Enum.ParticleEmitterShapeStyle.Volume
	end
	if p.Grid then
		e.FlipbookLayout = p.Grid
		e.FlipbookMode = p.Mode or Enum.ParticleFlipbookMode.OneShot
		if p.Fps then
			e.FlipbookFramerate = NR(p.Fps)
		end
		e.FlipbookStartRandom = p.StartRandom or false
	end
	for k, v in p.A or {} do
		e:SetAttribute(k, v)
	end
	e.Parent = parent
	return e
end

-- ── общие слои (одна форма — много эффектов) ─────────────────────────────────────────────────────────────────
local function flash(parent: Instance, size: number, life: number, a: { [string]: any }?)
	return pe("Flash", parent, {
		Tex = T.BURST,
		Size = ns({ { 0, size * 0.35 }, { 0.25, size }, { 1, size * 1.1 } }),
		Transp = ns({ { 0, 0 }, { 0.45, 0.35 }, { 1, 1 } }),
		Life = NR(life),
		LE = 1,
		Z = 2,
		Rot = NR(-20, 20),
		A = a or { Emit = 1, Tint = true },
	})
end
local function groundRing(parent: Instance, name: string, s0: number, s1: number, life: number, a: { [string]: any }, color: Color3?, le: number?)
	-- LightEmission < 1: аддитивное белое кольцо пропадает на светлом полу лобби
	return pe(name, parent, {
		Tex = T.RING,
		Color = CS(color or W),
		Size = ns({ { 0, s0 }, { 0.35, s0 + (s1 - s0) * 0.75 }, { 1, s1 } }),
		Orient = FLAT,
		Speed = NR(0.01),
		Transp = ns({ { 0, 0 }, { 0.55, 0.35 }, { 1, 1 } }),
		Life = NR(life),
		LE = le or 0.45,
		Bright = 1.6,
		Rot = NR(0, 360),
		A = a,
	})
end
local function sparks(parent: Instance, name: string, p: { [string]: any })
	return pe(name, parent, {
		Tex = T.FLARE,
		Color = p.Color,
		Size = ns({ { 0, p.size * 0.4 }, { 0.15, p.size, 0.3 * p.size }, { 1, 0 } }),
		Transp = NS(0),
		Life = p.life or NR(0.35, 0.7),
		Speed = p.speed or NR(10, 22),
		Spread = p.spread or Vector2.new(180, 180),
		Drag = p.drag or 5,
		Accel = p.accel or Vector3.new(0, -6, 0),
		LE = 1,
		Rot = NR(-30, 30),
		RotSpeed = NR(-90, 90),
		A = p.A,
	})
end
local function dust(parent: Instance, name: string, p: { [string]: any })
	return pe(name, parent, {
		Tex = T.PUFF8,
		Grid = G8,
		Color = p.Color or cs({ { 0, C.Dust }, { 1, C.DustDark } }),
		Size = ns({ { 0, p.size * 0.5, p.size * 0.15 }, { 1, p.size * 1.4, p.size * 0.3 } }),
		Transp = ns({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
		Life = p.life or NR(0.6, 0.9),
		Speed = p.speed or NR(8, 16),
		Spread = p.spread or Vector2.new(85, 10),
		Drag = p.drag or 5,
		Accel = Vector3.new(0, 2, 0),
		LI = 0.8,
		RotSpeed = NR(-40, 40),
		A = p.A,
	})
end
local function rays(parent: Instance, name: string, p: { [string]: any })
	-- лучи-штрихи: вытянутые по скорости мягкие точки (VelocityParallel + Squash)
	return pe(name, parent, {
		Tex = T.DOT,
		Color = p.Color,
		Size = ns({ { 0, p.size }, { 0.6, p.size * 0.8 }, { 1, 0 } }),
		Squash = ns({ { 0, p.squash or 3 }, { 1, p.squash or 3 } }),
		Orient = PAR,
		Transp = ns({ { 0, 0.05 }, { 0.7, 0.3 }, { 1, 1 } }),
		Life = p.life or NR(0.3, 0.5),
		Speed = p.speed or NR(30, 55),
		Spread = p.spread or Vector2.new(180, 180),
		Drag = p.drag or 6,
		LE = 1,
		Rot = NR(0),
		A = p.A,
	})
end
local function confetti(parent: Instance, name: string, p: { [string]: any })
	return pe(name, parent, {
		Tex = T.CONF,
		Grid = G8,
		Mode = RANDOM,
		Color = p.Color or CS(W),
		Size = ns({ { 0, p.size }, { 1, p.size * 0.8 } }),
		Transp = ns({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
		Life = p.life or NR(1.2, 1.9),
		Speed = p.speed or NR(22, 38),
		Spread = p.spread or Vector2.new(35, 35),
		Drag = 2.2,
		Accel = Vector3.new(0, -26, 0),
		LI = 0.3,
		RotSpeed = NR(-200, 200),
		A = p.A,
	})
end

-- ══════════════════════════════════════════════════════════════════════════════════════════════════════════════
function Templates.Build(): Folder
	local root = Instance.new("Folder")
	root.Name = "Vfx"
	root:SetAttribute("Version", Templates.VERSION)
	root:SetAttribute("Builder", "src/shared/Fx/Templates.luau (tools/vfx/build_vfx.luau)")

	-- ═══ OneShot: Folder → Attachment|Part (атрибут Flat = лежит на земле, Up = нормаль) → эмиттеры ═══
	local one = folder("OneShot", root)

	-- DoorOpen: вспышка из проёма, искры наружу, кольцо по земле, пыль у порога, мотыльки света
	do
		local f = folder("DoorOpen", one)
		local core = att("Core", f) -- в центре портала, Top = вперёд от двери
		flash(core, 16, 0.3)
		sparks(core, "Sparks", { size = 0.9, speed = NR(14, 30), spread = Vector2.new(55, 55), A = { Emit = 26, Tint = true } })
		rays(core, "Rays", { size = 0.5, squash = 4, speed = NR(30, 50), spread = Vector2.new(70, 70), A = { Emit = 14, Tint = true } })
		pe("Motes", core, {
			Tex = T.DOT,
			Size = ns({ { 0, 0 }, { 0.2, 0.45, 0.15 }, { 1, 0 } }),
			Transp = ns({ { 0, 0 }, { 1, 0.4 } }),
			Life = NR(1.2, 2),
			Speed = NR(3, 8),
			Spread = Vector2.new(70, 70),
			Drag = 1.5,
			Accel = Vector3.new(0, 2.5, 0),
			LE = 1,
			A = { Emit = 18, Delay = 0.08, Tint = true },
		})
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Ring", 4, 34, 0.55, { Emit = 1, Tint = true })
		groundRing(g, "Ring2", 2, 20, 0.45, { Emit = 1, Delay = 0.1 })
		dust(g, "Dust", { size = 3, speed = NR(10, 18), A = { Emit = 10 } })
	end

	-- DoorClose: портал схлопывается — внутрь искры, хлопок
	do
		local f = folder("DoorClose", one)
		local core = att("Core", f)
		flash(core, 9, 0.22)
		pe("Implode", core, {
			Tex = T.FLARE,
			Size = ns({ { 0, 0.9 }, { 1, 0 } }),
			Life = NR(0.35, 0.5),
			Speed = NR(-16, -10),
			Spread = Vector2.new(180, 180),
			LE = 1,
			A = { Emit = 16, Tint = true },
		})
		local g = att("Ground", f, { Flat = true })
		dust(g, "Dust", { size = 2.5, speed = NR(6, 12), A = { Emit = 8, Delay = 0.15 } })
	end

	-- DoorSpawn / DoorVanish (конвейер): вспышка-кольцо + искры
	do
		local f = folder("DoorSpawn", one)
		local core = att("Core", f)
		flash(core, 12, 0.25)
		pe("Ring", core, {
			Tex = T.RING,
			Size = ns({ { 0, 2 }, { 1, 16 } }),
			Transp = ns({ { 0, 0 }, { 1, 1 } }),
			Life = NR(0.4),
			LE = 1,
			A = { Emit = 1, Tint = true },
		})
		sparks(core, "Sparks", { size = 0.7, speed = NR(8, 18), A = { Emit = 14, Tint = true } })
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Ring", 2, 18, 0.4, { Emit = 1, Tint = true })
	end
	do
		local f = folder("DoorVanish", one)
		local core = att("Core", f)
		flash(core, 10, 0.22)
		sparks(core, "Sparks", { size = 0.7, speed = NR(6, 14), accel = Vector3.new(0, 4, 0), A = { Emit = 14, Tint = true } })
		dust(core, "Puff", {
			size = 3.5,
			speed = NR(4, 9),
			spread = Vector2.new(180, 180),
			Color = cs({ { 0, W }, { 1, Color3.fromRGB(220, 225, 235) } }),
			A = { Emit = 7 },
		})
	end

	-- PortalBody (вход/выход): столб света вокруг игрока + спираль искр + кольцо на земле
	do
		local f = folder("PortalBody", one)
		local core = att("Core", f) -- на уровне пояса
		pe("Glow", core, {
			Tex = T.DOT,
			Size = ns({ { 0, 4 }, { 0.2, 9 }, { 1, 10 } }),
			Transp = ns({ { 0, 0.25 }, { 1, 1 } }),
			Life = NR(0.45),
			LE = 1,
			Z = -1,
			A = { Emit = 1, Tint = true },
		})
		sparks(core, "Spiral", {
			size = 0.6,
			life = NR(0.6, 0.9),
			speed = NR(3, 6),
			spread = Vector2.new(180, 15),
			drag = 1,
			accel = Vector3.new(0, 14, 0),
			A = { Emit = 22, Tint = true },
		})
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Ring", 1, 12, 0.4, { Emit = 1, Tint = true })
		rays(g, "Column", {
			size = 0.7,
			squash = 5,
			speed = NR(18, 28),
			spread = Vector2.new(10, 10),
			life = NR(0.25, 0.4),
			A = { Emit = 10, Tint = true },
		})
	end

	-- GuardianWake: рык — ударная волна по земле, пыль, комья, кольцо рыка у головы
	do
		local f = folder("GuardianWake", one)
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Shock", 4, 48, 0.6, { Emit = 1 }, Color3.fromRGB(255, 226, 170), 0)
		groundRing(g, "Shock2", 2, 30, 0.5, { Emit = 1, Delay = 0.12 }, Color3.fromRGB(255, 226, 170), 0)
		dust(g, "Dust", { size = 6, speed = NR(18, 30), spread = Vector2.new(88, 4), life = NR(0.8, 1.2), A = { Emit = 24 } })
		pe("Debris", g, {
			Tex = T.DOT,
			Color = CS(C.DustDark),
			Size = ns({ { 0, 0.5, 0.2 }, { 1, 0.2 } }),
			Transp = ns({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
			Life = NR(0.6, 1),
			Speed = NR(16, 28),
			Spread = Vector2.new(60, 60),
			Drag = 1,
			Accel = Vector3.new(0, -70, 0),
			LI = 1,
			A = { Emit = 16 },
		})
		local head = att("Head", f) -- у головы, кольцо смотрит в камеру
		pe("Roar", head, {
			Tex = T.RING,
			Size = ns({ { 0, 3 }, { 1, 26 } }),
			Transp = ns({ { 0, 0.2 }, { 1, 1 } }),
			Life = NR(0.5),
			LE = 0.6,
			Color = CS(Color3.fromRGB(255, 245, 225)),
			A = { Emit = 1 },
		})
		pe("Roar2", head, {
			Tex = T.RING,
			Size = ns({ { 0, 2 }, { 1, 18 } }),
			Transp = ns({ { 0, 0.3 }, { 1, 1 } }),
			Life = NR(0.45),
			LE = 0.6,
			Color = CS(Color3.fromRGB(255, 245, 225)),
			A = { Emit = 1, Delay = 0.15 },
		})
	end

	-- GuardianStep: тяжёлый шаг в погоне (код зовёт ~3 Гц): маленький клуб пыли
	do
		local f = folder("GuardianStep", one)
		local g = att("Ground", f, { Flat = true })
		dust(g, "Dust", { size = 2.6, speed = NR(5, 10), spread = Vector2.new(80, 20), life = NR(0.5, 0.7), A = { Emit = 3 } })
	end

	-- Caught: удар — вспышка, кольцо удара, звёздочки, клубы
	do
		local f = folder("Caught", one)
		local core = att("Core", f)
		flash(core, 11, 0.2, { Emit = 1 })
		pe("Impact", core, {
			Tex = T.RING,
			Color = CS(C.Hit),
			Size = ns({ { 0, 1 }, { 1, 14 } }),
			Transp = ns({ { 0, 0 }, { 1, 1 } }),
			Life = NR(0.3),
			LE = 1,
			A = { Emit = 1 },
		})
		pe("Stars", core, {
			Tex = T.BURST,
			Color = CS(C.Star),
			Size = ns({ { 0, 1.6 }, { 0.7, 1.2 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.5, 0.8),
			Speed = NR(12, 22),
			Spread = Vector2.new(180, 180),
			Drag = 5,
			LE = 1,
			RotSpeed = NR(-240, 240),
			A = { Emit = 9 },
		})
		dust(core, "Puff", { size = 2.4, speed = NR(6, 12), spread = Vector2.new(180, 180), A = { Emit = 6 } })
	end

	-- Dizzy (петля на голове после удара): звёздочки кружатся вокруг головы
	do
		local f = folder("Dizzy", one)
		local a = att("Head", f)
		pe("Stars", a, {
			Tex = T.BURST,
			Color = CS(C.Star),
			Size = ns({ { 0, 0 }, { 0.2, 0.9 }, { 0.8, 0.9 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.7, 0.9),
			Speed = NR(2, 3),
			Spread = Vector2.new(180, 10),
			LE = 1,
			Locked = true,
			RotSpeed = NR(-180, 180),
			Rate = 7,
			A = { Loop = true },
		})
	end

	-- Safe: зелёное кольцо + конфетти + искры (купол — Part ForceField в коде)
	do
		local f = folder("Safe", one)
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Ring", 2, 30, 0.6, { Emit = 1 }, C.Safe)
		groundRing(g, "Ring2", 1, 18, 0.5, { Emit = 1, Delay = 0.12 }, W)
		confetti(g, "Confetti", { size = 1.1, A = { Emit = 34 } })
		sparks(g, "Sparks", { Color = CS(C.Safe), size = 0.8, speed = NR(10, 20), spread = Vector2.new(50, 50), A = { Emit = 16 } })
	end

	-- LootboxGrab: вспышка, лучи вверх, искры, кольцо под пьедесталом
	do
		local f = folder("LootboxGrab", one)
		local core = att("Core", f)
		flash(core, 12, 0.25)
		rays(core, "RaysUp", {
			size = 0.8,
			squash = 6,
			speed = NR(35, 55),
			spread = Vector2.new(22, 22),
			life = NR(0.35, 0.55),
			A = { Emit = 12, Tint = true },
		})
		sparks(core, "Sparks", { size = 0.8, speed = NR(10, 22), A = { Emit = 20, Tint = true } })
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Ring", 2, 22, 0.45, { Emit = 1, Tint = true })
	end

	-- UnpackCharge (держатель-сфера: частицы стягиваются внутрь к коробке; код включает Rate)
	do
		local f = folder("UnpackCharge", one)
		local h = holder("Gather", f, Vector3.new(11, 11, 11))
		pe("Gather", h, {
			Tex = T.FLARE,
			Size = ns({ { 0, 0 }, { 0.3, 0.7 }, { 1, 0.2 } }),
			Transp = NS(0),
			Life = NR(0.5, 0.6),
			Speed = NR(9, 11),
			Shape = Enum.ParticleEmitterShape.Sphere,
			InOut = Enum.ParticleEmitterShapeInOut.Inward,
			Style = Enum.ParticleEmitterShapeStyle.Surface,
			LE = 1,
			Rate = 30,
			A = { Loop = true, Tint = true, MaxRate = 60 },
		})
		pe("Streaks", h, {
			Tex = T.DOT,
			Size = ns({ { 0, 0.25 }, { 1, 0.1 } }),
			Squash = ns({ { 0, 3 }, { 1, 3 } }),
			Orient = PAR,
			Transp = ns({ { 0, 0.4 }, { 1, 0 } }),
			Life = NR(0.45),
			Speed = NR(11, 13),
			Shape = Enum.ParticleEmitterShape.Sphere,
			InOut = Enum.ParticleEmitterShapeInOut.Inward,
			Style = Enum.ParticleEmitterShapeStyle.Surface,
			LE = 1,
			Rate = 20,
			A = { Loop = true, Tint = true, MaxRate = 45 },
		})
	end

	-- Unpack: раскрытие питомца — сила по редкости (MinTier: 1 Common … 8 Secret)
	do
		local f = folder("Unpack", one)
		local core = att("Core", f)
		flash(core, 14, 0.3)
		pe("Core2", core, { -- белое ядро поверх цвета
			Tex = T.DOT,
			Size = ns({ { 0, 3 }, { 0.3, 7 }, { 1, 8 } }),
			Transp = ns({ { 0, 0 }, { 1, 1 } }),
			Life = NR(0.25),
			LE = 1,
			Z = 3,
			A = { Emit = 1 },
		})
		rays(core, "Rays", { size = 0.9, squash = 6, speed = NR(40, 70), life = NR(0.35, 0.6), A = { Emit = 18, Tint = true, MinTier = 3 } })
		rays(core, "RaysUp", {
			size = 1.1,
			squash = 8,
			speed = NR(45, 70),
			spread = Vector2.new(14, 14),
			life = NR(0.45, 0.7),
			A = { Emit = 10, Tint = true, MinTier = 4 },
		})
		sparks(core, "Sparks", { size = 1, speed = NR(12, 26), life = NR(0.5, 0.9), A = { Emit = 24, Tint = true } })
		pe("Ring", core, {
			Tex = T.RING,
			Size = ns({ { 0, 2 }, { 1, 22 } }),
			Transp = ns({ { 0, 0 }, { 1, 1 } }),
			Life = NR(0.45),
			LE = 1,
			A = { Emit = 1, Tint = true, MinTier = 2 },
		})
		pe("Ring2", core, {
			Tex = T.RING,
			Size = ns({ { 0, 2 }, { 1, 30 } }),
			Transp = ns({ { 0, 0.1 }, { 1, 1 } }),
			Life = NR(0.6),
			LE = 1,
			A = { Emit = 1, Tint = true, Delay = 0.12, MinTier = 5 },
		})
		confetti(core, "Confetti", { size = 1.2, spread = Vector2.new(50, 50), A = { Emit = 45, Delay = 0.05, MinTier = 5 } })
		pe("Glitter", core, { -- медленно оседающий блеск — послевкусие
			Tex = T.FLARE,
			Size = ns({ { 0, 0 }, { 0.15, 0.6 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(1.2, 2),
			Speed = NR(4, 10),
			Spread = Vector2.new(180, 180),
			Drag = 3,
			Accel = Vector3.new(0, -2, 0),
			LE = 1,
			RotSpeed = NR(-60, 60),
			A = { Emit = 20, Delay = 0.15, Tint = true, MinTier = 3 },
		})
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Ring", 2, 18, 0.5, { Emit = 1, Tint = true })
		dust(g, "Dust", { size = 2, speed = NR(8, 14), A = { Emit = 6 } })
	end

	-- Mutation: дополнительный слой поверх Unpack (Gold — золотые блики, Rainbow — радужные, Crystal — осколки)
	do
		local f = folder("Mutation", one)
		local core = att("Core", f)
		pe("Shards", core, {
			Tex = T.BURST,
			Size = ns({ { 0, 1.4 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.6, 1),
			Speed = NR(14, 28),
			Spread = Vector2.new(180, 180),
			Drag = 4,
			LE = 1,
			RotSpeed = NR(-300, 300),
			A = { Emit = 26, Tint = true },
		})
		pe("Halo", core, {
			Tex = T.RING,
			Size = ns({ { 0, 4 }, { 1, 12 } }),
			Transp = ns({ { 0, 0.1 }, { 1, 1 } }),
			Life = NR(0.7),
			LE = 1,
			A = { Emit = 1, Tint = true, Delay = 0.1 },
		})
	end

	-- BatHit: удар битой — вспышка, кольцо, звёздочки, щепки-искры
	do
		local f = folder("BatHit", one)
		local core = att("Core", f)
		flash(core, 7, 0.16, { Emit = 1 })
		pe("Impact", core, {
			Tex = T.RING,
			Color = CS(Color3.fromRGB(255, 240, 200)),
			Size = ns({ { 0, 1 }, { 1, 10 } }),
			Transp = ns({ { 0, 0 }, { 1, 1 } }),
			Life = NR(0.25),
			LE = 1,
			A = { Emit = 1 },
		})
		pe("Stars", core, {
			Tex = T.BURST,
			Color = CS(C.Star),
			Size = ns({ { 0, 1.2 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.4, 0.6),
			Speed = NR(10, 18),
			Spread = Vector2.new(180, 180),
			Drag = 5,
			LE = 1,
			RotSpeed = NR(-240, 240),
			A = { Emit = 6 },
		})
		rays(core, "Streaks", { Color = CS(C.Hit), size = 0.35, squash = 4, speed = NR(25, 40), life = NR(0.15, 0.25), A = { Emit = 8 } })
	end

	-- ItemDrop: предмет выпал — пуф на земле + блеск
	do
		local f = folder("ItemDrop", one)
		local g = att("Ground", f, { Flat = true })
		dust(g, "Puff", { size = 2.2, speed = NR(6, 11), A = { Emit = 7 } })
		groundRing(g, "Ring", 1, 10, 0.35, { Emit = 1, Tint = true })
		sparks(g, "Sparks", { size = 0.6, speed = NR(8, 14), spread = Vector2.new(60, 60), A = { Emit = 10, Tint = true } })
	end

	-- Coin: блеск при исчезании монетки / продаже
	do
		local f = folder("CoinSparkle", one)
		local core = att("Core", f)
		sparks(core, "Sparks", { Color = CS(C.Gold), size = 0.7, speed = NR(4, 10), life = NR(0.25, 0.45), A = { Emit = 5 } })
	end

	-- Rebirth: кульминация — колонна света, лучи, конфетти, двойное кольцо
	do
		local f = folder("Rebirth", one)
		local core = att("Core", f)
		flash(core, 26, 0.45)
		rays(core, "Rays", { size = 1.4, squash = 8, speed = NR(50, 90), life = NR(0.5, 0.8), A = { Emit = 32, Tint = true } })
		rays(core, "Pillar", {
			size = 2.2,
			squash = 10,
			speed = NR(70, 100),
			spread = Vector2.new(4, 4),
			life = NR(0.6, 0.9),
			A = { Emit = 16, Tint = true },
		})
		sparks(core, "Sparks", { size = 1.3, speed = NR(18, 40), life = NR(0.7, 1.2), A = { Emit = 50, Tint = true } })
		confetti(core, "Confetti", { size = 1.4, spread = Vector2.new(60, 60), speed = NR(30, 50), A = { Emit = 60, Delay = 0.08 } })
		local g = att("Ground", f, { Flat = true })
		groundRing(g, "Ring", 4, 60, 0.8, { Emit = 1, Tint = true })
		groundRing(g, "Ring2", 2, 40, 0.7, { Emit = 1, Delay = 0.2 })
		dust(g, "Dust", { size = 4, speed = NR(16, 26), A = { Emit = 14 } })
	end

	-- ═══ Loop: постоянные эффекты (код клонирует один раз на объект и ставит Rate) ═══
	local loop = folder("Loop", root)

	-- PortalMotes: в портале двери — мотыльки света выплывают наружу и искорки по краю
	do
		local f = folder("Portal", loop)
		local a = att("Motes", f) -- Top = вперёд от двери
		pe("Motes", a, {
			Tex = T.DOT,
			Size = ns({ { 0, 0 }, { 0.2, 0.35, 0.12 }, { 1, 0 } }),
			Transp = ns({ { 0, 0.1 }, { 1, 0.5 } }),
			Life = NR(1.4, 2.2),
			Speed = NR(1.5, 3.5),
			Spread = Vector2.new(50, 60),
			Drag = 0.6,
			Accel = Vector3.new(0, 1.2, 0),
			LE = 1,
			Rate = 7,
			A = { Tint = true, MaxRate = 7 },
		})
		pe("Glints", a, {
			Tex = T.FLARE,
			Size = ns({ { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.35, 0.6),
			Speed = NR(0.5, 1.5),
			Spread = Vector2.new(70, 70),
			LE = 1,
			Rot = NR(-15, 15),
			Rate = 3,
			A = { Tint = true, MaxRate = 3 },
		})
	end

	-- LootboxIdle: блёстки вокруг коробки + мотыльки вверх (держатель-куб по габариту коробки)
	do
		local f = folder("Lootbox", loop)
		local h = holder("Aura", f, Vector3.new(4.4, 4.4, 4.4))
		pe("Glints", h, {
			Tex = T.FLARE,
			Size = ns({ { 0, 0 }, { 0.3, 0.75 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.4, 0.7),
			Speed = NR(0.3, 1),
			Shape = Enum.ParticleEmitterShape.Box,
			Style = Enum.ParticleEmitterShapeStyle.Surface,
			LE = 1,
			Rot = NR(-20, 20),
			Rate = 3,
			A = { Tint = true, MaxRate = 3 },
		})
		pe("Motes", h, {
			Tex = T.DOT,
			Size = ns({ { 0, 0 }, { 0.2, 0.3 }, { 1, 0 } }),
			Transp = ns({ { 0, 0.2 }, { 1, 0.6 } }),
			Life = NR(1.2, 1.8),
			Speed = NR(1.5, 3),
			Spread = Vector2.new(15, 15),
			Shape = Enum.ParticleEmitterShape.Box,
			Style = Enum.ParticleEmitterShapeStyle.Volume,
			LE = 1,
			Rate = 4,
			A = { Tint = true, MaxRate = 4 },
		})
	end

	-- HeldTrail: шлейф лутбокса в руках (Trail между двумя Attachment + искорки)
	do
		local f = folder("Held", loop)
		local tr = Instance.new("Trail")
		tr.Name = "Trail"
		tr.FaceCamera = true
		tr.Lifetime = 0.45
		tr.MinLength = 0.2
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Transparency = ns({ { 0, 0.25 }, { 1, 1 } })
		tr.WidthScale = ns({ { 0, 1 }, { 1, 0 } })
		tr.Enabled = false
		tr:SetAttribute("Tint", true)
		tr.Parent = f
		local a = att("Sparks", f)
		pe("Sparks", a, {
			Tex = T.FLARE,
			Size = ns({ { 0, 0.6 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.3, 0.5),
			Speed = NR(1, 3),
			Spread = Vector2.new(180, 180),
			LE = 1,
			Rate = 14,
			A = { Tint = true, MaxRate = 14 },
		})
	end

	-- GuardianDust: пыль из-под лап при беге
	do
		local f = folder("GuardianDust", loop)
		local a = att("Feet", f)
		dust(a, "Dust", { size = 2.8, speed = NR(3, 7), spread = Vector2.new(70, 70), life = NR(0.6, 0.9), A = { MaxRate = 16 } })
	end

	-- ProtectSpark: искры у основания лазера (вкл/выкл)
	do
		local f = folder("ProtectSpark", loop)
		local a = att("Base", f)
		pe("Sparks", a, {
			Tex = T.FLARE,
			Color = CS(C.Laser),
			Size = ns({ { 0, 0.5 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.2, 0.35),
			Speed = NR(3, 7),
			Spread = Vector2.new(60, 60),
			Accel = Vector3.new(0, -20, 0),
			LE = 1,
			A = { Emit = 6 },
		})
	end

	-- DropAura: выпавший предмет зовёт подобрать — кольцо-пульс + блёстки
	do
		local f = folder("DropAura", loop)
		local a = att("Ground", f, { Flat = true })
		pe("Pulse", a, {
			Tex = T.RING,
			Size = ns({ { 0, 1 }, { 1, 6 } }),
			Orient = FLAT,
			Speed = NR(0.01),
			Transp = ns({ { 0, 0.2 }, { 1, 1 } }),
			Life = NR(0.9),
			LE = 1,
			Rot = NR(0),
			Rate = 1.4,
			A = { Tint = true, MaxRate = 1.4 },
		})
		pe("Glints", a, {
			Tex = T.FLARE,
			Size = ns({ { 0, 0 }, { 0.3, 0.6 }, { 1, 0 } }),
			Transp = NS(0),
			Life = NR(0.5, 0.8),
			Speed = NR(2, 4),
			Spread = Vector2.new(30, 30),
			LE = 1,
			Rate = 5,
			A = { Tint = true, MaxRate = 5 },
		})
	end

	-- AmbientForest: светлячки, пыльца в лучах, листопад (держатель-бокс едет за камерой)
	do
		local f = folder("AmbientForest", loop)
		local h = holder("Box", f, Vector3.new(110, 36, 110))
		pe("Fireflies", h, {
			Tex = T.DOT,
			Color = CS(C.Firefly),
			Size = ns({ { 0, 0 }, { 0.15, 0.32 }, { 0.5, 0.22 }, { 0.75, 0.34 }, { 1, 0 } }),
			Transp = ns({ { 0, 1 }, { 0.15, 0 }, { 0.35, 0.6 }, { 0.5, 0 }, { 0.7, 0.5 }, { 0.85, 0 }, { 1, 1 } }),
			Life = NR(4, 6),
			Speed = NR(0.4, 1.4),
			Spread = Vector2.new(180, 180),
			Accel = Vector3.new(0, 0.15, 0),
			LE = 1,
			Bright = 2,
			Rate = 7,
			A = { MaxRate = 7 },
		})
		pe("Pollen", h, {
			Tex = T.DOT,
			Color = CS(C.Pollen),
			Size = ns({ { 0, 0 }, { 0.2, 0.12 }, { 0.8, 0.12 }, { 1, 0 } }),
			Transp = ns({ { 0, 0.3 }, { 1, 0.6 } }),
			Life = NR(5, 7),
			Speed = NR(0.2, 0.6),
			Spread = Vector2.new(180, 180),
			LE = 0.6,
			LI = 0.4,
			Rate = 14,
			A = { MaxRate = 14 },
		})
		pe("Leaves", h, {
			Tex = T.LEAF,
			Color = cs({ { 0, Color3.fromRGB(150, 205, 90) }, { 0.6, Color3.fromRGB(200, 200, 80) }, { 1, Color3.fromRGB(225, 160, 70) } }),
			Size = ns({ { 0, 0.55, 0.15 }, { 1, 0.55, 0.15 } }),
			Transp = ns({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }),
			Life = NR(6, 8),
			Speed = NR(0.5, 1.2),
			Spread = Vector2.new(180, 180),
			Accel = Vector3.new(0.4, -1.3, 0.25),
			Drag = 0.3,
			LI = 1,
			RotSpeed = NR(-70, 70),
			Rate = 1.6,
			A = { MaxRate = 1.6 },
		})
	end

	return root
end

return Templates
