local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Abilities = require(Shared.Config.Abilities)
local GameCache = require(Shared.Config.GameCache)
local Signal = require(Shared.Util.Signal)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Controls = VoxelConfig.Controls
local Lobby = GameCache.Lobby

local KEYBOARD = "Keyboard"
local GAMEPAD = "Gamepad"
local TOUCH = "Touch"

local FAMILY = {
	[Enum.UserInputType.Keyboard] = KEYBOARD,
	[Enum.UserInputType.MouseButton1] = KEYBOARD,
	[Enum.UserInputType.MouseButton2] = KEYBOARD,
	[Enum.UserInputType.MouseButton3] = KEYBOARD,
	[Enum.UserInputType.MouseMovement] = KEYBOARD,
	[Enum.UserInputType.MouseWheel] = KEYBOARD,
	[Enum.UserInputType.Touch] = TOUCH,
	[Enum.UserInputType.Gamepad1] = GAMEPAD,
	[Enum.UserInputType.Gamepad2] = GAMEPAD,
	[Enum.UserInputType.Gamepad3] = GAMEPAD,
	[Enum.UserInputType.Gamepad4] = GAMEPAD,
	[Enum.UserInputType.Gamepad5] = GAMEPAD,
	[Enum.UserInputType.Gamepad6] = GAMEPAD,
	[Enum.UserInputType.Gamepad7] = GAMEPAD,
	[Enum.UserInputType.Gamepad8] = GAMEPAD,
}

local VoxelInputController = {
	Name = "VoxelInputController",
}

function VoxelInputController:Init()
	self._binds = {}
	self._down = {}

	-- the exclusive groups, flattened to action -> everything it conflicts with, so
	-- the press path is one table lookup rather than a walk of every group.
	self._exclusive = {}
	for _, group in Controls.Exclusive or {} do
		for _, action in group do
			local others = {}
			for _, peer in group do
				if peer ~= action then
					table.insert(others, peer)
				end
			end
			self._exclusive[action] = others
		end
	end
	self._device = KEYBOARD
	self._move = Vector2.zero
	self._pad = Enum.UserInputType.Gamepad1
	self.DeviceChanged = Signal.new()
	self.ShiftLockChanged = Signal.new()
	self._shiftLock = false
	self._suspended = false
end

function VoxelInputController:Start()
	self._settings = UserSettings():GetService("UserGameSettings")

	-- the starting device, before anything has been pressed. a console has no
	-- keyboard to fall back to, so the ten foot interface answers on its own; on a
	-- desktop a pad that is already plugged in wins, since nobody connects one and
	-- then reaches for the mouse.
	if GuiService:IsTenFootInterface() or #UserInputService:GetConnectedGamepads() > 0 then
		self._device = GAMEPAD
	elseif not UserInputService.KeyboardEnabled and UserInputService.TouchEnabled then
		self._device = TOUCH
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		self:_observe(input.UserInputType)
		if processed then
			return
		end
		self:_dispatch(input, true)
	end)

	-- release is NOT gated on processed. a button pressed on the world and released
	-- over a piece of UI still has to end its action, or a held ability latches on
	-- and the player cannot put it down.
	UserInputService.InputEnded:Connect(function(input)
		self:_dispatch(input, false)
	end)

	-- the left stick, cached rather than polled. GetGamepadState builds a table of
	-- every input on the pad and this would be reading it once a frame from the
	-- flight loop; the events already carry the position.
	UserInputService.InputChanged:Connect(function(input)
		if input.KeyCode ~= Controls.Gamepad.Move then
			return
		end

		local raw = Vector2.new(input.Position.X, input.Position.Y)
		if raw.Magnitude < Controls.Gamepad.Deadzone then
			self._move = Vector2.zero
			return
		end

		-- only a real push counts as using the pad. a stick reporting drift is not
		-- somebody reaching for the controller, and treating it as such would take
		-- the prompts off a player who is on the mouse.
		self._move = raw
		self:_observe(input.UserInputType)
	end)

	-- the whole point of the feature: pick up a pad mid game and every prompt on
	-- screen turns into that pad's buttons, without pressing anything first.
	UserInputService.GamepadConnected:Connect(function()
		self:_use(GAMEPAD)
	end)

	UserInputService.GamepadDisconnected:Connect(function()
		if #UserInputService:GetConnectedGamepads() == 0 then
			self:_use(if UserInputService.KeyboardEnabled then KEYBOARD else TOUCH)
		end
	end)

	-- and the way back. moving the mouse counts, so putting the pad down and taking
	-- hold of the mouse flips the prompts before the first click rather than after.
	UserInputService.LastInputTypeChanged:Connect(function(kind)
		self:_observe(kind)
	end)

	self:Bind("ShiftLock", function()
		if not self:_native("ShiftLock") then
			self:ToggleShiftLock()
		end
	end)

	self:_backpack()
end

-- the shoulder button is the movement ability, not a tool cycler.
--
-- Roblox's Backpack owns ButtonR1 and ButtonL1 whenever it is enabled, and that
-- binding cannot be lifted -- UnbindCoreAction is RobloxScript only. so the whole
-- hotbar is switched off while a pad is in use, which is the only lever there is.
-- it comes back the moment the player touches the mouse, so a desktop player who
-- picked up a controller has not lost anything permanently.
function VoxelInputController:_backpack()
	if not Controls.HideBackpackOnGamepad then
		return
	end

	local ok, err = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, self._device ~= GAMEPAD)
	end)

	if not ok then
		warn(`[VoxelInput] could not set the backpack: {err}`)
		return
	end

	-- and put down whatever was in hand on the way in.
	--
	-- otherwise a player holding a tool when they pick up a pad is stuck with it:
	-- the hotbar that would let them put it down is the thing that just went away,
	-- and the punch is behind it. that is a dead end reachable by accident.
	if self._device ~= GAMEPAD then
		return
	end

	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
end

-- true when the platform already owns this binding and we must keep our hands off
-- it. shift on a keyboard is the case that exists: Roblox's own mouse lock is on
-- that key, so a second toggle here would cancel it out on every press. the row
-- still appears on screen, because advertising a key is not the same as owning it.
function VoxelInputController:_native(action: string): boolean
	local binding = Controls.Actions[action]
	if not binding then
		return false
	end
	-- three families, three answers. this used to fall through to the keyboard flag
	-- for anything that was not a pad, which quietly made touch inherit
	-- KeyboardNative -- so shift lock on a phone deferred to a native toggle that
	-- does not exist on a touchscreen, and the button did nothing.
	if self._device == GAMEPAD then
		return binding.GamepadNative == true
	elseif self._device == TOUCH then
		return binding.TouchNative == true
	end
	return binding.KeyboardNative == true
end

-- whether another action in this one's exclusive group is currently held.
--
-- checked on the PRESS only, and before _down is written, so a refused action never
-- begins at all -- its later release then falls out of the "a release with nothing
-- held is not a release" guard on its own and needs no unwinding.
--
-- refusing the newcomer rather than interrupting the incumbent is deliberate: a held
-- laser cut short by a punch would leave its beam owing a release that nothing is
-- going to send, and the ability would stay lit with no button holding it.
function VoxelInputController:_blocked(action: string): boolean
	for _, other in self._exclusive[action] or {} do
		if self._down[other] then
			return true
		end
	end
	return false
end

function VoxelInputController:SetSuspended(on: boolean)
	self._suspended = on == true
end

function VoxelInputController:IsSuspended(): boolean
	return self._suspended == true
end

function VoxelInputController:Device(): string
	return self._device
end

function VoxelInputController:IsGamepad(): boolean
	return self._device == GAMEPAD
end

function VoxelInputController:IsTouch(): boolean
	return self._device == TOUCH
end

-- fire an action from something that is not a key or a button on a pad.
--
-- the on screen controls need exactly this: a tap on the Mobile frame has to reach
-- the same handlers a keypress does, and go through the same lobby gate on the way.
-- routing it here rather than letting the touch controller call the weapon and
-- flight controllers directly is what keeps ONE definition of what an action does.
--
-- the down bookkeeping is shared with _dispatch, so a held button released while
-- the finger is somewhere else still ends the action exactly once.
function VoxelInputController:Trigger(action: string, began: boolean): boolean
	if not Controls.Actions[action] then
		warn(`[VoxelInput] Trigger called for unknown action "{action}"`)
		return false
	end

	if not began and not self._down[action] then
		return false
	end

	-- the on screen buttons answer to the same rule as a key or a trigger. returning
	-- false here is what stops the touch controller latching a toggled ability it was
	-- never allowed to start.
	if began and self:_blocked(action) then
		return false
	end

	self._down[action] = began or nil
	local fired = self:_fire(action, began)
	if began and not fired then
		self._down[action] = nil
	end
	return fired
end

-- whether the player has a cursor to aim with, which is the question anything
-- pointing at the world actually wants answered.
--
-- it is not "is this a gamepad". touch has no cursor either -- GetMouseLocation on
-- a phone reports wherever the last tap landed, or the corner of the screen before
-- the first one -- so asking about the pad specifically would have aimed mobile at
-- the top left of the world until somebody touched the screen.
function VoxelInputController:UsesCursor(): boolean
	return self._device == KEYBOARD
end

-- the KeyCode currently driving an action on the device in use, which is what a
-- prompt has to show. nil means the action has no binding on this device.
function VoxelInputController:KeyFor(action: string): any
	local binding = Controls.Actions[action]
	if not binding then
		return nil
	end
	return if self._device == GAMEPAD then binding.Gamepad else binding.Keyboard
end

function VoxelInputController:IsDown(action: string): boolean
	return self._down[action] == true
end

-- began fires on press, ended on release. an action with Hold = false in the config
-- still reports both, because a toggle wanting to know about the release is cheaper
-- than a second binding table for the ones that do.
function VoxelInputController:Bind(action: string, began: (() -> ())?, ended: (() -> ())?)
	if not Controls.Actions[action] then
		warn(`[VoxelInput] no binding named "{action}" in VoxelConfig.Controls`)
		return
	end

	local list = self._binds[action]
	if not list then
		list = {}
		self._binds[action] = list
	end
	list[#list + 1] = { Began = began, Ended = ended }
end

-- the left stick, as a direction. X is strafe, Y is forward.
--
-- zero on anything that is not a pad, so a caller can add it in unconditionally
-- without asking what the player is holding.
function VoxelInputController:Move(): Vector2
	if self._device ~= GAMEPAD then
		return Vector2.zero
	end
	return self._move
end

-- the analog triggers report as buttons here, which is what makes this usable for
-- anything held rather than tapped.
function VoxelInputController:IsButtonDown(key: Enum.KeyCode): boolean
	if self._device ~= GAMEPAD then
		return false
	end

	local ok, down = pcall(function()
		return UserInputService:IsGamepadButtonDown(self._pad, key)
	end)
	return ok and down == true
end

function VoxelInputController:_observe(kind: Enum.UserInputType)
	local family = FAMILY[kind]
	if not family then
		return
	end

	-- which pad is driving, for the button queries. a second controller joining
	-- mid session takes over by being the one that moved.
	if family == GAMEPAD then
		self._pad = kind
	end

	self:_use(family)
end

function VoxelInputController:_use(device: string)
	if self._device == device then
		return
	end
	self._device = device
	self:_backpack()
	self.DeviceChanged:Fire(device)
end

-- an action matches on UserInputType OR KeyCode, never on KeyCode alone.
--
-- a mouse button arrives as a UserInputType with KeyCode Unknown, and every key on
-- the board arrives as UserInputType.Keyboard with the KeyCode that matters. reading
-- one field would have made the punch unbindable to the mouse or every keyboard
-- action fire on every key.
function VoxelInputController:_dispatch(input, began: boolean)
	local gamepad = FAMILY[input.UserInputType] == GAMEPAD

	-- A TOUCHSCREEN STARTS NOTHING FROM HERE.
	--
	-- the keyboard column is what anything that is not a pad gets matched against,
	-- and the punch's keyboard binding is MouseButton1 -- which is what a tap on the
	-- world arrives as once Roblox emulates a click from it. so dragging a finger to
	-- turn the camera read as an attack on whatever happened to be under it, and the
	-- player could not look around without firing.
	--
	-- on a phone every action comes in through Trigger from the on screen buttons and
	-- there is deliberately no second way in. the PRESS only: a release is left to
	-- fall through to the _down check below, which drops it anyway when nothing is
	-- held, and blocking it outright would strand a held ability on a device that had
	-- a mouse and a touchscreen both.
	if began and not gamepad and self._device == TOUCH then
		return
	end

	-- Mouse1 is the gun in this place. The punch binding is the same button, and
	-- letting both through fires a fist crater on every shot.
	if workspace:GetAttribute("ShooterMode") == true and input.UserInputType == Enum.UserInputType.MouseButton1 then
		return
	end

	for action, binding in Controls.Actions do
		local wanted = if gamepad then binding.Gamepad else binding.Keyboard
		if wanted == nil then
			continue
		end

		local matched = if typeof(wanted) == "EnumItem" and wanted.EnumType == Enum.UserInputType
			then input.UserInputType == wanted
			else input.KeyCode == wanted

		if not matched then
			continue
		end

		-- a release with nothing held is not a release. respawning, alt tabbing and
		-- binding mid press all deliver one, and letting it through ends an action
		-- that never began.
		if not began and not self._down[action] then
			continue
		end

		if began and self:_blocked(action) then
			continue
		end

		-- FIRED UNCONDITIONALLY, INTO A LOCAL. written as `if began and not self:_fire()`
		-- the and short circuits on a release and _fire is never called at all -- so no
		-- Ended handler runs, nothing clears its held flag, and a weapon with Hold set
		-- punches forever off one click.
		self._down[action] = began or nil
		local fired = self:_fire(action, began)
		if began and not fired then
			self._down[action] = nil
		end
	end
end

-- returns whether the action actually reached its handlers, which is false when the
-- lobby refused it or when the player has not levelled into it yet. an on screen
-- button needs that answer: its state label would otherwise read On for an ability
-- that was just turned down, which is a lie drawn on the screen rather than a rule
-- being explained.
--
-- BOTH CALLERS UNDO _down ON A REFUSAL. they write it before calling in so a handler
-- can read it, then clear it if this returns false -- otherwise a refused press stays
-- recorded as held, and the exclusive groups take that at its word: press the laser
-- below its level and the punch is blocked by a laser that never started. the release
-- that would have cleared it is discarded too, by the "a release with nothing held is
-- not a release" guard, so it stuck until the next successful press.
--
-- this was already true of the lobby refusal and simply took standing in the spawn
-- zone to see. the level gate would have made it a daily occurrence for anyone under
-- level 20.
function VoxelInputController:_fire(action: string, began: boolean): boolean
	local list = self._binds[action]
	if not list then
		return true
	end

	-- refused at the INPUT, before any handler runs, so nothing plays a swing or
	-- spawns vfx for an action the server is going to reject anyway. the alternative
	-- reads as the game being broken rather than as a rule.
	--
	-- the PRESS only. a release must always get through: an ability begun outside and
	-- carried into the lobby has to be allowed to end, or its state sticks on.
	if began and Lobby.BlockedActions[action] then
		local lobby = ControllerLoader:Get("VoxelLobbyController")
		if lobby and lobby:Refuse() then
			return false
		end
	end

	-- and the same for an ability the player has not levelled into yet.
	--
	-- HERE rather than in the flight and weapon controllers, for the reason the lobby
	-- check is here: this is where every input path meets. a key, a gamepad button and
	-- an on-screen button all arrive at _fire, so one gate covers all three and a
	-- fourth input added later cannot route around it.
	--
	-- the PRESS only, exactly like the lobby gate above -- a release has to get
	-- through or an ability that was legal when it started can never be turned off.
	if began and self._suspended then
		return false
	end

	if began and self:_locked(action) then
		return false
	end

	for _, bind in list do
		local callback = if began then bind.Began else bind.Ended
		if callback then
			local ok, err = pcall(callback)
			if not ok then
				warn(`[VoxelInput] {action} {began and "began" or "ended"} handler error: {err}`)
			end
		end
	end

	return true
end

-- whether this action is still locked, saying so once if it is.
--
-- the level comes off the replicated Player attribute rather than the hud snapshot, so
-- this side and the server are reading the same number rather than two that agree
-- until one of them is late.
--
-- AN UNKNOWN LEVEL ALLOWS. LevelOf is nil until the hero loads, and treating that as
-- level 1 would refuse a level 40 player's abilities for the first moments after they
-- spawn. the server refuses anything genuinely not earned, so being wrong this way
-- costs a swing that does nothing -- being wrong the other way locks a player out of
-- an ability they own, which is the failure they would actually report.
function VoxelInputController:_locked(action: string): boolean
	if action == "MovementAbility" and not require(Shared.Config.Kit).Is(Players.LocalPlayer, "Movement", "Flight") then return false end
	-- an anime ultimate is gated by its charge meter, not by level
	if action == "Ability" and require(Shared.Config.HeroKits).Casts[require(Shared.Config.Kit).Slot(Players.LocalPlayer, "Ability") or ""] then return false end
	-- an anime ultimate is gated by its CHARGE, not by level
	if action == "Ability" and require(Shared.Config.HeroKits).Casts[require(Shared.Config.Kit).Slot(Players.LocalPlayer, "Ability") or ""] then return false end
	local level = Abilities.LevelOf(Players.LocalPlayer)
	if level == nil then
		return false
	end

	local spec = Abilities.Locked(level, action)
	if not spec then
		return false
	end

	-- rate limited per action, because these come from HELD inputs -- a held laser
	-- would otherwise queue the same line every frame. the notification strip dedupes
	-- and counts too, so without this the player would watch it climb to (x200).
	local now = os.clock()
	self._refusedAt = self._refusedAt or {}
	if now >= (self._refusedAt[action] or 0) then
		self._refusedAt[action] = now + 1.5

		local notify = ControllerLoader:Get("VoxelNotifyController")
		if notify then
			notify:Show(Abilities.Message(spec, Players.LocalPlayer), "Deny")
		end

		local audio = ControllerLoader:Get("VoxelAudioController")
		if audio then
			audio:Play2D("UIDeny")
		end
	end

	return true
end

-- shift lock on a pad, since there is no native one to defer to.
--
-- RotationType is the half of shift lock that matters here: the character faces
-- where the camera faces instead of where it is walking, which is what makes aiming
-- an ability sideways work at all. it does not bring the over the shoulder camera
-- offset with it -- that lives in Roblox's own mouse lock and is not exposed.
--
-- on keyboard this is never called. shift lock there is Roblox's, already on shift,
-- and a second toggle on the same key would fight it every press.
function VoxelInputController:ToggleShiftLock()
	self:SetShiftLock(not self._shiftLock)
end

function VoxelInputController:SetShiftLock(on: boolean)
	if self._shiftLock == on then
		return
	end
	self._shiftLock = on

	local settings = self._settings
	if settings then
		settings.RotationType = if on
			then Enum.RotationType.CameraRelative
			else Enum.RotationType.MovementRelative
	end

	self.ShiftLockChanged:Fire(on)
end

function VoxelInputController:IsShiftLocked(): boolean
	return self._shiftLock
end

return VoxelInputController
