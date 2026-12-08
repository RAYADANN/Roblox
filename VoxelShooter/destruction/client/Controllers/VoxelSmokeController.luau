local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)

local Smoke = VoxelConfig.SmokeVfx
local Vfx = VoxelConfig.Vfx

local VoxelSmokeController = {
	Name = "VoxelSmokeController",
}

function VoxelSmokeController:Init()
	self._hosts = {}
	self._extra = {}
	self._rotation = 0
	self._spawned = 0
end

function VoxelSmokeController:Start()
	local folder = ReplicatedStorage:WaitForChild(VoxelConfig.FxFolder, 20)
	self._folder = folder

	-- found at any depth, like every other template. it used to be looked up as a
	-- DIRECT child, so filing it into a category folder broke it -- and because the
	-- failure returned early from Start, it took every other effect down with it
	-- rather than just the dust it was looking for.
	local template = folder and self:_template(Smoke.Template)

	local holder = Instance.new("Folder")
	holder.Name = "VoxelSmoke"
	holder.Parent = Workspace
	self._holder = holder

	if not template then
		warn(`[VoxelSmoke] no {VoxelConfig.FxFolder}/{Smoke.Template} found, dust disabled`)
	end

	-- carrying on without the dust rather than returning.
	--
	-- this used to bail out of Start entirely, which left _folder and _holder unset
	-- and made every OTHER effect in the game silently do nothing. one missing
	-- template should cost exactly that template.
	for index = 1, if template then Smoke.Pool else 0 do
		local host = template:Clone()
		host.Name = `Smoke{index}`
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.CastShadow = false
		host.Transparency = 1
		host.Parent = holder

		local emitters = {}
		for _, emitter in host:GetDescendants() do
			if emitter:IsA("ParticleEmitter") then
				emitter.Enabled = false
				table.insert(emitters, {
					Emitter = emitter,
					Count = emitter:GetAttribute("EmitCount") or 8,
					Base = emitter.Color.Keypoints[1].Value,
				})
			end
		end

		table.insert(self._hosts, { Part = host, Emitters = emitters })
	end

	Remotes.Unreliable("VoxelCarveFx").OnClientEvent:Connect(function(position, radius, color, _material, _heading, _bias, _sound, _quiet, _cells, vfx)
		self:Puff(position, radius, color)

		-- a named template on top of the puff, for events that want their own cover
		-- rather than the generic dust. Play pools by name on first use, so an event
		-- that never fires costs nothing.
		if vfx then
			self:Play(vfx, position)
		end
	end)

	self._request = Remotes.Event("VoxelVfxRequest")

	-- somebody else's effect. it arrives already framed and scaled, so there is
	-- nothing to work out -- the sender did that once rather than every viewer
	-- doing it again and possibly differently.
	Remotes.Unreliable("VoxelVfx").OnClientEvent:Connect(function(name: string, frame: CFrame, scale: number)
		local camera = Workspace.CurrentCamera
		if camera and (camera.CFrame.Position - frame.Position).Magnitude > Vfx.MaxDistance then
			return
		end
		self:Play(name, frame, scale)
	end)

	RunService.RenderStepped:Connect(function()
		self._spawned = 0
	end)
end

-- play it here AND have everyone else shown it.
--
-- the local half fires immediately rather than waiting for the server to echo it
-- back, so the player who acted never sees their own effect lag their input. the
-- server is told to show it to everybody except them, which is why Broadcast takes
-- an `except` at all.
--
-- pass local = true for anything nobody else should see.
function VoxelSmokeController:Emit(name: string, where: (Vector3 | CFrame)?, scale: number?, localOnly: boolean?)
	if not name or name == "" then
		return
	end

	local frame = if typeof(where) == "CFrame" then where else CFrame.new(where or Vector3.zero)
	self:Play(name, frame, scale)

	if not localOnly and Vfx.Replicate and self._request then
		self._request:FireServer(name, frame, scale or 1)
	end
end

-- the size an effect thrown by this character should be, so callers do not each
-- reinvent it. the root's height against its authored height is the same factor
-- the avatar was scaled by, and it needs no service to ask
function VoxelSmokeController:CharacterScale(character: Model?): number
	if not Vfx.ScaleWithCharacter or not character then
		return 1
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	local original = root and root:FindFirstChild("OriginalSize")
	if not root or not original or original.Value.Y <= 0 then
		return 1
	end

	return root.Size.Y / original.Value.Y
end

-- the effect template of this name, matched on NAME AND CLASS together.
--
-- FindFirstChild(name, true) matches on name alone, and an effect shares its name
-- with its sound ON PURPOSE -- LandVfx and LandSound are both "HeroLand" so one
-- string names the whole beat. with the sounds living under the same folder, that
-- search reached VFX.Sounds.HeroLand first, returned a Sound, and the type check
-- after it turned a wrong answer into no answer instead of into "keep looking".
--
-- every ability effect was dead this way, not just the one that got noticed. the
-- dust kept working only because it never went through here.
--
-- filtering during the walk rather than after it is the fix, and it cannot come
-- back: a Sound is not a BasePart, so a sound can never satisfy this no matter
-- where it sits or what it is called.
function VoxelSmokeController:_template(name: string): BasePart?
	for _, item in self._folder:GetDescendants() do
		if item.Name == name and item:IsA("BasePart") then
			return item
		end
	end
	return nil
end

-- the frame an effect is spawned with.
--
-- the part's front face is aimed down the direction, and world up decides the roll
-- so a template authored once reads the same from anywhere. near vertical the two
-- are parallel and lookAt collapses -- the roll then flips between frames, which on
-- a punch aimed at the floor is every frame. the fallback axis is stable there, and
-- a roll about the view axis is invisible anyway.
function VoxelSmokeController:Frame(position: Vector3, direction: Vector3?): CFrame
	if not direction or direction.Magnitude < 0.001 then
		return CFrame.new(position)
	end

	local aim = direction.Unit
	local up = Vfx.Up
	if math.abs(aim:Dot(up)) > Vfx.VerticalDot then
		up = Vfx.FallbackUp
	end

	return CFrame.lookAt(position, position + aim, up)
end

-- scale is applied to the HOST, so attachment offsets inside it scale with it.
--
-- that is the whole reason placement is authored as an attachment offset rather
-- than as a position: an offset onto the hand at 1x is still on the hand at 2x
-- without anything being retuned, because it rides the part it belongs to.
function VoxelSmokeController:Play(name: string, where: (Vector3 | CFrame)?, scale: number?)
	if not name or not self._folder then
		return
	end

	local frame = if typeof(where) == "CFrame" then where else CFrame.new(where or Vector3.zero)

	local pool = self._extra[name]
	if not pool then
		-- found at any depth, so the category folders are an authoring convenience
		-- rather than a path anything has to know
		local template = self:_template(name)
		if not template then
			if Vfx.Debug then
				warn(`[Vfx] "{name}" -- no Part by that name under {self._folder:GetFullName()}`)
			end
			return
		end

		pool = { Hosts = {}, Rotation = 0 }
		for index = 1, Smoke.ExtraPool do
			local host = template:Clone()
			host.Name = `{name}{index}`
			host.Anchored = true
			host.CanCollide = false
			host.CanQuery = false
			host.CanTouch = false
			host.CastShadow = false
			host.Transparency = 1
			host.Parent = self._holder

			local emitters = {}
			for _, emitter in host:GetDescendants() do
				if emitter:IsA("ParticleEmitter") then
					emitter.Enabled = false
					table.insert(emitters, { Emitter = emitter, Count = emitter:GetAttribute("EmitCount") or 8 })
				end
			end

			-- the authored pose is kept so scaling is always measured against the
			-- template rather than against whatever the last use left behind.
			-- compounding a scale onto an already scaled host is the kind of drift
			-- that only shows up after a few hundred effects
			local offsets = {}
			for _, point in host:GetDescendants() do
				if point:IsA("Attachment") then
					offsets[point] = point.Position
				end
			end

			-- taken from the TEMPLATE, before the host is ever aimed. once a host has
			-- been used its CFrame is the last aim frame, so reading the rotation off
			-- the clone later would compound the previous shot's direction into the
			-- next one.
			table.insert(pool.Hosts, {
				Part = host,
				Emitters = emitters,
				Size = host.Size,
				Offsets = offsets,
				Rotation = template.CFrame.Rotation,
			})
		end

		self._extra[name] = pool
	end

	if #pool.Hosts == 0 then
		if Vfx.Debug then
			warn(`[Vfx] "{name}" pool is EMPTY -- ExtraPool is {Smoke.ExtraPool}`)
		end
		return
	end

	pool.Rotation = (pool.Rotation % #pool.Hosts) + 1
	local host = pool.Hosts[pool.Rotation]

	-- the aim, then the template's own rotation on top of it. see
	-- Vfx.UseTemplateRotation: composed so the authored angle reads as an offset from
	-- forward rather than as an absolute pose that the aim would have to fight.
	host.Part.CFrame = if Vfx.UseTemplateRotation and host.Rotation
		then frame * host.Rotation
		else frame

	local factor = if Vfx.ScaleWithCharacter then scale or 1 else 1
	if factor ~= host.Scale then
		host.Scale = factor
		host.Part.Size = host.Size * factor
		for point, base in host.Offsets do
			point.Position = base * factor
		end
	end

	for _, entry in host.Emitters do
		entry.Emitter:Emit(entry.Count)
	end

	if Vfx.Debug then
		local due, skipped = self:_debugDue(name)
		if due then
			local total = 0
			for _, entry in host.Emitters do
				total += entry.Count
			end
			print(
				`[Vfx] "{name}" pool={#pool.Hosts} emitters={#host.Emitters} particles={total}`
					.. ` scale={string.format("%.2f", factor)} at {string.format("%.0f,%.0f,%.0f", frame.X, frame.Y, frame.Z)}`
					.. ` host={host.Part:GetFullName()}`
					.. (skipped > 0 and ` (+{skipped} more since the last line)` or "")
			)
		end
	end
end

-- one debug line per effect NAME per interval, carrying the count it stands in for.
--
-- per name rather than globally, so a chatty effect cannot hide a quiet one -- which
-- is the failure that matters, since the reason to turn Debug on is usually the
-- effect that is NOT appearing.
function VoxelSmokeController:_debugDue(name: string): (boolean, number)
	local interval = Vfx.DebugInterval or 0
	if interval <= 0 then
		return true, 0
	end

	self._debugAt = self._debugAt or {}
	self._debugSkipped = self._debugSkipped or {}

	local now = os.clock()
	local last = self._debugAt[name]
	if last and now - last < interval then
		self._debugSkipped[name] = (self._debugSkipped[name] or 0) + 1
		return false, 0
	end

	self._debugAt[name] = now
	local skipped = self._debugSkipped[name] or 0
	self._debugSkipped[name] = 0
	return true, skipped
end

function VoxelSmokeController:Puff(position: Vector3, radius: number, color: Color3?)
	if #self._hosts == 0 then
		return
	end
	if self._spawned >= Smoke.PerFrame then
		return
	end

	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - position).Magnitude > Smoke.MaxDistance then
		return
	end

	self._spawned += 1
	self._rotation = (self._rotation % #self._hosts) + 1

	local host = self._hosts[self._rotation]
	host.Part.Position = position

	for _, entry in host.Emitters do
		if typeof(color) == "Color3" then
			entry.Emitter.Color = ColorSequence.new(entry.Base:Lerp(color, Smoke.Tint))
		end
		entry.Emitter:Emit(entry.Count)
	end
end

return VoxelSmokeController
