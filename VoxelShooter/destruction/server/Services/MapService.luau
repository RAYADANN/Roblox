local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local Logger = require(Shared.Util.Logger)
local Remotes = require(Shared.Remotes.Remotes)
local Signal = require(Shared.Util.Signal)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local Maps = GameCache.Maps

local MapService = {
	Name = "MapService",
	MapChanged = Signal.new(),
}

function MapService:Init()
	self._log = Logger.new("Map")
	self._index = 0
	self._current = nil
	self:_armGolden()

	local source = Workspace:FindFirstChild(VoxelConfig.SourceFolder)
	local existing = source and (source:FindFirstChildWhichIsA("Model") or source:FindFirstChildWhichIsA("Folder"))
	if existing then
		self._current = existing.Name
		for index, name in Maps.Order do
			if name == existing.Name then
				self._index = index
			end
		end
	end
end

function MapService:Start()
	self._world = ServiceLoader:Get("VoxelWorldService")

	self._library = ServerStorage:FindFirstChild(Maps.Folder)
	if not self._library then
		warn(`[Map] no ServerStorage.{Maps.Folder}, rotation is off and the source folder is used as is`)
		return
	end

	self._announce = Remotes.Event("VoxelMap")

	Players.PlayerAdded:Connect(function(player)
		if self._current then
			self._announce:FireClient(player, self._current)
		end
	end)

	if self._current then
		self._log:Info(`adopted {self._current} as the opening map, rotation position {self._index}`)
		self._announce:FireAllClients(self._current)
	else
		self._log:Warn("no map in the source folder at init, the first swap will build Order[1]")
	end
end

function MapService:Current(): string?
	return self._current
end

function MapService:IsGolden(): boolean
	return self._golden == true
end

function MapService:_armGolden()
	local every = Maps.Golden and Maps.Golden.EverySeconds
	self._goldenAt = if every and every > 0 then os.clock() + every else nil
	self._goldenPending = false
end

function MapService:_pollGolden(): boolean
	if self._goldenAt and not self._goldenPending and os.clock() >= self._goldenAt then
		self._goldenPending = true
	end
	return self._goldenPending == true
end

function MapService:SecondsUntilGolden(): number
	if not self._goldenAt then
		return math.huge
	end
	if self:_pollGolden() then
		return 0
	end
	return math.max(self._goldenAt - os.clock(), 0)
end

local function goldify(color: Color3): Color3
	local gold = Maps.Golden
	local luma = 0.2126 * color.R + 0.7152 * color.G + 0.0722 * color.B
	return gold.Dark:Lerp(gold.Light, math.clamp(luma ^ gold.Contrast, 0, 1))
end

function MapService:_skin(golden: boolean)
	VoxelPalette.SetTint(if golden then goldify else nil)
	self._golden = golden

	local mult = ServiceLoader:Get("MultiplierService")
	if not mult then
		return
	end

	local gold = Maps.Golden
	if golden then
		mult:SetGlobal("Cash", "GoldenMap", gold.CashMultiplier)
		mult:SetGlobal("Strength", "GoldenMap", gold.StrengthMultiplier)
	else
		mult:ClearGlobal("Cash", "GoldenMap")
		mult:ClearGlobal("Strength", "GoldenMap")
	end
end

function MapService:Rotation()
	local controls = ServiceLoader:Get("MapControlService")
	return if controls then controls:Order() else Maps.Order
end

function MapService:CanLoad(name: string): boolean
	local library = ServerStorage:FindFirstChild(Maps.Folder)
	local map = library and library:FindFirstChild(name)
	return map ~= nil and (map:IsA("Model") or map:IsA("Folder")) and map:FindFirstChildWhichIsA("BasePart", true) ~= nil
end

function MapService:NextName(): string?
	local order = self:Rotation()
	if #order == 0 then return nil end
	local index = table.find(order, self._current) or 0
	return order[(index % #order) + 1]
end

function MapService:Advance(round: number?, requested: string?, forcedGolden: boolean?): number
	local started = os.clock()
	local wanted = if requested and self:CanLoad(requested) then requested else self:NextName()

	local golden = if forcedGolden ~= nil then forcedGolden else self:_pollGolden()
	if golden then
		self:_armGolden()
	end

	local reskinned = golden ~= (self._golden == true)

	self:_skin(golden)

	if not wanted or not self._library then
		self._world:Reset()
		return os.clock() - started
	end

	self._index = table.find(self:Rotation(), wanted) or 0

	if Maps.ReuseSnapshot and wanted == self._current and not reskinned and self._world:HasTemplate() then
		self._world:Reset()
		self._log:Info(`{wanted} restored from snapshot in {self:_ms(started)}`)
		return os.clock() - started
	end

	local template = self._library:FindFirstChild(wanted)
	if not template then
		warn(`[Map] no {wanted} in ServerStorage.{Maps.Folder}, staying on {tostring(self._current)}`)
		self._world:Reset()
		return os.clock() - started
	end

	self:_install(template)
	self._current = wanted

	if self._announce then
		self._announce:FireAllClients(wanted)
	end

	local willRepeat = Maps.ReuseSnapshot and self:NextName() == wanted
	self._world:Voxelise(willRepeat)

	self.MapChanged:Fire(wanted, golden)
	self._log:Info(`{wanted}{golden and " GOLDEN" or ""} built in {self:_ms(started)}`)
	return os.clock() - started
end

function MapService:_install(template: Instance)
	local source = Workspace:FindFirstChild(VoxelConfig.SourceFolder)
	if not source then
		source = Instance.new("Folder")
		source.Name = VoxelConfig.SourceFolder
		source.Parent = Workspace
	end

	source:ClearAllChildren()

	local clone = template:Clone()
	clone.Parent = source
end

function MapService:_ms(started: number): string
	return string.format("%.0fms", (os.clock() - started) * 1000)
end

return MapService
