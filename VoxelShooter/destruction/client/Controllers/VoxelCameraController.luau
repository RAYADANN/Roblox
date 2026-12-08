local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local Remotes = require(Shared.Remotes.Remotes)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Juice = VoxelConfig.CameraJuice
local Shoulder = VoxelConfig.Controls.Shoulder

local VoxelCameraController = {
	Name = "VoxelCameraController",
}

function VoxelCameraController:Init()
	self._trauma = 0
	self._fov = 0
	self._fovTarget = 0
	self._fovUntil = 0
	self._seed = 0
	self._kick = Vector3.zero
	self._blend = 0
end

function VoxelCameraController:Start()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	self._baseFov = camera.FieldOfView

	self:_shoulder()
	self:_reportLock()

	-- THE SHOULDER RUNS BEFORE ROBLOX'S CAMERA. THE SHAKE RUNS AFTER.
	--
	-- both used to sit after it, and that gave the offset a one frame lag that only
	-- showed up as a fault when the root turned FAST. CameraOffset is applied in the
	-- root's object space, so the conversion is only correct against the root CFrame
	-- the camera will actually use -- and writing after the camera meant frame N's
	-- value was consumed on frame N+1, against a root that had moved.
	--
	-- a walking turn is gradual and hides it. TurnToTarget snapping the character at
	-- a punch is a whole rotation inside one frame, so the whole error lands at once
	-- and the camera lurches: the blink. shift lock hid it by leaving nothing to
	-- snap, since the character was already facing the camera.
	--
	-- the cost is that the offset is now built from LAST frame's camera axes. that is
	-- the right trade: the camera rotates smoothly and continuously, so being a frame
	-- behind it is a fraction of a degree of steady state error rather than a pop,
	-- where the root genuinely does teleport its facing.
	--
	-- they stay in this order for the original reason too -- the shake multiplies onto
	-- camera.CFrame, and building the offset from those axes afterwards would feed the
	-- wobble back into it.
	RunService:BindToRenderStep("VoxelCameraShoulder", Enum.RenderPriority.Camera.Value - 1, function(delta)
		self:_unshake()
		self:_shoulderStep(delta)
	end)

	RunService:BindToRenderStep("VoxelCameraJuice", Enum.RenderPriority.Camera.Value + 2, function(delta)
		self:_step(delta)
	end)
end

-- the over the shoulder offset, on while a pad is driving.
--
-- this steers Roblox's camera rather than replacing it. driving camera.CFrame every
-- frame would mean owning zoom, wall collision and smoothing as well, and all three
-- already work; CameraOffset moves the point the existing camera orbits and leaves
-- the rest alone.
--
-- it is deliberately NOT applied on a keyboard. Roblox's own shift lock already
-- carries a shoulder offset there, and adding ours on top would double it.
-- tell the server whether shift lock wants Roblox's camera pinned.
--
-- ASKED, not done. DevTouchCameraMode and DevComputerCameraMode are Player properties
-- the client is refused outright, so the client can only report and the server sets
-- them -- see CameraService.
--
-- TOUCH AND GAMEPAD ONLY. our shift lock does not run on keyboard at all; Roblox's own
-- does, and ShiftLockChanged never fires there. the device is checked anyway so that a
-- future keyboard path cannot start quietly overriding a PC player's camera setting.
--
-- reported on device change as well as on the toggle, because picking up a pad while
-- shift lock is already on has to apply it too.
function VoxelCameraController:_reportLock()
	local input = ControllerLoader:Get("VoxelInputController")
	if not input then
		return
	end

	local remote = Remotes.Event("VoxelCameraLock")

	local function report()
		local device = input:Device()
		local eligible = device == "Touch" or device == "Gamepad"
		local locked = eligible and input:IsShiftLocked() == true

		-- only on a CHANGE. the server does nothing expensive either way, but this
		-- fires from a device signal that can repeat and there is no reason to send
		-- the same answer twice.
		if locked ~= self._reported then
			self._reported = locked
			remote:FireServer(locked)
		end
	end

	input.ShiftLockChanged:Connect(report)
	input.DeviceChanged:Connect(report)
	report()
end

function VoxelCameraController:_shoulder()
	if not Shoulder.Enabled then
		return
	end

	-- polled on the render step rather than driven by the device and shift lock
	-- signals, because the value is not a constant: it depends on where the camera
	-- and the character are pointing, and both move continuously.
	self._input = ControllerLoader:Get("VoxelInputController")
end

-- a pad, or a touchscreen when the config asks for it. the question the offset
-- actually answers is "does this player aim down the camera with no cursor", and
-- touch answers yes exactly as a pad does -- it was only ever excluded because
-- touch had no controls wired at all.
function VoxelCameraController:_shouldered(): boolean
	if not self._input then
		return false
	end

	local eligible = self._input:IsGamepad()
		or (Shoulder.OnTouch and self._input:IsTouch())
	if not eligible then
		return false
	end

	return not Shoulder.ShiftLockOnly or self._input:IsShiftLocked()
end

-- CameraOffset is applied in the HumanoidRootPart's object space, NOT the camera's.
--
-- so a constant Vector3 does not mean "right of screen", it means "right of the
-- character" -- and it rides the character's facing. with shift lock on those are
-- the same thing, which is why writing it straight in worked there. off shift lock
-- the character turns to face where it is walking, so the shoulder would swing to
-- the left as the player turned, and flying pitches the root outright so it would
-- swing under their feet.
--
-- the fix is to build the offset in camera space and convert. that also makes the
-- flight case correct for free, which the constant never could have been.
function VoxelCameraController:_shoulderStep(delta: number)
	if not Shoulder.Enabled then
		return
	end

	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end

	local wanted = if self:_shouldered() then 1 else 0
	local rate = if Shoulder.Tween > 0 then math.clamp(delta / Shoulder.Tween, 0, 1) else 1
	self._blend += (wanted - self._blend) * rate

	if self._blend < 0.001 then
		self._blend = 0
		if humanoid.CameraOffset ~= Vector3.zero then
			humanoid.CameraOffset = Vector3.zero
		end
		return
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local frame = camera.CFrame
	local world = (
		frame.RightVector * Shoulder.Offset.X
		+ frame.UpVector * Shoulder.Offset.Y
		+ frame.LookVector * Shoulder.Offset.Z
	) * self._blend

	local target = root.CFrame:VectorToObjectSpace(world)

	-- CameraOffset is a replicated Humanoid property, so this is a write on the
	-- wire and not only a local one. standing still with the camera still is the
	-- common case and costs nothing; the epsilon is what buys that.
	if (humanoid.CameraOffset - target).Magnitude > 0.005 then
		humanoid.CameraOffset = target
	end
end

function VoxelCameraController:Kick(fov: number?, trauma: number?, hold: number?, shove: Vector3?)
	local now = os.clock()

	if fov and fov > 0 then
		self._fovTarget = math.max(self._fovTarget, fov)
		self._fovUntil = math.max(self._fovUntil, now + (hold or 0))
	end

	if trauma and trauma > 0 then
		self._trauma = math.min(1, self._trauma + trauma)
	end

	if shove then
		self._kick += shove
	end
end

-- a shake that is HELD rather than struck.
--
-- Kick adds, which is right for a punch or a landing: one blow, one jolt, and it
-- decays. something held down instead calls in every frame, and adding on every one
-- of those reaches the clamp of 1 within a second -- so a gentle hum would arrive as
-- the heaviest shake in the game.
--
-- this raises trauma to a floor and no further, so the level is whatever the caller
-- asks for however long they hold it, and stopping simply stops topping it up and
-- lets the existing decay carry it out.
function VoxelCameraController:Sustain(trauma: number?)
	if trauma and trauma > 0 then
		self._trauma = math.max(self._trauma, math.min(trauma, 1))
	end
end

function VoxelCameraController:Apply(spec)
	self:Kick(spec.Fov, spec.Trauma, spec.Hold, spec.Kick)
end

function VoxelCameraController:Dash()
	self:Apply(Juice.Dash)
end

function VoxelCameraController:Punch()
	self:Apply(Juice.Punch)
end

function VoxelCameraController:Carve(position: Vector3, radius: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local spec = Juice.Carve
	local distance = (camera.CFrame.Position - position).Magnitude
	if distance > spec.MaxDistance then
		return
	end

	local nearness = 1 - (distance / spec.MaxDistance)
	local size = math.min(radius / spec.ReferenceRadius, 1.5)

	self:Kick(nil, spec.Trauma * size * nearness * nearness, nil)
end

function VoxelCameraController:_step(delta: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	if os.clock() > self._fovUntil then
		self._fovTarget = 0
	end

	local rate = if self._fov < self._fovTarget then Juice.FovIn else Juice.FovOut
	self._fov += (self._fovTarget - self._fov) * math.clamp(rate * delta, 0, 1)
	camera.FieldOfView = (self._baseFov or camera.FieldOfView) + self._fov

	self._kick = self._kick:Lerp(Vector3.zero, math.clamp(Juice.KickDecay * delta, 0, 1))

	if self._trauma <= 0 and self._kick.Magnitude < 0.001 then
		return
	end

	self._trauma = math.max(0, self._trauma - Juice.ShakeDecay * delta)
	self._seed += delta * Juice.ShakeFrequency

	local shake = self._trauma * self._trauma
	local angle = shake * Juice.ShakeAngle
	local offset = shake * Juice.ShakeOffset

	local seed = self._seed
	local function wobble(stream: number): number
		local base = math.noise(seed, stream)
		local detail = math.noise(seed * 2.7, stream + 13) * Juice.ShakeDetail
		return (base + detail) * 2
	end

	-- kept, so _unshake can take exactly this back off before the camera module runs
	-- again. see the note there: without that, the rotation half of this is folded
	-- into the module's own state and never comes back out.
	local applied = CFrame.new(
		wobble(0) * offset + self._kick.X,
		wobble(17) * offset + self._kick.Y,
		wobble(31) * offset * 0.6 + self._kick.Z
	) * CFrame.Angles(wobble(47) * angle, wobble(61) * angle, wobble(79) * angle * 1.5)

	camera.CFrame = camera.CFrame * applied
	self._applied = applied
end

-- THE SHAKE IS TAKEN BACK OFF BEFORE ROBLOX'S CAMERA RUNS.
--
-- _step multiplies an offset onto camera.CFrame AFTER the camera module has placed
-- it. the module reads camera.CFrame.LookVector back when working out the next
-- frame's rotation, so every shaken frame was folded into its own state -- and the
-- camera never returned to where it started.
--
-- measured: sixty punches left the pitch 3.2 degrees off with all trauma long
-- decayed, wandering rather than recentring, because the noise is a random walk and
-- each step of it was made permanent. holding the punch long enough would keep
-- walking. it also nudged the view just enough to set the camera popper off against
-- nearby geometry, which is the zoom that was showing up with it.
--
-- removing it one priority AHEAD of the module means the module always reads a clean
-- camera, and the shake goes straight back on afterwards at +2 -- so nothing about
-- what the player sees changes, only what the module gets to remember.
function VoxelCameraController:_unshake()
	local applied = self._applied
	if not applied then
		return
	end
	self._applied = nil

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CFrame = camera.CFrame * applied:Inverse()
	end
end

return VoxelCameraController
