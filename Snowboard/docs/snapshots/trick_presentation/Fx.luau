--!nonstrict
-- Fx (owner: vfx; API GDD §9.1 — signatures are the contract, do not change). Client only; on the server every call is a no-op.
-- Plays READY templates from ReplicatedStorage.Assets.Vfx (built by tools/build_vfx.luau from free Creator Store artist
-- textures). Look + timing live on the templates; this code only clones, positions, scales and emits.
-- Never errors outward, never yields. Callers already pcall (Ride/Crash/RunClient).
--   Rider rig  (persistent, on character.Board): Spray + Carve (powder by Speed, fan on hard carves), Wobble, Boost stream,
--              Groove trail on the snow, Boost trail. Driven by SnowSpray / Wobble / Boost; stopped by Crash.
--   One-shots  (pooled attachments in Terrain, particles live in world space): Boost, Land, Crash, BoneBreak, Pickup, Record.
--   Extra (non-contract): Fx.Land(rider, impact) — landing poof (src/client/Vfx/Ambient hooks Ride.Event "Land");
--              Fx.RiderOther(char, speed) — cheap spray for other players (Ambient, 5 Hz); Fx.StopRider(char).
-- Budget: one-shots skip beyond FAR studs from the camera; spray/carve rates are capped by emitter MaxRate attrs.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
	local tpl = one and one:FindFirstChild(name)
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
			a.WorldCFrame = upTo(pos, opts.dir or Vector3.yAxis) * CFrame.Angles(0, math.random() * 6.283, 0)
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
}
local rigs: { [Model]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function findAtt(m: Instance, name: string): Attachment?
	local a = m:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- deck frame in world: origin between the feet, X = nose → tail, Y = up (contract Ride/Board.deckFrame)
local function deckFrame(board: Model): CFrame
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

local function rigFor(char: Model): Rig?
	if not IS_CLIENT or typeof(char) ~= "Instance" then
		return nil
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

-- rider: character (Model). speed: studs/s (0 = airborne / stopped). 10 Hz from Ride.
function Fx.SnowSpray(rider: Model, speed: number)
	local r = rigFor(rider)
	if not r then
		return
	end
	speed = tonumber(speed) or 0
	r.Last = os.clock()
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
			if r.BoostToken == tok and r.Boost.Parent then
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
	r.BoostToken += 1
	if r.Groove then
		r.Groove.Enabled = false
	end
	if r.BoostTrail then
		r.BoostTrail.Enabled = false
	end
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
function Fx.Prewarm()
	for _, n in { "Boost", "Land", "Crash", "BoneBreak", "Pickup", "Record" } do
		pool(n)
	end
	local root = vfxRoot()
	if root and RunService:IsRunning() then
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ root })
			end)
		end)
	end
end

-- [vfx] other players' riders (no Fx calls reach us for them): spray only, from replicated velocity. Ambient, 5 Hz.
function Fx.RiderOther(char: Model, speed: number)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root and near(root.Position, 160) then
		Fx.SnowSpray(char, speed)
	else
		stopRig(char)
	end
end

return Fx
