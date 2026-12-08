--!nonstrict
-- KartController v3 (+v5 smooth suspension, see _lift): arcade car for an arena shooter (GDD v2 «Правки Daniil 03.11 23:39» + 23:44).
-- Stepped by the owning client (player kart) and by the server (bots). Input: throttle [-1..1], steer [-1..1]
-- (+1 = right). Auto-drift stays (held near-full lock at speed → slide arc, tyre marks, spark levels) but pays
-- NO turbo. No boost of any kind, no jumps: the car hugs ramp crests, steers at once (short mass-based yaw
-- response = weight, not lag), turns on the spot, and walls only remove the speed going INTO them (slide along,
-- no bounce, no spin). Per-car feel: KartConfig.Profile(model.Car).
-- Emits through `emit(kind, ...)`: Land(impact), WallHit(pos, normal, impact), Bump(pos, impact),
-- State(drifting, driftLevel, false), Fell. Logic never touches Fx/UI/sound.

local Config = require(script.Parent.KartConfig)

local KartController = {}
KartController.__index = KartController
require(script.Parent.KartControllerDrift).Install(KartController) -- auto-drift methods

local function approach(x: number, target: number, step: number): number
	if x < target then
		return math.min(x + step, target)
	end
	return math.max(x - step, target)
end

local function expLerp(a: number, b: number, rate: number, dt: number): number
	return a + (b - a) * (1 - math.exp(-rate * dt))
end

local function yawOf(look: Vector3): number
	return math.atan2(-look.X, -look.Z)
end

function KartController.new(model: Model, emit: (string, ...any) -> ())
	local chassis = model:WaitForChild("Chassis") :: BasePart
	local self = setmetatable({}, KartController)
	self.Model, self.Chassis = model, chassis
	self.Align = chassis:WaitForChild("KartAlign") :: AlignOrientation
	self.Lift = KartController._lift(chassis)
	self.Emit = emit
	self.P = Config.Profile(model:GetAttribute("Car"))
	self.Throttle, self.Steer, self.SteerSmooth = 0, 0, 0
	self.Heading = yawOf(chassis.CFrame.LookVector)
	self.Normal = Vector3.yAxis
	self.Grounded, self.AirTime, self.AirPeakDown = false, 0, 0
	self.BodyYawOffset, self.SlipYaw = 0, 0
	self.Drifting, self.DriftDir, self.DriftTime, self.DriftLevel = false, 0, 0, 0
	self.EntryDir, self.EntryTime, self.ExitTime, self.OppTime, self.DriftCooldown = 0, 0, 0, 0, 0
	self.BoostTime = 0 -- always 0 in v3 (kept for old readers)
	self.StunTime, self.HitCooldown, self.StuckTime = 0, 0, 0
	self.SpinTime, self.SpinDuration = 0, 0
	self.ExpectedVel = nil
	self.ForwardSpeed, self.YawRate = 0, 0
	self.LastGroundCF = chassis.CFrame
	self.GroundSaveTimer = 0
	self.Enabled, self.Frozen = true, false
	self.LastState = { false, 0 }

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model.Parent or model }
	params.CollisionGroup = "Kart"
	params.RespectCanCollide = true
	self.Params = params
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { model.Parent or model }
	self.Overlap = overlap

	self:_applyScale()
	self.ScaleConn = model:GetAttributeChangedSignal("Scale"):Connect(function()
		self:_applyScale()
	end)
	return self
end

-- Car size / leader growth (attribute Scale): rays and springs follow.
function KartController:_applyScale()
	local s = self.Model:GetAttribute("Scale") or 1
	self.Scale = s
	local ins = Config.CornerInset * s
	self.Corners = {
		Vector3.new(ins.X, 0, -ins.Z),
		Vector3.new(-ins.X, 0, -ins.Z),
		Vector3.new(ins.X, 0, ins.Z),
		Vector3.new(-ins.X, 0, ins.Z),
	}
	self.HalfHeight = Config.ChassisSize.Y * 0.5 * s
	local hover = self.P.Hover and self.P.PerkData.HoverRestMul or 1
	self.SuspRest = Config.SuspRest * s * hover
end

-- v5 (04.11, «машину трясёт»): while grounded, gravity is cancelled by a VectorForce that the ENGINE applies on
-- every physics substep, and the suspension (which includes gravity) is integrated by us once per frame.
-- Before, the spring was a once-per-frame velocity kick while the engine pulled gravity continuously → a
-- frame-rate sawtooth on the chassis height (≈0.03 studs at 60 FPS, 0.1 at 30, 0.4+ at 12) = constant shake.
-- Created by whoever simulates the chassis (owning client for a player, server for bots): a client-made
-- instance stays local and still drives the local simulation.
function KartController._lift(chassis: BasePart): VectorForce
	local f = chassis:FindFirstChild("KartLift")
	if f and f:IsA("VectorForce") then
		return f
	end
	local att = chassis:FindFirstChild("Center") or Instance.new("Attachment")
	att.Name = "Center"
	att.Parent = chassis
	f = Instance.new("VectorForce")
	f.Name = "KartLift"
	f.Attachment0 = att :: Attachment
	f.RelativeTo = Enum.ActuatorRelativeTo.World
	f.ApplyAtCenterOfMass = true
	f.Force = Vector3.zero
	f.Parent = chassis
	return f
end

-- Public API ---------------------------------------------------------------

-- `_drift` ignored (no drift since v2); kept so old callers still work.
function KartController:SetInput(throttle: number, steer: number, _drift: boolean?)
	self.Throttle = math.clamp(throttle, -1, 1)
	self.Steer = math.clamp(steer, -1, 1)
end

-- v3: no boost of any kind (Daniil 03.11). Kept as a no-op so old callers (start boost, perks) don't break.
function KartController:Boost(_seconds: number, _kick: boolean?) end

-- Bowling flip etc. (coder-combat): loses speed, ignores input for `seconds`.
function KartController:SpinOut(seconds: number)
	self.SpinTime, self.SpinDuration = seconds, seconds
	self:_endDrift()
end

function KartController:ResetTo(cf: CFrame)
	local chassis = self.Chassis
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	chassis.CFrame = cf
	self.Heading = yawOf(cf.LookVector)
	self.ExpectedVel, self.StuckTime, self.YawRate = nil, 0, 0
	self.Normal = Vector3.yAxis
	self.BodyYawOffset = 0
	self:_endDrift()
end

function KartController:Destroy()
	self.Enabled = false
	if self.Lift then
		self.Lift.Force = Vector3.zero
	end
	if self.ScaleConn then
		self.ScaleConn:Disconnect()
	end
end

-- Step (physics rate) -------------------------------------------------------

function KartController:Step(dt: number)
	local chassis = self.Chassis
	if not self.Enabled or not chassis.Parent then
		if self.Lift then
			self.Lift.Force = Vector3.zero
		end
		return
	end
	dt = math.min(dt, 1 / 20)
	local P = self.P
	self.HitCooldown = math.max(self.HitCooldown - dt, 0)
	self.StunTime = math.max(self.StunTime - dt, 0)
	self.SpinTime = math.max(self.SpinTime - dt, 0)
	-- FrostCannon (coder-combat): model attribute FrozenUntil = server time; until then no input, quick stop
	local until_ = self.Model:GetAttribute("FrozenUntil")
	self.Iced = type(until_) == "number" and workspace:GetServerTimeNow() < until_
	if self.Iced and self.Drifting then
		self:_endDrift()
	end

	local cf = chassis.CFrame
	self:_detectImpact(chassis.AssemblyLinearVelocity, cf)
	local v = chassis.AssemblyLinearVelocity

	local hits, normalSum, compSum, nearGround = self:_castSuspension(cf)
	local wasGrounded = self.Grounded
	local grounded = hits > 0
	self.Grounded = grounded
	local normalRate = P.Hover and P.PerkData.HoverNormalRate or 20
	if grounded then
		self.Normal = self.Normal:Lerp((normalSum / hits).Unit, math.min(1, dt * normalRate))
	else
		self.Normal = self.Normal:Lerp(Vector3.yAxis, math.min(1, dt * 2.5))
	end
	local n = self.Normal.Unit
	if grounded and not wasGrounded and self.AirTime > Config.LandMinAirTime then
		self.Emit("Land", self.AirPeakDown)
	end
	if grounded then
		self.AirTime, self.AirPeakDown = 0, 0
	else
		self.AirTime += dt
		self.AirPeakDown = math.max(self.AirPeakDown, -v.Y)
	end

	local vF0 = v:Dot(CFrame.Angles(0, self.Heading, 0).LookVector)
	self:_updateDrift(dt, grounded, vF0)
	self:_updateSteer(dt, grounded, v)
	local fwdFlat = CFrame.Angles(0, self.Heading, 0).LookVector
	local fwd = (fwdFlat - n * fwdFlat:Dot(n)).Unit
	local right = fwd:Cross(n)
	local vF, vR, vN = v:Dot(fwd), v:Dot(right), v:Dot(n)

	local newV
	if grounded then
		-- full grip: sideways speed dies fast → no slides; a hit/push lowers grip briefly so the shove is felt
		local grip = self.Drifting and Config.GripDrift or P.GripNormal
		if self.StunTime > 0 or self.SpinTime > 0 then
			grip *= Config.HitGripMul
		end
		local planar2 = vF * vF + vR * vR
		vR *= math.exp(-grip * dt)
		if self.Drifting and vF > 0 then
			-- the slide doesn't brake: lateral slip is turned forward (no speed gain either — capped at max)
			vF = math.min(math.sqrt(math.max(planar2 - vR * vR, 0)), math.max(vF, P.MaxSpeed))
		end
		vF = self:_longitudinal(dt, vF)
		self.SlipYaw = math.atan2(-vR, math.max(vF, 1))
		local damping = P.Hover and P.PerkData.HoverDamping or Config.SuspDamping
		-- v5: gravity is ours while grounded (KartLift cancels the engine's). Backward-Euler spring: the
		-- compression shrinks by vN·dt/rest as we move, so it stays smooth and stable at any frame rate.
		local g = Vector3.new(0, -workspace.Gravity, 0)
		local kk = Config.SuspStiffness / self.SuspRest * (hits / 4)
		local accel = Config.SuspStiffness * (compSum / 4) - Config.GroundStick + g:Dot(n)
		vN = (vN + accel * dt) / (1 + damping * dt + kk * dt * dt)
		newV = fwd * vF + right * vR + n * vN
		newV += (g - n * g:Dot(n)) * ((1 - Config.SlopeGravityCancel) * dt) -- no rolling back on ramps
	else
		newV = v + fwdFlat * (self:_throttle() * Config.AirControlAccel * dt) - Vector3.yAxis * (Config.AirGravityExtra * dt)
		-- ramp crests: no flying off. Small upward speed (a crest, a seam) is eaten and the car is pulled back to
		-- the ground under it. Big launches (combat knock, > CrestMaxUp) are left alone.
		if newV.Y > 0 and newV.Y < Config.CrestMaxUp then
			newV = Vector3.new(newV.X, newV.Y * math.exp(-Config.CrestUpDamp * dt), newV.Z)
		end
		if nearGround and newV.Y < Config.CrestMaxUp then
			newV -= Vector3.yAxis * (Config.GroundSnapAccel * dt)
		end
	end

	self.ForwardSpeed = newV:Dot(fwd)
	self.Lift.Force = grounded and Vector3.new(0, chassis.AssemblyMass * workspace.Gravity, 0) or Vector3.zero
	chassis.AssemblyLinearVelocity = newV
	self.ExpectedVel = newV

	local spin = 0
	if self.SpinTime > 0 then
		spin = (1 - self.SpinTime / self.SpinDuration) * math.pi * 4
	end
	self.BodyYawOffset = expLerp(self.BodyYawOffset, self:_bodyYawTarget(), 10, dt)
	local look = CFrame.Angles(0, self.Heading + self.BodyYawOffset + spin, 0).LookVector
	self.Align.CFrame = CFrame.lookAt(Vector3.zero, look - n * look:Dot(n), n)
	self.Align.Responsiveness = grounded and Config.AlignRespGround or Config.AlignRespAir
	self:_antiSoftlock(dt, cf, grounded)
	local last = self.LastState
	if last[1] ~= self.Drifting or last[2] ~= self.DriftLevel then
		last[1], last[2] = self.Drifting, self.DriftLevel
		self.Emit("State", self.Drifting, self.DriftLevel, false)
	end
end

-- Internals ----------------------------------------------------------------

-- 4 suspension rays; the first one is also cast longer (GroundSnapDist) to know the ground is right below.
function KartController:_castSuspension(cf: CFrame): (number, Vector3, number, boolean)
	local up = cf.UpVector
	local rest = self.SuspRest
	local reach = self.HalfHeight + rest
	local hits, normalSum, compSum = 0, Vector3.zero, 0
	for _, off in self.Corners do
		local r = workspace:Raycast(cf:PointToWorldSpace(off), -up * reach, self.Params)
		if r and r.Normal.Y > 0.45 then -- steeper than ~63° is a wall, not ground
			hits += 1
			normalSum += r.Normal
			compSum += 1 - (r.Distance - self.HalfHeight) / rest
		end
	end
	local near = false
	if hits == 0 then
		local r = workspace:Raycast(cf.Position, Vector3.new(0, -(reach + Config.GroundSnapDist * self.Scale), 0), self.Params)
		near = r ~= nil and r.Normal.Y > 0.45
	end
	return hits, normalSum, compSum, near
end

function KartController:_throttle(): number
	if self.SpinTime > 0 or self.Frozen or self.Iced then
		return 0
	end
	return self.Throttle
end

function KartController:_longitudinal(dt: number, vF: number): number
	local P = self.P
	local maxS = P.MaxSpeed
	local throttle = self:_throttle()
	if self.SpinTime > 0 then
		return approach(vF, 0, P.Brake * 0.5 * dt)
	end
	if self.Iced then
		return approach(vF, 0, P.Brake * Config.IcedBrakeMul * dt)
	end
	if vF > maxS then
		return approach(vF, maxS, Config.OverSpeedDrag * dt) -- after a shove / slope
	end
	if throttle > 0.05 then
		if vF < 0 then
			return approach(vF, 0, P.Brake * dt)
		end
		local x = vF / maxS
		return math.min(vF + P.Accel * (1 - Config.AccelFalloff * x * x) * throttle * dt, maxS)
	elseif throttle < -0.05 then
		if vF > 0.5 then
			return approach(vF, 0, P.Brake * -throttle * dt)
		end
		return approach(vF, -Config.ReverseSpeed, P.Accel * 0.7 * dt)
	end
	return approach(vF, 0, P.Coast * dt)
end

-- Steering: yaw rate follows the (lightly smoothed) wheel at once — no yaw inertia, no slip. v4 (Daniil 04.11):
-- no turning on the spot — the rate grows from 0 at standstill to full at TurnFullAtSpeed (TurnInPlace = 0). Reversing steers like a real car (nose swings the other way).
function KartController:_updateSteer(dt: number, grounded: boolean, v: Vector3)
	local P = self.P
	local steerIn = (self.SpinTime > 0 or self.Iced) and 0 or self.Steer
	self.SteerSmooth = expLerp(self.SteerSmooth, steerIn, P.SteerResponse, dt)
	local s = self.SteerSmooth
	local fwdFlat = CFrame.Angles(0, self.Heading, 0).LookVector
	local vF = v:Dot(fwdFlat)
	local speedAbs = math.abs(vF)
	local lowF = Config.TurnInPlace + (1 - Config.TurnInPlace) * math.clamp(speedAbs / Config.TurnFullAtSpeed, 0, 1)
	local highF = 1 + (P.TurnAtMaxSpeed - 1) * math.clamp(speedAbs / P.MaxSpeed, 0, 1)
	local reversing = vF < -1 or (speedAbs <= 1 and self:_throttle() < -0.05)
	local yawRate
	if self.Drifting then
		local into = s * self.DriftDir
		yawRate = -self.DriftDir * P.TurnRate * (Config.DriftTurnBase + Config.DriftTurnRange * into) * highF * P.DriftTurnMul
	else
		yawRate = -s * P.TurnRate * lowF * highF * (reversing and -1 or 1)
	end
	if not grounded then
		yawRate *= Config.AirTurnMul
	end
	if self.Frozen or self.Iced then
		yawRate = 0
	end
	-- Mass = weight, not lag: a scooter is in the turn in ~0.03 s, a truck in ~0.07 s
	self.YawRate = expLerp(self.YawRate, math.rad(yawRate), P.YawResponse, dt)
	self.Heading += self.YawRate * dt
end

-- Collisions: the engine resolves contact (chassis elasticity 0 → no bounce). Here we only (1) remove the
-- velocity still pointing into the wall, (2) kill the yaw spin the hit put into the body — the heading is ours
-- and never changes from a hit, so after a hit the car drives straight on. Kart-kart: a light push by mass.
function KartController:_detectImpact(v: Vector3, cf: CFrame)
	local expected = self.ExpectedVel
	if not expected then
		return
	end
	local dv = v - expected
	if dv.Y > Config.KnockUpMin then
		return -- a combat knock (launch) set this velocity on purpose: not a collision
	end
	local n = self.Normal
	dv -= n * dv:Dot(n) -- ignore ground/landing pushes
	dv = Vector3.new(dv.X, 0, dv.Z)
	local mag = dv.Magnitude
	if mag < Config.ImpactMin then
		return
	end
	local normal = dv.Unit -- points away from what we hit
	local chassis = self.Chassis
	chassis.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
	local other = self:_otherKartNear(cf)
	local out = v
	local into = v:Dot(normal)
	if into < 0 then
		out -= normal * into -- nothing keeps pushing into the wall / the other kart
	end
	if other then
		local om = other.Parent
		local otherMass = (om and om:GetAttribute("Mass") or 3) * (om and om:GetAttribute("Scale") or 1)
		local ratio = math.clamp((otherMass / (self.P.Mass * self.Scale)) ^ Config.BumpMassExp, 0.4, Config.BumpMassMax)
		out += normal * (mag * Config.BumpPushExtra * ratio)
		local flat = Vector3.new(out.X, 0, out.Z)
		if flat.Magnitude > Config.BumpMaxSpeed then
			out = flat.Unit * Config.BumpMaxSpeed + Vector3.new(0, out.Y, 0)
		end
		self.StunTime = Config.BumpStunTime
	end
	chassis.AssemblyLinearVelocity = out
	if not other then
		self:_endDrift() -- a wall ends the slide; the car goes on straight along its heading
	end
	if self.HitCooldown > 0 then
		return
	end
	self.HitCooldown = 0.25
	local pos = cf.Position - normal * (chassis.Size.X * 0.5)
	if other then
		self.Emit("Bump", pos, mag)
	else
		self.Emit("WallHit", pos, normal, mag)
	end
end

function KartController:_otherKartNear(cf: CFrame): BasePart?
	local parts = workspace:GetPartBoundsInBox(cf, self.Chassis.Size + Vector3.new(3, 2, 3) * self.Scale, self.Overlap)
	for _, p in parts do
		if p.Name == "Chassis" and p ~= self.Chassis then
			return p
		end
	end
	return nil
end

function KartController:_antiSoftlock(dt: number, cf: CFrame, grounded: boolean)
	if grounded then
		self.GroundSaveTimer += dt
		if self.GroundSaveTimer > 0.3 and cf.UpVector.Y > 0.8 then
			self.GroundSaveTimer = 0
			self.LastGroundCF = CFrame.new(cf.Position) * CFrame.Angles(0, self.Heading, 0)
		end
	end
	if cf.Position.Y < Config.FallResetY then
		self.Emit("Fell")
		self:ResetTo(self.LastGroundCF + Vector3.new(0, 4, 0))
		return
	end
	local slow = self.Chassis.AssemblyLinearVelocity.Magnitude < 3
	if (not grounded and slow) or cf.UpVector.Y < 0.3 then
		self.StuckTime += dt
	else
		self.StuckTime = 0
	end
	if self.StuckTime > Config.StuckResetTime then
		self:ResetTo(self.LastGroundCF + Vector3.new(0, 3, 0))
	end
end

return KartController
