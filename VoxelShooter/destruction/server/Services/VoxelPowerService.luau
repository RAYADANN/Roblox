local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local NetGuard = require(Shared.Net.NetGuard)
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
-- the size NUMBERS, forwarded out of GameCache. required through the forwarding
-- module rather than reaching into GameCache directly, so the game config never
-- appears in a require from this side
local PlayerSize = require(Shared.Config.PlayerSize)
-- likewise a forwarding module rather than GameCache itself
local Admins = require(Shared.Config.Admins)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local VoxelPowerService = {
	Name = "VoxelPowerService",
}

function VoxelPowerService:Init()
	self._log = Logger.new("VoxelPower")
	self._levels = {}
	-- one token per player. bumped by every resize, so an in-flight tween sees its
	-- number change and stands down instead of fighting the new one.
	self._growth = {}
end

function VoxelPowerService:Start()
	self._world = ServiceLoader:Get("VoxelWorldService")

	for _, player in Players:GetPlayers() do
		self:_watch(player)
	end

	Players.PlayerAdded:Connect(function(player)
		self:_watch(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		self._levels[player.UserId] = nil
		self._growth[player] = nil
	end)

	-- crossing the lobby line is the only thing besides levelling that changes what
	-- size someone should be. resolved here rather than polled: LobbyService already
	-- watches the box and fires only on the change.
	local lobby = ServiceLoader:Get("LobbyService")
	if lobby then
		lobby.Changed:Connect(function(player)
			self:_resize(player)
		end)
	end

	if VoxelConfig.Power.ChatCommand then
		self:_command()
	end

	if VoxelConfig.Power.DevPanel then
		NetGuard.ConnectEvent(Remotes.Event("VoxelPowerSet"), {
			rate = { 20, 1 },
			args = { "string", "number" },
		}, function(player: Player, ability: string, level: number)
			-- REFUSED HERE, not by hiding the panel. this remote takes a level and
			-- writes it, so anybody who can fire it can make themselves level 300 --
			-- and a client that never opens the panel can still fire it.
			if not Admins.Is(player) then
				self._log:Warn(`{player.Name} ({player.UserId}) tried the power remote and is not an admin`)
				return
			end
			self:_apply(player, ability, level)
		end)
	end
end

function VoxelPowerService:_apply(player: Player, ability: string, level: number)
	local tuning = VoxelConfig.Power

	-- two reserved names alongside "all". they ride the same remote because it already
	-- validates a string and a number and is already rate limited; a second remote for
	-- two dev-panel verbs would be more surface for no gain.
	if ability == "player" then
		local spec = tuning.PlayerLevel
		player:SetAttribute(spec.Attribute, math.clamp(math.floor(level), 1, spec.Max))
		return
	end

	if ability == "convert" then
		local rank = self:Convert(player)
		self._log:Info(`{player.Name} converted every ability to rank {rank}`)
		return
	end

	-- wipes the caller's own profile, and only ever the caller's -- the remote carries
	-- no target and there is nowhere to name one, so this cannot be pointed at anybody
	-- else however it is called.
	--
	-- it rides this remote for the same reason the two verbs above do, and it is
	-- reachable at all only while Power.DevPanel is on. that flag going off before ship
	-- takes the panel and the wipe with it.
	if ability == "wipe" then
		local data = ServiceLoader:Get("DataService")
		if not (data and data:ResetToTemplate(player)) then
			return
		end

		-- the attributes are the live copy of the profile and nothing rereads them on
		-- their own, so a wipe that stopped at the saved data would leave the player at
		-- level 300 until they rejoined
		local spec = tuning.PlayerLevel
		player:SetAttribute(spec.Attribute, 1)
		for name in tuning.Abilities do
			player:SetAttribute(name .. tuning.Suffix, tuning.DefaultLevel)
		end
		self:_resize(player)

		self._log:Info(`{player.Name} wiped their own account`)
		return
	end

	if not tuning.Abilities[ability] and ability ~= "all" then
		return
	end

	level = math.clamp(math.floor(level), 1, tuning.MaxLevel)

	for name in tuning.Abilities do
		if ability == "all" or name == ability then
			player:SetAttribute(name .. tuning.Suffix, level)
		end
	end
end

function VoxelPowerService:_command()
	local tuning = VoxelConfig.Power

	local command = Instance.new("TextChatCommand")
	command.Name = "VoxelPowerCommand"
	command.PrimaryAlias = tuning.CommandAlias
	command.Parent = TextChatService:WaitForChild("TextChatCommands")

	command.Triggered:Connect(function(source: TextSource, message: string)
		local player = Players:GetPlayerByUserId(source.UserId)
		if not player then
			return
		end

		-- the command instance is made once for the whole server, so there is nothing
		-- per player to disable -- the gate has to be here, on the trigger. checked by
		-- the CHAT SOURCE's id rather than by anything the message carries.
		if not Admins.Is(player) then
			self._log:Warn(`{player.Name} ({player.UserId}) tried {tuning.CommandAlias} and is not an admin`)
			return
		end

		local words = string.split(message, " ")
		local wanted = string.lower(words[2] or "")
		local level = tonumber(words[3])

		if not level then
			self:_report(player)
			return
		end

		level = math.clamp(math.floor(level), 1, tuning.MaxLevel)
		local changed = {}

		for ability in tuning.Abilities do
			if wanted == "all" or string.lower(ability) == wanted then
				player:SetAttribute(ability .. tuning.Suffix, level)
				table.insert(changed, ability)
			end
		end

		if #changed == 0 then
			self._log:Warn(`{player.Name}: no ability named "{wanted}"`)
			self:_report(player)
			return
		end

		table.sort(changed)
		self._log:Info(`{player.Name} set {table.concat(changed, ", ")} to level {level}`)
	end)
end

function VoxelPowerService:_report(player: Player)
	local tuning = VoxelConfig.Power
	local rows = {}

	for ability in tuning.Abilities do
		table.insert(rows, ability)
	end
	table.sort(rows)

	for index, ability in rows do
		rows[index] = `{ability} {self:Level(player.UserId, ability)}`
	end

	self._log:Info(`{player.Name} server levels: {table.concat(rows, ", ")}`)
end

function VoxelPowerService:_watch(player: Player)
	local tuning = VoxelConfig.Power
	local levels = {}
	self._levels[player.UserId] = levels

	for ability in tuning.Abilities do
		local attribute = ability .. tuning.Suffix

		local function read()
			local value = player:GetAttribute(attribute)
			if type(value) == "number" then
				levels[ability] = math.clamp(math.floor(value), 1, tuning.MaxLevel)
			else
				levels[ability] = nil
			end
		end

		read()
		player:GetAttributeChangedSignal(attribute):Connect(read)

		if player:GetAttribute(attribute) == nil then
			player:SetAttribute(attribute, tuning.DefaultLevel)
		end
	end

	local spec = tuning.PlayerLevel

	local function follow()
		self:_resize(player)
		if spec.Derive then
			self:Convert(player)
		end
	end

	player:GetAttributeChangedSignal(spec.Attribute):Connect(follow)

	-- the scale values are recreated with the rig, so the size has to be reapplied on
	-- every spawn. without this a player keeps their size until the first death and is
	-- normal sized from then on, which reads as the feature randomly switching off.
	player.CharacterAdded:Connect(function()
		follow()
	end)

	if player:GetAttribute(spec.Attribute) == nil then
		player:SetAttribute(spec.Attribute, 1)
	end

	follow()
end

function VoxelPowerService:Level(credit: number?, ability: string): number
	local tuning = VoxelConfig.Power
	if not credit then
		return tuning.DefaultLevel
	end

	local levels = self._levels[credit]
	return (levels and levels[ability]) or tuning.DefaultLevel
end

function VoxelPowerService:SetLevel(credit: number?, ability: string, level: number)
	local tuning = VoxelConfig.Power
	if not credit or not tuning.Abilities[ability] then
		return
	end

	local player = Players:GetPlayerByUserId(credit)
	if player then
		player:SetAttribute(ability .. tuning.Suffix, math.clamp(math.floor(level), 1, tuning.MaxLevel))
	end
end

-- the player level, and the two things derived from it.
--
-- rank is what the ability curve reads and it STEPS: PerRank player levels to one rank,
-- so the thirty rank ladder covers three hundred player levels. size is CONTINUOUS over
-- the same range, so every single level gained shows up as something even when the rank
-- has not moved.
function VoxelPowerService:PlayerLevel(credit: number?): number
	local spec = VoxelConfig.Power.PlayerLevel
	if not credit then
		return 1
	end

	local player = Players:GetPlayerByUserId(credit)
	local value = player and player:GetAttribute(spec.Attribute)
	if type(value) ~= "number" then
		return 1
	end

	return math.clamp(math.floor(value), 1, spec.Max)
end

-- how far along the ladder a level sits, 0 at level 1 and exactly 1 at the cap.
--
-- ONE curve, shared by rank and by size, so they cannot drift into disagreeing about
-- what "halfway" means.
--
-- the bands are NORMALISED rather than absolute: each contributes span x Rate to a
-- total, and the answer is a share of that total. so rank 30 and max size are reached
-- exactly at Max whatever rates are set, and no combination can overshoot or fall
-- short. the bands change the SHAPE of the climb, never where it ends.
--
-- no bands, or one flat band, gives a straight line -- which is what this did before.
-- `bands` is passed in rather than read, so rank and size can each bring their own
-- shape while sharing one implementation of what a band MEANS. omitted falls back to
-- the ladder's own bands.
function VoxelPowerService:Progress(playerLevel: number, bands: { any }?): number
	local spec = VoxelConfig.Power.PlayerLevel
	local top = math.max(spec.Max, 1)
	local level = math.clamp(math.floor(playerLevel), 1, top)

	bands = bands or spec.Bands
	if not bands or #bands == 0 then
		return if top > 1 then (level - 1) / (top - 1) else 0
	end

	-- measured in levels TRAVELLED, so the ladder is Max - 1 steps long rather than
	-- Max. getting this wrong is invisible in the ranks -- ceil() rounds the last
	-- fraction up and rank 30 still lands -- but size ends fractionally short of
	-- Size.Max forever, which is exactly how it was found.
	local travelled = level - 1
	local last = math.max(top - 1, 0)

	local total, reached = 0, 0
	for index, band in bands do
		local from = math.clamp(band.From, 0, last)
		local nextFrom = if bands[index + 1] then math.clamp(bands[index + 1].From, 0, last) else last
		local span = math.max(nextFrom - from, 0)
		local rate = math.max(band.Rate or 1, 0)

		total += span * rate
		reached += math.clamp(travelled - from, 0, span) * rate
	end

	return if total > 0 then math.clamp(reached / total, 0, 1) else 0
end

function VoxelPowerService:RankFor(playerLevel: number): number
	local ranks = VoxelConfig.Power.MaxLevel

	-- ceil, so level 1 is already rank 1 rather than rank 0, which is off the ladder.
	-- driven by Progress, so shortening the ladder COMPRESSES the ranks instead of
	-- cutting them off: at Max 200 the thirtieth rank still lands on level 200.
	return math.clamp(math.ceil(self:Progress(playerLevel) * ranks), 1, ranks)
end

function VoxelPowerService:SizeFor(playerLevel: number): number
	local size = PlayerSize
	if not size.Enabled then
		return 1
	end

	-- size carries its OWN bands so growth can be shaped independently of power --
	-- ballooning early while abilities ramp evenly, or the reverse. left unset it
	-- falls back to the ladder's bands and the two move together.
	return size.Min + (size.Max - size.Min) * self:Progress(playerLevel, size.Bands)
end

-- R15 carries its scale as NumberValues under the Humanoid. R6 has none of them, so it
-- is left alone rather than half applied.
function VoxelPowerService:_resize(player: Player)
	if not PlayerSize.Enabled then
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	-- the size this player SHOULD be right now, which is not always the size their
	-- level earns them: the lobby holds everyone at one size. the walk from that to
	-- the real one is the tween below.
	local scale = self:_targetScale(player)

	-- published BEFORE the NumberValues are written, and on the character rather
	-- than the player, so it dies with the rig it describes -- a stale scale on a
	-- respawned character would hand out reach nobody had grown into.
	--
	-- this is the only number melee reach is allowed to be derived from. it is
	-- written even when the rig turns out to be R6 and cannot be scaled, because
	-- reach still has to agree with the body that is actually there.
	-- the attribute is written by _step as the tween runs, not once up front. reach,
	-- the fuel gauge offset and the fall weight all read it, so publishing the final
	-- size before the body has grown into it would hand out a reach the arms do not
	-- have yet.

	-- MULTIPLIED against the avatar's own proportions, never written over them.
	--
	-- these four values are not a uniform multiplier, they are the player's build: a
	-- slim avatar sits at width 0.70, height 1.05, depth 0.85. writing one number into
	-- all four does not scale that avatar up, it replaces it with a block -- and it does
	-- so at level 1 too, where the scale is exactly 1, so a player who had gained
	-- nothing still got reshaped. measured on a real rig: width went 0.70 to 1.756 while
	-- height went 1.05 to 1.756, which is a torso 2.5x wider against a body 1.7x taller.
	--
	-- the applied description is the right source for the build. it does NOT change when
	-- these NumberValues are written, so re-running this is idempotent -- it always
	-- multiplies the original proportions rather than compounding on itself.
	local base = { Depth = 1, Height = 1, Width = 1, Head = 1 }

	local ok, description = pcall(function()
		return humanoid:GetAppliedDescription()
	end)

	if ok and description then
		base.Depth = description.DepthScale
		base.Height = description.HeightScale
		base.Width = description.WidthScale
		base.Head = description.HeadScale
	end

	local size = VoxelConfig.Power.Size

	-- clamped before anything is done with it, so an avatar that starts outside the
	-- usual range cannot be multiplied further out of it
	for axis, value in base do
		base[axis] = math.clamp(value, size.BuildMin, size.BuildMax)
	end

	-- divided through by its own height, so the level decides SIZE and the build only
	-- decides SHAPE. every ratio survives -- a slim avatar stays slim -- but two players
	-- at the same level measure the same, which is what stops a narrow avatar being a
	-- permanently smaller hitbox.
	if size.Normalise and base.Height > 0 then
		local factor = 1 / base.Height
		for axis, value in base do
			base[axis] = value * factor
		end
	end

	self:_grow(player, character, humanoid, base, scale)
end

-- the size a player is entitled to be, here and now.
--
-- the lobby overrides the ladder: everyone stands the same height in the one place
-- they stand next to each other, and the level only shows once they are out in the
-- map. LobbyScale of 0 turns that off and lets people be their real size everywhere.
function VoxelPowerService:_targetScale(player: Player): number
	local earned = self:SizeFor(self:PlayerLevel(player.UserId))

	local lobbyScale = PlayerSize.LobbyScale
	if not lobbyScale or lobbyScale <= 0 then
		return earned
	end

	local lobby = ServiceLoader:Get("LobbyService")
	if lobby and lobby:IsInLobby(player) then
		return lobbyScale
	end

	return earned
end

-- walks the character from whatever size it is to the size it should be.
--
-- tokened per player, so leaving the lobby while still shrinking into it turns
-- around from where the body actually is rather than snapping to the start of a
-- fresh tween. that is the case that happens constantly at the door.
--
-- the FIRST application on a character is instant. a player spawning would otherwise
-- inflate from nothing over half a second every time they respawned, which reads as
-- the rig loading rather than as growing into a level.
function VoxelPowerService:_grow(player: Player, character: Model, humanoid: Humanoid, base, target: number)
	local write = function(scale: number)
		if not character.Parent then
			return false
		end

		character:SetAttribute(VoxelConfig.Power.Size.Attribute, scale)

		for name, share in { BodyDepthScale = base.Depth, BodyHeightScale = base.Height,
			BodyWidthScale = base.Width, HeadScale = base.Head } do
			local value = humanoid:FindFirstChild(name)
			local wanted = share * scale
			if value and value:IsA("NumberValue") and wanted > 0 then
				value.Value = wanted
			end
		end

		return true
	end

	local from = character:GetAttribute(VoxelConfig.Power.Size.Attribute)
	local seconds = PlayerSize.GrowTime or 0

	-- LAYERED CLOTHING (a hero's coat or suit) is refitted by the engine every time the
	-- body's scale values change, and while it refits the raw unfitted mesh shows for a
	-- moment. a per-frame tween is ~36 refits per level: a visible flicker on every
	-- punch early on. so a body wearing layered clothing gets ONE instant write, and
	-- only when the size has moved enough to see. the size attribute -- which the punch
	-- and everything else read -- still follows every level.
	local layered = false
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child:FindFirstChildWhichIsA("WrapLayer", true) then
			layered = true
			break
		end
	end
	if layered then
		self._growth[player] = (self._growth[player] or 0) + 1
		local applied = character:GetAttribute("BodyScaleApplied")
		local lobby = PlayerSize.LobbyScale
		if type(applied) ~= "number" or math.abs(target - applied) >= 0.08 or (lobby and math.abs(target - lobby) < 0.001) then
			write(target)
			character:SetAttribute("BodyScaleApplied", target)
		else
			character:SetAttribute(VoxelConfig.Power.Size.Attribute, target)
		end
		return
	end

	if type(from) ~= "number" or from <= 0 or seconds <= 0 or math.abs(from - target) < 0.001 then
		self._growth[player] = (self._growth[player] or 0) + 1
		write(target)
		return
	end

	self._growth[player] = (self._growth[player] or 0) + 1
	local mine = self._growth[player]

	task.spawn(function()
		local started = os.clock()

		while true do
			if self._growth[player] ~= mine then
				return
			end

			local along = math.clamp((os.clock() - started) / seconds, 0, 1)
			-- eased so it settles rather than stopping dead at full size
			local eased = 1 - (1 - along) ^ 3

			if not write(from + (target - from) * eased) then
				return
			end

			if along >= 1 then
				return
			end

			RunService.Heartbeat:Wait()
		end
	end)
end

-- writes every ability level from the player level. this is the convert button, and it
-- is also what Derive runs on every change when it is on.
function VoxelPowerService:Convert(player: Player): number
	local tuning = VoxelConfig.Power
	local rank = self:RankFor(self:PlayerLevel(player.UserId))

	for ability in tuning.Abilities do
		player:SetAttribute(ability .. tuning.Suffix, rank)
	end

	return rank
end

-- rating rises in a straight line: Base at level 1, plus PerLevel each level after.
--
-- cells removed is LINEAR in rating -- a radius ability scales as rating^(1/3) and
-- volume goes as the cube, so the two cancel -- which means the ratio between any two
-- levels is exactly the ratio of the craters they leave.
--
-- a line has two degrees of freedom, and the config spends both on the ends of the
-- ladder: level 1 at half the old opening, level MaxLevel above the old top. nothing
-- bends in between, and there is no pivot to keep in step.
--
-- a geometric curve over a hundred levels was tried here and reverted. it put level 1
-- at a thousandth of the top, which is arithmetically what was asked for and in
-- practice pushed the bottom third of the ladder under MinRatio and MinScale, where it
-- was either dead or flat.
function VoxelPowerService:Rating(credit: number?, ability: string): number
	local tuning = VoxelConfig.Power
	local entry = tuning.Abilities[ability] or tuning.Default

	-- an ability marked FromSize is off the rank ladder entirely and reads the body.
	-- falls back to the ladder when character size is switched off, because with no
	-- size to read every player would otherwise sit on one frozen middle value.
	if entry.FromSize and PlayerSize.Enabled then
		return self:SizeRating(credit)
	end

	return entry.Base + entry.PerLevel * (self:Level(credit, ability) - 1)
end

-- power from the body rather than the ladder: AtMinSize at the smallest a character
-- gets, AtMaxSize at the largest, straight line between.
--
-- driven off SizeFor rather than the character's published attribute so it answers
-- for a player with no character loaded -- debris credited to someone who has since
-- died still has to be worth something, and reading a missing rig would score it at
-- the floor.
--
-- normalised against Min and Max rather than against raw scale, so the two ends stay
-- exactly where they are set however the size bands are shaped in between.
function VoxelPowerService:SizeRating(credit: number?): number
	local spec = PlayerSize.Punch
	if not spec then
		return VoxelConfig.Power.Default.Base
	end

	local low, high = PlayerSize.Min, PlayerSize.Max
	local scale = self:SizeFor(self:PlayerLevel(credit))
	local along = if high > low then math.clamp((scale - low) / (high - low), 0, 1) else 0

	return spec.AtMinSize + (spec.AtMaxSize - spec.AtMinSize) * along
end

function VoxelPowerService:Hardness(materialId: number?): number
	local toughness = VoxelConfig.Toughness
	if not materialId or materialId == 0 then
		return toughness.DefaultHardness
	end

	local entry = VoxelPalette.Get(materialId)
	return toughness.Hardness[entry.Material.Name] or toughness.DefaultHardness
end

function VoxelPowerService:Scale(credit: number?, ability: string, materialId: number?, axes: number?): number
	local toughness = VoxelConfig.Toughness
	local tuning = VoxelConfig.Power
	if not toughness.Enabled or not tuning.Enabled then
		return 1
	end

	local ratio = self:Rating(credit, ability) / self:Hardness(materialId)
	if ratio < toughness.MinRatio then
		return 0
	end

	-- axes comes from the ability's own entry unless a caller overrides it, so there is
	-- one place that knows a blade spreads over two dimensions and a crater over three.
	-- it used to be passed at every call site, which left the dev panel guessing 3 for
	-- everything and quietly misreporting the slicer, cutter and pencil.
	local entry = tuning.Abilities[ability]
	local spread = axes or (entry and entry.Axes) or 3

	return math.clamp(ratio ^ (1 / spread), toughness.MinScale, toughness.MaxScale)
end

function VoxelPowerService:Radius(credit: number?, ability: string, base: number, materialId: number?): number
	return base * self:Scale(credit, ability, materialId)
end

-- how many cells a flat-on hit takes out. what a punch is WORTH, without carving.
--
-- THE COMPENSATION IS WHY THIS IS ONE LINE. VoxelDamageService grows the carve radius
-- by craterCompensation and sweepCompensation before it offsets the sphere, precisely
-- so that a weapon's Radius keeps meaning "the radius of the equivalent flat-on bite"
-- whatever profile it is wearing. so whatever the inset and the sweep are doing to the
-- shape, what leaves a flat surface is a hemisphere of Radius * Scale -- and nothing
-- here has to know the profile, or track it when it changes.
--
-- an ESTIMATE OF THE IDEAL, not a count of what a particular hit took. the real carve
-- rounds every boundary cell outward and errs generous by about a tenth, a wall
-- thinner than the radius caps the bite, and a hit near an edge loses the part that
-- was already open air. it is exact enough to PEG one payout to another, which is the
-- only thing it is for -- do not use it to pay for damage that actually happened.
function VoxelPowerService:BiteCells(credit: number?, ability: string, base: number, materialId: number?): number
	local scale = self:Scale(credit, ability, materialId)
	if scale <= 0 then
		return 0
	end

	local radius = base * scale / VoxelConfig.CellSize
	return (2 / 3) * math.pi * radius * radius * radius
end

function VoxelPowerService:RadiusAt(credit: number?, ability: string, base: number, position: Vector3): (number, number)
	local material = self._world:MaterialAt(position)
	return base * self:Scale(credit, ability, material), material
end

function VoxelPowerService:ScaleAt(credit: number?, ability: string, position: Vector3, axes: number?): number
	return self:Scale(credit, ability, self._world:MaterialAt(position), axes)
end

return VoxelPowerService
