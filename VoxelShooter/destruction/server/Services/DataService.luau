local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local Migrations = require(Shared.Data.Migrations)
local ProfileTemplate = require(Shared.Data.ProfileTemplate)
local Remotes = require(Shared.Remotes.Remotes)
local Logger = require(Shared.Util.Logger)
local Signal = require(Shared.Util.Signal)

local ProfileStore = require(script.Parent.Parent.Lib.ProfileStore)

local log = Logger.new("Data")

local DataService = {
	Name = "DataService",
	ProfileLoaded = Signal.new(),
	ProfileReleasing = Signal.new(),
	Changed = Signal.new(),
}

local profiles: { [Player]: any } = {}
local store
local replicateEvent = Remotes.Event("DataReplicate")
local requestFunction = Remotes.Function("DataRequest")

local function runMigrations(data)
	local version = data.Meta.Version or 1
	for target = version + 1, Migrations.CurrentVersion do
		local step = Migrations.steps[target]
		if step then
			step(data)
		end
	end
	data.Meta.Version = Migrations.CurrentVersion
end

local function deepCopy(source)
	local copy = {}
	for key, value in source do
		copy[key] = if type(value) == "table" then deepCopy(value) else value
	end
	return copy
end

local function resolveContainer(data, path: { string })
	local target = data
	for index = 1, #path - 1 do
		target = target[path[index]]
		if type(target) ~= "table" then
			return nil
		end
	end
	return target
end

function DataService:GetProfile(player: Player)
	return profiles[player]
end

function DataService:GetData(player: Player)
	local profile = profiles[player]
	return profile and profile.Data
end

function DataService:Set(player: Player, path: { string }, value: any)
	local data = self:GetData(player)
	if not data then
		return
	end

	local container = resolveContainer(data, path)
	if not container then
		return
	end

	container[path[#path]] = value
	replicateEvent:FireClient(player, "patch", path, value)
	DataService.Changed:Fire(player, path, value)
end

-- quiet skips the wire, not the write.
--
-- some fields move on every carved cell and every bag tick. replicating each one
-- is hundreds of remotes a second to deliver a number the hud already pushes on
-- its own quarter second tick -- and Roblox does not silently absorb that, it
-- queues until the queue is exhausted and then drops events, which took the
-- non-quiet patches down with it.
--
-- the profile is still updated and Changed still fires. only the push is skipped.
function DataService:Increment(player: Player, path: { string }, delta: number, quiet: boolean?): number?
	local data = self:GetData(player)
	if not data then
		return nil
	end

	local container = resolveContainer(data, path)
	if not container then
		return nil
	end

	local key = path[#path]
	local updated = (container[key] or 0) + delta
	container[key] = updated

	if not quiet then
		replicateEvent:FireClient(player, "patch", path, updated)
	end
	DataService.Changed:Fire(player, path, updated)
	return updated
end

-- the hero a player is currently playing, created on first use.
--
-- a hero the profile has never seen is not an error and must not be. heroes are
-- added to the game over time, and a player who owned none of them yesterday still
-- has to be able to equip one today -- so the entry is minted from the template's
-- own default rather than from a literal here, and there is one shape to change.
function DataService:Hero(player: Player, id: string?)
	local data = self:GetData(player)
	if not data then
		return nil, nil
	end

	local name = id or data.Equipped
	local hero = data.Heroes[name]

	if not hero then
		-- any hero without a template entry of its own (the whole anime roster) starts
		-- from a fresh record rather than failing on a missing seed
		local seed = ProfileTemplate.Heroes[name] or ProfileTemplate.Heroes[ProfileTemplate.Equipped]
			or { Strength = 0, Level = 1, Rebirth = 0 }
		hero = deepCopy(seed)
		data.Heroes[name] = hero
		replicateEvent:FireClient(player, "patch", { "Heroes", name }, hero)
	end

	return hero, name
end

-- the per hero equivalent of Increment, so callers never build the path by hand and
-- cannot write to the wrong hero by getting the order of two strings wrong
function DataService:IncrementHero(player: Player, key: string, delta: number, id: string?, quiet: boolean?): number?
	local _, name = self:Hero(player, id)
	if not name then
		return nil
	end
	return self:Increment(player, { "Heroes", name, key }, delta, quiet)
end

function DataService:SetHero(player: Player, key: string, value: any, id: string?)
	local _, name = self:Hero(player, id)
	if not name then
		return
	end
	self:Set(player, { "Heroes", name, key }, value)
end

-- wipes back to a brand new profile. the table is emptied in place rather than
-- replaced, because every service holding a reference to Data would otherwise keep
-- writing into the old one and the save would quietly diverge from the game
function DataService:ResetToTemplate(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end

	local fresh = deepCopy(ProfileTemplate)
	for key in profile.Data do
		profile.Data[key] = nil
	end
	for key, value in fresh do
		profile.Data[key] = value
	end

	profile.Data.Meta.Version = Migrations.CurrentVersion
	replicateEvent:FireClient(player, "init", profile.Data)
	return true
end

local function loadPlayer(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		player:Kick("Your data could not be loaded. Please rejoin.")
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	runMigrations(profile.Data)

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Your data session ended. Please rejoin.")
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile

	if profile.Data.Meta.FirstJoinUtc == 0 then
		profile.Data.Meta.FirstJoinUtc = os.time()
	end

	replicateEvent:FireClient(player, "init", profile.Data)
	DataService.ProfileLoaded:Fire(player, profile)
	log:Info(`loaded profile for {player.Name}`)
end

local function releasePlayer(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end

	profile.Data.Stats.LastSeen = os.time()
	DataService.ProfileReleasing:Fire(player, profile)
	profile:EndSession()
	profiles[player] = nil
end

function DataService:Init()
	local spec = GameCache.DataStore
	store = ProfileStore.New(`{spec.Name}_{spec.Version}`, ProfileTemplate)

	requestFunction.OnServerInvoke = function(player)
		return self:GetData(player)
	end
end

function DataService:Start()
	Players.PlayerAdded:Connect(loadPlayer)
	Players.PlayerRemoving:Connect(releasePlayer)

	-- players already in the server when this starts.
	--
	-- PlayerAdded only fires for future joins, so in Studio the developer is
	-- reliably the one player it misses -- which makes the whole data layer look
	-- broken for exactly the person testing it
	for _, player in Players:GetPlayers() do
		task.spawn(loadPlayer, player)
	end
end

return DataService
