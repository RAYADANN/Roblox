local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local Logger = require(Shared.Util.Logger)
local Signal = require(Shared.Util.Signal)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local Lobby = GameCache.Lobby

local FLOOR = "LobbyFloor"
local INSIDE = "LobbyInside"
local OUTSIDE = "LobbyOutside"

local LobbyService = {
	Name = "LobbyService",
	Changed = Signal.new(),
}

local inside: { [Player]: boolean } = {}

-- THE FLOOR IS SHUT IN Init, AND THAT IS THE WHOLE POINT OF IT BEING HERE.
--
-- the loader runs every Init synchronously and only then spawns the Starts, and a
-- spawned Start runs until IT yields -- so the first service in the folder holds the
-- thread for every service behind it. VoxelWorldService is first and its Start
-- voxelises the map; this one is last of twenty nine.
--
-- shutting the hole from Start therefore left the floor at whatever the place file
-- said until the first build let go of the thread, and the place file has LockHole
-- non collidable. a server is CREATED because somebody is joining it, so that player
-- arrived inside the window and dropped straight through a map with no collision
-- geometry built yet.
--
-- nothing below yields, so there is no window left to arrive in. everything that
-- needs another service, a signal or a loop stays in Start where it belongs.
function LobbyService:Init()
	self._log = Logger.new("Lobby")

	local root = Workspace:FindFirstChild("Lobby")
	local functional = root and root:FindFirstChild("Functional")
	if not functional then
		warn("[Lobby] no Workspace.Lobby.Functional, the lobby gate is off")
		return
	end

	self._box = functional:FindFirstChild(Lobby.Box)
	self._hole = functional:FindFirstChild(Lobby.Hole)

	if not self._box then
		warn(`[Lobby] no Functional.{Lobby.Box}, powers cannot be gated`)
	end
	if not self._hole then
		warn(`[Lobby] no Functional.{Lobby.Hole}, the drop cannot be gated`)
	end

	self._ready = true
	self:_groups()
	self:_close()
end

function LobbyService:Start()
	if not self._ready then
		return
	end

	local round = ServiceLoader:Get("VoxelRoundService")
	if round then
		round.RoundStarted:Connect(function()
			self:_open()
		end)
		round.RoundEnded:Connect(function()
			self:_close()
		end)
	else
		warn("[Lobby] no round service, the hole will stay shut")
	end

	Players.PlayerRemoving:Connect(function(player)
		inside[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Lobby.CheckInterval)
			self:_poll()
		end
	end)
end

-- three groups, and the asymmetry between them IS the one-way rule.
--
-- the floor is always solid to anyone OUTSIDE the box -- which is anyone below it --
-- so a player who has dropped through cannot fly back up. it opens only for players
-- already inside, and only while a round is running.
function LobbyService:_groups()
	for _, name in { FLOOR, INSIDE, OUTSIDE } do
		pcall(function()
			PhysicsService:RegisterCollisionGroup(name)
		end)
	end

	-- from underneath, always solid. this is the whole one-way mechanism, and it is
	-- a property of the matrix rather than a check that runs somewhere
	PhysicsService:CollisionGroupSetCollidable(FLOOR, OUTSIDE, true)

	-- players never collide with each other through this, and neither side should
	-- block the other
	PhysicsService:CollisionGroupSetCollidable(INSIDE, OUTSIDE, false)
	PhysicsService:CollisionGroupSetCollidable(INSIDE, INSIDE, false)
	PhysicsService:CollisionGroupSetCollidable(OUTSIDE, OUTSIDE, false)

	if self._hole then
		self._hole.CollisionGroup = FLOOR
		-- collision is decided by the MATRIX, never by CanCollide. turning CanCollide
		-- off would open it for everyone at once and lose the one-way rule
		self._hole.CanCollide = true
		self._hole.Anchored = true
	end
end

function LobbyService:_open()
	self._shut = false
	self._opensAt = nil
	PhysicsService:CollisionGroupSetCollidable(FLOOR, INSIDE, false)
	PhysicsService:CollisionGroupSetCollidable(FLOOR, "Default", false)
	if self._hole then
		self._hole.Transparency = 1
	end
	self._log:Info("hole open, the site is live")
end

-- how long until the hole opens, or nil when that is not knowable.
--
-- the intermission is a fixed length, so it can be counted down -- but the hole does
-- not open on the clock, it opens when the map has finished VOXELISING, and on a big
-- map that runs past the intermission. so this reports the estimate while it lasts and
-- nil afterwards, and the sign says "loading" rather than sitting on zero.
--
-- nil also when the hole is already open, which is what tells the client to hide it.
function LobbyService:HoleOpensIn(): number?
	if not self._shut or not self._opensAt then
		return nil
	end

	local left = self._opensAt - os.clock()
	return if left > 0 then left else nil
end

function LobbyService:IsShut(): boolean
	return self._shut == true
end

-- told, not worked out. `at` is an os.clock() stamp, or nil for "not knowable yet".
--
-- the round loop calls this twice per transition: once when it shuts the hole, with
-- the planned intermission deadline, and again once the rebuild is done with the exact
-- remainder. the second call is what makes the last seconds truthful when a heavy map
-- eats into the budget.
function LobbyService:SetOpensAt(at: number?)
	self._opensAt = at
end

function LobbyService:_close()
	self._shut = true

	-- NOTHING IS ESTIMATED HERE. the deadline is set by whoever actually controls it.
	--
	-- this service does not decide when the hole opens -- the round loop does, and it
	-- is the only thing that can know: the shut window is the lift plus the rebuild
	-- plus the settle plus whatever is left of the intermission, and it is the round
	-- loop that spends all four. guessing at it from out here produced a countdown
	-- that was simply wrong, most visibly at server start where there is no
	-- intermission at all and the hole opens the moment the map stands up.
	--
	-- cleared rather than estimated, so an unset deadline shows "loading" with no
	-- number -- which is the honest answer whenever the time genuinely is not known.
	self._opensAt = nil
	PhysicsService:CollisionGroupSetCollidable(FLOOR, INSIDE, true)
	PhysicsService:CollisionGroupSetCollidable(FLOOR, "Default", true)
	if self._hole then
		self._hole.Transparency = Lobby.HoleClosedTransparency
	end
	self._log:Info("hole shut for the intermission")
end

-- a point against the box's own axes, not a spatial query.
--
-- the box is one known part, so PointToObjectSpace and three comparisons is exact,
-- allocation free, and works for a rotated box -- where GetPartBoundsInBox would be
-- a broadphase call returning things we would then have to filter anyway.
function LobbyService:IsInLobby(player: Player): boolean
	local box = self._box
	if not box then
		return false
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end

	local local_ = box.CFrame:PointToObjectSpace(root.Position)
	local half = box.Size * 0.5
	return math.abs(local_.X) <= half.X
		and math.abs(local_.Y) <= half.Y
		and math.abs(local_.Z) <= half.Z
end

-- whether an ability should be refused for this player right now
function LobbyService:Blocked(player: Player): boolean
	return inside[player] == true
end

function LobbyService:_poll()
	for _, player in Players:GetPlayers() do
		-- NO CHARACTER, NO ANSWER. IsInLobby says false for a player who has not spawned
		-- yet (or is between respawns), and reporting that as "left the lobby" handed
		-- out the tutorial's jump-down beat before the player had even appeared -- on a
		-- slow server start the poll gets there first. the side is only decided once
		-- there is a body to decide it for.
		local character = player.Character
		if not (character and character:FindFirstChild("HumanoidRootPart")) then
			continue
		end
		local now = self:IsInLobby(player)
		if now ~= inside[player] then
			inside[player] = now
			self:_side(player, now)
			self.Changed:Fire(player, now)
		end
	end
end

-- the character's parts move between groups so the floor knows which side they are
-- on. written only when the side actually changes, because it touches every part of
-- the rig and a player standing still would otherwise rewrite all of them four times
-- a second.
function LobbyService:_side(player: Player, isInside: boolean)
	local character = player.Character
	if not character then
		return
	end

	local group = if isInside then INSIDE else OUTSIDE
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
		end
	end
end

return LobbyService
