--!strict
-- Ghost (GDD §3.2): records the run at GhostRate Hz (rider HRP position + orientation, lean, tuck) and plays a
-- best run back as a translucent copy of the own character, posed by the same procedural Rider.
-- Recording format v1 (plain table, coder-systems stores/compresses it — see ToBuffer/FromBuffer):
--   { Version = 1, Rate = 8 (halves on long runs, see GhostMaxSamples), Zone = n, Bike = id, Duration = s, Data = { px,py,pz, rx,ry,rz, lean,tuck, … } }
--   stride 8: position (studs), orientation (CFrame:ToOrientation, rad), lean −1..1, tuck 0..1.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))
local Rider = require(script.Parent.Rider)
local Bike = require(script.Parent.Bike)
local BikeRider = require(script.Parent.BikeRider) -- coder-systems v1 (13.11): велосипедная поза призрака
local BikeRig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BikeRig"))

local Ghost = {}
local STRIDE = 8
local BYTES = 20 -- 3×f32 + 3×i16 + i8 + u8

export type Recording = {
	Version: number,
	Rate: number,
	Zone: number,
	Bike: string,
	Duration: number,
	Data: { number },
}

-- ── recorder ─────────────────────────────────────────────────────────────────────────────────────────
export type Recorder = { Rec: Recording, Acc: number, Count: number }

function Ghost.NewRecorder(zone: number, bike: string): Recorder
	return {
		Rec = { Version = 1, Rate = Config.GhostRate, Zone = zone, Bike = bike, Duration = 0, Data = {} },
		Acc = 1 / Config.GhostRate, -- first sample at once
		Count = 0,
	}
end

function Ghost.Record(r: Recorder, dt: number, cf: CFrame, lean: number, tuck: number)
	r.Rec.Duration += dt
	r.Acc += dt
	local step = 1 / r.Rec.Rate
	if r.Acc < step then
		return
	end
	if r.Count >= Config.GhostMaxSamples then
		-- buffer limit: keep every 2nd sample and halve the rate (the ghost stays whole, just coarser)
		if r.Rec.Rate <= 1 then
			return
		end
		local d = r.Rec.Data
		local kept = {}
		for i = 1, r.Count, 2 do
			table.move(d, (i - 1) * STRIDE + 1, i * STRIDE, #kept + 1, kept)
		end
		r.Rec.Data = kept
		r.Count = #kept // STRIDE
		r.Rec.Rate //= 2
		step = 1 / r.Rec.Rate
		if r.Acc < step then
			return
		end
	end
	r.Acc -= step
	r.Count += 1
	local rx, ry, rz = cf:ToOrientation()
	local p = cf.Position
	local d = r.Rec.Data
	local n = #d
	d[n + 1], d[n + 2], d[n + 3] = p.X, p.Y, p.Z
	d[n + 4], d[n + 5], d[n + 6] = rx, ry, rz
	d[n + 7], d[n + 8] = lean, tuck
end

-- ── compact binary form (≈ 20 B/sample, ≤ 1200 samples ≈ 24 KB) ────────────────────────────────────────────────
function Ghost.ToBuffer(rec: Recording): buffer
	local n = #rec.Data // STRIDE
	local b = buffer.create(8 + n * BYTES)
	buffer.writeu8(b, 0, rec.Version)
	buffer.writeu8(b, 1, rec.Rate)
	buffer.writeu16(b, 2, rec.Zone)
	buffer.writef32(b, 4, rec.Duration)
	local d = rec.Data
	for i = 0, n - 1 do
		local o, s = 8 + i * BYTES, i * STRIDE
		buffer.writef32(b, o, d[s + 1])
		buffer.writef32(b, o + 4, d[s + 2])
		buffer.writef32(b, o + 8, d[s + 3])
		for k = 0, 2 do
			buffer.writei16(b, o + 12 + k * 2, math.round(math.clamp(d[s + 4 + k] / math.pi, -1, 1) * 32767))
		end
		buffer.writei8(b, o + 18, math.round(math.clamp(d[s + 7], -1, 1) * 127))
		buffer.writeu8(b, o + 19, math.round(math.clamp(d[s + 8], 0, 1) * 255))
	end
	return b
end

function Ghost.FromBuffer(b: buffer, bike: string?): Recording?
	local len = buffer.len(b)
	if len < 8 or (len - 8) % BYTES ~= 0 or buffer.readu8(b, 0) ~= 1 then
		warn("[Ride.Ghost] bad ghost buffer")
		return nil
	end
	local rec: Recording = {
		Version = 1,
		Rate = math.max(buffer.readu8(b, 1), 1),
		Zone = buffer.readu16(b, 2),
		Duration = buffer.readf32(b, 4),
		Bike = bike or "",
		Data = {},
	}
	local d = rec.Data
	for i = 0, (len - 8) // BYTES - 1 do
		local o = 8 + i * BYTES
		table.insert(d, buffer.readf32(b, o))
		table.insert(d, buffer.readf32(b, o + 4))
		table.insert(d, buffer.readf32(b, o + 8))
		for k = 0, 2 do
			table.insert(d, buffer.readi16(b, o + 12 + k * 2) / 32767 * math.pi)
		end
		table.insert(d, buffer.readi8(b, o + 18) / 127)
		table.insert(d, buffer.readu8(b, o + 19) / 255)
	end
	return rec
end

-- ── player ───────────────────────────────────────────────────────────────────────────────────────────
export type Player = {
	Rec: Recording,
	Model: Model,
	Root: BasePart,
	Rider: any, -- BikeRider (велосипед) или Rider (нет рига)
	Rig: any,
	Bike: boolean,
	T: number,
	LastYaw: number,
	Steer: number,
}

local function sample(rec: Recording, i: number): (CFrame, number, number)
	local d, s = rec.Data, (i - 1) * STRIDE
	local cf = CFrame.new(d[s + 1], d[s + 2], d[s + 3]) * CFrame.fromOrientation(d[s + 4], d[s + 5], d[s + 6])
	return cf, d[s + 7], d[s + 8]
end

-- Translucent, non-colliding, script-free copy of the character.
local function makeModel(char: Model): Model?
	local was = char.Archivable
	char.Archivable = true
	local ok, clone = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not ok or not clone then
		return nil
	end
	local m = clone :: Model
	m.Name = "RideGhost"
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("ForceField") or d:IsA("Sound") or d:IsA("ParticleEmitter") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.CastShadow = false
			d.Massless = true
			d.Transparency = if d.Name == "HumanoidRootPart" then 1 else math.max(d.Transparency, Config.GhostTransparency)
		elseif d:IsA("Decal") then
			d.Transparency = math.max(d.Transparency, Config.GhostTransparency)
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.PlatformStand = true
		hum.EvaluateStateMachine = false
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = Config.GhostColor
	hl.FillTransparency = 0.55
	hl.OutlineColor = Config.GhostColor
	hl.OutlineTransparency = 0.4
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = m
	return m
end

function Ghost.Play(rec: Recording, char: Model): Player?
	if rec.Version ~= 1 or #rec.Data < STRIDE * 2 then
		return nil
	end
	local m = makeModel(char)
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (m and root) then
		warn("[Ride.Ghost] could not copy the character")
		return nil
	end
	local cf = sample(rec, 1)
	root.CFrame = cf
	if not m:FindFirstChild("Bike") then
		Bike.Attach(m, root, Rider.RootHeight(m), rec.Bike)
	end
	local bike = m:FindFirstChild("Bike")
	if bike then
		for _, d in bike:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = math.max(d.Transparency, Config.GhostTransparency)
				d.CastShadow = false
			end
		end
	end
	m.Parent = workspace
	local _, yaw = cf:ToOrientation()
	local rig = if bike and bike:IsA("Model") then BikeRig.Read(bike) else nil
	local rider = if rig then BikeRider.new(m, rig, Rider.RootHeight(m)) else Rider.new(m)
	return { Rec = rec, Model = m, Root = root, Rider = rider, Rig = rig, Bike = rig ~= nil, T = 0, LastYaw = yaw, Steer = 0 }
end

function Ghost.Step(p: Player, dt: number)
	if not p.Model.Parent then
		return
	end
	p.T += dt
	local rec = p.Rec
	local count = #rec.Data // STRIDE
	local f = p.T * rec.Rate + 1
	local i = math.clamp(math.floor(f), 1, count)
	local j = math.min(i + 1, count)
	local a = f - math.floor(f)
	if math.floor(f) >= count then
		a = 0
	end
	local cfA, leanA, tuckA = sample(rec, i)
	local cfB, leanB, tuckB = sample(rec, j)
	local cf = cfA:Lerp(cfB, a)
	p.Root.CFrame = cf
	local _, yaw = cf:ToOrientation()
	local dyaw = (yaw - p.LastYaw + math.pi) % (2 * math.pi) - math.pi
	p.LastYaw = yaw
	local steerNow = math.clamp(-math.deg(dyaw / math.max(dt, 1e-3)) / Config.RemoteSteerRefDeg, -1, 1)
	p.Steer += (steerNow - p.Steer) * (1 - math.exp(-6 * dt))
	local tuck = tuckA + (tuckB - tuckA) * a
	if p.Bike then -- велосипед: встаёт над рамой на скорости/в полёте, колёса крутятся по скорости записи
		local dist = (cfB.Position - cfA.Position).Magnitude * rec.Rate
		local air = cfB.Position.Y - cfA.Position.Y > 0.5
		p.Rider:Apply({ Stand = if air or dist > 70 then 1 else 0, Crouch = 0, Lean = 0, Steer = p.Steer }, dt)
		if p.Rig and p.Rig.WheelR > 0 then
			local roll = (if air then 0 else dist) / p.Rig.WheelR * dt
			BikeRig.Drive(p.Rig, p.Steer * 0.25, -roll, -roll * 0.35)
		end
		return
	end
	p.Rider:Apply({
		Lean = leanA + (leanB - leanA) * a,
		Steer = p.Steer,
		Crouch = Config.RideCrouch + (Config.TuckCrouch - Config.RideCrouch) * tuck,
		Tuck = tuck,
		Yellow = 0,
	}, dt)
end

function Ghost.SetVisible(p: Player, on: boolean)
	p.Model.Parent = if on then workspace else nil
end

function Ghost.Destroy(p: Player)
	p.Model:Destroy()
end

return Ghost
