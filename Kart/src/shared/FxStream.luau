--!nonstrict
-- FxStream (vfx-integrator 04.11): StreamingEnabled-safe delivery of Fx events that carry server carriers.
-- Problem: with StreamingEnabled a server part passed in a RemoteEvent arrives as nil when it has not streamed in yet
-- (new parts go through the streaming job, the remote can overtake them), so FxCards drew nothing for other players'
-- and bots' projectiles. Two layers:
--   1. ItemService/Projectiles keeps workspace.Projectiles as a Model with ModelStreamingMode = Persistent: carriers
--      replicate to every client at once, regardless of distance (main fix).
--   2. Safety net here: the server gives every Instance argument that lives under workspace.Projectiles a stable id
--      (attribute FxId + tag FxCarrier) and sends a small meta table next to the args (id per argument + CFrame,
--      Size, velocity, Card, Owner). A client that gets nil waits for the carrier by id (≤ WAIT s, tag-added signal),
--      then plays the effect; if it never comes it plays it on a local ghost carrier (FxRuntime, attrs
--      Card/Owner/Ghost/FxId) moving with the sent velocity, which ends on the server's "__gone" notice, when the real
--      carrier is removed, or after a max life. A ghost that later sees its real carrier follows it.
-- Events without carriers are untouched (meta = nil, no wait). Visual only: no gameplay data goes through here.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local FxStream = {}
FxStream.TAG = "FxCarrier"
FxStream.GONE = "__gone" -- relay name of the server's "carrier removed" notice
FxStream.WAIT = 0.5 -- s a client waits for a carrier that arrived as nil
FxStream.GHOST_LIFE_MOVING = 6 -- s max life of an unbound ghost that moves (longest projectile Life is 5 s)
FxStream.GHOST_LIFE_STATIC = 31 -- s for placed objects (mines / barrels / spikes live 30 s)
FxStream.Stats = { events = 0, direct = 0, waited = 0, ghost = 0, gone = 0, nilArgs = 0 }

local function debugOn(): boolean
	return workspace:GetAttribute("FxStreamDebug") == true
end

local function log(...)
	if debugOn() then print("[Fx] stream", ...) end
end

local function publishStats()
	if not debugOn() then return end
	local s = FxStream.Stats
	workspace:SetAttribute("FxStreamStats", ("events %d direct %d waited %d ghost %d gone %d nil %d"):format(
		s.events, s.direct, s.waited, s.ghost, s.gone, s.nilArgs))
end

---------------------------------------------------------------------------------------------------
-- server: ids + meta
---------------------------------------------------------------------------------------------------
local nextId = 0
local fireGone: ((string) -> ())? = nil

function FxStream.InitServer(gone: (string) -> ())
	fireGone = gone
end

local function carrierRoot(x: any): Instance?
	if typeof(x) ~= "Instance" then return nil end
	local folder = workspace:FindFirstChild("Projectiles")
	if folder and x:IsDescendantOf(folder) then return x end
	return nil
end

local function velocityOf(p: BasePart): Vector3
	local lv = p:FindFirstChildWhichIsA("LinearVelocity")
	if lv and lv.Enabled then return lv.VectorVelocity end
	return p.AssemblyLinearVelocity
end

local function idOf(inst: Instance, info: { [string]: any }): string
	local id = inst:GetAttribute("FxId")
	if type(id) ~= "string" then
		nextId += 1
		id = "c" .. nextId
		inst:SetAttribute("FxId", id)
		CollectionService:AddTag(inst, FxStream.TAG)
		inst.AncestryChanged:Connect(function(_, parent)
			if parent == nil and fireGone then fireGone(id) end
		end)
	end
	if not info[id] then
		local cf, size, vel
		if inst:IsA("BasePart") then
			cf, size, vel = inst.CFrame, inst.Size, velocityOf(inst)
		elseif inst:IsA("Model") then
			cf, size = inst:GetBoundingBox()
			vel = Vector3.zero
		else
			cf, size, vel = CFrame.identity, Vector3.one, Vector3.zero
		end
		info[id] = { cf, size, vel, inst:GetAttribute("Card"), inst:GetAttribute("Owner"), inst.Name }
	end
	return id
end

-- meta for one relayed call, or nil when no argument is a carrier (then the call goes exactly as before)
function FxStream.Pack(...): any
	local n = select("#", ...)
	local refs, info = nil, {}
	for i = 1, n do
		local a = select(i, ...)
		if typeof(a) == "Instance" then
			if carrierRoot(a) then
				refs = refs or {}
				table.insert(refs, { i, idOf(a, info) })
			end
		elseif type(a) == "table" then
			local ids, any = {}, false
			for j, x in ipairs(a) do
				if carrierRoot(x) then
					ids[j] = idOf(x, info)
					any = true
				else
					ids[j] = false -- keeps the slot (a non-carrier entry is passed through as is)
				end
			end
			if any then
				refs = refs or {}
				table.insert(refs, { i, ids })
			end
		end
	end
	if not refs then return nil end
	return { r = refs, n = info }
end

---------------------------------------------------------------------------------------------------
-- client: registry of streamed-in carriers by id, waiters, ghosts
---------------------------------------------------------------------------------------------------
local byId: { [string]: Instance } = {} -- id -> real carrier (or its ghost once one was made)
local ghosts: { [string]: any } = {} -- id -> { Part, Vel, Born, Life, Real }
local waiters: { any } = {}
local gone: { [string]: boolean } = {}
local stepConn: RBXScriptConnection? = nil
local runtimeFolder: (() -> Instance)? = nil

local function hideLocal(inst: Instance)
	local list = inst:IsA("BasePart") and { inst } or {}
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then table.insert(list, d)
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") then d.Enabled = false end
	end
	for _, p in list do p.LocalTransparencyModifier = 1 end
end

local function killGhost(id: string)
	local g = ghosts[id]
	if not g then return end
	ghosts[id] = nil
	if g.Part.Parent then g.Part:Destroy() end -- Parent nil = FxCards end the look like a server removal
end

local function stepGhosts(dt: number)
	local now = os.clock()
	local anyLeft = false
	for id, g in ghosts do
		anyLeft = true
		local real = g.Real
		if real then
			if not real.Parent then
				killGhost(id)
			elseif real:IsA("BasePart") then
				g.Part.CFrame = real.CFrame
			end
		elseif now - g.Born > g.Life then
			killGhost(id)
		elseif g.Vel.Magnitude > 0.05 then
			g.Part.CFrame = g.Part.CFrame + g.Vel * dt
		end
	end
	if not anyLeft and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function makeGhost(id: string, d: any): BasePart?
	if not d or gone[id] then return nil end
	local cf, size, vel, card, owner, name = d[1], d[2], d[3], d[4], d[5], d[6]
	if typeof(cf) ~= "CFrame" then return nil end
	local p = Instance.new("Part")
	p.Name = "FxGhost" .. tostring(name or "")
	p.Size = typeof(size) == "Vector3" and size or Vector3.one
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = cf
	if card then p:SetAttribute("Card", card) end
	if owner then p:SetAttribute("Owner", owner) end
	p:SetAttribute("Ghost", true)
	p:SetAttribute("FxId", id)
	p.Parent = runtimeFolder and runtimeFolder() or workspace
	vel = typeof(vel) == "Vector3" and vel or Vector3.zero
	ghosts[id] = { Part = p, Vel = vel, Born = os.clock(),
		Life = vel.Magnitude > 0.5 and FxStream.GHOST_LIFE_MOVING or FxStream.GHOST_LIFE_STATIC, Real = nil }
	byId[id] = p
	if not stepConn then stepConn = RunService.Heartbeat:Connect(stepGhosts) end
	return p
end

local function resolveId(id: any): Instance?
	if type(id) ~= "string" then return nil end
	local x = byId[id]
	if x and x.Parent then return x end
	return nil
end

-- fill nil carrier args from the registry; returns the ids still missing
local function fill(args: any, meta: any): { string }
	local missing = {}
	for _, ref in meta.r do
		local i, id = ref[1], ref[2]
		if type(id) == "string" then
			local cur = args[i]
			if typeof(cur) ~= "Instance" or not cur.Parent then
				local x = resolveId(id)
				if x then args[i] = x else table.insert(missing, id) end
			end
		elseif type(id) == "table" then
			local src = type(args[i]) == "table" and args[i] or {}
			local list = {}
			for j, cid in ipairs(id) do
				if cid == false then
					list[j] = src[j]
				else
					local x = resolveId(cid)
					if not x and typeof(src[j]) == "Instance" and src[j].Parent then x = src[j] end
					if x then list[j] = x else table.insert(missing, cid) end
				end
			end
			args[i] = list
		end
	end
	return missing
end

local function compact(args: any, meta: any)
	-- a carrier list may still hold holes after a timeout without ghost data: drop them so ipairs sees every carrier
	for _, ref in meta.r do
		if type(ref[2]) == "table" and type(args[ref[1]]) == "table" then
			local out = {}
			for j = 1, #ref[2] do
				if args[ref[1]][j] ~= nil then table.insert(out, args[ref[1]][j]) end
			end
			args[ref[1]] = out
		end
	end
end

local function flush(w)
	if w.done then return end
	local missing = fill(w.args, w.meta)
	if #missing > 0 and os.clock() < w.deadline then return end
	w.done = true
	if #missing > 0 then
		local made, dead = 0, 0
		for _, id in missing do
			if gone[id] then
				dead += 1 -- removed on the server before it streamed in (e.g. point-blank boom): nothing to draw on
			elseif not resolveId(id) and makeGhost(id, w.meta.n[id]) then
				made += 1
			end
		end
		FxStream.Stats.ghost += made
		FxStream.Stats.gone = (FxStream.Stats.gone or 0) + dead
		fill(w.args, w.meta)
		log(w.name, ("ghost %d, gone before streaming in %d"):format(made, dead))
	else
		FxStream.Stats.waited += 1
		log(w.name, ("waited %.0f ms"):format((os.clock() - w.born) * 1000))
	end
	compact(w.args, w.meta)
	publishStats()
	w.dispatch(w.name, table.unpack(w.args, 1, w.args.n))
end

local function flushAll()
	local i = 1
	while i <= #waiters do
		local w = waiters[i]
		flush(w)
		if w.done then table.remove(waiters, i) else i += 1 end
	end
end

local function onCarrier(inst: Instance)
	local id = inst:GetAttribute("FxId")
	if type(id) ~= "string" then return end
	local g = ghosts[id]
	if g then
		-- ghost already drives the effect: it follows the real carrier from now on, the real one stays hidden
		g.Real = inst
		hideLocal(inst)
		return
	end
	byId[id] = inst
	if #waiters > 0 then flushAll() end
end

function FxStream.InitClient(folderFn: () -> Instance)
	runtimeFolder = folderFn
	for _, x in CollectionService:GetTagged(FxStream.TAG) do onCarrier(x) end
	CollectionService:GetInstanceAddedSignal(FxStream.TAG):Connect(onCarrier)
	CollectionService:GetInstanceRemovedSignal(FxStream.TAG):Connect(function(inst)
		local id = inst:GetAttribute("FxId")
		if type(id) == "string" and byId[id] == inst then byId[id] = nil end
	end)
end

-- server notice: carrier destroyed (also covers carriers that never streamed in)
function FxStream.Gone(id: any)
	if type(id) ~= "string" then return end
	gone[id] = true
	task.delay(10, function() gone[id] = nil end)
	local g = ghosts[id]
	if g and not g.Real then killGhost(id) end
	if byId[id] and not byId[id].Parent then byId[id] = nil end
end

-- deliver one relayed event: dispatch(name, ...) now, or once its carriers are in (≤ WAIT s, then ghosts)
function FxStream.Deliver(name: string, meta: any, dispatch: (string, ...any) -> (), ...)
	if type(meta) ~= "table" or type(meta.r) ~= "table" then
		dispatch(name, ...)
		return
	end
	local stats = FxStream.Stats
	stats.events += 1
	local args = table.pack(...)
	local missing = fill(args, meta)
	if #missing == 0 then
		stats.direct += 1
		publishStats()
		dispatch(name, table.unpack(args, 1, args.n))
		return
	end
	stats.nilArgs += 1
	local w = { name = name, meta = meta, args = args, dispatch = dispatch, born = os.clock(),
		deadline = os.clock() + FxStream.WAIT, done = false }
	table.insert(waiters, w)
	task.delay(FxStream.WAIT + 0.02, function()
		flush(w)
		local i = table.find(waiters, w)
		if i and w.done then table.remove(waiters, i) end
	end)
end

return FxStream
