local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local NetGuard = require(Shared.Net.NetGuard)
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local Fall = VoxelConfig.HeroFall

-- how far the reported landing may sit from where the server thinks the player is.
--
-- 12 was the number, and 12 is nonsense for this event specifically. a hero fall
-- arrives at over 200 studs a second, and the server's copy of the character lags
-- the client's by however long the packet took -- so sixty milliseconds of ordinary
-- latency puts the server's root TWELVE studs from the landing on its own. every
-- real drop was rejected here in silence while a stationary test carved fine.
--
-- 60 to match VoxelLeapService, which reports its own landing for the same reason
-- and had already run into this.
local REACH_SLACK = 60

local VoxelFallService = {
	Name = "VoxelFallService",
}

-- refused while the player is standing in the lobby.
--
-- the lobby is a no-powers zone, and this is the authoritative half of that -- the
-- client also declines to fire, but a client is not evidence. resolved through the
-- loader per call rather than cached, because it costs a table lookup and removes a
-- start-order dependency.
local function inLobby(player: Player): boolean
	local lobby = ServiceLoader:Get("LobbyService")
	return lobby ~= nil and lobby:Blocked(player)
end

function VoxelFallService:Init()
	self._log = Logger.new("VoxelFall")
	self._last = {}
end

function VoxelFallService:Start()
	if not Fall.Enabled then
		return
	end

	self._damage = ServiceLoader:Get("VoxelDamageService")
	self._score = ServiceLoader:Get("VoxelScoreService")
	self._power = ServiceLoader:Get("VoxelPowerService")

	-- the client says where it landed rather than the server watching for it.
	--
	-- the same reason the leap reports its own end: the client owns its character,
	-- and a fall that ends on a piece of debris or in a crater the player just made
	-- is a contact only the simulation running it can see the moment it happens.
	NetGuard.ConnectEvent(Remotes.Event("VoxelLand"), {
		rate = { 3, 1 },
		args = { "Vector3" },
	}, function(player: Player, position: Vector3)
		if inLobby(player) then
			return
		end

		self:_land(player, position)
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		self._last[player] = nil
	end)
end

function VoxelFallService:_land(player: Player, position: Vector3)
	local phase = player:GetAttribute("LeapPhase")
	if phase and phase ~= "Idle" then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		if Fall.Debug then
			print(`[HeroFall] REJECTED {player.Name}: no character root on the server`)
		end
		return
	end

	-- a landing has to be reported from somewhere the player actually is. the rate
	-- limit already bounds how often this can arrive; this bounds where.
	--
	-- every rejection below says so under Debug. all three of these used to return
	-- in silence, which is how a landing that was firing perfectly on the client
	-- looked identical to one that was never sent.
	local drift = (root.Position - position).Magnitude
	if drift > REACH_SLACK then
		if Fall.Debug then
			print(`[HeroFall] REJECTED {player.Name}: landing {string.format("%.1f", drift)} studs from the server's root, limit {REACH_SLACK}`)
		end
		return
	end

	-- the fall has a minimum time in the air on the client, so this only has to stop
	-- the same landing being sent twice.
	local now = os.clock()
	local last = self._last[player]
	if last and now - last < Fall.Delay then
		if Fall.Debug then
			print(`[HeroFall] REJECTED {player.Name}: only {string.format("%.2f", now - last)}s since the last landing`)
		end
		return
	end
	self._last[player] = now
	self:Impact(player, position, Vector3.yAxis)
end

function VoxelFallService:Impact(player: Player, position: Vector3, normal: Vector3, radiusMultiplier: number?, depthMultiplier: number?): (number, number, number)
	if not Fall.Enabled or inLobby(player) then return 0, 0, 0 end
	self._last[player] = os.clock()

	local credit = self._score:CreditFor(player)
	local scale = 1

	if Fall.ScaleWithSize then
		scale = self._power:SizeFor(self._power:PlayerLevel(credit))
	end

	local width = Fall.Width * scale * (radiusMultiplier or 1)

	-- DEPTH IS WHAT BREACHES SOMETHING, and it is separate from the radius because the
	-- hero fall wants a wide shallow dish in the ground while the leap wants to punch
	-- through what it hits. an absent multiplier means the landing behaves exactly as it
	-- always has.
	local depth = Fall.Depth * scale * (depthMultiplier or 1)

	local cells = self._damage:Stomp(position, width, depth, credit, Fall.Impulse, Fall.Shock, player.Name, normal, radiusMultiplier ~= nil)

	if Fall.Debug then
		print(
			`[HeroFall] server carved {cells} cells for {player.Name}`
				.. ` at width {string.format("%.1f", width)} depth {string.format("%.1f", depth)} scale {string.format("%.2f", scale)}`
		)
	end

	if cells > 0 then
		self._log:Info(`{player.Name} landed for {cells} cells`)
	end
	return cells, width, depth
end

return VoxelFallService
