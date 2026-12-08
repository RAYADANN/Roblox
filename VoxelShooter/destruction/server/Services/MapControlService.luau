local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local Admins = require(Shared.Config.Admins)
local Variant = require(Shared.Util.Variant)
local Logger = require(Shared.Util.Logger)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)
local State = require(script.Parent.Parent.Lib.MapControlState)

local COUNTDOWN = 5
local COMMAND_TTL = 180
local COOLDOWN = 10
local POLL_SECONDS = 30

local MapControlService = { Name = "MapControlService" }

local function escape(value)
	return (value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"):gsub("'", "&apos;"))
end

function MapControlService:Init()
	self._log = Logger.new("MapControl")
	self._state = State.Normalize(nil)
	self._sandboxed = RunService:IsStudio()
	self._key = tostring(game.PlaceId) .. ":" .. Variant.Selected()
	self._topic = "SuperheroMaps:" .. self._key
	self._ready = self._sandboxed
	self._busy = false
	self._seenCommand = nil
	self._seenNotice = nil
	if not self._sandboxed then
		self._store = DataStoreService:GetDataStore("SuperheroMapControl")
		self._readOptions = Instance.new("DataStoreGetOptions")
		self._readOptions.UseCache = false
	end
end

function MapControlService:Available()
	local available = {}
	local library = ServerStorage:FindFirstChild(GameCache.Maps.Folder)
	if library then
		for _, map in library:GetChildren() do
			if (map:IsA("Model") or map:IsA("Folder")) and map:FindFirstChildWhichIsA("BasePart", true) then
				available[map.Name] = true
			end
		end
	end
	return available
end

function MapControlService:Order()
	local order = State.Order(GameCache.Maps.Order, self._state.Enabled, self:Available())
	if #order == 0 then return State.Order(GameCache.Maps.Order, {}, self:Available()) end
	return order
end

function MapControlService:Snapshot()
	local names, maps = {}, {}
	local order = self:Order()
	for name in self:Available() do table.insert(names, name) end
	table.sort(names)
	for _, name in names do
		table.insert(maps, { Name = name, Released = table.find(order, name) ~= nil })
	end
	local rounds = self._rounds or ServiceLoader:Get("VoxelRoundService")
	local service = ServiceLoader:Get("MapService")
	return { Maps = maps, Current = service and service:Current(), Sandbox = self._sandboxed,
		Ready = self._ready, Revision = self._state.Revision, Phase = rounds and rounds._phase }
end

function MapControlService:_announce(item, message)
	local remote = ReplicatedStorage:FindFirstChild("GlobalMessage")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireAllClients(item.AdminId, escape(message), false, escape(item.Sender))
	end
end

function MapControlService:_accept(value, initial)
	local state = State.Normalize(value)
	if state.Revision < self._state.Revision then return end
	self._state = state
	self._ready = true
	local now = os.time()
	local notice = state.Notice
	if notice and notice.Id ~= self._seenNotice then
		self._seenNotice = notice.Id
		if not initial and notice.At <= now + COUNTDOWN and now - notice.At < COMMAND_TTL and self:Available()[notice.Map] then
			self:_announce(notice, if notice.Released then notice.Map .. " is now released in map rotation!" else notice.Map .. " has been removed from map rotation.")
		end
	end
	local command = state.Command
	if not command or command.Id == self._seenCommand then return end
	if command.At > now + COUNTDOWN or now - command.At >= COMMAND_TTL then return end
	if not self:Available()[command.Map] then
		self._seenCommand = command.Id
		self._log:Warn("This server does not contain requested map " .. command.Map .. "; update the place version.")
		return
	end
	local rounds = self._rounds or ServiceLoader:Get("VoxelRoundService")
	if not rounds then return end
	local at = math.max(command.At + COUNTDOWN, now + COUNTDOWN)
	local accepted = rounds:RequestMap(command.Map, at, command.Id, command.Golden == true)
	if accepted then
		self._seenCommand = command.Id
		local title = (if command.Golden then "Golden " else "") .. command.Map
		self:_announce(command, title .. " is next! Returning to the lobby in 5 seconds. Earnings are saved.")
	end
end

function MapControlService:_load(initial)
	local ok, value = pcall(function() return self._store:GetAsync(self._key, self._readOptions) end)
	if ok then self:_accept(value, initial) else self._log:Warn("Could not refresh map settings: " .. tostring(value)) end
	return ok
end

function MapControlService:_listen()
	if self._subscription then return end
	local ok, result = pcall(function()
		return MessagingService:SubscribeAsync(self._topic, function(message)
			local data = message.Data
			if type(data) ~= "table" or type(data.Revision) ~= "number" or data.Revision <= self._state.Revision then return end
			if self._refreshing then return end
			self._refreshing = true
			self:_load(false)
			self._refreshing = false
		end)
	end)
	if ok then self._subscription = result else self._log:Warn("Map subscription failed: " .. tostring(result)) end
end

function MapControlService:Start()
	if self._sandboxed then return end
	self:_listen()
	self:_load(true)
	while true do
		task.wait(POLL_SECONDS + math.random() * 5)
		self:_listen()
		self:_load(false)
	end
end

function MapControlService:Execute(admin, action, name)
	if not Admins.Is(admin) then return "Not authorized." end
	if action == "MapRead" then return "" end
	if not self:Available()[name] then return "That map is not installed on this server." end
	if self._busy then return "A map request is already being saved." end
	self._busy = true
	local id = HttpService:GenerateGUID(false)
	local now = os.time()
	local actor = { UserId = admin.UserId, Name = admin.DisplayName }
	local available = self:Available()
	local rejection
	local function change(old)
		local state, reason = State.Change(old, action, name, actor, id, now, GameCache.Maps.Order, available, COOLDOWN)
		rejection = reason
		return state
	end
	local ok, saved
	if self._sandboxed then
		ok, saved = pcall(change, self._state)
	else
		ok, saved = pcall(function() return self._store:UpdateAsync(self._key, change) end)
	end
	if not ok and not self._sandboxed then
		local readOk, value = pcall(function() return self._store:GetAsync(self._key, self._readOptions) end)
		if readOk and table.find(State.Normalize(value).Operations, id) then ok, saved = true, value end
	end
	self._busy = false
	if not ok then
		self._log:Warn("Map request could not be confirmed: " .. tostring(saved))
		return "Could not confirm the global save. Refresh status before trying again."
	end
	if not saved then return rejection or "Map request was not saved." end
	self:_accept(saved, false)
	local suffix = if self._sandboxed then " Studio only; nothing saved or broadcast." else ""
	if not self._sandboxed then
		local published = pcall(function() MessagingService:PublishAsync(self._topic, { Revision = saved.Revision }) end)
		if not published then suffix = " Saved; servers will catch up through periodic checks." end
	end
	self._log:Info(admin.Name .. " requested " .. action .. " " .. name .. " revision " .. saved.Revision)
	if action == "MapShow" or action == "MapGolden" then
		local title = (if action == "MapGolden" then "Golden " else "") .. name
		return "Global map change requested: " .. title .. ". Earnings settle before the lobby transition." .. suffix
	end
	return name .. (if action == "MapRelease" then " released to rotation." else " removed from rotation.") .. suffix
end

return MapControlService
