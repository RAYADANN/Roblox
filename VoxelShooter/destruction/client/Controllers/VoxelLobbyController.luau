local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local Format = require(Shared.Util.Format)
local Remotes = require(Shared.Remotes.Remotes)
local ButtonJuice = require(script.Parent.Parent.UI.ButtonJuice)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Round = GameCache.Round
local Lobby = GameCache.Lobby

local VoxelLobbyController = {
	Name = "VoxelLobbyController",
}

function VoxelLobbyController:Start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local main = gui:WaitForChild("MainUI", 180)
	local hud = main and main:FindFirstChild("HUD")
	if not hud then
		return
	end

	self:_return(hud)
	self:_warning(hud)

	-- the bank rides the hud snapshot, which is already pushed four times a second.
	-- both features below need it: one to warn, one to say what is at stake
	self:_bindHole()

	Remotes.Unreliable("VoxelHud").OnClientEvent:Connect(function(state)
		self._bank = state.Bank or 0
		self._timeLeft = state.TimeLeft or 0
		self:_refreshWarning()
		self:_refreshReturn()
		self:_refreshHole(state)
	end)

	self:_refreshReturn()
end

-- the return button only exists while there is somewhere to return FROM.
--
-- in the lobby it is a button that puts you where you already are, which reads as
-- broken the first time somebody presses it and nothing happens.
--
-- ridden on the hud snapshot rather than a loop of its own -- that packet already
-- arrives four times a second and the test underneath is a point-in-box against a part
-- the client already has, so this costs nothing next to what it is attached to. a
-- quarter second of lag on a button appearing as you fall down the hole is not
-- something anyone can see.
--
-- NO CHARACTER MEANS HIDDEN, not shown. IsInLobby answers false without a root part,
-- and taking that at face value would flash the button on during every respawn --
-- which is exactly when the player is back in the lobby and it should be gone.
function VoxelLobbyController:_refreshReturn()
	local button = self._returnButton
	if not button then
		return
	end

	local character = Players.LocalPlayer.Character
	local ready = character ~= nil and character:FindFirstChild("HumanoidRootPart") ~= nil

	button.Visible = ready and not self:IsInLobby()
end

-- back to the lobby pad.
--
-- placed on the pad the same way the round's lift does it -- inside the footprint,
-- above the top face -- rather than at the pad's origin, so arriving does not put
-- the character inside the slab or on its lip.
function VoxelLobbyController:_return(hud: Instance)
	local left = hud:FindFirstChild("LeftSide")
	local button = left and left:FindFirstChild("ReturnButton")
	if not button then
		warn("[Lobby] no LeftSide.ReturnButton")
		return
	end

	self._returnButton = button

	-- hidden until the first refresh proves otherwise. the template ships visible, and
	-- starting from that would show it for a moment on every join -- while the player
	-- is standing in the lobby, which is the one place it must never appear.
	button.Visible = false

	ButtonJuice.bind(button)
	button.Activated:Connect(function()
		local spawn = self:_pad()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not spawn or not root then
			return
		end

		-- landed before being moved, not after. the lobby refuses the flight toggle,
		-- so arriving still flying means arriving with no way to stop -- the one
		-- control that ends it is the control being blocked.
		--
		-- local, unlike the round lift's version of this: nothing crosses the wire,
		-- so the movers are gone before the CFrame below is written rather than a
		-- round trip later, and there is nothing left driving position to fight it.
		local flight = ControllerLoader:Get("VoxelFlightController")
		if flight then
			flight:Cancel()
		end
		local leap = ControllerLoader:Get("VoxelLeapController")
		if leap then leap:Cancel() end

		local size = spawn.Size
		local margin = Round.LiftMargin or 4
		root.CFrame = CFrame.new(spawn.CFrame:PointToWorldSpace(Vector3.new(
			(math.random() * 2 - 1) * math.max(size.X * 0.5 - margin, 0),
			size.Y * 0.5 + (Round.LiftHeight or 5),
			(math.random() * 2 - 1) * math.max(size.Z * 0.5 - margin, 0)
		)))
		root.AssemblyLinearVelocity = Vector3.zero
	end)
end

-- the same point-in-box test the server runs, for the same reason.
--
-- the server is the authority and refuses the remote regardless; this exists so the
-- refusal is INSTANT and legible. without it a punch in the lobby plays its whole
-- swing, spawns its vfx, and quietly does nothing -- which reads as the game being
-- broken rather than as a rule.
--
-- the box replicates, so the client can answer this itself and no remote is needed.
function VoxelLobbyController:IsInLobby(): boolean
	local box = self._box
	if not box or not box.Parent then
		local root = Workspace:FindFirstChild("Lobby")
		local functional = root and root:FindFirstChild("Functional")
		box = functional and functional:FindFirstChild(Lobby.Box)
		self._box = box
	end
	if not box then
		return false
	end

	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end

	local point = box.CFrame:PointToObjectSpace(root.Position)
	local half = box.Size * 0.5
	return math.abs(point.X) <= half.X
		and math.abs(point.Y) <= half.Y
		and math.abs(point.Z) <= half.Z
end

-- refused, and said so. rate limited because it is called from held inputs -- a held
-- laser would otherwise print a line every frame
function VoxelLobbyController:Refuse(): boolean
	if not self:IsInLobby() then
		return false
	end

	local now = os.clock()
	if now >= (self._nextRefusal or 0) then
		self._nextRefusal = now + 1.5
		-- THE NOTIFICATION ONLY. no deny sound.
		--
		-- standing in the spawn zone and pressing punch is not a mistake, it is the
		-- most ordinary thing a player does on arriving -- and a buzzer for it reads
		-- as being told off for existing. the line explains the rule; the sound only
		-- ever added a scold to it.
		--
		-- UIDeny is still right for a REFUSED action -- an unaffordable purchase --
		-- where the player asked for something specific and did not get it.
		-- IT USED TO READ "Not in the lobby!", which is the opposite of what is
		-- happening: it fires while the player IS in the lobby, so it told them the
		-- one thing that was not true and left the actual rule unstated.
		local notify = ControllerLoader:Get("VoxelNotifyController")
		if notify then
			notify:Show(Lobby.RefusedMessage or "You can't attack in the spawn zone!", "Deny")
		end
	end
	return true
end

-- the sign floating over the lock hole.
--
-- found BY NAME AT ANY DEPTH from the hole part, because the label sits under an
-- Attachment inside a BillboardGui -- three levels the author is free to rearrange,
-- and a path walk through them would resolve to nil the moment one of them moved.
--
-- SPAWNED, because the lobby streams. the hole is a part in the world like the
-- leaderboards were, and a snapshot lookup at Start loses that race on a real join.
function VoxelLobbyController:_bindHole()
	task.spawn(function()
		local root = Workspace:WaitForChild("Lobby", 20)
		local functional = root and root:WaitForChild("Functional", 20)
		local hole = functional and functional:WaitForChild(Lobby.Hole, 20)
		if not hole then
			warn(`[Lobby] no Functional.{tostring(Lobby.Hole)}, the loading sign is off`)
			return
		end

		local deadline = os.clock() + 20
		local label
		repeat
			local gui = hole:FindFirstChildWhichIsA("BillboardGui", true)
			label = gui and gui:FindFirstChildWhichIsA("TextLabel")
			if not label then
				task.wait(0.2)
			end
		until label or os.clock() > deadline

		if not label then
			warn("[Lobby] the lock hole has no BillboardGui TextLabel, the loading sign is off")
			return
		end

		self._holeLabel = label
	end)
end

-- shown only while the hole is shut.
--
-- TWO STATES, because the hole does not open on a clock -- it opens when the map has
-- finished building. while the intermission estimate lasts it counts down; once that
-- runs out and the map is still going, the number is dropped rather than parked on
-- zero. a timer stuck at 0 reads as a hung server, which is the opposite of the
-- reassurance a loading message is there to give.
function VoxelLobbyController:_refreshHole(state)
	local label = self._holeLabel
	if not label then
		return
	end

	if not state.HoleShut then
		label.Visible = false
		return
	end

	label.Visible = true

	local spec = Lobby.HoleText or {}
	local left = tonumber(state.HoleIn)

	if left and left > 0 then
		label.Text = string.gsub(spec.Countdown or "Map loading... {time}", "{time}", Format.Time(left))
	else
		label.Text = spec.Loading or "Map loading..."
	end
end

function VoxelLobbyController:_pad(): BasePart?
	if self._spawn and self._spawn.Parent then
		return self._spawn
	end
	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			self._spawn = item
			return item
		end
	end
	return nil
end

-- the leave warning.
--
-- shown when the ROBLOX MENU opens, which is the only moment a player is actually
-- about to quit, and only while they are holding a bank -- an unsettled bank is
-- forfeited on leaving, and that is worth one interruption. GuiService.MenuOpened is
-- the hook; there is no way to block the leave itself, so this informs rather than
-- prevents.
function VoxelLobbyController:_warning(hud: Instance)
	local frame = hud.Frames:FindFirstChild("Warning")
	if not frame then
		warn("[Lobby] no Frames.Warning, the leave warning is off")
		return
	end

	self._warn = frame
	self._warnTimer = frame:FindFirstChild("Timer")
	frame.Visible = false

	local okay = frame:FindFirstChild("Okay")
	if okay then
		ButtonJuice.bind(okay)
		okay.Activated:Connect(function()
			frame.Visible = false
		end)
	end

	GuiService.MenuOpened:Connect(function()
		if (self._bank or 0) > 0 and Round.ForfeitOnLeave then
			frame.Visible = true
			self:_refreshWarning()

			-- the menu covers the screen, so the warning behind it may not be seen
			-- at all until they back out. the alarm is what actually carries
			local audio = ControllerLoader:Get("VoxelAudioController")
			if audio then
				audio:Play2D("Alarm")
			end
		end
	end)
end

function VoxelLobbyController:_refreshWarning()
	if not self._warn or not self._warn.Visible then
		return
	end

	-- the bank is only forfeited until the round ends, so the useful number is how
	-- long they would have to stay
	if self._warnTimer and self._warnTimer:IsA("TextLabel") then
		self._warnTimer.Text = `Collect in: {Format.Time(math.max(self._timeLeft or 0, 0))}`
	end

	if (self._bank or 0) <= 0 then
		self._warn.Visible = false
	end
end

return VoxelLobbyController
