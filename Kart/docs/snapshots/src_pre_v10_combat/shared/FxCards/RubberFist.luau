--!nonstrict
-- FxCards.RubberFist "Rubber Fist" — VFX batch 4 (owner: vfx, 04.11). Anime rubber-giant-fist skill: a huge rubber fist
-- inflates in front of the bumper, then shoots forward on a stretching arm and snaps back.
--   RubberFistLaunch(kart, length)   inflate (Back pop) → shoot `length` studs (default 40) on a wobbling stretched arm
--                                    with speed lines → short hold → snap back. Rides the kart (origin + direction follow
--                                    the chassis). Timing in the Fist model attributes.
--   RubberFistHit(pos)               cartoon impact: white core, big comic burst, shock ring, yellow stars, dust ring
--                                    on the floor, ground shockwave mesh, "POW!" word, light
-- Visual only (coder-combat owns the hit). If a hit comes while a fist is flying, the fist "squashes" for a moment.
-- Templates (edit by hand in Studio): ReplicatedStorage.Assets.Vfx.V5.RubberFist.{Fist, Arm, Sleeve, Launch, Hit}
--   Fist    — Model of parts (KartRoster style), PrimaryPart Root = fist centre, knuckles toward Root -Z.
--             attrs: Inflate, Shoot, Hold, Back (s), StartScale, Pop (overshoot), Scale, WristBack (studs behind Root)
--             attachments under Root: TrailA/TrailB (wind trail), Lines (speed-line emitter, on while shooting)
--   Arm     — skin Cylinder stretched from the bumper to the wrist (attr Width); Sleeve — red cuff at the bumper end
--   Launch  — puff ring + speed streaks at the bumper when the fist shoots out
--   Hit     — sizes for scale 1
-- Budget: launch ≈ 25 particles + fist 22 parts (local, anchored), hit ≈ 60 + 1 mesh. Lights: hit 1.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local T = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FxTemplate"))

return function(kit)
	local rgb = kit.rgb
	local LEN = 40
	local Muzzle = nil
	pcall(function()
		local CC = require(ReplicatedStorage.Shared.CardConfig)
		Muzzle = CC.Muzzle
		local cfg = CC.Cards.RubberFist
		if cfg then LEN = cfg.Range or cfg.Length or LEN end
	end)
	local STEP = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
	local flying = {} -- rec -> true

	local function muzzleOf(c: BasePart): (Vector3, Vector3)
		if Muzzle then
			local ok, p, f = pcall(Muzzle, c, 0.2)
			if ok and typeof(p) == "Vector3" then return p, f end
		end
		local lv = c.CFrame.LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		f = f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
		return c.Position + f * (c.Size.Z * 0.5 + 0.2) + Vector3.new(0, 0.8, 0), f
	end

	local function local_(src: BasePart): BasePart
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = kit.runtimeFolder()
		return p
	end

	local function RubberFistLaunch(kart: Model?, length: number?)
		local c = kit.chassisOf(kart)
		local tpl = T.get("RubberFist", "Fist")
		if not (c and tpl and tpl:IsA("Model") and tpl.PrimaryPart) then return end
		local L = math.max(tonumber(length) or LEN, 6)
		local A = function(n, d) local v = tpl:GetAttribute(n); return type(v) == "number" and v or d end
		local tIn, tShoot, tHold, tBack = A("Inflate", 0.16), A("Shoot", 0.2), A("Hold", 0.1), A("Back", 0.24)
		local s0, pop, S = A("StartScale", 0.3), A("Pop", 1.18), A("Scale", 1) * kit.kartScale(kart)
		local wristBack = A("WristBack", 2.3)
		local m = tpl:Clone()
		local root = m.PrimaryPart
		local parts = {}
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				if d ~= root then table.insert(parts, { p = d, off = root.CFrame:ToObjectSpace(d.CFrame), size = d.Size }) end
			end
		end
		m.Parent = kit.runtimeFolder()
		local trail = root:FindFirstChildWhichIsA("Trail", true)
		local lines = root:FindFirstChild("Lines", true)
		local lineEms = {}
		if lines then for _, e in lines:GetChildren() do if e:IsA("ParticleEmitter") then e.Enabled = false; table.insert(lineEms, e) end end end
		local armT, sleeveT = T.get("RubberFist", "Arm"), T.get("RubberFist", "Sleeve")
		local arm = armT and armT:IsA("BasePart") and local_(armT) or nil
		local sleeve = sleeveT and sleeveT:IsA("BasePart") and local_(sleeveT) or nil
		local armW = arm and (arm:GetAttribute("Width") or arm.Size.Y) or 1.4
		local rec = { squash = 0 }
		flying[rec] = true
		local t0 = os.clock()
		local launched, back = false, false
		local total = tIn + tShoot + tHold + tBack
		local conn
		local function finish()
			conn:Disconnect()
			flying[rec] = nil
			local _, f = muzzleOf(c.Parent and c or root)
			T.play(T.get("RubberFist", "Launch"), CFrame.lookAt(root.Position, root.Position + f), { scale = 0.6 * S })
			m:Destroy()
			if arm then arm:Destroy() end
			if sleeve then sleeve:Destroy() end
		end
		conn = STEP:Connect(function()
			if workspace:GetAttribute("FxPause") then return end -- screenshots: hold the pose
			local t = os.clock() - t0
			local fz = workspace:GetAttribute("FxPreviewFreeze")
			if type(fz) == "number" and t > fz then t = fz end
			if t >= total or not m.Parent then finish() return end
			local from, dir
			if c.Parent then from, dir = muzzleOf(c) else from, dir = root.Position, root.CFrame.LookVector end
			local sc, ext
			if t < tIn then -- inflate in front of the bumper, pulled back a little (anticipation)
				local u = t / tIn
				local b = 1 + 2.70158 * (u - 1) ^ 3 + 1.70158 * (u - 1) ^ 2 -- Back out
				sc = s0 + (pop - s0) * b
				ext = -0.6 * u
			elseif t < tIn + tShoot then
				local u = (t - tIn) / tShoot
				sc = pop + (1 - pop) * u
				ext = L * (1 - (1 - u) ^ 3)
				if not launched then
					launched = true
					T.play(T.get("RubberFist", "Launch"), CFrame.lookAt(from, from + dir), { scale = S })
					kit.sfx("Whoosh", from, { vol = 0.9, pitch = 0.8 })
					if trail then trail.Enabled = true end
					for _, e in lineEms do e.Enabled = true end
				end
			elseif t < tIn + tShoot + tHold then
				sc, ext = 1, L + math.sin((t - tIn - tShoot) * 60) * 0.4
				for _, e in lineEms do e.Enabled = false end
			else
				local u = (t - tIn - tShoot - tHold) / tBack
				sc = 1 - 0.55 * u
				ext = L * (1 - u * u)
				if not back then
					back = true
					kit.sfx("Boing", c.Parent and c or root, { vol = 0.6, pitch = 1.5 })
				end
			end
			if rec.squash > 0 then
				local q = math.clamp((rec.squash - os.clock()) / 0.12, 0, 1)
				sc *= 1 + 0.12 * q
			end
			sc *= S
			local wrist = from + dir * math.max(ext, 0)
			local centre = wrist + dir * wristBack * sc
			local cf = CFrame.lookAt(centre, centre + dir)
			root.CFrame = cf
			for _, e in parts do
				e.p.Size = e.size * sc
				e.p.CFrame = cf * (e.off.Rotation + e.off.Position * sc)
			end
			if arm then
				local len = math.max((wrist - from).Magnitude, 0.05)
				local wob = 1 + math.sin(t * 45) * 0.08
				local w = armW * S * wob * (ext > L * 0.5 and 0.9 or 1)
				arm.Size = Vector3.new(len, w, w)
				arm.CFrame = CFrame.lookAt((from + wrist) / 2, wrist) * CFrame.Angles(0, math.rad(90), 0)
				arm.Transparency = len < 0.2 and 1 or 0
			end
			if sleeve then
				local sl = sleeve.Size.X
				sleeve.CFrame = CFrame.lookAt(from + dir * sl * 0.5, from + dir * 2) * CFrame.Angles(0, math.rad(90), 0)
			end
		end)
		kit.sfx("Boing", c, { vol = 0.8, pitch = 0.6 })
		if kit.isLocal(kart) then kit.shake(0.2) end
	end

	local function RubberFistHit(pos: Vector3?)
		if typeof(pos) ~= "Vector3" then return end
		for rec in flying do rec.squash = os.clock() + 0.12 end
		local cam = workspace.CurrentCamera
		local toCam = cam and (cam.CFrame.Position - pos) or Vector3.zAxis
		toCam = Vector3.new(toCam.X, 0, toCam.Z)
		toCam = toCam.Magnitude > 1e-3 and toCam.Unit or Vector3.zAxis
		T.play(T.get("RubberFist", "Hit"), CFrame.lookAt(pos, pos + toCam), { floor = kit.floorAt(pos) })
		kit.popWord(pos + Vector3.new(0, 4, 0), "POW!", rgb(255, 225, 60), 4)
		kit.sfx("HammerSlam", pos, { vol = 0.7, pitch = 1.35 })
		kit.sfx("Boing", pos, { vol = 0.7, pitch = 0.9 })
		kit.shake(0.45, pos)
	end

	return { RubberFistLaunch = RubberFistLaunch, RubberFistHit = RubberFistHit }
end
