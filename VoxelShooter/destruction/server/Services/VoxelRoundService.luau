local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local Logger = require(Shared.Util.Logger)
local Remotes = require(Shared.Remotes.Remotes)
local Signal = require(Shared.Util.Signal)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local Round = GameCache.Round

local BUILD_TIMEOUT = 30

local VoxelRoundService = {
	Name = "VoxelRoundService",
}

function VoxelRoundService:Init()
	self._log = Logger.new("VoxelRound")
	self._number = 0
	self._endsAt = 0
	self._phase = "Starting"
	self._mapRequest = nil
	self.RoundStarted = Signal.new()
	self.RoundEnded = Signal.new()
end

function VoxelRoundService:Start()
	self._world = ServiceLoader:Get("VoxelWorldService")
	self._debris = ServiceLoader:Get("VoxelDebrisService")
	self._render = ServiceLoader:Get("VoxelRenderService")
	self._maps = ServiceLoader:Get("MapService")
	self._remote = Remotes.Event("VoxelRound")

	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			self._spawn = item
			break
		end
	end

	if not self._spawn then
		warn("[VoxelRound] no SpawnLocation found, players will NOT be lifted before a map swap")
	end

	Players.PlayerAdded:Connect(function(player)
		self._remote:FireClient(player, self._number, self._endsAt)
	end)

	self:_awaitWorld()

	while true do
		self:_beginRound()
		while Workspace:GetServerTimeNow() < self._endsAt do
			task.wait(math.min(0.2, math.max(0, self._endsAt - Workspace:GetServerTimeNow())))
		end
		self:_endRound()
	end
end

function VoxelRoundService:_awaitWorld()
	local deadline = os.clock() + BUILD_TIMEOUT

	while os.clock() < deadline do
		if not self._world:IsVoxelising() and self._render:IsSettled() then
			return
		end
		task.wait(0.1)
	end

	self._log:Warn(
		`the world was still building after {BUILD_TIMEOUT}s,`,
		"starting the round anyway -- the lobby floor is about to open onto it"
	)
end

function VoxelRoundService:_lift()
	local spawn = self._spawn
	if not spawn then
		return
	end

	local flightState = Remotes.Event("VoxelFlightState")

	self._lobby = self._lobby or ServiceLoader:Get("LobbyService")

	for _, player in Players:GetPlayers() do
		if self._lobby and self._lobby:Blocked(player) then
			continue
		end

		flightState:FireClient(player, false)

		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local size = spawn.Size
			local margin = Round.LiftMargin or 4
			local offset = Vector3.new(
				(math.random() * 2 - 1) * math.max(size.X * 0.5 - margin, 0),
				size.Y * 0.5 + (Round.LiftHeight or 5),
				(math.random() * 2 - 1) * math.max(size.Z * 0.5 - margin, 0)
			)

			root.CFrame = CFrame.new(spawn.CFrame:PointToWorldSpace(offset))
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
end

function VoxelRoundService:RequestMap(name: string, at: number, id: string, golden: boolean?): boolean
	local maps = self._maps or ServiceLoader:Get("MapService")
	if not maps or not maps:CanLoad(name) then return false end
	if self._mapRequest and self._mapRequest.Id == id then return true end
	self._mapRequest = { Name = name, At = at, Id = id, Golden = golden == true }
	if self._phase == "Playing" then
		self._endsAt = math.min(self._endsAt, at)
		self._remote:FireAllClients(self._number, self._endsAt)
	end
	return true
end

function VoxelRoundService:TimeLeft(): number
	return math.max(0, self._endsAt - Workspace:GetServerTimeNow())
end

function VoxelRoundService:RoundNumber(): number
	return self._number
end

function VoxelRoundService:_beginRound()
	self._phase = "Playing"
	self._number += 1
	self._endsAt = Workspace:GetServerTimeNow() + Round.Length
	if self._mapRequest then self._endsAt = math.min(self._endsAt, self._mapRequest.At) end

	self._remote:FireAllClients(self._number, self._endsAt)
	self.RoundStarted:Fire(self._number)

	self._log:Info(`round {self._number} started, {Round.Length}s`)
end

function VoxelRoundService:_endRound()
	self._phase = "Intermission"
	local partsBefore = self._render:PartCount()

	self._endsAt = Workspace:GetServerTimeNow()
	self._remote:FireAllClients(self._number, self._endsAt)
	self.RoundEnded:Fire(self._number)

	self:_publishOpen(os.clock() + Round.Intermission)

	self:_lift()
	task.wait(Round.LiftTime)

	local debris = self._debris:ClearAll()

	local rebuilt = os.clock()
	if self._maps then
		local request = self._mapRequest
		if request then
			self._mapRequest = nil
			task.wait(math.max(0, request.At - Workspace:GetServerTimeNow()))
		end
		self._maps:Advance(self._number + 1, request and request.Name, if request then request.Golden else nil)
	else
		self._world:Reset()
	end
	local took = os.clock() - rebuilt

	local settling = os.clock()
	self:_awaitWorld()
	local settle = os.clock() - settling

	self._log:Info(
		`round {self._number} ended, cleared {debris} assemblies, part count was {partsBefore},`,
		`rebuild took {string.format("%.0f", took * 1000)}ms,`,
		`parts settled {string.format("%.0f", settle * 1000)}ms after that`
	)

	local spent = Round.LiftTime + took + settle
	local remaining = math.max(Round.Intermission - spent, 0)

	self:_publishOpen(os.clock() + remaining)

	task.wait(remaining)
end

function VoxelRoundService:_publishOpen(at: number?)
	self._lobby = self._lobby or ServiceLoader:Get("LobbyService")
	if self._lobby then
		self._lobby:SetOpensAt(at)
	end
end

return VoxelRoundService
