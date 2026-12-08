--!nonstrict
-- KartVisual (client): per-kart presentation for every kart on screen — wheel spin/steer, body roll/pitch,
-- placeholder drift sparks / dust (until vfx ships Fx), tyre skid marks while drifting, UFO hover bob, follows
-- the Scale attribute (car size / leader growth). Pure presentation. v3: no boost flame, no landing squash,
-- body roll/pitch kept small (no rocking).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.KartConfig)
local Fx = require(Shared.Fx)

local KartVisual = {}
KartVisual.__index = KartVisual

local function expLerp(a, b, rate, dt)
	return a + (b - a) * (1 - math.exp(-rate * dt))
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.LightEmission = 1
	e.Enabled = false
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
	return e
end

function KartVisual.new(model: Model)
	local chassis = model:WaitForChild("Chassis") :: BasePart
	local self = setmetatable({}, KartVisual)
	self.Model, self.Chassis = model, chassis
	self.Weld = chassis:WaitForChild("VisualWeld", 5) :: Weld?
	self.BaseC0 = self.Weld and self.Weld.C0 or CFrame.identity
	self.Roll, self.Pitch, self.Squash, self.SquashV = 0, 0, 0, 0
	self.PrevFwd, self.SpinAngle, self.SteerAngle = 0, 0, 0
	self.DriftLevel = 0
	self.Wheels = {}
	local visual = model:FindFirstChild("Visual")
	if visual then
		for _, w in visual:GetDescendants() do
			if w:IsA("Weld") and w.Name == "WheelWeld" then
				table.insert(self.Wheels, { Weld = w, C0 = w.C0, Front = w:GetAttribute("Front"), R = w:GetAttribute("Radius") or 1 })
			end
		end
	end
	self.Scale = model:GetAttribute("Scale") or 1
	self.Hover = model:GetAttribute("Hover") == true
	self.Drifting = false
	self.T = math.random() * 10
	self:_buildPlaceholders()
	self:_buildSkids()
	self.ScaleConn = model:GetAttributeChangedSignal("Scale"):Connect(function()
		self:_onScale(model:GetAttribute("Scale") or 1)
	end)
	return self
end

-- the server ScaleTo()s the whole kart; our cached weld offsets must follow or the next frame would undo it
local function scalePos(cf: CFrame, k: number): CFrame
	return cf.Rotation + cf.Position * k
end

function KartVisual:_onScale(newScale: number)
	local k = newScale / self.Scale
	self.Scale = newScale
	self.BaseC0 = scalePos(self.BaseC0, k)
	for _, w in self.Wheels do
		w.C0 = scalePos(w.C0, k)
		w.R *= k
	end
	self:_placeSkids()
end

-- Skid marks: a flat dark ribbon (Trail between two side-by-side attachments) under each rear wheel.
function KartVisual:_buildSkids()
	if not Config.SkidMarks or self.Hover then
		return
	end
	self.Skids = {}
	for _, side in { 1, -1 } do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "SkidA", "SkidB"
		a0.Parent, a1.Parent = self.Chassis, self.Chassis
		local tr = Instance.new("Trail")
		tr.Name = "SkidMark"
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.FaceCamera = false
		tr.Lifetime = Config.SkidLifetime
		tr.MinLength = 0.15
		tr.LightInfluence = 1
		tr.Color = ColorSequence.new(Color3.fromRGB(28, 26, 30))
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(0.7, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.Enabled = false
		tr.Parent = self.Chassis
		table.insert(self.Skids, { Side = side, A0 = a0, A1 = a1, Trail = tr })
	end
	self:_placeSkids()
end

function KartVisual:_placeSkids()
	if not self.Skids then
		return
	end
	local s = self.Scale
	local y = -(Config.ChassisSize.Y * 0.5 + Config.VisualHover) * s + 0.08
	local z = Config.CornerInset.Z * s
	local half = Config.SkidWidth * 0.5 * s
	for _, k in self.Skids do
		local x = Config.CornerInset.X * 0.9 * s * k.Side
		k.A0.Position = Vector3.new(x - half, y, z)
		k.A1.Position = Vector3.new(x + half, y, z)
	end
end

function KartVisual:_updateSkids(grounded: boolean)
	local on = (self.Drifting and grounded and not self.Hover) == true
	if on == self.SkidOn then
		return
	end
	self.SkidOn = on
	if self.Skids then
		for _, k in self.Skids do
			k.Trail.Enabled = on
		end
	else
		Fx.SkidMarks(self.Model, on) -- vfx tyre marks + smoke (lead 03.11)
	end
end

function KartVisual:_buildPlaceholders()
	if not (Config.PlaceholderSparks and Fx.UsePlaceholders) then
		return
	end
	local c = self.Chassis
	local hy = -Config.ChassisSize.Y * 0.5 - Config.VisualHover + 0.3
	local rz = Config.CornerInset.Z + 0.6
	self.SparkEmitters = {}
	for _, x in { Config.CornerInset.X, -Config.CornerInset.X } do
		local a = Instance.new("Attachment")
		a.Name = "SparkPoint"
		a.Position = Vector3.new(x, hy, rz)
		a.Parent = c
		table.insert(self.SparkEmitters, emitter(a, {
			Rate = 70, Lifetime = NumberRange.new(0.15, 0.3), Speed = NumberRange.new(10, 18),
			SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Back,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) }),
			Acceleration = Vector3.new(0, -40, 0), Drag = 3, LightInfluence = 0,
		}))
	end
	local ground = Instance.new("Attachment")
	ground.Name = "DustPoint"
	ground.Position = Vector3.new(0, hy, 0)
	ground.Parent = c
	self.Dust = emitter(ground, {
		Texture = "rbxasset://textures/particles/smoke_main.dds", LightEmission = 0, LightInfluence = 1,
		Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(8, 14), SpreadAngle = Vector2.new(90, 10),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -6, 0), Drag = 4,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(225, 210, 185)),
	})
end

function KartVisual:SetDriftLevel(level: number)
	if level == self.DriftLevel then
		return
	end
	self.DriftLevel = level
	Fx.DriftSparks(self.Model, level)
	if self.SparkEmitters then
		for _, e in self.SparkEmitters do
			e.Enabled = level > 0
			if level > 0 then
				e.Color = ColorSequence.new(Color3.new(1, 1, 1), Config.SparkColors[level])
				e.Rate = 50 + level * 30
				e:Emit(12 + level * 6) -- level-up burst
			end
		end
	end
end

function KartVisual:OnEvent(kind: string, a, b, c)
	if kind == "Land" then
		Fx.Land(self.Model, a)
		local k = math.clamp(a / 60, 0.15, 1)
		if self.Dust and a > Config.LandImpactMin * 0.6 then
			self.Dust:Emit(math.floor(6 + 14 * k))
		end
	elseif kind == "WallHit" then
		Fx.WallHit(a, b, c)
		if self.Dust then
			self.Dust:Emit(8)
		end
	elseif kind == "Bump" then
		Fx.KartBump(a, b)
	end
end

-- ctrl is the local KartController (own kart) or nil (others: derive from replicated velocity)
function KartVisual:Update(dt: number, ctrl)
	local c = self.Chassis
	if not c.Parent then
		return
	end
	local cf = c.CFrame
	local v = c.AssemblyLinearVelocity
	local vF = v:Dot(cf.LookVector)
	-- v5: other karts' replicated angular velocity / speed are noisy frame to frame → filter before use, and
	-- take the acceleration from the filtered speed (raw per-frame differences flickered the body pitch)
	local rawYaw = ctrl and ctrl.YawRate or c.AssemblyAngularVelocity:Dot(cf.UpVector)
	self.YawF = ctrl and rawYaw or expLerp(self.YawF or rawYaw, rawYaw, 12, dt)
	local yawRate = self.YawF
	local steer = ctrl and ctrl.SteerSmooth or math.clamp(yawRate / math.rad(Config.TurnRate), -1, 1) * -1
	if ctrl then
		self.Drifting = ctrl.Drifting
	end
	local fwdF = expLerp(self.FwdF or vF, vF, 10, dt)
	local accel = (fwdF - (self.FwdF or fwdF)) / math.max(dt, 1 / 240)
	self.FwdF = fwdF
	self.PrevFwd = vF

	-- body roll (outward in turns) and pitch (dive on brake, lift on throttle)
	local lat = math.clamp(yawRate * math.abs(vF) / 90, -1, 1)
	local wantRoll = -lat * math.rad(Config.LeanRollMax) -- roll outward: right turn → left side dips
	local wantPitch = 0
	if accel < -15 then
		wantPitch = -math.rad(Config.LeanPitchBrake) * math.clamp(-accel / 90, 0, 1)
	elseif accel > 5 then
		wantPitch = math.rad(Config.LeanPitchAccel) * math.clamp(accel / 60, 0, 1)
	end
	self.Roll = expLerp(self.Roll, wantRoll, Config.LeanResponse, dt)
	self.Pitch = expLerp(self.Pitch, wantPitch, Config.LeanResponse, dt)
	-- squash spring
	self.SquashV += (-self.Squash * 260 - self.SquashV * 16) * dt
	self.Squash = math.clamp(self.Squash + self.SquashV * dt, -Config.LandSquash * 2, Config.LandSquash)

	self.T += dt
	local bob = self.Hover and math.sin(self.T * 2.4) * Config.HoverBob * self.Scale or 0
	if self.Weld then
		self.Weld.C0 = CFrame.new(0, self.Squash + bob, 0) * CFrame.Angles(self.Pitch, 0, self.Roll) * self.BaseC0
	end
	self:_updateSkids(ctrl == nil or ctrl.Grounded)

	-- wheels
	self.SteerAngle = expLerp(self.SteerAngle, -steer * math.rad(Config.WheelSteerMax), 14, dt)
	for _, w in self.Wheels do
		local spin = -vF / w.R * Config.WheelSpinMul * dt
		w.Spin = ((w.Spin or 0) + spin) % (math.pi * 2)
		local steerCF = w.Front and CFrame.Angles(0, self.SteerAngle, 0) or CFrame.identity
		w.Weld.C0 = w.C0 * steerCF * CFrame.Angles(w.Spin, 0, 0)
	end

end

function KartVisual:Destroy()
	if self.ScaleConn then
		self.ScaleConn:Disconnect()
	end
end

return KartVisual
