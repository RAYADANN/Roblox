--!nonstrict
-- FxCards.ChainLightning "Chain Lightning" — VFX batch 5 (owner: vfx, 04.11).
--   ChainLightning(kart, targets)   targets = ORDERED list of karts (Model) and/or positions (Vector3), usually 3.
--                                   A cast flash at the hood, then a jagged branching bolt jumps caster → target 1 →
--                                   target 2 → target 3, one hop every Bolt.Hop s (0.09). Each bolt flickers (re-jitters
--                                   every Bolt.Flicker s) for Bolt.Life s, then thins out. On every target: white flash,
--                                   electric burst, crackling arcs that RIDE the kart for ~0.8 s (residual discharges),
--                                   sparks, ring, a scorch on the floor. Bolts follow moving karts while they live.
-- Visual only (coder-combat picks the targets and applies the kill).
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.ChainLightning.{Bolt, Cast, Hit, HitGround}
--   Bolt — Core (white Neon), Glow (cyan Neon), Halo (Beam, soft glow) + attrs SegLen, Jitter, Flicker, Life, Fade, Hop,
--          Branches, BranchLen, CoreWidth, GlowWidth, HaloWidth, Height (aim height above the chassis centre)
-- Budget: per bolt ≈ 10 segments × 2 Neon parts + 8 beams (0.4 s); per hit ≈ 70 particles; lights: 1 per hit.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))
local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat

return function(kit)
	local function A(tpl, n, d) local v = tpl:GetAttribute(n); return type(v) == "number" and v or d end

	-- a point that can follow a kart: returns fn() -> Vector3, chassis?
	local function pointOf(t: any, h: number): ((() -> Vector3)?, BasePart?)
		if typeof(t) == "Vector3" then return function() return t end, nil end
		if typeof(t) == "Instance" then
			local c = kit.chassisOf(t) or kit.partOf(t)
			if c then
				local last = c.Position + Vector3.new(0, h, 0)
				return function()
					if c.Parent then last = c.Position + Vector3.new(0, h, 0) end
					return last
				end, c
			end
		end
		return nil, nil
	end

	local function perp(dir: Vector3): (Vector3, Vector3)
		local u = math.abs(dir.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
		local a = dir:Cross(u).Unit
		return a, dir:Cross(a).Unit
	end

	-- one flickering bolt between two live points
	local function bolt(fa: () -> Vector3, fb: () -> Vector3)
		local tpl = T.get("ChainLightning", "Bolt")
		if not tpl then return end
		local coreT, glowT, haloT = tpl:FindFirstChild("Core"), tpl:FindFirstChild("Glow"), tpl:FindFirstChild("Halo")
		local segLen, jit = A(tpl, "SegLen", 3.2), A(tpl, "Jitter", 1.5)
		local flick, life, fade = A(tpl, "Flicker", 0.045), A(tpl, "Life", 0.36), A(tpl, "Fade", 0.14)
		local nBr, brLen = A(tpl, "Branches", 3), A(tpl, "BranchLen", 4.5)
		local cw, gw, hw = A(tpl, "CoreWidth", 0.22), A(tpl, "GlowWidth", 0.62), A(tpl, "HaloWidth", 3.4)
		local folder = Instance.new("Folder")
		folder.Name = "FxChainBolt"
		folder.Parent = kit.runtimeFolder()
		local pool, beams = {}, {}
		local function seg(i)
			local s = pool[i]
			if not s then
				s = { core = coreT:Clone(), glow = glowT:Clone() }
				s.core.Parent, s.glow.Parent = folder, folder
				s.gt = s.glow.Transparency
				pool[i] = s
			end
			return s
		end
		local function beam(i)
			local b = beams[i]
			if not b and haloT then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Parent, a1.Parent = workspace.Terrain, workspace.Terrain
				local bm = haloT:Clone()
				bm.Attachment0, bm.Attachment1 = a0, a1
				bm.Parent = folder
				b = { a0 = a0, a1 = a1, bm = bm }
				beams[i] = b
			end
			return b
		end
		local used, usedB = 0, 0
		local function place(p0: Vector3, p1: Vector3, k: number, main: boolean)
			local L = (p1 - p0).Magnitude
			if L < 0.05 then return end
			used += 1
			local s = seg(used)
			local cf = CFrame.lookAt((p0 + p1) / 2, p1)
			s.core.Size = Vector3.new(cw * k, cw * k, L + cw * 0.5)
			s.glow.Size = Vector3.new(gw * k, gw * k, L + gw * 0.5)
			s.core.CFrame, s.glow.CFrame = cf, cf
			if main then
				usedB += 1
				local b = beam(usedB)
				if b then
					b.a0.WorldPosition, b.a1.WorldPosition = p0, p1
					b.bm.Width0, b.bm.Width1 = hw * k, hw * k
					b.bm.Enabled = true
				end
			end
		end
		local function rebuild(k: number)
			used, usedB = 0, 0
			local a, b = fa(), fb()
			local d = b - a
			local L = d.Magnitude
			if L < 0.1 then return end
			local dir = d / L
			local u, v = perp(dir)
			local n = math.max(3, math.floor(L / segLen + 0.5))
			local pts = { a }
			for i = 1, n - 1 do
				local t = i / n
				local env = math.sin(t * math.pi) -- pinned at both ends
				local r = jit * env * (0.5 + math.random() * 0.5)
				local ang = math.random() * math.pi * 2
				table.insert(pts, a + d * t + (u * math.cos(ang) + v * math.sin(ang)) * r)
			end
			table.insert(pts, b)
			for i = 1, #pts - 1 do place(pts[i], pts[i + 1], k, true) end
			for _ = 1, nBr do -- forks: 2 short kinked segments off a random joint
				local j = math.random(2, #pts - 1)
				local p = pts[j]
				local ang = math.random() * math.pi * 2
				local side = (u * math.cos(ang) + v * math.sin(ang))
				local q1 = p + (dir * 0.6 + side).Unit * brLen * (0.5 + math.random() * 0.3)
				local q2 = q1 + (dir * 0.3 + side + (u * math.random() - v * math.random()) * 0.6).Unit * brLen * 0.45
				place(p, q1, 0.7, false)
				place(q1, q2, 0.45, false)
			end
			for i = used + 1, #pool do pool[i].core.Size, pool[i].glow.Size = Vector3.zero, Vector3.zero end
			for i = usedB + 1, #beams do beams[i].bm.Enabled = false end
		end
		local t0, nextJ = os.clock(), 0
		local conn
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end
			local t = os.clock() - t0
			if t >= life then
				conn:Disconnect()
				folder:Destroy()
				for _, b in beams do b.a0:Destroy(); b.a1:Destroy() end
				return
			end
			local k = t < life - fade and 1 or math.max((life - t) / fade, 0.05)
			if t >= nextJ then
				nextJ = t + flick
				rebuild(k)
			end
			-- fade: glow + halo thin out
			for i = 1, used do
				local s = pool[i]
				s.glow.Transparency = 1 - (1 - s.gt) * k
			end
			for i = 1, usedB do beams[i].bm.Transparency = NumberSequence.new(1 - 0.75 * k) end
		end)
	end

	local function hitAt(fp: () -> Vector3, c: BasePart?, i: number)
		local p = fp()
		if c and c.Parent then
			T.play(T.get("ChainLightning", "Hit"), c.CFrame, { parent = c })
		else
			T.play(T.get("ChainLightning", "Hit"), CFrame.new(p - Vector3.new(0, 1.2, 0)))
		end
		local f = kit.floorAt(p)
		T.play(T.get("ChainLightning", "HitGround"), CFrame.new(f), { floor = f })
		kit.sfx("Thunder", p, { vol = 0.55, pitch = 1.25 + i * 0.12, maxLen = 0.9 })
		kit.sfx("HitConfirm", p, { vol = 0.4, pitch = 1.4 })
		kit.shake(0.18, p)
	end

	local function ChainLightning(kart: Model?, targets: { any }?)
		local tpl = T.get("ChainLightning", "Bolt")
		local h = tpl and A(tpl, "Height", 1.4) or 1.4
		local hop = tpl and A(tpl, "Hop", 0.09) or 0.09
		local c = kit.chassisOf(kart)
		local from
		if c then
			from = function()
				local cf = c.CFrame
				return (cf * CFrame.new(0, h * 0.8, -c.Size.Z * 0.5 - 0.6)).Position
			end
			local p = from()
			T.play(T.get("ChainLightning", "Cast"), CFrame.lookAt(p, p + c.CFrame.LookVector))
			kit.sfx("Thunder", p, { vol = 0.7, pitch = 1.1, maxLen = 1 })
			if kit.isLocal(kart) then kit.shake(0.15) end
		end
		if type(targets) ~= "table" then return end
		local prev = from
		local i = 0
		for _, tg in targets do
			local fp, tc = pointOf(tg, h)
			if fp then
				i += 1
				local a, b, idx = prev, fp, i
				if a then
					task.delay((idx - 1) * hop, function() bolt(a, b); hitAt(b, tc, idx) end)
				else
					task.delay((idx - 1) * hop, function() hitAt(b, tc, idx) end)
				end
				prev = fp
			end
		end
	end

	return { ChainLightning = ChainLightning }
end
