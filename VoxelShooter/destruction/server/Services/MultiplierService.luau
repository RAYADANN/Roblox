local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local UpgradeTracks = require(Shared.Config.Upgrades)
local Signal = require(Shared.Util.Signal)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local STRENGTH = "Strength"
local CASH = "Cash"

local MultiplierService = {
	Name = "MultiplierService",
	Changed = Signal.new(),
}

local sources: { [Player]: { [string]: { [string]: number } } } = {}
local global: { [string]: { [string]: number } } = {}

function MultiplierService:Init()
	self._byCategory = {}
	for _, track in UpgradeTracks do
		if track.Category then
			self._byCategory[track.Category] = track
		end
	end
end

function MultiplierService:Start()
	self._data = ServiceLoader:Get("DataService")

	Players.PlayerRemoving:Connect(function(player)
		sources[player] = nil
	end)

	self:_passes()
end

-- the two multiplier gamepasses.
--
-- registered HERE rather than in ProductService, so the service that owns the
-- multiplier owns the grant. ProductService stays pure infrastructure and knows
-- nothing about what any product does.
--
-- the handler runs on every load for anyone who already owns the pass, not only at
-- the moment of purchase -- and Set is by name, so running it repeatedly is the same
-- as running it once. that is the whole reason contributions are named.
function MultiplierService:_passes()
	local products = ServiceLoader:Get("ProductService")
	if not products then
		warn("[Multiplier] no ProductService, the multiplier passes will not apply")
		return
	end

	local passes = GameCache.Products and GameCache.Products.Passes
	if not passes then
		return
	end

	local map = {
		DoubleCash = CASH,
		DoubleStrength = STRENGTH,
	}

	for key, category in map do
		local pass = passes[key]
		if pass then
			-- a zero id registers nothing, so an unsold pass costs no web calls and
			-- opens no prompt
			products:RegisterPass(pass.Id, function(player)
				self:Set(player, category, key, pass.Mult or 2)
			end)
		end
	end
end

local function bucket(player: Player, category: string)
	local forPlayer = sources[player]
	if not forPlayer then
		forPlayer = {}
		sources[player] = forPlayer
	end

	local set = forPlayer[category]
	if not set then
		set = {}
		forPlayer[category] = set
	end
	return set
end

-- a named contribution, replaced rather than accumulated.
--
-- every source writes under its own name and writing again overwrites it, so a
-- system that recomputes on a signal cannot multiply itself in twice. that is the
-- failure this service exists to make impossible: a bonus applied by two systems
-- that each believed they owned it.
function MultiplierService:Set(player: Player, category: string, source: string, value: number)
	local set = bucket(player, category)
	if set[source] == value then
		return
	end

	set[source] = value
	self.Changed:Fire(player, category)
end

function MultiplierService:Clear(player: Player, category: string, source: string)
	local set = sources[player] and sources[player][category]
	if not set or set[source] == nil then
		return
	end

	set[source] = nil
	self.Changed:Fire(player, category)
end

-- server wide, for anything that is true of the round rather than of a player:
-- an event weekend, the golden map, a double earnings window
function MultiplierService:SetGlobal(category: string, source: string, value: number)
	local set = global[category]
	if not set then
		set = {}
		global[category] = set
	end

	if set[source] == value then
		return
	end

	set[source] = value
	self.Changed:Fire(nil, category)
end

function MultiplierService:ClearGlobal(category: string, source: string)
	local set = global[category]
	if not set or set[source] == nil then
		return
	end

	set[source] = nil
	self.Changed:Fire(nil, category)
end

-- the upgrade track that registers under this category, read straight from the
-- profile so a level bought this instant is live without anything republishing it
function MultiplierService:_upgrade(player: Player, category: string): number
	local track = self._byCategory[category]
	if not track or not self._data then
		return 1
	end

	local data = self._data:GetData(player)
	local level = data and data.Upgrades[track.Id] or 0
	if level <= 0 then
		return 1
	end

	return 1 + track.EffectPerLevel * math.min(level, track.Max)
end

-- rebirth multiplies STRENGTH and nothing else.
--
-- rebirth is per hero and cash is global, so a rebirth multiplier on cash would
-- collapse a player's whole income the moment they started a fresh hero. the two
-- scopes would be arguing, and the answer would depend on which one was asked.
function MultiplierService:_rebirth(player: Player, category: string): number
	if category ~= STRENGTH or not self._data then
		return 1
	end

	local hero = self._data:Hero(player)
	local count = hero and hero.Rebirth or 0
	if count <= 0 then
		return 1
	end

	return 1 + GameCache.Rebirth.MultPerRebirth * count
end

-- ADDITIVE OR MULTIPLICATIVE, decided per category by GameCache.MultiplierStacking.
--
-- additive means each source contributes what it is ABOVE one and those are summed:
-- x2 and x5 give x6, not x10. that keeps a long stack from running away -- cash has
-- six sources that can be live together, and multiplied they reach nearly x100 while
-- an unboosted player earns a hundredth of that.
--
-- every source goes through the same fold whichever mode it is, including upgrade and
-- rebirth. those two used to be multiplied together before the loop even started,
-- which would have quietly exempted them from an additive category and made the two
-- biggest contributors the only ones still compounding.
function MultiplierService:Get(player: Player, category: string): number
	local mode = (GameCache.MultiplierStacking and GameCache.MultiplierStacking[category]) or "Multiply"
	local total = if mode == "Sum" then 0 else 1
	local count = 0

	local function fold(value: number?)
		if not value or value == 1 then
			return
		end
		count += 1
		if mode == "Sum" then
			total += value
		elseif mode == "Add" then
			total += value - 1
		else
			total *= value
		end
	end

	fold(self:_upgrade(player, category))
	fold(self:_rebirth(player, category))

	for _, value in global[category] or {} do
		fold(value)
	end
	for _, value in (sources[player] and sources[player][category]) or {} do
		fold(value)
	end

	-- Sum starts from nothing and adds each multiplier whole, so with no sources at
	-- all it would land on zero and pay nobody anything. one is the floor.
	if count == 0 then
		total = 1
	end

	-- and a stack can never take earnings below what they would be with nothing. only
	-- reachable if a source is ever set under one, but a negative multiplier would
	-- invert every payment in the game, so it is worth the one comparison.
	return math.max(total, 1)
end

function MultiplierService:Strength(player: Player): number
	return self:Get(player, STRENGTH)
end

function MultiplierService:Cash(player: Player): number
	return self:Get(player, CASH)
end

-- what a source contributes, for a panel that has to show the stack broken down
-- rather than one number the player has to take on faith.
--
-- built from the same four places Get multiplies, in the same order, so the parts and
-- the total can never disagree. a source sitting at exactly 1 is dropped: it is not
-- information, it is a row that has to be read to discover it says nothing.
function MultiplierService:Breakdown(player: Player, category: string): { [string]: number }
	local out = {}

	local function add(name: string, value: number?)
		if value and value ~= 1 then
			out[name] = value
		end
	end

	add("Upgrade", self:_upgrade(player, category))
	add("Rebirth", self:_rebirth(player, category))

	for name, value in global[category] or {} do
		add(name, value)
	end
	for name, value in (sources[player] and sources[player][category]) or {} do
		add(name, value)
	end

	return out
end

return MultiplierService
