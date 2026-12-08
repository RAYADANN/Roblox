--!nonstrict
-- Fx (owner: vfx; API GDD §9.1 — signatures are the contract, do not change). Client only; on the server every call is a no-op.
-- Plays READY templates from ReplicatedStorage.Assets.Vfx (built by tools/build_vfx.luau from free Creator Store artist
-- textures). Look + timing live on the templates; this code only clones, positions, scales and emits.
-- Never errors outward, never yields. Callers already pcall (Ride/Crash/RunClient).
--   Rider rig  (persistent, on character.Board): Spray + Carve (powder by Speed, fan on hard carves), Wobble, Boost stream,
--              Groove trail on the snow, Boost trail. Driven by SnowSpray / Wobble / Boost; stopped by Crash.
--   One-shots  (pooled attachments in Terrain, particles live in world space): Boost, Land, Crash, BoneBreak, Pickup, Record.
--   v5 tricks: SpinRing, TrickTrail, Grab, Uber, Pop, LandClean, LandSloppy, GrindStart/Stop, BoostTrail, ComboBank
--              (block at the end; layers cloned from the templates above, no new assets).
--   Extra (non-contract): Fx.Land(rider, impact) — landing poof (src/client/Vfx/Ambient hooks Ride.Event "Land");
--              Fx.RiderOther(char, speed) — cheap spray for other players (Ambient, 5 Hz); Fx.StopRider(char).
-- Budget: one-shots skip beyond FAR studs from the camera; spray/carve rates are capped by emitter MaxRate attrs.
--   Cosmetics (vfx-cosmetics 10.11): the effect of a slot is picked by the player attribute Fx_<Slot> (Trail / Landing /
--              UberFx / CrashFinisher; "" or unknown Id = the default effect). Templates Assets.Vfx.Cosmetic.<Slot>.<Id>
--              (shared/FxCosmetic builds them; place copy used when its Ver is current). Works for any rider whose
--              Fx calls reach this client: own rider, replay mannequin (→ LocalPlayer's attrs), other riders via
--              RiderOther (trail + landing by ray) and Ambient (crash by RideState). Fx.Preview / Fx.PreviewModel for LOCKER.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local FxCosmetic = nil
pcall(function()
	FxCosmetic = require(script.Parent:FindFirstChild("FxCosmetic"))
end)
local FxShapes = nil -- vfx-v2: 3D layers of the cosmetic one-shots (Landing / UberFx / CrashFinisher)
pcall(function()
	FxShapes = require(script.Parent:FindFirstChild("FxShapes"))
end)

local Fx = {}
Fx.FAR = 260 -- one-shots farther than this from the camera are skipped (other riders)

local IS_CLIENT = RunService:IsClient() or not RunService:IsRunning()

local function vfxRoot(): Instance?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	return a and a:FindFirstChild("Vfx")
end

local function camPos(): Vector3?
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position
end

local function near(pos: Vector3, far: number?): boolean
	local c = camPos()
	return c == nil or (c - pos).Magnitude <= (far or Fx.FAR)
end

-- ── cosmetics: templates + Id of a rider ───────────────────────────────────────────────────────────────────────
local cosRoot: Instance? = nil
local function cosmeticRoot(): Instance?
	if cosRoot and (cosRoot.Parent or cosRoot:GetAttribute("Local")) then
		return cosRoot
	end
	local v = vfxRoot()
	local placed = v and v:FindFirstChild("Cosmetic")
	if placed and FxCosmetic and (placed:GetAttribute("Ver") or 0) >= FxCosmetic.VERSION then
		cosRoot = placed
		return placed
	end
	if not FxCosmetic then
		return placed
	end
	local ok, built = pcall(FxCosmetic.BuildAll)
	if ok and built then
		built:SetAttribute("Local", true) -- built in code (place copy missing / older); not parented
		cosRoot = built
	end
	return cosRoot
end

-- template Folder Cosmetic.<Slot>.<Id> or nil
function Fx.CosTemplate(slot: string, id: string?): Instance?
	if type(id) ~= "string" or id == "" then
		return nil
	end
	local r = cosmeticRoot()
	local s = r and r:FindFirstChild(slot)
	return s and s:FindFirstChild(id)
end

-- equipped effect Id of a rider for a slot (nil = default effect). Model attr Fx_<Slot> wins (previews / tests), then the
-- player of the character; a model that is no character (replay mannequin) uses the LocalPlayer (replay = own run).
local function fxId(rider: Instance, slot: string): string?
	if typeof(rider) ~= "Instance" then
		return nil
	end
	local key = "Fx_" .. slot
	local v = rider:GetAttribute(key)
	if v == nil then
		local plr = Players:GetPlayerFromCharacter(rider)
		if not plr and rider:IsA("Model") and IS_CLIENT then
			plr = Players.LocalPlayer
		end
		v = plr and plr:GetAttribute(key)
	end
	if type(v) ~= "string" or v == "" then
		return nil
	end
	return if Fx.CosTemplate(slot, v) then v else nil
end
Fx.EffectId = fxId

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
local function ground(pos: Vector3, ignore: { Instance }?): (Vector3, Vector3)
	rayParams.FilterDescendantsInstances = ignore or {}
	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), rayParams)
	if hit then
		return hit.Position + hit.Normal * 0.15, hit.Normal
	end
	return pos, Vector3.yAxis
end

-- CFrame whose UpVector (Top, the particle emission axis) = dir
local function upTo(pos: Vector3, dir: Vector3): CFrame
	dir = dir.Magnitude > 1e-4 and dir.Unit or Vector3.yAxis
	local ref = math.abs(dir.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
	local x = ref:Cross(dir).Unit
	return CFrame.fromMatrix(pos, x, dir)
end

local function scaleSeq(seq: NumberSequence, k: number): NumberSequence
	if k == 1 then
		return seq
	end
	local kp = {}
	for _, p in seq.Keypoints do
		table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(kp)
end

-- ── one-shot pool ──────────────────────────────────────────────────────────────────────────────────────────────
-- name → { slots = { { atts = {Attachment}, base = {[ParticleEmitter]: NumberSequence} } }, i = n }
local POOL_SIZE = 3
local pools = {}
local derived: (string) -> Instance? -- v5: templates built in code from existing emitters (see the v5 block)

local function pool(name: string)
	local p = pools[name]
	if p then
		local ok = true
		for _, s in p.slots do
			if not s.atts[1] or not s.atts[1].Parent then
				ok = false
			end
		end
		if ok then
			return p
		end
	end
	local root = vfxRoot()
	local one = root and root:FindFirstChild("OneShot")
	local tpl = (one and one:FindFirstChild(name)) or (derived and derived(name))
	if not tpl then
		return nil
	end
	p = { slots = {}, i = 0 }
	-- guard vs double require (game + execute_luau / command bar = separate module copies): reuse slots already in
	-- Terrain by their unique name instead of cloning a second set
	for i = 1, POOL_SIZE do
		local slot = { atts = {}, base = {} }
		for _, a in tpl:GetChildren() do
			if a:IsA("Attachment") then
				local uname = "Fx_" .. name .. "_" .. a.Name .. "_" .. i
				local c = workspace.Terrain:FindFirstChild(uname)
				if not c then
					c = a:Clone()
					c.Name = uname
					c.Parent = workspace.Terrain
				end
				table.insert(slot.atts, c)
				for _, e in c:GetChildren() do
					if e:IsA("ParticleEmitter") then
						local tplE = a:FindFirstChild(e.Name)
						slot.base[e] = tplE and tplE.Size or e.Size
					end
				end
			end
		end
		table.insert(p.slots, slot)
	end
	pools[name] = p
	return p
end

-- opts: { scale = number (size), count = number (emit multiplier), dir = Vector3 (Top of non-flat attachments),
--         ignore = {Instance} (ground ray), groundPos = Vector3 }
local function playOneShot(name: string, pos: Vector3, opts)
	if not IS_CLIENT then
		return
	end
	opts = opts or {}
	local p = pool(name)
	if not p then
		return
	end
	p.i = p.i % #p.slots + 1
	local slot = p.slots[p.i]
	local k, nk = opts.scale or 1, opts.count or 1
	local gPos, gN = nil, nil
	for _, a in slot.atts do
		if a:GetAttribute("Flat") then
			if not gPos then
				gPos, gN = ground(opts.groundPos or pos, opts.ignore)
			end
			a.WorldCFrame = upTo(gPos, gN)
		else
			local lift = a:GetAttribute("Lift")
			local p0 = if type(lift) == "number" then pos + Vector3.yAxis * lift else pos
			local d = if a:GetAttribute("AimUp") then Vector3.yAxis else (opts.dir or Vector3.yAxis)
			a.WorldCFrame = upTo(p0, d) * CFrame.Angles(0, math.random() * 6.283, 0)
		end
		for _, e in a:GetChildren() do
			if e:IsA("ParticleEmitter") then
				local base = slot.base[e]
				if base then
					e.Size = scaleSeq(base, k)
				end
				local n = math.max(1, math.floor((e:GetAttribute("Emit") or 1) * (e:GetAttribute("Emit") == 1 and 1 or nk) + 0.5))
				local d = e:GetAttribute("Delay")
				if type(d) == "number" and d > 0 then
					task.delay(d, function()
						if e.Parent then
							e:Emit(n)
						end
					end)
				else
					e:Emit(n)
				end
			end
		end
	end
end

-- ── rider rig ──────────────────────────────────────────────────────────────────────────────────────────────────
type Rig = {
	Board: Model,
	Part: BasePart,
	Spray: Attachment,
	Carve: Attachment,
	CarveCF: CFrame,
	Wobble: Attachment,
	Boost: Attachment,
	Groove: Trail?,
	BoostTrail: Trail?,
	BoostToken: number,
	Last: number,
	Max: { [ParticleEmitter]: number },
	TailX: number,
	Bottom: number,
	BoostHeld: boolean?,
	TrickTrails: { Trail }?,
	Grind: Attachment?,
}
local rigs: { [Model]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function findAtt(m: Instance, name: string): Attachment?
	local a = m:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- SKI: main part of a ski / pole unit (BasePart, or PrimaryPart / first part of a Model) — same rule as Ride/Skis.UnitPart
local function skiMain(skis: Instance, n: string): BasePart?
	local u = skis:FindFirstChild(n)
	if u and u:IsA("BasePart") then
		return u
	elseif u and u:IsA("Model") then
		return u.PrimaryPart or u:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

-- deck frame in world: origin between the feet, X = nose → tail, Y = up (contract Ride/Board.deckFrame)
-- SKI: for character.Skis — origin between the two skis, X = tail direction (ski nose = −X of its part), Y = ski up
local function deckFrame(board: Model): CFrame
	if board.Name == "Skis" then
		local l, r = skiMain(board, "SkiL"), skiMain(board, "SkiR")
		if l and r then
			local x = l.CFrame.XVector + r.CFrame.XVector
			x = if x.Magnitude > 1e-3 then x.Unit else Vector3.xAxis
			local up = l.CFrame.YVector + r.CFrame.YVector
			up = (up - x * up:Dot(x))
			up = if up.Magnitude > 1e-3 then up.Unit else Vector3.yAxis
			return CFrame.fromMatrix((l.Position + r.Position) / 2, x, up)
		end
	end
	local ff, fb = findAtt(board, "FootFront"), findAtt(board, "FootBack")
	if ff and fb then
		local a, b = ff.WorldPosition, fb.WorldPosition
		local x = (b - a).Unit
		local up = ff.WorldCFrame.UpVector
		up = (up - x * up:Dot(x)).Unit
		return CFrame.fromMatrix((a + b) / 2, x, up)
	end
	return board:GetPivot()
end

-- SKI rig (vfx-ski-v1): per ski (SkiL / SkiR) Spray at TrailPoint, Carve + Brake under the boot, Groove under the tail;
-- centre layers (Wobble, BoostStream, BoostTrail, trick / grind / cosmetic attachments) on the HumanoidRootPart.
-- r.Spray / r.Carve / r.Groove = the right ski's (old code paths keep working); r.Skis = both units.
local function skiRigFor(char: Model, skis: Model): Rig?
	local r = rigs[char] :: any
	if r and r.Board == skis and r.Spray.Parent then
		return r
	end
	local root = vfxRoot()
	local tpl = root and root:FindFirstChild("Rider")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not (tpl and hrp and hrp:IsA("BasePart")) then
		return nil
	end
	for _, n in { "Spray", "Carve", "Wobble", "BoostStream" } do
		if not tpl:FindFirstChild(n) then
			return nil
		end
	end
	if r and r.Own then
		for _, o in r.Own do
			pcall(o.Destroy, o)
		end
	end
	for _, d in hrp:GetChildren() do -- leftovers of a previous rig (old skis model gone)
		if d:GetAttribute("FxRig") then
			d:Destroy()
		end
	end
	local own = {}
	local function put(inst: Instance, parent: Instance): any
		inst:SetAttribute("FxRig", true)
		inst.Parent = parent
		table.insert(own, inst)
		return inst
	end
	local function bareAt(name: string, parent: Instance, pos: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = pos
		return put(a, parent)
	end
	local max = {}
	local units = {}
	for _, n in { "SkiL", "SkiR" } do
		local part = skiMain(skis, n) :: BasePart
		local unit = skis:FindFirstChild(n) :: Instance
		local tp, bt = findAtt(unit, "TrailPoint"), findAtt(unit, "Boot")
		local tail = if tp then part.CFrame:PointToObjectSpace(tp.WorldPosition) else Vector3.new(part.Size.X * 0.4, -part.Size.Y / 2, 0)
		local bootX = if bt then part.CFrame:PointToObjectSpace(bt.WorldPosition).X else 0
		local bottom = tail.Y
		local u: any = { Part = part, Side = if n == "SkiL" then -1 else 1 }
		u.Spray = (tpl:FindFirstChild("Spray") :: Attachment):Clone()
		u.Spray.CFrame = upTo(Vector3.new(tail.X, bottom + 0.06, 0), Vector3.new(1, 0.55, 0).Unit)
		put(u.Spray, part)
		u.Carve = (tpl:FindFirstChild("Carve") :: Attachment):Clone()
		u.Carve.CFrame = CFrame.new(bootX + 0.3, bottom + 0.05, 0)
		put(u.Carve, part)
		local bk = tpl:FindFirstChild("Brake")
		if bk and bk:IsA("Attachment") then
			u.Brake = bk:Clone()
			u.Brake.CFrame = CFrame.new(bootX, bottom + 0.05, 0)
			put(u.Brake, part)
		end
		local gT = tpl:FindFirstChild("Groove")
		if gT and gT:IsA("Trail") then
			local w = math.clamp(part.Size.Z, 0.25, 0.6) * 0.5 + 0.06
			u.Groove = gT:Clone()
			u.Groove.Attachment0 = bareAt("FxGroove0", part, Vector3.new(tail.X, bottom + 0.03, -w))
			u.Groove.Attachment1 = bareAt("FxGroove1", part, Vector3.new(tail.X, bottom + 0.03, w))
			put(u.Groove, part)
		end
		u.TailLocal = Vector3.new(tail.X, bottom, 0)
		for _, a in { u.Spray, u.Carve, u.Brake } do
			for _, e in a:GetChildren() do
				if e:IsA("ParticleEmitter") then
					max[e] = e:GetAttribute("MaxRate") or e.Rate
					e.Rate = 0
					e.Enabled = false
				end
			end
		end
		u.Base = {}
		for _, e in u.Spray:GetChildren() do
			if e:IsA("ParticleEmitter") then
				u.Base[e] = e.Size
			end
		end
		units[n] = u
	end
	-- centre layers on the root (feet level, between the skis)
	local deck = deckFrame(skis)
	local tailX = math.max(units.SkiR.Part.Size.X * 0.42, 1.2)
	local bottom = deck:PointToObjectSpace(units.SkiR.Part.CFrame:PointToWorldSpace(units.SkiR.TailLocal)).Y
	local function place(name: string, cfDeck: CFrame): Attachment
		local a = (tpl:FindFirstChild(name) :: Attachment):Clone()
		a.CFrame = hrp.CFrame:ToObjectSpace(deck * cfDeck)
		return put(a, hrp)
	end
	local back = Vector3.new(1, 0.55, 0).Unit
	local wobble = place("Wobble", upTo(Vector3.new(0, bottom + 0.15, 0), Vector3.yAxis))
	local boost = place("BoostStream", upTo(Vector3.new(tailX * 0.6, bottom + 0.3, 0), back))
	for _, a in { wobble, boost } do
		for _, e in a:GetChildren() do
			if e:IsA("ParticleEmitter") then
				max[e] = e:GetAttribute("MaxRate") or e.Rate
				e.Rate = 0
				e.Enabled = false
			end
		end
	end
	local boostTrail = nil
	local bT = tpl:FindFirstChild("BoostTrail")
	if bT and bT:IsA("Trail") then
		boostTrail = bT:Clone()
		local a0 = Instance.new("Attachment")
		a0.Name = "FxBoost0"
		a0.CFrame = hrp.CFrame:ToObjectSpace(deck * CFrame.new(tailX * 0.4, bottom + 0.3, 0))
		local a1 = Instance.new("Attachment")
		a1.Name = "FxBoost1"
		a1.CFrame = hrp.CFrame:ToObjectSpace(deck * CFrame.new(tailX * 0.4, bottom + 2.6, 0))
		put(a0, hrp)
		put(a1, hrp)
		boostTrail.Attachment0, boostTrail.Attachment1 = a0, a1
		put(boostTrail, hrp)
	end
	r = {
		Board = skis,
		Part = hrp,
		Spray = units.SkiR.Spray,
		Carve = units.SkiR.Carve,
		CarveCF = units.SkiR.Carve.CFrame,
		Wobble = wobble,
		Boost = boost,
		Groove = units.SkiR.Groove,
		BoostTrail = boostTrail,
		BoostToken = 0,
		BrakeToken = 0,
		Last = os.clock(),
		Max = max,
		TailX = tailX,
		Bottom = bottom,
		Skis = units,
		Own = own,
	}
	rigs[char] = r
	return r
end

local function rigFor(char: Model): Rig?
	if not IS_CLIENT or typeof(char) ~= "Instance" then
		return nil
	end
	local skis = char:FindFirstChild("Skis")
	if skis and skis:IsA("Model") and skiMain(skis, "SkiL") and skiMain(skis, "SkiR") then
		return skiRigFor(char, skis)
	end
	local board = char:FindFirstChild("Board")
	if not (board and board:IsA("Model")) then
		return nil
	end
	local r = rigs[char]
	if r and r.Board == board and r.Spray.Parent then
		return r
	end
	local root = vfxRoot()
	local tpl = root and root:FindFirstChild("Rider")
	local part = board.PrimaryPart or board:FindFirstChildWhichIsA("BasePart", true)
	if not (tpl and part) then
		return nil
	end
	for _, n in { "Spray", "Carve", "Wobble", "BoostStream" } do
		if not tpl:FindFirstChild(n) then
			return nil -- template incomplete: place nothing (no half rigs)
		end
	end
	-- a previous rig on this board (character respawn keeps the rig in the old board): remove our attachments
	for _, d in part:GetChildren() do
		if d:GetAttribute("FxRig") then
			d:Destroy()
		end
	end
	local deck = deckFrame(board)
	local tp = findAtt(board, "TrailPoint")
	local tailX = 1.9
	local bottom = -0.25
	if tp then
		local lp = deck:PointToObjectSpace(tp.WorldPosition)
		tailX, bottom = lp.X, lp.Y
	end
	local function place(name: string, cfDeck: CFrame): Attachment
		local a = (tpl:FindFirstChild(name) :: Attachment):Clone()
		a:SetAttribute("FxRig", true)
		a.CFrame = part.CFrame:ToObjectSpace(deck * cfDeck)
		a.Parent = part
		return a
	end
	local back = Vector3.new(1, 0.55, 0).Unit
	local spray = place("Spray", upTo(Vector3.new(tailX, bottom + 0.1, 0), back))
	local carveCF = CFrame.new(0.4, bottom + 0.1, 0)
	local carve = place("Carve", carveCF)
	local wobble = place("Wobble", upTo(Vector3.new(0, bottom + 0.15, 0), Vector3.yAxis))
	local boost = place("BoostStream", upTo(Vector3.new(tailX, bottom + 0.3, 0), back))
	-- trails: flat groove at the tail (ribbon across the board), vertical boost ribbon behind the rider
	local function bare(name: string, pos: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a:SetAttribute("FxRig", true)
		a.CFrame = part.CFrame:ToObjectSpace(deck * CFrame.new(pos))
		a.Parent = part
		return a
	end
	local groove, boostTrail = nil, nil
	local gT, bT = tpl:FindFirstChild("Groove"), tpl:FindFirstChild("BoostTrail")
	if gT then
		groove = gT:Clone()
		groove.Attachment0 = bare("FxGroove0", Vector3.new(tailX, bottom + 0.04, -0.42))
		groove.Attachment1 = bare("FxGroove1", Vector3.new(tailX, bottom + 0.04, 0.42))
		groove:SetAttribute("FxRig", true)
		groove.Parent = part
	end
	if bT then
		boostTrail = bT:Clone()
		boostTrail.Attachment0 = bare("FxBoost0", Vector3.new(tailX - 0.3, bottom + 0.3, 0))
		boostTrail.Attachment1 = bare("FxBoost1", Vector3.new(tailX - 0.3, bottom + 2.4, 0))
		boostTrail:SetAttribute("FxRig", true)
		boostTrail.Parent = part
	end
	local max = {}
	for _, a in { spray, carve, wobble, boost } do
		for _, e in a:GetChildren() do
			if e:IsA("ParticleEmitter") then
				max[e] = e:GetAttribute("MaxRate") or e.Rate
				e.Rate = 0
				e.Enabled = false
			end
		end
	end
	r = {
		Board = board,
		Part = part,
		Spray = spray,
		Carve = carve,
		CarveCF = carveCF,
		Wobble = wobble,
		Boost = boost,
		Groove = groove,
		BoostTrail = boostTrail,
		BoostToken = 0,
		Last = os.clock(),
		Max = max,
		TailX = tailX,
		Bottom = bottom,
	}
	rigs[char] = r
	return r
end

local function setRate(r: Rig, a: Attachment, k: number)
	k = math.clamp(k, 0, 1)
	for _, e in a:GetChildren() do
		if e:IsA("ParticleEmitter") then
			local rate = (r.Max[e] or 0) * k
			e.Rate = rate
			e.Enabled = rate > 0.5
		end
	end
end

local cosTrailTick: (any, Model, number) -> () = function() end -- cosmetic trail (defined in the cosmetics block)
local cosTrailOff: (any) -> () = function() end

-- SKI: powder from EACH ski (rate + size by speed; the inner ski of a turn gives less), carve fan out of the edge to the
-- outside of the turn (outer ski full, inner ~half), grooves under both tails.
local function skiSpray(r: any, rider: Model, speed: number)
	local k = math.clamp((speed - 8) / 90, 0, 1) ^ 0.8
	local sizeK = 0.7 + 0.75 * math.clamp((speed - 20) / 160, 0, 1)
	local lean = tonumber(rider:GetAttribute("Lean")) or 0
	local carveK = 0
	if speed > 15 and math.abs(lean) > 0.2 then
		carveK = math.clamp((math.abs(lean) - 0.2) / 0.55, 0, 1) * math.clamp((speed - 15) / 70, 0, 1)
	end
	local root = rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	local vel = root and root.AssemblyLinearVelocity or Vector3.zero
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local fwd = if flat.Magnitude > 1 then flat.Unit else (root and -root.CFrame.ZVector or Vector3.zAxis)
	local right = fwd:Cross(Vector3.yAxis)
	right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
	local outsideDir = if lean > 0 then -right else right -- Lean > 0 = right turn → snow thrown to the left
	for _, u in r.Skis do
		local outer = (lean > 0.1 and u.Side < 0) or (lean < -0.1 and u.Side > 0)
		local inner = (lean > 0.1 and u.Side > 0) or (lean < -0.1 and u.Side < 0)
		if u.Spray.Parent then
			setRate(r, u.Spray, k * (if inner then 0.6 else 1))
			if math.abs((u.SizeK or 0) - sizeK) > 0.04 then
				u.SizeK = sizeK
				for e, base in u.Base do
					e.Size = scaleSeq(base, sizeK)
				end
			end
		end
		if u.Carve.Parent then
			if carveK > 0 then
				local dir = (-fwd * 0.4 + Vector3.yAxis * 0.6 + outsideDir * 0.9).Unit
				u.Carve.WorldCFrame = upTo(u.Carve.WorldPosition, dir)
			end
			setRate(r, u.Carve, carveK * (if outer then 1 else 0.5))
		end
		if u.Groove then
			u.Groove.Enabled = speed > 6
		end
	end
end

-- rider: character (Model). speed: studs/s (0 = airborne / stopped). 10 Hz from Ride.
function Fx.SnowSpray(rider: Model, speed: number)
	local r = rigFor(rider)
	if not r then
		return
	end
	speed = tonumber(speed) or 0
	r.Last = os.clock()
	pcall(cosTrailTick, r, rider, speed)
	if (r :: any).Skis then
		skiSpray(r, rider, speed)
		return
	end
	local k = math.clamp((speed - 8) / 80, 0, 1)
	setRate(r, r.Spray, k ^ 0.8)
	-- carve: fan thrown to the OUTSIDE of the turn, ∝ speed × |lean| (deck: right of travel = −Z, Lean > 0 = right)
	local lean = tonumber(rider:GetAttribute("Lean")) or 0
	local carveK = 0
	if speed > 15 and math.abs(lean) > 0.25 then
		carveK = math.clamp((math.abs(lean) - 0.25) / 0.55, 0, 1) * math.clamp((speed - 15) / 60, 0, 1)
		local side = lean > 0 and 1 or -1
		local dir = Vector3.new(0.45, 0.55, side * 0.9).Unit
		r.Carve.CFrame = r.Part.CFrame:ToObjectSpace(deckFrame(r.Board) * upTo(r.CarveCF.Position + Vector3.new(0, 0, side * 0.55), dir))
	end
	setRate(r, r.Carve, carveK)
	if r.Groove then
		r.Groove.Enabled = speed > 6
	end
end

-- 1 s boost flash + stream (Ride: on every booster hit)
function Fx.Boost(rider: Model)
	local r = rigFor(rider)
	local root = rider and rider:FindFirstChild("HumanoidRootPart")
	local pos = r and r.Boost.WorldPosition or (root and root.Position)
	if pos and near(pos) then
		local vel = root and root.AssemblyLinearVelocity or Vector3.zero
		playOneShot("Boost", pos, { dir = vel.Magnitude > 1 and -vel.Unit or Vector3.yAxis, ignore = { rider } })
	end
	if r then
		r.BoostToken += 1
		local tok = r.BoostToken
		setRate(r, r.Boost, 1)
		if r.BoostTrail then
			r.BoostTrail.Enabled = true
		end
		task.delay(1, function()
			if r.BoostToken == tok and r.Boost.Parent and not r.BoostHeld then
				setRate(r, r.Boost, 0)
				if r.BoostTrail then
					r.BoostTrail.Enabled = false
				end
			end
		end)
	end
end

-- level: 0 green .. 1 (steps of 0.25 from Ride) — nervous flicks + warm glints at the board
function Fx.Wobble(rider: Model, level: number)
	local r = rigFor(rider)
	if r then
		setRate(r, r.Wobble, math.clamp(tonumber(level) or 0, 0, 1))
	end
end

-- [vfx] landing poof by impact (studs/s of vertical-ish impact; 60 = big). Small hops (< 10) are skipped.
function Fx.Land(rider: Model, impact: number)
	impact = tonumber(impact) or 0
	if impact < 10 then
		return
	end
	local r = rigFor(rider)
	local root = rider and rider:FindFirstChild("HumanoidRootPart")
	local pos = r and r.Wobble.WorldPosition or (root and root.Position)
	if not pos or not near(pos) then
		return
	end
	local k = math.clamp(impact / 60, 0.35, 1.4)
	playOneShot("Land", pos, { scale = 0.55 + 0.6 * k, count = k, ignore = { rider } })
end

local function stopRig(char: Model)
	local r = rigs[char]
	if not r then
		return
	end
	for _, a in { r.Spray, r.Carve, r.Wobble, r.Boost } do
		if a.Parent then
			setRate(r, a, 0)
		end
	end
	for _, u in (r :: any).Skis or {} do
		for _, a in { u.Spray, u.Carve, u.Brake } do
			if a and a.Parent then
				setRate(r, a, 0)
			end
		end
		if u.Groove then
			u.Groove.Enabled = false
		end
	end
	r.BoostToken += 1
	r.BoostHeld = false
	if r.Groove then
		r.Groove.Enabled = false
	end
	for _, t in r.TrickTrails or {} do
		t.Enabled = false
	end
	if r.Grind and r.Grind.Parent then
		setRate(r, r.Grind, 0)
	end
	if r.BoostTrail then
		r.BoostTrail.Enabled = false
	end
	r.TrickOn = false
	pcall(cosTrailOff, r)
end
Fx.StopRider = stopRig

-- [vfx] stops rigs nobody updated for 0.5 s (ride ended / finished / player left). Ambient calls it at 5 Hz.
function Fx.Sweep()
	local now = os.clock()
	for char, r in rigs do
		if not char.Parent or not r.Spray.Parent then
			rigs[char] = nil
		elseif now - r.Last > 0.5 then
			stopRig(char)
			r.Last = math.huge -- stopped; next SnowSpray re-arms it
		end
	end
end

local finAt: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
-- impact: speed at the crash, studs/s — big snow blast + clumps + powder cloud
function Fx.Crash(rider: Model, impact: number)
	if typeof(rider) ~= "Instance" then
		return
	end
	stopRig(rider)
	local root = rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not near(root.Position) then
		return
	end
	local k = math.clamp((tonumber(impact) or 40) / 80, 0.55, 1.6)
	local vel = root.AssemblyLinearVelocity
	local dir = (Vector3.yAxis * 1.4 + (vel.Magnitude > 1 and vel.Unit or Vector3.zero)).Unit
	playOneShot("Crash", root.Position, { scale = 0.6 + 0.5 * k, count = k, dir = dir, ignore = { rider } })
	-- cosmetic finisher: comic layer on top of the snow blast (world space where the crash happened)
	-- v2: once per crash (Fx.Crash also fires on every big bounce), follows the torso (body keeps tumbling)
	local fin = fxId(rider, "CrashFinisher")
	local tpl = fin and Fx.CosTemplate("CrashFinisher", fin)
	local nowC = os.clock()
	if tpl and FxShapes and IS_CLIENT and nowC - (finAt[rider] or -100) > 6 then
		finAt[rider] = nowC
		local torso = rider:FindFirstChild("UpperTorso") or rider:FindFirstChild("Torso") or root
		task.delay(0.04, function()
			if torso.Parent then
				FxShapes.Play(tpl, { pos = torso.Position, follow = torso, rider = rider, scale = math.clamp(0.9 + 0.1 * k, 0.95, 1.1) })
			end
		end)
	end
end

-- part: R15 body part; boneName: BoneConfig name; amount: Cash. CRACK flash + ring + shards (world only; popup = ui)
local lastBone = 0
function Fx.BoneBreak(part: BasePart, _boneName: string, amount: number)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not near(part.Position) then
		return
	end
	local now = os.clock()
	local crowded = now - lastBone < 0.08
	lastBone = now
	local big = (tonumber(amount) or 0) >= 40
	playOneShot("BoneBreak", part.Position, { scale = big and 1.25 or 1, count = crowded and 0.5 or 1 })
end

-- pickup snowflake taken (part = the pickup; RunClient hides it locally)
function Fx.Pickup(part: BasePart)
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not near(part.Position) then
		return
	end
	playOneShot("Pickup", part.Position)
end

-- new record: confetti salvo + glints above the rider
function Fx.Record(rider: Model)
	local root = typeof(rider) == "Instance" and rider:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cam = workspace.CurrentCamera
	local pos
	if root then
		pos = root.Position + Vector3.new(0, 4, 0)
	elseif cam then
		pos = cam.CFrame.Position + cam.CFrame.LookVector * 18
	else
		return
	end
	playOneShot("Record", pos, { dir = Vector3.yAxis })
end

-- [vfx] builds the one-shot pools and preloads textures once (Ambient calls it at start): no hitch on the first crash
-- visual-fix (11.11): textures with a baked background (visible square) → clean replacements, patched into the
-- templates at runtime so it works even if the place copy of Assets.Vfx is not re-saved.
local TEX_REMAP = {
	["rbxassetid://575880543"] = "rbxassetid://1190797289", -- snowflake: old one had a baked checkerboard
}
Fx.TEX_REMAP = TEX_REMAP
local function remapTextures(root: Instance?)
	if not root then
		return
	end
	for _, d in root:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			local nt = TEX_REMAP[d.Texture]
			if nt then
				d.Texture = nt
				if d:IsA("ParticleEmitter") then
					d.LightEmission = 1 -- additive: no dark fringe on snow
				end
			end
		end
	end
end
Fx.RemapTextures = remapTextures

function Fx.Prewarm()
	pcall(remapTextures, vfxRoot())
	for _, n in { "Boost", "Land", "Crash", "BoneBreak", "Pickup", "Record", "LandClean", "LandSloppy", "PolePlant", "Pop" } do
		pool(n)
	end
	for _, n in { "SpinRing", "Grab", "Uber", "ComboBank" } do
		derived(n)
	end
	local root = vfxRoot()
	local cos = cosmeticRoot()
	if FxShapes and IS_CLIENT then
		pcall(FxShapes.Prewarm, cos)
	end
	if root and RunService:IsRunning() then
		pcall(Fx.EnsurePreviewModels)
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ root, cos })
			end)
		end)
	end
end

-- [vfx] other players' riders (no Fx calls reach us for them): spray only, from replicated velocity. Ambient, 5 Hz.
-- cosmetics v1: also landing of other riders (no Ride events here): no snow within 7 studs under the root for ≥ 0.5 s,
-- then snow again → Fx.LandClean (their equipped Landing effect / the default ring).
local otherAir: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local otherParams = RaycastParams.new()
otherParams.FilterType = Enum.RaycastFilterType.Exclude
otherParams.IgnoreWater = true
function Fx.RiderOther(char: Model, speed: number)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root and near(root.Position, 160) then
		Fx.SnowSpray(char, speed)
		otherParams.FilterDescendantsInstances = { char }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -7, 0), otherParams)
		local now = os.clock()
		if not hit then
			otherAir[char] = otherAir[char] or now
		else
			local t0 = otherAir[char]
			otherAir[char] = nil
			if t0 and now - t0 >= 0.5 then
				Fx.LandClean(char)
			end
		end
	else
		otherAir[char] = nil
		stopRig(char)
	end
end

-- ══ v5 trick presentation (trick-presentation 10.11, SSX feel) ══════════════════════════════════════════════════
-- Hooks called by Ride/Feedback (contracts «v5 трюки»): SpinRing, TrickTrail, Grab, Uber, Pop, LandClean, LandSloppy,
-- GrindStart/GrindStop, BoostTrail, ComboBank. No new assets: every layer is a CLONE of an emitter / trail already in
-- ReplicatedStorage.Assets.Vfx (artist textures kept), restyled here (colour, size, orientation, timing).
-- World one-shots go through the Terrain pool (derived templates); rider-locked one-shots (ring around the body, grab
-- flash at the hand, Uber burst, bank) use their own 3-slot pools re-parented to the part. Far (> FAR) = skipped.
-- Palette: ice (×1–2) → gold (×3–5) → fire (×6+) for the trick trail; Uber = violet + gold (Hype colour).
local NS, CS = NumberSequence.new, ColorSequence.new
local function ns(t)
	local k = {}
	for _, p in t do
		table.insert(k, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NS(k)
end
local function cs(t)
	local k = {}
	for _, p in t do
		table.insert(k, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return CS(k)
end
local rgb = Color3.fromRGB
local PC = {
	White = Color3.new(1, 1, 1),
	Ice = rgb(110, 214, 255),
	IceDeep = rgb(40, 130, 255),
	GoldHot = rgb(255, 244, 170),
	Gold = rgb(255, 205, 60),
	Orange = rgb(255, 140, 30),
	Fire = rgb(255, 84, 30),
	FireDeep = rgb(190, 24, 16),
	Uber = rgb(170, 90, 255),
	Shade = rgb(206, 224, 242),
	Dirty = rgb(178, 190, 206),
}
local FLAT = Enum.ParticleOrientation.VelocityPerpendicular
local PAR = Enum.ParticleOrientation.VelocityParallel
-- template emitters reused as «brushes» (path under Assets.Vfx)
local SRC = {
	Flash = { "OneShot", "Boost", "Core", "Flash" }, -- star burst
	Ring = { "OneShot", "Pickup", "Core", "Ring" }, -- shock ring
	Flare = { "OneShot", "Crash", "Core", "Glitter" }, -- 4-point glint
	Dot = { "OneShot", "Land", "Ground", "Chunks" }, -- soft dot
	Puff = { "OneShot", "Land", "Ground", "Puffs" }, -- cartoon puff 8×8
	Streak = { "OneShot", "Boost", "Core", "Streaks" }, -- stretched dot
	Spark = { "Rider", "BoostStream", "Sparks" },
}

local function tplEmitter(path: { string }): ParticleEmitter?
	local node = vfxRoot()
	for _, n in path do
		node = node and node:FindFirstChild(n)
	end
	return if node and node:IsA("ParticleEmitter") then node else nil
end

local function layer(att: Attachment, name: string, src: { string }, props: { [string]: any }, attrs: { [string]: any }?)
	local s = tplEmitter(src)
	if not s then
		return nil
	end
	local e = s:Clone()
	e.Name = name
	for k in e:GetAttributes() do
		e:SetAttribute(k, nil)
	end
	e.Enabled = false
	e.Rate = 0
	for k, v in props do
		pcall(function()
			(e :: any)[k] = v
		end)
	end
	for k, v in attrs or {} do
		e:SetAttribute(k, v)
	end
	e.Parent = att
	return e
end

local function mkAtt(name: string, parent: Instance, attrs: { [string]: any }?): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	for k, v in attrs or {} do
		a:SetAttribute(k, v)
	end
	a.Parent = parent
	return a
end

local R = NumberRange.new
local BUILD = {}
-- ring-spiral around the rotation axis, once per half turn (locked to the root: travels with the rider)
BUILD.SpinRing = function(f)
	local a = mkAtt("Core", f)
	layer(a, "Ring", SRC.Ring, { Orientation = FLAT, Speed = R(0.01), SpreadAngle = Vector2.zero, LockedToPart = true,
		Size = ns({ { 0, 2.4 }, { 0.35, 5.6 }, { 1, 7.4 } }), Transparency = ns({ { 0, 0.05 }, { 0.55, 0.45 }, { 1, 1 } }),
		Lifetime = R(0.3), Color = cs({ { 0, PC.White }, { 1, PC.Ice } }), LightEmission = 1, LightInfluence = 0,
		Rotation = R(0, 360), RotSpeed = R(-320, -200), ZOffset = -0.5 }, { Emit = 1 })
	layer(a, "Swirl", SRC.Flare, { LockedToPart = true, Speed = R(7, 11), SpreadAngle = Vector2.new(88, 88), Drag = 5,
		Acceleration = Vector3.zero, Size = ns({ { 0, 0 }, { 0.2, 0.7 }, { 1, 0 } }), Lifetime = R(0.22, 0.32),
		Color = cs({ { 0, PC.White }, { 1, PC.Ice } }), RotSpeed = R(-200, 200) }, { Emit = 5 })
end
-- grab: tight flash + ring + glints at the hand (white → gold)
BUILD.Grab = function(f)
	local a = mkAtt("Core", f)
	layer(a, "Flash", SRC.Flash, { LockedToPart = true, Size = ns({ { 0, 0.6 }, { 0.3, 2.6 }, { 1, 2.8 } }),
		Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }), Lifetime = R(0.13), Color = cs({ { 0, PC.White }, { 1, PC.GoldHot } }) }, { Emit = 1 })
	layer(a, "Ring", SRC.Ring, { LockedToPart = true, Size = ns({ { 0, 0.4 }, { 0.6, 3.4 }, { 1, 4 } }),
		Transparency = ns({ { 0, 0 }, { 0.5, 0.3 }, { 1, 1 } }), Lifetime = R(0.22), Color = cs({ { 0, PC.White }, { 1, PC.Gold } }),
		LightEmission = 1 }, { Emit = 1 })
	layer(a, "Glints", SRC.Flare, { LockedToPart = true, Speed = R(8, 14), SpreadAngle = Vector2.new(180, 180), Drag = 7,
		Acceleration = Vector3.zero, Size = ns({ { 0, 0 }, { 0.15, 0.8 }, { 1, 0 } }), Lifetime = R(0.18, 0.28),
		Color = cs({ { 0, PC.White }, { 1, PC.Gold } }) }, { Emit = 6 })
end
-- Uber: anticipation flash → double shock ring → spark burst (world) → late twinkles. Violet + gold.
BUILD.Uber = function(f)
	local a = mkAtt("Core", f)
	layer(a, "Flash", SRC.Flash, { LockedToPart = true, Size = ns({ { 0, 3 }, { 0.25, 13 }, { 1, 15 } }),
		Transparency = ns({ { 0, 0 }, { 0.4, 0.3 }, { 1, 1 } }), Lifetime = R(0.2), Color = cs({ { 0, PC.White }, { 1, PC.Uber } }) }, { Emit = 1 })
	layer(a, "Ring", SRC.Ring, { LockedToPart = true, Size = ns({ { 0, 1 }, { 0.5, 14 }, { 1, 18 } }),
		Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }), Lifetime = R(0.4), Color = cs({ { 0, PC.White }, { 0.3, PC.GoldHot }, { 1, PC.Gold } }),
		LightEmission = 1 }, { Emit = 1 })
	layer(a, "Ring2", SRC.Ring, { LockedToPart = true, Size = ns({ { 0, 1 }, { 0.5, 10 }, { 1, 13 } }),
		Transparency = ns({ { 0, 0 }, { 0.5, 0.35 }, { 1, 1 } }), Lifetime = R(0.36), Color = cs({ { 0, PC.White }, { 1, PC.Uber } }),
		LightEmission = 1 }, { Emit = 1, Delay = 0.09 })
	layer(a, "Sparks", SRC.Flare, { LockedToPart = false, Speed = R(26, 46), SpreadAngle = Vector2.new(180, 180), Drag = 4,
		Acceleration = Vector3.new(0, -10, 0), Size = ns({ { 0, 1.5, 0.4 }, { 1, 0 } }), Lifetime = R(0.45, 0.75),
		Color = cs({ { 0, PC.White }, { 0.3, PC.Gold }, { 1, PC.Uber } }), RotSpeed = R(-120, 120), VelocityInheritance = 0.6 }, { Emit = 26 })
	layer(a, "Streaks", SRC.Streak, { LockedToPart = false, Speed = R(40, 70), SpreadAngle = Vector2.new(180, 180), Drag = 6,
		Lifetime = R(0.2, 0.32), Color = cs({ { 0, PC.GoldHot }, { 1, PC.Uber } }), VelocityInheritance = 0.6 }, { Emit = 18 })
	layer(a, "Twinkle", SRC.Flare, { LockedToPart = true, Speed = R(2, 5), SpreadAngle = Vector2.new(180, 180), Drag = 2,
		Acceleration = Vector3.zero, Size = ns({ { 0, 0 }, { 0.3, 1.1 }, { 1, 0 } }), Lifetime = R(0.4, 0.7),
		Color = cs({ { 0, PC.White }, { 1, PC.GoldHot } }) }, { Emit = 10, Delay = 0.16 })
end
-- combo banked: gold flash + glints fountain above the rider
BUILD.ComboBank = function(f)
	local a = mkAtt("Core", f)
	layer(a, "Flash", SRC.Flash, { LockedToPart = true, Size = ns({ { 0, 1.5 }, { 0.3, 5 }, { 1, 5.5 } }),
		Transparency = ns({ { 0, 0 }, { 1, 1 } }), Lifetime = R(0.18), Color = cs({ { 0, PC.White }, { 1, PC.Gold } }) }, { Emit = 1 })
	layer(a, "Ring", SRC.Ring, { LockedToPart = true, Size = ns({ { 0, 0.6 }, { 1, 6.5 } }), Transparency = ns({ { 0, 0.05 }, { 1, 1 } }),
		Lifetime = R(0.32), Color = cs({ { 0, PC.GoldHot }, { 1, PC.Gold } }), LightEmission = 1 }, { Emit = 1 })
	layer(a, "Coins", SRC.Flare, { LockedToPart = true, Speed = R(12, 22), SpreadAngle = Vector2.new(45, 45), Drag = 2,
		Acceleration = Vector3.new(0, -24, 0), Size = ns({ { 0, 0 }, { 0.12, 0.9 }, { 1, 0 } }), Lifetime = R(0.55, 0.8),
		Color = cs({ { 0, PC.GoldHot }, { 1, PC.Gold } }), RotSpeed = R(-160, 160) }, { Emit = 12 })
end
-- CLEAN: white-ice shock ring on the snow + core blink + glints + extra snow «boom» (the poof itself = Fx.Land)
BUILD.LandClean = function(f)
	local g = mkAtt("Ground", f, { Flat = true })
	layer(g, "Shock", SRC.Ring, { Orientation = FLAT, Speed = R(0.01), SpreadAngle = Vector2.zero, Rotation = R(0, 360),
		Size = ns({ { 0, 2 }, { 0.4, 12 }, { 1, 16 } }), Transparency = ns({ { 0, 0 }, { 0.5, 0.4 }, { 1, 1 } }), Lifetime = R(0.4),
		Color = cs({ { 0, PC.White }, { 1, PC.Ice } }), LightEmission = 1 }, { Emit = 1 })
	layer(g, "Boom", SRC.Puff, { Speed = R(14, 22), SpreadAngle = Vector2.new(80, 80), Size = ns({ { 0, 2, 0.5 }, { 1, 4.5, 1 } }),
		Lifetime = R(0.5, 0.7) }, { Emit = 4 })
	local c = mkAtt("Core", f)
	layer(c, "Blink", SRC.Flash, { Size = ns({ { 0, 1.5 }, { 0.3, 5 }, { 1, 5.5 } }), Transparency = ns({ { 0, 0 }, { 1, 1 } }),
		Lifetime = R(0.12), Color = cs({ { 0, PC.White }, { 1, PC.Ice } }) }, { Emit = 1 })
	layer(c, "Glints", SRC.Flare, { Speed = R(10, 20), SpreadAngle = Vector2.new(70, 70), Drag = 3, Acceleration = Vector3.new(0, -12, 0),
		Size = ns({ { 0, 0 }, { 0.15, 0.85 }, { 1, 0 } }), Lifetime = R(0.4, 0.6), Color = cs({ { 0, PC.White }, { 1, PC.Ice } }) }, { Emit = 10 })
end
-- SLOPPY: grey clumps thrown sideways + dull puffs, no glints (reads as «bad»)
BUILD.LandSloppy = function(f)
	local g = mkAtt("Ground", f, { Flat = true })
	layer(g, "Clumps", SRC.Dot, { Speed = R(14, 26), SpreadAngle = Vector2.new(85, 30), Acceleration = Vector3.new(0, -60, 0),
		Size = ns({ { 0, 0.55, 0.2 }, { 1, 0.15 } }), Color = cs({ { 0, PC.Shade }, { 1, PC.Dirty } }) }, { Emit = 18 })
	layer(g, "Dull", SRC.Puff, { Speed = R(6, 12), SpreadAngle = Vector2.new(85, 40), Size = ns({ { 0, 1.6, 0.4 }, { 1, 3.6, 0.8 } }),
		Color = cs({ { 0, PC.Shade }, { 1, PC.Dirty } }), Lifetime = R(0.5, 0.75) }, { Emit = 4 })
end

local derivedCache: { [string]: Folder } = {}
derived = function(name: string): Instance?
	-- vfx-ski-v1: a template assembled in Studio (Assets.Vfx.OneShot.<name>) wins over the code-built fallback
	local vr = vfxRoot()
	local one = vr and vr:FindFirstChild("OneShot")
	local placed = one and one:FindFirstChild(name)
	if placed then
		return placed
	end
	local f = derivedCache[name]
	if f then
		return f
	end
	local cslot, cid = string.match(name, "^Cos/(%w+)/(.+)$")
	if cslot then
		return Fx.CosTemplate(cslot, cid)
	end
	local b = BUILD[name]
	if not b or not vfxRoot() then
		return nil
	end
	f = Instance.new("Folder")
	f.Name = name
	b(f)
	derivedCache[name] = f
	return f
end

-- rider-locked one-shots: { [name] = { slots = { {atts, base} }, i } }
local apools = {}
local lastPlay: { [string]: number } = {}
local function cooled(key: string, cd: number): boolean
	local now = os.clock()
	if now - (lastPlay[key] or 0) < cd then
		return false
	end
	lastPlay[key] = now
	return true
end

local function playAttached(name: string, part: BasePart?, cf: CFrame, opts)
	if not IS_CLIENT or not part or not near(cf.Position) then
		return
	end
	local tpl = derived(name)
	if not tpl then
		return
	end
	opts = opts or {}
	local p = apools[name]
	if not p then
		p = { slots = {}, i = 0 }
		apools[name] = p
	end
	p.i = p.i % POOL_SIZE + 1
	local slot = p.slots[p.i]
	if slot then
		local ok = pcall(function()
			for _, a in slot.atts do
				if a.Parent ~= part then
					a.Parent = part
				end
			end
		end)
		if not ok then
			slot = nil
		end
	end
	if not slot then
		slot = { atts = {}, base = {} }
		for _, a in tpl:GetChildren() do
			if a:IsA("Attachment") then
				local c = a:Clone()
				c.Name = "FxT_" .. name .. "_" .. a.Name
				c.Parent = part
				table.insert(slot.atts, c)
				for _, e in c:GetChildren() do
					if e:IsA("ParticleEmitter") then
						slot.base[e] = e.Size
					end
				end
			end
		end
		p.slots[p.i] = slot
	end
	local k, nk = opts.scale or 1, opts.count or 1
	local spin = CFrame.Angles(0, math.random() * 6.283, 0)
	for _, a in slot.atts do
		local lift = a:GetAttribute("Lift")
		a.WorldCFrame = (if type(lift) == "number" then cf + Vector3.yAxis * lift else cf) * spin
		for _, e in a:GetChildren() do
			if e:IsA("ParticleEmitter") then
				local base = slot.base[e]
				if base then
					e.Size = scaleSeq(base, k)
				end
				local em = e:GetAttribute("Emit") or 1
				local n = math.max(1, math.floor(em * (if em == 1 then 1 else nk) + 0.5))
				local d = e:GetAttribute("Delay")
				if type(d) == "number" and d > 0 then
					task.delay(d, function()
						if e.Parent then
							e:Emit(n)
						end
					end)
				else
					e:Emit(n)
				end
			end
		end
	end
end

local function rootOf(rider: Model): BasePart?
	if typeof(rider) ~= "Instance" then
		return nil
	end
	local r = rider:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function boardPos(rider: Model): Vector3?
	local r = rigFor(rider)
	if r then
		return r.Wobble.WorldPosition
	end
	local root = rootOf(rider)
	return root and root.Position - Vector3.new(0, 2.5, 0)
end

-- axis: world rotation axis (Ride: Up for a spin, flip axis for a flip, their mix for off-axis)
function Fx.SpinRing(rider: Model, axis: Vector3)
	local root = rootOf(rider)
	if not root or not cooled("SpinRing", 0.1) then
		return
	end
	axis = if typeof(axis) == "Vector3" and axis.Magnitude > 1e-3 then axis.Unit else Vector3.yAxis
	-- ring around the body centre (1.9 studs above the board ≈ root), alternating size = spiral read
	local alt = (lastPlay.SpinAlt or 0) == 0
	lastPlay.SpinAlt = if alt then 1 else 0
	playAttached("SpinRing", root, upTo(root.Position, axis), { scale = if alt then 1 else 0.82 })
end

-- grabName: «Indy», «Mute»… flash at the hand that holds the board
function Fx.Grab(rider: Model, _grabName: string)
	local root = rootOf(rider)
	if not root or not cooled("Grab", 0.08) then
		return
	end
	local bp = boardPos(rider) or root.Position
	local best, bestD = nil, math.huge
	for _, n in { "RightHand", "LeftHand", "Right Arm", "Left Arm" } do
		local h = rider:FindFirstChild(n)
		if h and h:IsA("BasePart") then
			local d = (h.Position - bp).Magnitude
			if d < bestD then
				best, bestD = h, d
			end
		end
	end
	local part = best or root
	playAttached("Grab", part, CFrame.new(part.Position), nil)
end

function Fx.Uber(rider: Model, _uberName: string)
	local root = rootOf(rider)
	if not root then
		return
	end
	local uid = fxId(rider, "UberFx")
	local tpl = uid and Fx.CosTemplate("UberFx", uid)
	if tpl and FxShapes then
		if IS_CLIENT and near(root.Position) then
			FxShapes.Play(tpl, { pos = root.Position, follow = root, rider = rider })
		end
	else
		playAttached("Uber", root, CFrame.new(root.Position), nil)
	end
	local r = rigFor(rider)
	if r then
		Fx.TrickTrail(rider, -1) -- -1 = Uber colours until landing
	end
end

function Fx.ComboBank(rider: Model, cash: number)
	local root = rootOf(rider)
	if not root or not cooled("ComboBank", 0.3) then
		return
	end
	local k = math.clamp((tonumber(cash) or 0) / 60, 0.5, 1.6)
	playAttached("ComboBank", root, CFrame.new(root.Position + Vector3.new(0, 3, 0)), { scale = 0.8 + 0.25 * k, count = k })
end

function Fx.Pop(rider: Model)
	local pos = boardPos(rider)
	if pos and near(pos) and cooled("Pop", 0.1) then
		local vr = vfxRoot()
		local one = vr and vr:FindFirstChild("OneShot")
		if one and one:FindFirstChild("Pop") then -- vfx-ski-v1: take-off kick (own template)
			local root = rootOf(rider)
			local vel = root and root.AssemblyLinearVelocity or Vector3.zero
			playOneShot("Pop", pos, { ignore = { rider }, dir = if vel.Magnitude > 1 then (-vel.Unit + Vector3.yAxis * 0.6).Unit else nil })
		else
			playOneShot("Land", pos, { scale = 0.45, count = 0.4, ignore = { rider } })
		end
	end
end

function Fx.LandClean(rider: Model)
	local pos = boardPos(rider)
	if pos and near(pos) then
		local lid = fxId(rider, "Landing")
		local tpl = lid and Fx.CosTemplate("Landing", lid)
		local root = rootOf(rider)
		if tpl and FxShapes and root and IS_CLIENT then
			FxShapes.Play(tpl, { pos = root.Position, follow = root, rider = rider })
		else
			playOneShot("LandClean", pos, { ignore = { rider } })
		end
	end
end

function Fx.LandSloppy(rider: Model)
	local pos = boardPos(rider)
	if pos and near(pos) then
		local root = rootOf(rider)
		local vel = root and root.AssemblyLinearVelocity or Vector3.zero
		playOneShot("LandSloppy", pos, { ignore = { rider }, dir = vel.Magnitude > 1 and vel.Unit or nil })
	end
end

-- ── rider-rig extras: trick trail ribbons, grind sparks, held boost ────────────────────────────────────────
local TRAIL_LOOK = {
	Ice = cs({ { 0, PC.White }, { 0.35, PC.Ice }, { 1, PC.IceDeep } }),
	Gold = cs({ { 0, PC.GoldHot }, { 0.4, PC.Gold }, { 1, PC.Orange } }),
	Fire = cs({ { 0, PC.GoldHot }, { 0.3, PC.Orange }, { 1, PC.FireDeep } }),
	Uber = cs({ { 0, PC.White }, { 0.35, PC.Uber }, { 1, PC.Gold } }),
}
Fx.TrailLook = function(mult: number): string
	return if mult < 0 then "Uber" elseif mult >= 6 then "Fire" elseif mult >= 3 then "Gold" else "Ice"
end

local function deckAtt(r, name: string, pos: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a:SetAttribute("FxRig", true)
	a.CFrame = r.Part.CFrame:ToObjectSpace(deckFrame(r.Board) * CFrame.new(pos))
	a.Parent = r.Part
	return a
end

local function trickTrails(r): { Trail }?
	if r.TrickTrails and r.TrickTrails[1] and r.TrickTrails[1].Parent then
		return r.TrickTrails
	end
	local root = vfxRoot()
	local rt = root and root:FindFirstChild("Rider")
	local bt = rt and rt:FindFirstChild("BoostTrail")
	if not bt then
		return nil
	end
	local list = {}
	if r.Skis then -- SKI: one ribbon from each ski tail (two spirals in a spin)
		local i = 0
		for _, u in r.Skis do
			i += 1
			local t = bt:Clone()
			t.Name = "FxTrick" .. i
			local a0 = Instance.new("Attachment")
			a0.Name = "FxTrick" .. i .. "a"
			a0.Position = u.TailLocal + Vector3.new(0, 0.05, 0)
			a0:SetAttribute("FxRig", true)
			a0.Parent = u.Part
			local a1 = Instance.new("Attachment")
			a1.Name = "FxTrick" .. i .. "b"
			a1.Position = u.TailLocal + Vector3.new(0, 0.75, 0)
			a1:SetAttribute("FxRig", true)
			a1.Parent = u.Part
			t.Attachment0, t.Attachment1 = a0, a1
			t.FaceCamera = true
			t.Lifetime = 0.5
			t.MinLength = 0.15
			t.LightEmission = 1
			t.LightInfluence = 0
			t.Transparency = ns({ { 0, 0.05 }, { 0.5, 0.4 }, { 1, 1 } })
			t.WidthScale = ns({ { 0, 1 }, { 1, 0.15 } })
			t.Enabled = false
			t:SetAttribute("FxRig", true)
			t.Parent = u.Part
			table.insert(list, t)
			table.insert(r.Own, a0)
			table.insert(r.Own, a1)
			table.insert(r.Own, t)
		end
		r.TrickTrails = list
		return list
	end
	for i, x in { r.TailX, -r.TailX } do -- tail tip + nose tip: two ribbons = spirals when spinning
		local t = bt:Clone()
		t.Name = "FxTrick" .. i
		t.Attachment0 = deckAtt(r, "FxTrick" .. i .. "a", Vector3.new(x * 0.95, r.Bottom + 0.05, 0))
		t.Attachment1 = deckAtt(r, "FxTrick" .. i .. "b", Vector3.new(x * 0.95, r.Bottom + 0.75, 0))
		t.FaceCamera = true
		t.Lifetime = 0.5
		t.MinLength = 0.15
		t.LightEmission = 1
		t.LightInfluence = 0
		t.Transparency = ns({ { 0, 0.05 }, { 0.5, 0.4 }, { 1, 1 } })
		t.WidthScale = ns({ { 0, 1 }, { 1, 0.15 } })
		t.Enabled = false
		t:SetAttribute("FxRig", true)
		t.Parent = r.Part
		table.insert(list, t)
	end
	r.TrickTrails = list
	return list
end

-- mult: combo multiplier at take-off (colour: ice ×1–2 → gold ×3–5 → fire ×6+); 0 = stop; -1 = Uber colours
function Fx.TrickTrail(rider: Model, mult: number)
	local r = rigFor(rider)
	if not r then
		return
	end
	mult = tonumber(mult) or 0
	local list = trickTrails(r)
	if not list then
		return
	end
	local on = mult ~= 0 and near(r.Part.Position)
	r.TrickOn = mult ~= 0
	pcall(cosTrailTick, r, rider, 0)
	local seq = TRAIL_LOOK[Fx.TrailLook(mult)]
	-- vfx-ski-v1: tier colours live on the template (Assets.Vfx.Rider attrs Trick<Look>, ColorSequence)
	local vr = vfxRoot()
	local rt = vr and vr:FindFirstChild("Rider")
	local tc = rt and rt:GetAttribute("Trick" .. Fx.TrailLook(mult))
	if typeof(tc) == "ColorSequence" then
		seq = tc
	end
	-- an equipped cosmetic trail also colours the trick spirals (the most visible «trail» in the air)
	local ctpl = Fx.CosTemplate("Trail", fxId(rider, "Trail"))
	local crib = ctpl and ctpl:FindFirstChild("Ribbon")
	if crib and crib:IsA("Trail") then
		seq = crib.Color
	end
	for _, t in list do
		if on then
			t.Color = seq
		end
		t.Enabled = on
	end
end

local function grindAtt(r): Attachment?
	if r.Grind and r.Grind.Parent then
		return r.Grind
	end
	local a = deckAtt(r, "FxGrind", Vector3.new(0.2, r.Bottom, 0))
	a.WorldCFrame = upTo(a.WorldPosition, (deckFrame(r.Board).XVector * 1 + deckFrame(r.Board).YVector * 0.45).Unit)
	local hot = cs({ { 0, PC.White }, { 0.25, PC.GoldHot }, { 1, PC.Orange } })
	local s = layer(a, "Sparks", SRC.Spark, { Color = hot, Speed = R(8, 18), SpreadAngle = Vector2.new(40, 40), Drag = 1,
		Acceleration = Vector3.new(0, -50, 0), Lifetime = R(0.25, 0.45), Size = ns({ { 0, 0.7, 0.2 }, { 1, 0 } }), VelocityInheritance = 0.7 },
		{ MaxRate = 55 })
	local k = layer(a, "Streaks", SRC.Streak, { Color = hot, Speed = R(18, 30), SpreadAngle = Vector2.new(25, 25), Drag = 3,
		Acceleration = Vector3.new(0, -40, 0), Lifetime = R(0.12, 0.22), VelocityInheritance = 0.7 }, { MaxRate = 45 })
	if not (s and k) then
		a:Destroy()
		return nil
	end
	r.Max[s], r.Max[k] = 55, 45
	r.Grind = a
	return a
end

function Fx.GrindStart(rider: Model)
	local r = rigFor(rider)
	local a = r and grindAtt(r)
	if not (r and a) or not near(a.WorldPosition) then
		return
	end
	-- re-aim (the board may be sideways on a boardslide): sparks fly back along the travel direction
	local root = rootOf(rider)
	local vel = root and root.AssemblyLinearVelocity or Vector3.zero
	if vel.Magnitude > 2 then
		a.WorldCFrame = upTo(a.WorldPosition, (-vel.Unit + Vector3.yAxis * 0.45).Unit)
	end
	setRate(r, a, 1)
	for _, e in a:GetChildren() do
		if e:IsA("ParticleEmitter") then
			e:Emit(10)
		end
	end
end

function Fx.GrindStop(rider: Model)
	local r = rigs[rider]
	local a = r and r.Grind
	if a and a.Parent then
		setRate(r, a, 0)
		for _, e in a:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e:Emit(5)
			end
		end
	end
end

-- held Boost (E on the snow): stream + ribbon while on (the 1 s Fx.Boost of boosters does not cut it)
function Fx.BoostTrail(rider: Model, on: boolean)
	local r = rigFor(rider)
	if not r then
		return
	end
	r.BoostHeld = on == true
	r.BoostToken += 1
	setRate(r, r.Boost, if on then 1 else 0)
	if r.BoostTrail then
		r.BoostTrail.Enabled = on == true
	end
end

-- ── SKI (vfx-ski-v1) ──────────────────────────────────────────────────────────────────────────────────────────
-- hockey stop / sideslip: fan of snow thrown forward-up out of BOTH skis (template Rider.Brake). Ride: 10 Hz while
-- braking; Ambient: by the Skid attribute. Stops by itself 0.25 s after the last call.
function Fx.BrakeSpray(rider: Model, speed: number)
	local r = rigFor(rider) :: any
	if not (r and r.Skis) then
		return
	end
	speed = tonumber(speed) or 0
	local k = math.clamp(speed / 90, 0, 1)
	if k < 0.06 then
		k = 0
	end
	local root = rootOf(rider)
	local vel = root and root.AssemblyLinearVelocity or Vector3.zero
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local fwd = if flat.Magnitude > 1 then flat.Unit else (root and -root.CFrame.ZVector or Vector3.zAxis)
	local right = fwd:Cross(Vector3.yAxis)
	right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
	for _, u in r.Skis do
		if u.Brake and u.Brake.Parent then
			if k > 0 then
				local dir = (fwd * 0.8 + Vector3.yAxis * 0.65 + right * u.Side * 0.25).Unit
				u.Brake.WorldCFrame = upTo(u.Brake.WorldPosition, dir)
			end
			setRate(r, u.Brake, k)
		end
	end
	r.BrakeToken = (r.BrakeToken or 0) + 1
	local tok = r.BrakeToken
	task.delay(0.25, function()
		if r.BrakeToken == tok then
			for _, u in r.Skis do
				if u.Brake and u.Brake.Parent then
					setRate(r, u.Brake, 0)
				end
			end
		end
	end)
end

-- pole plant: a small snow puff + ring at the pole basket. side: "L" / "R" / nil (both poles)
function Fx.PolePlant(rider: Model, side: string?)
	if not IS_CLIENT or typeof(rider) ~= "Instance" or not cooled("PolePlant" .. tostring(side), 0.12) then
		return
	end
	local skis = rider:FindFirstChild("Skis")
	local ignore = { rider }
	for _, n in { "PoleL", "PoleR" } do
		if side == nil or side == string.sub(n, -1) then
			local unit = skis and skis:FindFirstChild(n)
			local tip = unit and findAtt(unit, "TipEnd")
			local pos = tip and tip.WorldPosition
			if not pos then
				local root = rootOf(rider)
				pos = root and root.CFrame:PointToWorldSpace(Vector3.new(if n == "PoleL" then -1.4 else 1.4, -2.6, -0.6))
			end
			if pos and near(pos) then
				playOneShot("PolePlant", pos, { ignore = ignore, groundPos = pos })
			end
		end
	end
end

-- ══ cosmetics: trail rig, previews ═════════════════════════════════════════════════════════════════════════════════
-- Trail: a standard Roblox Trail across the board tail (two attachments Width apart = flat band) + «Emit» particles
-- (MaxRate) cloned onto the board once per Id; on while riding faster than 18 studs/s (∝ speed) and in the air.
-- No Fx_Trail → TrailBasic (the default white band) for every rider.
local COS_TRAIL_FROM = 18
cosTrailOff = function(r)
	if r.CosRib then
		r.CosRib.Enabled = false
	end
	if r.CosEmit and r.CosEmit.Parent then
		setRate(r, r.CosEmit, 0)
	end
end
local function cosTrailBuild(r, id: string?)
	for _, o in r.CosObjs or {} do
		pcall(o.Destroy, o)
	end
	r.CosObjs, r.CosRib, r.CosEmit, r.CosId = {}, nil, nil, id
	local tpl = Fx.CosTemplate("Trail", id)
	if not tpl then
		return
	end
	local w = tpl:GetAttribute("Width") or 1.5
	local lift = tpl:GetAttribute("Lift") or 0.15
	local rib = tpl:FindFirstChild("Ribbon")
	if rib and rib:IsA("Trail") then
		local t = rib:Clone()
		local a0 = deckAtt(r, "FxCos0", Vector3.new(r.TailX * 0.92, r.Bottom + lift, -w / 2))
		local a1 = deckAtt(r, "FxCos1", Vector3.new(r.TailX * 0.92, r.Bottom + lift, w / 2))
		t.Attachment0, t.Attachment1 = a0, a1
		t.Enabled = false
		t:SetAttribute("FxRig", true)
		t.Parent = r.Part
		r.CosRib = t
		table.insert(r.CosObjs, t)
		table.insert(r.CosObjs, a0)
		table.insert(r.CosObjs, a1)
	end
	local em = tpl:FindFirstChild("Emit")
	if em and em:IsA("Attachment") then
		local a = em:Clone()
		a:SetAttribute("FxRig", true)
		a.CFrame = r.Part.CFrame:ToObjectSpace(deckFrame(r.Board) * upTo(Vector3.new(r.TailX, r.Bottom + 0.4, 0), Vector3.new(1, 0.5, 0).Unit))
		for _, e in a:GetChildren() do
			if e:IsA("ParticleEmitter") then
				r.Max[e] = e:GetAttribute("MaxRate") or 10
				e.Rate = 0
				e.Enabled = false
			end
		end
		a.Parent = r.Part
		r.CosEmit = a
		table.insert(r.CosObjs, a)
	end
end
cosTrailTick = function(r, rider: Model, speed: number)
	local id = fxId(rider, "Trail") or (if Fx.CosTemplate("Trail", "TrailBasic") then "TrailBasic" else nil)
	if r.CosId ~= id or (r.CosRib and not r.CosRib.Parent) or (r.CosEmit and not r.CosEmit.Parent) then
		cosTrailBuild(r, id)
	end
	if not id then
		return
	end
	local k = 0
	if speed > COS_TRAIL_FROM then
		k = math.clamp((speed - COS_TRAIL_FROM) / 50, 0.35, 1)
	elseif r.TrickOn then
		k = 0.8
	elseif rider:GetAttribute("Airborne") == true then
		k = 0.6 -- own rider in the air without a trick (Ride sends speed 0 in the air)
	end
	if r.CosRib then
		r.CosRib.Enabled = k > 0
	end
	if r.CosEmit then
		setRate(r, r.CosEmit, k)
	end
end

-- frozen key-frame model of an effect for a ViewportFrame (particles do not render in VPFs). nil = unknown Id.
function Fx.PreviewModel(id: string): Model?
	local it = nil
	for _, slot in { "Trail", "Landing", "UberFx", "CrashFinisher" } do
		it = it or Fx.CosTemplate(slot, id)
	end
	if not (it and FxCosmetic) then
		return nil
	end
	local ok, m = pcall(FxCosmetic.Snapshot, it)
	return if ok then m else nil
end

-- Assets.FxPreview.<Id> (read by ui util/Cosmetics.fx) — built locally on the client when the place has none
function Fx.EnsurePreviewModels()
	local a = ReplicatedStorage:FindFirstChild("Assets")
	local r = cosmeticRoot()
	if not (a and r) or a:FindFirstChild("FxPreview") then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "FxPreview"
	for _, sf in r:GetChildren() do
		for _, t in sf:GetChildren() do
			local m = Fx.PreviewModel(t.Name)
			if m then
				m.Parent = f
			end
		end
	end
	f.Parent = a
end

-- Live preview in the WORLD (LOCKER mannequin / lobby stand / showcase). target: Model (HumanoidRootPart / pivot),
-- BasePart, Attachment, CFrame or Vector3 = where the rider stands (feet ≈ 3 studs below a root). A ViewportFrame
-- gets the frozen model instead (no particles in VPFs). Returns a handle { Stop: () -> () }; loops until Stop.
function Fx.Preview(slot: string, id: string, target: any)
	local handle = { Alive = true }
	local objs = {}
	function handle.Stop()
		handle.Alive = false
		for _, o in objs do
			pcall(o.Destroy, o)
		end
		table.clear(objs)
	end
	if typeof(target) == "Instance" and target:IsA("ViewportFrame") then
		local m = Fx.PreviewModel(id)
		if m then
			m.Name = "FxPreview"
			m.Parent = target
			table.insert(objs, m)
			if not target.CurrentCamera then
				local cf, size = m:GetBoundingBox()
				local cam = Instance.new("Camera")
				cam.FieldOfView = 30
				cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0.55, 0.35, -1).Unit * size.Magnitude * 1.7, cf.Position)
				cam.Parent = target
				target.CurrentCamera = cam
				table.insert(objs, cam)
			end
		end
		return handle
	end
	local base: CFrame? = nil
	local ignore = {}
	if typeof(target) == "CFrame" then
		base = target
	elseif typeof(target) == "Vector3" then
		base = CFrame.new(target)
	elseif typeof(target) == "Instance" then
		table.insert(ignore, target)
		if target:IsA("Model") then
			local root = target:FindFirstChild("HumanoidRootPart")
			base = if root and root:IsA("BasePart") then root.CFrame else target:GetPivot()
		elseif target:IsA("BasePart") then
			base = target.CFrame
		elseif target:IsA("Attachment") then
			base = target.WorldCFrame
		end
	end
	if not base or not Fx.CosTemplate(slot, id) then
		return handle
	end
	local anchor = Instance.new("Part")
	anchor.Name = "FxPreviewAnchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 0.2, 2)
	anchor.CFrame = base
	anchor.Parent = workspace
	table.insert(objs, anchor)
	table.insert(ignore, anchor)
	if slot == "Trail" then
		-- a carrier circles the stand (r = 6) so the ribbon draws; particles at full rate
		local tpl = Fx.CosTemplate(slot, id)
		local w = tpl:GetAttribute("Width") or 1.5
		local rib = tpl:FindFirstChild("Ribbon")
		if rib then
			local t = rib:Clone()
			t.Attachment0 = mkAtt("P0", anchor)
			t.Attachment1 = mkAtt("P1", anchor)
			t.Attachment0.Position = Vector3.new(-w / 2, 0, 0)
			t.Attachment1.Position = Vector3.new(w / 2, 0, 0)
			t.Enabled = true
			t.Parent = anchor
		end
		local em = tpl:FindFirstChild("Emit")
		if em then
			local a = em:Clone()
			a.Position = Vector3.new(0, 0.4, 0.8)
			for _, e in a:GetChildren() do
				if e:IsA("ParticleEmitter") then
					e.Rate = e:GetAttribute("MaxRate") or 10
					e.Enabled = true
				end
			end
			a.Parent = anchor
		end
		local t0 = os.clock()
		local feet = base * CFrame.new(0, -2.6, 0)
		task.spawn(function()
			while handle.Alive and anchor.Parent do
				local a = (os.clock() - t0) * 2.6
				anchor.CFrame = feet * CFrame.Angles(0, -a, 0) * CFrame.new(6, 0, 0)
				RunService.Heartbeat:Wait()
			end
		end)
		return handle
	end
	task.spawn(function()
		while handle.Alive and anchor.Parent do
			local pos = base.Position
			local tpl = Fx.CosTemplate(slot, id)
			if tpl and FxShapes then
				local model = if typeof(target) == "Instance" and target:IsA("Model") then target else nil
				FxShapes.Play(tpl, { pos = pos, follow = anchor, rider = model, ignore = ignore, isLocal = false })
			end
			task.wait(if slot == "CrashFinisher" then 3 else 2.2)
		end
	end)
	return handle
end

Fx.V5 = { "SpinRing", "TrickTrail", "Grab", "Uber", "Pop", "LandClean", "LandSloppy", "GrindStart", "GrindStop", "BoostTrail", "ComboBank",
	"BrakeSpray", "PolePlant" }

return Fx
