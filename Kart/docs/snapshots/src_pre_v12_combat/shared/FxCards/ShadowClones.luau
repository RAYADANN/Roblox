--!nonstrict
-- FxCards.ShadowClones "Shadow Clones" — VFX batch 5 (owner: vfx, 04.11). Ninja shadow-clone skill (no names / logos).
--   ShadowClonesSpawn(kart, clones: {BasePart})  white-grey cartoon "poof" at the caster, then on EVERY carrier part a dark
--                                    see-through copy of the CASTER's kart (navy body, blue Highlight outline, dark wisps,
--                                    blue chakra arcs, afterimage trail). The copy follows its carrier every frame:
--                                    position = carrier position treated as a kart CHASSIS centre (same height as a real
--                                    chassis), heading = direction of travel (the carrier's own rotation is ignored).
--                                    The server carrier is hidden locally. If a carrier disappears without a hit → small poof.
--   ShadowCloneHit(pos)              the nearest live clone (≤ 14 studs) vanishes in a big poof + fire pop (it killed);
--                                    with no clone nearby the poof still plays at pos.
-- Visual only (coder-combat owns carriers, fan-out, homing and the kill).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.ShadowClones.{Puff, Pop, Clone, Vanish}
--   Clone — attrs BodyColor, BodyTransparency, BodyMaterial, FillColor/FillTransparency/OutlineColor/OutlineTransparency
--           (Highlight), FadeIn, FadeOut (s), Scale; children Aura (wisps/chakra/motes) + TA/TB + Trail → put on the carrier
-- Budget: per clone = the kart's Visual parts (~300, local, anchored, BulkMoveTo) + 1 Highlight + ≈ 25 particles;
--         poof ≈ 60 particles, vanish ≈ 100 + 1 mesh. Lights: 1 per poof.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
local MAX_LIFE = 15
local HIT_RADIUS = 14

return function(kit)
	local live = {} -- [rec] = true
	local conn = nil

	local KILL = { "Decal", "Texture", "ParticleEmitter", "Trail", "Beam", "PointLight", "SpotLight", "SurfaceLight", "Sound",
		"BillboardGui", "SurfaceGui", "Highlight", "SurfaceAppearance", "Fire", "Smoke", "Sparkles" }
	local function strip(d: Instance): boolean
		if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") then return true end
		for _, c in KILL do if d:IsA(c) then return true end end
		return false
	end

	-- dark copy of the caster's Visual; offsets are relative to the caster's chassis
	local function makeBody(kart: Model, c: BasePart, tpl: Instance)
		local vis = kart:FindFirstChild("Visual")
		if not vis then return nil end
		local m = vis:Clone()
		m.Name = "FxShadowClone"
		local col = tpl:GetAttribute("BodyColor") or Color3.fromRGB(22, 32, 74)
		local tr = tpl:GetAttribute("BodyTransparency") or 0.3
		local mat = Enum.Material[tpl:GetAttribute("BodyMaterial") or "SmoothPlastic"] or Enum.Material.SmoothPlastic
		local k = tpl:GetAttribute("Scale") or 1
		local list, offs, targets = {}, {}, {}
		local inv = c.CFrame:Inverse()
		for _, d in m:GetDescendants() do
			if strip(d) then
				d:Destroy()
			elseif d:IsA("BasePart") then
				if d.Transparency >= 0.98 then
					d:Destroy()
				else
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
					d.Color, d.Material = col, mat
					if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
					if d:IsA("UnionOperation") then d.UsePartColor = true end
					local off = inv * d.CFrame
					if k ~= 1 then off = off.Rotation + off.Position * k; d.Size *= k end
					table.insert(list, d)
					table.insert(offs, off)
					table.insert(targets, math.max(d.Transparency, tr))
					d.Transparency = 1
				end
			end
		end
		local hl = Instance.new("Highlight")
		hl.Name = "FxShadowOutline"
		hl.FillColor = tpl:GetAttribute("FillColor") or Color3.fromRGB(28, 44, 116)
		hl.OutlineColor = tpl:GetAttribute("OutlineColor") or Color3.fromRGB(73, 180, 255)
		hl.FillTransparency, hl.OutlineTransparency = 1, 1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = m
		hl.Parent = m
		m.Parent = kit.runtimeFolder()
		return { model = m, parts = list, offs = offs, targets = targets, hl = hl,
			fill = tpl:GetAttribute("FillTransparency") or 0.45, outline = tpl:GetAttribute("OutlineTransparency") or 0 }
	end

	local function hide(inst: Instance)
		local out = {}
		if inst:IsA("BasePart") then table.insert(out, inst) end
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then table.insert(out, d)
			elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then d.Enabled = false end
		end
		for _, p in out do p.LocalTransparencyModifier = 1 end
	end

	local function floorCF(pos: Vector3, look: Vector3?): CFrame
		local f = kit.floorAt(pos)
		return CFrame.lookAt(pos, pos + (look or Vector3.zAxis)), f
	end

	local function poof(name: string, pos: Vector3)
		local cf, f = floorCF(pos)
		T.play(T.get("ShadowClones", name), cf, { floor = f })
	end

	local function destroyRec(rec, fade: number?)
		if rec.dead then return end
		rec.dead = true
		live[rec] = nil
		for _, x in rec.fx do
			if x:IsA("Trail") then x.Enabled = false end
			for _, e in x:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false end end
			task.delay(0.8, function() x:Destroy() end)
		end
		local b = rec.body
		if b then
			local t = fade or 0
			if t <= 0 then b.model:Destroy() else
				rec.fadeOut = { t0 = os.clock(), dur = t }
				task.delay(t + 0.1, function() b.model:Destroy() end)
			end
		end
	end

	local function step(dt)
		if workspace:GetAttribute("FxPause") then return end
		local now = os.clock()
		local parts, cfs = {}, {}
		for rec in live do
			local car = rec.carrier
			local alive = car.Parent ~= nil and now - rec.t0 < MAX_LIFE
			if alive then
				local p = car.Position
				local mv = Vector3.new(p.X - rec.last.X, 0, p.Z - rec.last.Z)
				if mv.Magnitude > 0.02 then rec.heading = rec.heading:Lerp(mv.Unit, math.clamp(dt * 14, 0, 1)) end
				rec.last = p
				rec.pos = p
				local h = rec.heading.Magnitude > 1e-3 and rec.heading.Unit or Vector3.zAxis
				local cf = CFrame.lookAt(p, p + h)
				local b = rec.body
				if b then
					for i, d in b.parts do
						table.insert(parts, d)
						table.insert(cfs, cf * b.offs[i])
					end
					local u = math.clamp((now - rec.t0) / rec.fadeIn, 0, 1)
					if u < 1 or not rec.shown then
						for i, d in b.parts do d.Transparency = 1 - (1 - b.targets[i]) * u end
						b.hl.FillTransparency = 1 - (1 - b.fill) * u
						b.hl.OutlineTransparency = 1 - (1 - b.outline) * u
						rec.shown = u >= 1
					end
				end
			elseif not rec.goneAt then
				rec.goneAt = now -- carrier removed: wait a moment for a ShadowCloneHit that may claim it
				if rec.body then rec.body.model.Parent = nil end
			elseif now - rec.goneAt > 0.15 then
				if not rec.hit then poof("Pop", rec.pos) end
				destroyRec(rec)
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
		if next(live) == nil and conn then conn:Disconnect(); conn = nil end
	end

	local function ShadowClonesSpawn(kart: Model?, clones: { BasePart }?)
		local c = kit.chassisOf(kart)
		local tpl = T.get("ShadowClones", "Clone")
		if not c then return end
		local look = Vector3.new(c.CFrame.LookVector.X, 0, c.CFrame.LookVector.Z)
		look = look.Magnitude > 1e-3 and look.Unit or Vector3.zAxis
		local f = kit.floorAt(c.Position)
		T.play(T.get("ShadowClones", "Puff"), CFrame.lookAt(c.Position, c.Position + look), { floor = f, scale = kit.kartScale(kart) })
		kit.sfx("BalloonPop", c.Position, { vol = 0.8, pitch = 0.55 })
		kit.sfx("Whoosh", c.Position, { vol = 0.7, pitch = 0.7 })
		if kit.isLocal(kart) then kit.shake(0.12) end
		if not tpl or type(clones) ~= "table" then return end
		for i, car in clones do
			local p = kit.partOf(car)
			if p then
				hide(car)
				local rec = { carrier = p, t0 = os.clock(), last = p.Position, pos = p.Position, heading = look, fx = {},
					fadeIn = tpl:GetAttribute("FadeIn") or 0.15 }
				rec.body = makeBody(kart, c, tpl)
				local ta, tb = tpl:FindFirstChild("TA"), tpl:FindFirstChild("TB")
				local aura = tpl:FindFirstChild("Aura")
				if aura then
					local a = aura:Clone()
					a.Parent = p
					for _, e in a:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = true end end
					table.insert(rec.fx, a)
				end
				local trail = tpl:FindFirstChildWhichIsA("Trail")
				if ta and tb and trail then
					local a0, a1, t = ta:Clone(), tb:Clone(), trail:Clone()
					a0.Parent, a1.Parent = p, p
					t.Attachment0, t.Attachment1 = a0, a1
					t.Enabled = true
					t.Parent = p
					table.insert(rec.fx, a0); table.insert(rec.fx, a1); table.insert(rec.fx, t)
				end
				live[rec] = true
				poof("Pop", p.Position)
			end
		end
		if not conn and next(live) then conn = STEP:Connect(step) end
	end

	local function ShadowCloneHit(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		local best, bd = nil, HIT_RADIUS
		for rec in live do
			if not rec.hit then
				local d = (rec.pos - pos).Magnitude
				if d < bd then best, bd = rec, d end
			end
		end
		if best then
			best.hit = true
			destroyRec(best)
		end
		local cf, f = floorCF(pos)
		T.play(T.get("ShadowClones", "Vanish"), cf, { floor = f })
		kit.sfx("BalloonPop", pos, { vol = 0.9, pitch = 0.5 })
		kit.sfx("Explosion", pos, { vol = 0.45, pitch = 1.3, maxLen = 0.8 })
		kit.shake(0.3, pos)
	end

	return { ShadowClonesSpawn = ShadowClonesSpawn, ShadowCloneHit = ShadowCloneHit }
end
