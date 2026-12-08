--!nonstrict
-- KartService (server): builds kart models (invisible Chassis + roster Visual), seats the avatar,
-- gives network ownership to the driver, steps bot karts, relays kart events to clients and keeps the
-- contract attributes (DriftLevel/Boosting/Spinning/...) authoritative.
-- API for coder-combat: Spawn, Despawn, GetKart, SpinOut, ResetTo, SetFrozen, SetBotInput, Event,
-- SetScale (leader growth), GetProfile. Car profiles: KartConfig.Cars (GDD v2 §6).
-- v3 (03.11): Boost and PerkTrigger are kept as no-ops (no boost of any kind; Daniil).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.KartConfig)
local KartController = require(Shared.KartController)

local KartService = {}
KartService.Event = Instance.new("BindableEvent") -- (kart, kind, ...) for RoundService/Hud logic on server

local karts: { [Model]: { Owner: Player?, Controller: any, Rate: number } } = {}
local FX_KINDS = { Land = true, WallHit = true, Bump = true, Fell = true }

-- Setup -------------------------------------------------------------------

for _, g in { "Kart", "KartVisual", "KartRider" } do
	if not PhysicsService:IsCollisionGroupRegistered(g) then
		PhysicsService:RegisterCollisionGroup(g)
	end
end
for _, g in PhysicsService:GetRegisteredCollisionGroups() do
	PhysicsService:CollisionGroupSetCollidable("KartVisual", g.name, false)
	PhysicsService:CollisionGroupSetCollidable("KartRider", g.name, false)
end

-- network: Zap (net.zap → src/server/net/NetServer.luau). KartState / KartFx / KartFell C→S, KartFxOut / KartCommand S→C.
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetServer"))

local folder = workspace:FindFirstChild("Karts") or Instance.new("Folder")
folder.Name = "Karts"
folder.Parent = workspace

-- Visual ------------------------------------------------------------------

local function findRosterModel(path: string): Model?
	local root = ReplicatedStorage:FindFirstChild("KartRoster") or workspace:FindFirstChild("_VehicleRoster")
	local node: Instance? = root
	for part in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(part)
	end
	return node and node:IsA("Model") and node or nil
end

local function buildVisual(source: Model, chassis: BasePart): (Model, BasePart)
	local visual = source:Clone()
	visual.Name = "Visual"
	for _, d in visual:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CollisionGroup = "KartVisual"
		end
	end
	local body = visual.PrimaryPart or visual:FindFirstChildWhichIsA("BasePart", true)
	visual.PrimaryPart = body
	-- scale so the longest horizontal side = VisualLength, then sit the bbox on the ground under the chassis
	local _, size = visual:GetBoundingBox()
	visual:ScaleTo(visual:GetScale() * Config.VisualLength / math.max(size.X, size.Z))
	local look = body.CFrame.LookVector
	local base = CFrame.lookAt(Vector3.zero, Vector3.new(look.X, 0, look.Z))
	visual:PivotTo(base:Inverse() * visual:GetPivot()) -- world-rotate whole model so body forward = -Z
	local bbCF, bbSize = visual:GetBoundingBox()
	local groundY = -(Config.ChassisSize.Y * 0.5 + Config.VisualHover)
	local shift = Vector3.new(-bbCF.Position.X, groundY + bbSize.Y * 0.5 - bbCF.Position.Y, -bbCF.Position.Z)
	visual:PivotTo(chassis.CFrame * CFrame.new(shift) * visual:GetPivot())
	KartService._rigWheels(visual, body)
	local rp = visual:FindFirstChild("RiderPoint", true)
	if rp and rp:IsA("BasePart") then
		rp.Transparency = 1
	end
	local weld = Instance.new("Weld")
	weld.Name = "VisualWeld"
	weld.Part0 = chassis
	weld.Part1 = body
	weld.C0 = chassis.CFrame:ToObjectSpace(body.CFrame)
	weld.Parent = chassis
	visual.Parent = chassis.Parent
	return visual, body
end

-- Replace rigid welds of wheel parts with Welds around each wheel centre, so the client can spin/steer them.
-- Works for any roster model: centres = big round parts named like wheels in the lower half; no centres → no animation.
function KartService._rigWheels(visual: Model, body: BasePart)
	local bbCF, bbSize = visual:GetBoundingBox()
	local bottom = bbCF.Position.Y - bbSize.Y * 0.5
	local wheelParts = {}
	for _, d in visual:GetDescendants() do
		if d:IsA("BasePart") and d ~= body and not d.Name:find("Debris_Side") then
			local nm = d.Name:lower()
			for _, pat in Config.WheelPatterns do
				if nm:find(pat, 1, true) then
					table.insert(wheelParts, d)
					break
				end
			end
		end
	end
	table.sort(wheelParts, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	local centres = {}
	for _, p in wheelParts do
		local s = p.Size
		local r = math.max(s.Y, s.Z) * 0.5
		local round = math.abs(s.Y - s.Z) < 0.2 * math.max(s.Y, s.Z) and s.X < s.Y
		local onGround = p.Position.Y - r < bottom + 0.4 -- touches the ground: excludes steering wheels, spares
		if round and r > 0.4 and onGround and not p.Name:lower():find("steer") and #centres < 6 then
			local near = false
			for _, c in centres do
				if (c.Pos - p.Position).Magnitude < c.R then
					near = true
					break
				end
			end
			if not near then
				table.insert(centres, { Pos = p.Position, R = r, Part = p })
			end
		end
	end
	if #centres < 2 then
		return
	end
	local inv = body.CFrame:Inverse()
	local assigned: { [BasePart]: any } = {}
	for _, p in wheelParts do
		for _, c in centres do
			if (p.Position - c.Pos).Magnitude <= c.R * 1.15 then
				assigned[p] = c
				break
			end
		end
	end
	for _, d in visual:GetDescendants() do
		if d:IsA("WeldConstraint") and (assigned[d.Part0] or assigned[d.Part1]) then
			-- a non-wheel part that hung off a wheel part is re-welded to the body, so nothing falls off
			local other = assigned[d.Part0] and d.Part1 or d.Part0
			if other and not assigned[other] and other ~= body then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = body, other
				w.Parent = other
			end
			d:Destroy()
		end
	end
	for i, c in centres do
		local local0 = inv * CFrame.new(c.Pos)
		c.CF = body.CFrame.Rotation + c.Pos
		c.Front = local0.Position.Z < 0
		c.Index = i
	end
	for p, c in assigned do
		local w = Instance.new("Weld")
		w.Name = "WheelWeld"
		w.Part0, w.Part1 = body, p
		w.C0 = inv * c.CF
		w.C1 = p.CFrame:Inverse() * c.CF
		w:SetAttribute("Wheel", c.Index)
		w:SetAttribute("Front", c.Front)
		w:SetAttribute("Radius", c.R)
		w.Parent = p
	end
end

local function makeSeat(visual: Model, body: BasePart): Seat
	local rider = visual:FindFirstChild("RiderPoint", true) :: BasePart?
	local seat = Instance.new("Seat")
	seat.Name = "KartSeat"
	seat.Size = Vector3.new(2, 0.2, 2)
	seat.Transparency = 1
	seat.CanCollide, seat.CanTouch, seat.CanQuery, seat.Massless = false, false, false, true
	seat.CollisionGroup = "KartVisual"
	seat.CFrame = rider and rider.CFrame or body.CFrame * CFrame.new(0, 1, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = seat, body
	w.Parent = seat
	seat.Parent = visual
	return seat
end

-- Spawn -------------------------------------------------------------------

-- Car choice: explicit car name wins; a roster path of one of the 8 cars maps to it; the default (or nil) for a
-- player falls back to Player attribute SelectedCar (dev menu); anything else = DefaultCar stats + that visual.
local function resolveCar(owner: Player?, carOrPath: string?): (string, string)
	local isDefault = carOrPath == nil or carOrPath == Config.DefaultVisual or carOrPath == Config.DefaultCar
	local selected = owner and owner:GetAttribute("SelectedCar")
	if isDefault and type(selected) == "string" and Config.Cars[selected] then
		return selected, Config.Cars[selected].Path
	end
	local car = Config.CarFromPath(carOrPath)
	if car then
		return car, Config.Cars[car].Path
	end
	return Config.DefaultCar, carOrPath or Config.Cars[Config.DefaultCar].Path
end

function KartService.Spawn(owner: Player?, name: string, cf: CFrame, carOrPath: string?): Model
	local existing = folder:FindFirstChild(name)
	if existing then
		KartService.Despawn(existing :: Model)
	end
	local carName, visualPath = resolveCar(owner, carOrPath)
	local profile = Config.Profile(carName)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for k, v in { Balloons = 3, Item = "", DriftLevel = 0, Drifting = false, Boosting = false, Spinning = false,
		Invulnerable = false, Alive = true, IsBot = owner == nil, Frozen = false,
		DisplayName = owner and owner.DisplayName or name,
		Car = carName, MaxHP = profile.Car.MaxHP, Mass = profile.Mass, Handling = profile.Handling,
		Perk = Config.PerksEnabled and profile.Perk or "", Hover = profile.Hover, Scale = profile.Size, ScaleMult = 1 } do
		model:SetAttribute(k, v)
	end

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Config.ChassisSize
	chassis.Transparency = 1
	chassis.CollisionGroup = "Kart"
	chassis.CustomPhysicalProperties = PhysicalProperties.new(profile.Density, 0, Config.ChassisElasticity, 100, Config.ChassisElasticityWeight)
	chassis.CFrame = cf + Vector3.new(0, Config.ChassisSize.Y * 0.5 + Config.VisualHover, 0)
	chassis.Parent = model
	local att = Instance.new("Attachment")
	att.Name = "Center"
	att.Parent = chassis
	local align = Instance.new("AlignOrientation")
	align.Name = "KartAlign"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.MaxTorque = math.huge
	align.MaxAngularVelocity = math.huge
	align.Responsiveness = Config.AlignRespGround
	align.CFrame = cf.Rotation
	align.Parent = chassis
	model.PrimaryPart = chassis

	local source = findRosterModel(visualPath or Config.DefaultVisual)
	local seat
	if source then
		local visual, body = buildVisual(source, chassis)
		seat = makeSeat(visual, body)
	else
		warn("[Kart] roster model not found:", visualPath)
	end
	if profile.Size ~= 1 then
		model:ScaleTo(profile.Size) -- pivot = chassis: scales around the chassis centre, lifted below
		local lift = (Config.ChassisSize.Y * 0.5 + Config.VisualHover) * (profile.Size - 1)
		model:PivotTo(model:GetPivot() + Vector3.new(0, lift, 0))
	end
	model.Parent = folder

	local entry = { Owner = owner, Controller = nil, Rate = 0, Seat = seat }
	karts[model] = entry
	if owner then
		chassis:SetNetworkOwner(owner)
		KartService.SeatCharacter(model)
	else
		chassis:SetNetworkOwner(nil)
		entry.Controller = KartController.new(model, function(kind, ...)
			KartService._onEvent(model, kind, ...)
		end)
	end
	return model
end

-- coder 06.11 (inventory Equip): swap the LOOK of a live kart to another car (in-round respawn keeps the model, so
-- RoundService/Health.Respawn calls this when the player's SelectedCar changed). Only the visual, seat and the Car
-- attribute change — valid while every car drives the same (PerksEnabled = false, BaseCar stats). With perks / own
-- stats on, a full KartService.Spawn is needed instead (returns false then). Clients rebuild KartVisual on "Car".
function KartService.SetCar(model: Model, carName: string): boolean
	local entry = karts[model]
	local chassis = model:FindFirstChild("Chassis") :: BasePart?
	local car = Config.Cars[carName]
	if not (entry and chassis and car) or model:GetAttribute("Car") == carName or Config.PerksEnabled then
		return false
	end
	if math.abs((model:GetAttribute("Scale") or 1) * (model:GetAttribute("ScaleMult") or 1) - 1) > 1e-3 then
		return false -- grown kart: the visual is built at scale 1; the car is used from the next spawn
	end
	local source = findRosterModel(car.Path)
	if not source then
		warn("[Kart] SetCar: roster model not found:", car.Path)
		return false
	end
	local old = model:FindFirstChild("Visual")
	local oldWeld = chassis:FindFirstChild("VisualWeld")
	if oldWeld then
		oldWeld:Destroy()
	end
	if old then
		old:Destroy()
	end
	local visual, body = buildVisual(source, chassis)
	entry.Seat = makeSeat(visual, body)
	model:SetAttribute("Car", carName)
	if entry.Owner then
		KartService.SeatCharacter(model)
	end
	return true
end

function KartService.SeatCharacter(model: Model)
	local entry = karts[model]
	local owner = entry and entry.Owner
	local char = owner and owner.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hum and entry.Seat) then
		return
	end
	for _, p in char:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = true
			p.CollisionGroup = "KartRider"
		end
	end
	hum.JumpPower, hum.JumpHeight = 0, 0
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	char:PivotTo(entry.Seat.CFrame + Vector3.new(0, 2, 0))
	entry.Seat:Sit(hum)
	model.Chassis:SetNetworkOwner(owner)
	-- a driver never leaves the kart (Space is fire, not jump): re-seat if something unseats them
	if entry.SitConn then
		entry.SitConn:Disconnect()
	end
	entry.SitConn = hum:GetPropertyChangedSignal("Sit"):Connect(function()
		if not hum.Sit and model.Parent and hum.Health > 0 then
			task.defer(function()
				if model.Parent and entry.Seat and not hum.Sit then
					entry.Seat:Sit(hum)
					model.Chassis:SetNetworkOwner(owner)
				end
			end)
		end
	end)
end

function KartService.Despawn(model: Model)
	local entry = karts[model]
	if entry and entry.Controller then
		entry.Controller:Destroy()
	end
	if entry and entry.SitConn then
		entry.SitConn:Disconnect()
	end
	karts[model] = nil
	model:Destroy()
end

function KartService.GetKart(player: Player): Model?
	return folder:FindFirstChild(tostring(player.UserId)) :: Model?
end

-- Commands (route to driver client or bot controller) ---------------------

local function command(model: Model, cmd: string, ...)
	local entry = karts[model]
	if not entry then
		return
	end
	if entry.Controller then
		entry.Controller[cmd](entry.Controller, ...)
	elseif entry.Owner then
		local a = ...
		if cmd == "SpinOut" then
			Net.KartCommand.Fire(entry.Owner, { cmd = "SpinOut", seconds = tonumber(a) or Config.SpinOutTime })
		elseif cmd == "ResetTo" and typeof(a) == "CFrame" then
			Net.KartCommand.Fire(entry.Owner, { cmd = "ResetTo", cframe = a })
		end
	end
end

-- v3: no boost of any kind (start boost, perks, turbo) — kept so old callers don't break.
function KartService.Boost(_model: Model, _seconds: number) end

function KartService.SpinOut(model: Model, seconds: number?)
	local t = seconds or Config.SpinOutTime
	model:SetAttribute("Spinning", true)
	command(model, "SpinOut", t)
	task.delay(t, function()
		if model.Parent then
			model:SetAttribute("Spinning", false)
		end
	end)
end

function KartService.ResetTo(model: Model, cf: CFrame)
	local up = cf + Vector3.new(0, Config.ChassisSize.Y * 0.5 + Config.VisualHover, 0)
	command(model, "ResetTo", up)
end

function KartService.SetFrozen(model: Model, frozen: boolean)
	model:SetAttribute("Frozen", frozen)
end

-- `drift` is ignored since v2 (auto-drift); kept for old callers.
function KartService.SetBotInput(model: Model, throttle: number, steer: number, drift: boolean?)
	local entry = karts[model]
	if entry and entry.Controller then
		entry.Controller:SetInput(throttle, steer, drift)
	end
end

function KartService.GetProfile(model: Model)
	return Config.Profile(model:GetAttribute("Car"))
end

-- Perk triggers from combat/round logic ("KO" / "Box" / "Respawn"). v3: no perk moves the car (boost perks are
-- off until Daniil picks new ones); returns false. QuickRespawn's faster respawn is read by combat (PerkData).
function KartService.PerkTrigger(_model: Model, _trigger: string): boolean
	return false
end

-- Leader growth (GDD v2 §4): mult 1 / 1.15 / 1.3 / 1.5 on top of the car's own Size. Scales chassis (collision,
-- suspension rays via attribute Scale), visual, balloons and the seated driver. HP is combat's (MaxHP attribute
-- stays the car's base value).
function KartService.SetScale(model: Model, mult: number)
	if not karts[model] then
		return
	end
	mult = math.clamp(mult, 0.5, 2)
	local base = Config.Profile(model:GetAttribute("Car")).Size
	local target = base * mult
	local current = model:GetScale()
	if math.abs(target - current) < 1e-3 then
		return
	end
	local chassis = model:FindFirstChild("Chassis") :: BasePart?
	local hoverH = (Config.ChassisSize.Y * 0.5 + Config.VisualHover)
	model:ScaleTo(target)
	if chassis and target > current then
		-- grow upward: the bigger chassis must not start inside the floor
		chassis.CFrame += Vector3.new(0, hoverH * (target - current), 0)
	end
	model:SetAttribute("Scale", target)
	model:SetAttribute("ScaleMult", mult)
	local entry = karts[model]
	local char = entry.Owner and entry.Owner.Character
	if char then
		pcall(function()
			char:ScaleTo(mult)
		end)
	end
end

-- Events ------------------------------------------------------------------

function KartService._onEvent(model: Model, kind: string, ...)
	if kind == "State" then
		local drifting, level, boosting = ...
		model:SetAttribute("Drifting", drifting)
		model:SetAttribute("DriftLevel", drifting and level or 0)
		model:SetAttribute("Boosting", boosting)
		return
	end
	KartService.Event:Fire(model, kind, ...)
	if not FX_KINDS[kind] then
		return
	end
	-- positional (a, b, c) → Zap struct: Land(impact), WallHit(pos, normal, impact), Bump(pos, impact), Fell()
	local a, b, c = ...
	local msg = { kart = model, kind = kind }
	if kind == "Land" then
		msg.impact = tonumber(a)
	elseif kind == "WallHit" then
		msg.pos = typeof(a) == "Vector3" and a or nil
		msg.normal = typeof(b) == "Vector3" and b or nil
		msg.impact = tonumber(c)
	elseif kind == "Bump" then
		msg.pos = typeof(a) == "Vector3" and a or nil
		msg.impact = tonumber(b)
	end
	local entry = karts[model]
	if entry and entry.Owner then
		Net.KartFxOut.FireExcept(entry.Owner, msg) -- Unreliable: cosmetic only
	else
		Net.KartFxOut.FireAll(msg)
	end
end

local function ownedKart(player: Player): Model?
	local m = KartService.GetKart(player)
	local entry = m and karts[m]
	if entry and entry.Owner == player then
		entry.Rate += 1
		if entry.Rate <= 30 then
			return m
		end
	end
	return nil
end

Net.KartState.On(function(player, v)
	local m = ownedKart(player)
	if m then
		KartService._onEvent(m, "State", v.drifting, math.clamp(v.level, 0, 3), v.boosting)
	end
end)

local function clampN(x: number?): number?
	return x and math.clamp(x, -500, 500) or nil
end

-- Zap already checked the types (enum kind, Vector3?, f32?); here only the old ±500 clamp and the rate limit
Net.KartFx.On(function(player, v)
	local m = ownedKart(player)
	if not m then
		return
	end
	local impact = clampN(v.impact)
	if v.kind == "Land" then
		KartService._onEvent(m, "Land", impact)
	elseif v.kind == "WallHit" then
		KartService._onEvent(m, "WallHit", v.pos, v.normal, impact)
	elseif v.kind == "Bump" then
		KartService._onEvent(m, "Bump", v.pos, impact)
	end
end)

Net.KartFell.On(function(player)
	local m = ownedKart(player)
	if m then
		KartService._onEvent(m, "Fell")
	end
end)

RunService.PreSimulation:Connect(function(dt)
	for model, entry in karts do
		if entry.Controller then
			entry.Controller.Frozen = model:GetAttribute("Frozen") == true
			entry.Controller:Step(dt)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		for _, entry in karts do
			entry.Rate = 0
		end
	end
end)

return KartService
