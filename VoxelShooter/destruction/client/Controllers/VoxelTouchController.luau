local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Abilities = require(Shared.Config.Abilities)
local GameCache = require(Shared.Config.GameCache)
local Kit = require(Shared.Config.Kit)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Controls = VoxelConfig.Controls
local Mobile = Controls.Mobile

-- which kit slot each on screen action draws its name from. an action not listed here
-- keeps the word the config gives it, because nothing about it changes with the hero.
local SLOT_OF = {
	MovementAbility = "Movement",
	Ability = "Ability",
	Skill = "Skill",
}
local FireMode = Mobile.FireMode or {}

local WAIT = 20

local HOLD = "Hold"
local TOGGLE = "Toggle"


local VoxelTouchController = {
	Name = "VoxelTouchController",
}

function VoxelTouchController:Init()
	self._buttons = {}
	self._byInstance = {}
	self._holding = {}
	self._latched = {}
	self._touches = {}
	self._watched = {}
end

function VoxelTouchController:Start()
	if not UserInputService.TouchEnabled then
		return
	end

	self._input = ControllerLoader:Get("VoxelInputController")
	if not self._input then
		warn("[VoxelTouch] no input controller, the on screen buttons will do nothing")
		return
	end

	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui")
	self._gui = gui

	self:_hideNativeJump(gui)
	self:_bind(gui)
	self:_watchTouches()
	self:_labels()

	-- A LATCH DOES NOT SURVIVE LOSING THE LEVEL THAT EARNED IT.
	--
	-- rebirth drops the level back, so an ability latched on before it is latched on
	-- after -- with the input gate now refusing every shot. the ability does nothing,
	-- the button still reads On, and the deny line reappears every second and a half
	-- until the player thinks to press it again.
	--
	-- it is put down instead. losing the ability and switching it off are the same
	-- event from the player's side.
	player:GetAttributeChangedSignal(VoxelConfig.Power.PlayerLevel.Attribute):Connect(function()
		self:_gate()
	end)

	player.CharacterRemoving:Connect(function()
		self:_releaseAll()
	end)
end

-- clear any latch the player no longer has the level for.
--
-- AN UNKNOWN LEVEL ALLOWS, matching the input controller's gate: LevelOf is nil until
-- the hero loads and Abilities.Locked reads nil as level 1, which would drop a level 40
-- player's laser for the moment after they spawn.
function VoxelTouchController:_gate()
	local level = Abilities.LevelOf(Players.LocalPlayer)
	if level == nil then
		return
	end

	local latched = {}
	for action in self._latched do
		table.insert(latched, action)
	end

	for _, action in latched do
		if Abilities.Locked(level, action) then
			self:ClearLatch(action)
		end
	end
end

-- ROBLOX PUTS THE JUMP BUTTON BACK.
--
-- hiding it once is not enough: the PlayerModule rebuilds its TouchGui on every
-- respawn and again whenever the control mode changes, and the rebuilt button
-- arrives visible. so the button is hidden on sight and a DescendantAdded watcher
-- hides every later one -- that is what "does not come back" costs.
--
-- the character keeps its jump. this only takes away Roblox's button, because the
-- Mobile frame has its own in a place that suits the rest of the layout.
function VoxelTouchController:_hideNativeJump(gui: Instance)
	if not Mobile.HideNativeJump then
		return
	end

	-- hiding it once is not enough, and neither is watching for a NEW one.
	--
	-- Roblox's TouchJump re-enables by writing Visible = true back onto the button it
	-- already has, so a DescendantAdded watcher never sees it happen -- it is a
	-- property change, not a new instance. that is why the button came back on
	-- respawn while a check right after startup read it as hidden.
	--
	-- so each button is also watched for its own Visible turning back on. the write
	-- below re-fires the same signal, and the guard is what stops that being a loop.
	local function hide(inst: Instance)
		if not inst:IsA("GuiObject") or inst.Name ~= "JumpButton" then
			return
		end
		if inst.Visible then
			inst.Visible = false
		end
		if not self._watched[inst] then
			self._watched[inst] = inst:GetPropertyChangedSignal("Visible"):Connect(function()
				if inst.Visible then
					inst.Visible = false
				end
			end)
		end
	end

	local function sweep(root: Instance)
		for _, d in root:GetDescendants() do
			hide(d)
		end
		root.DescendantAdded:Connect(hide)
	end

	local touchGui = gui:FindFirstChild("TouchGui")
	if touchGui then
		sweep(touchGui)
	end

	-- the whole PlayerGui is watched, not only the TouchGui that exists now: on a
	-- respawn the old one is destroyed outright and a new TouchGui appears, so a
	-- watcher bound to the old instance would be watching something that is gone.
	gui.ChildAdded:Connect(function(child)
		if child.Name == "TouchGui" then
			sweep(child)
		end
	end)
end

function VoxelTouchController:_bind(gui: Instance)
	local screen = gui:WaitForChild(Controls.Screen, 180)
	if not screen then
		warn(`[VoxelTouch] no "{Controls.Screen}" screen in PlayerGui, the on screen controls are off`)
		return
	end

	-- at any depth, like the buttons inside it. binding the BUTTONS recursively while
	-- pinning their container to a direct child is the inconsistency that bites:
	-- wrapping the frame in a holder -- which the UI recipe actively encourages -- would
	-- take every on screen control away and warn about a frame that is plainly there.
	local frame = screen:FindFirstChild(Controls.Touch, true)
	if not frame then
		warn(`[VoxelTouch] "{Controls.Screen}" has no "{Controls.Touch}" frame`)
		return
	end
	self._frame = frame

	-- the jump button is ours now, so it has to actually jump.
	--
	-- HELD, not tapped. Activated fires once per tap and drove the humanoid straight
	-- into the Jumping state, which is a FORCED jump -- it does not care whether the
	-- character is on the ground, so tapping the button in mid air jumped again and
	-- spamming it was free flight. holding the flag instead hands the decision back
	-- to the humanoid's own state machine, which refuses in freefall.
	--
	-- the hold is also what makes it match the desktop space bar rather than being a
	-- worse version of it, and while flying it is the climb.
	local jump = frame:FindFirstChild(Mobile.JumpButton, true)
	if jump and jump:IsA("GuiButton") then
		jump.Active = true
		self._byInstance[jump] = { Button = jump, Jump = true }
	elseif Mobile.HideNativeJump then
		warn(`[VoxelTouch] no "{Mobile.JumpButton}" button under "{Controls.Touch}", and the native one is hidden`)
	end

	for action, name in Mobile.Buttons do
		local button = frame:FindFirstChild(name, true)
		if not button or not button:IsA("GuiButton") then
			warn(`[VoxelTouch] no "{name}" button for {action}, that control will do nothing`)
			continue
		end

		local entry = {
			Button = button,
			Action = action,
			Hold = Mobile.Hold[action] == true,
			Aim = Mobile.HoldToAim[action] == true,
			Mode = if FireMode[action] == TOGGLE then TOGGLE else HOLD,
			Label = button:FindFirstChild(Mobile.ToggleLabel, true),
			-- the ability picture sits INSIDE the button; the button's own Image is the
			-- round backing plate every one of them shares. found by class rather than
			-- by name, because they are all just called "ImageLabel".
			Icon = button:FindFirstChildWhichIsA("ImageLabel"),
		}
		-- remembered before anything overwrites it, so an ability that names no icon of
		-- its own puts the authored art back rather than keeping the last hero's
		entry.Authored = entry.Icon and entry.Icon.Image or nil
		self._buttons[action] = entry
		self._byInstance[button] = entry
		self:_applyMode(entry)
	end
end

-- NO BUTTON CONNECTS ANYTHING. every press comes from _watchTouches.
--
-- a GuiObject fires InputBegan again for a moving touch that ENTERS it, so per button
-- handlers could not tell a press from a finger sliding past. lasering and gliding
-- over the jump button fired the jump, and worse, the jump handler overwrote the
-- claim on that finger -- so the lift released the jump and the laser, which had
-- never been released, stayed on for good.
--
-- so a finger is claimed once, where it LANDED, by the one handler that fires exactly
-- once per touch. everything a drag passes over afterwards is scenery.
--
-- all this decides now is whether the button swallows the touch. it is still separate
-- from _bind so a settings menu can change a fire mode mid game.
function VoxelTouchController:_applyMode(entry)
	local button = entry.Button

	-- HOLD TO AIM is the ONLY control that lets the touch through. an active
	-- GuiButton marks the input game-processed and Roblox's touch camera skips
	-- processed input, so the finger holding this one could not also turn the
	-- camera. everything else wants the opposite -- swallowing the touch is what
	-- stops a tap on a button from nudging the view.
	local aiming = entry.Aim and entry.Mode == HOLD
	button.Active = not aiming
	button.AutoButtonColor = not aiming
end

-- a tap on, a tap off, and the ability firing on its own in between.
function VoxelTouchController:_toggleFire(action: string)
	if self._latched[action] then
		self._latched[action] = nil
		self:_press(action, false)
		return
	end

	-- a REFUSED press does not latch. the lobby turns these down, and latching
	-- anyway would leave the button holding an ability that never started -- so the
	-- next tap would read as switching off something that was never on, and it would
	-- take two taps to fire once.
	if self:_press(action, true) then
		self._latched[action] = true
	else
		self:_press(action, false)
	end
end

-- put a latched action down from OUTSIDE the button.
--
-- for an ability that can run out mid use. a toggle latch is a standing instruction to
-- keep firing, and an empty tank does not clear it -- so the ability re-fires the
-- instant the tank refills by any amount, in bursts the player never asked for and
-- cannot stop without finding the button again.
--
-- only the TOGGLE latch. a held press is a finger that is still down and is released
-- by lifting it, and forcing that one off here would leave the touch bookkeeping
-- believing a live finger had gone.
--
-- no-op when not latched, so a caller never has to ask first.
function VoxelTouchController:ClearLatch(action: string)
	if not self._latched[action] then
		return
	end

	self._latched[action] = nil
	self:_press(action, false)
end

-- the fire mode for one action, swapped live. this is the hook a settings menu
-- calls; nothing else in the codebase decides it.
function VoxelTouchController:SetFireMode(action: string, mode: string): boolean
	local entry = self._buttons[action]
	if not entry then
		warn(`[VoxelTouch] no button bound for "{action}", its fire mode cannot be set`)
		return false
	end
	if mode ~= HOLD and mode ~= TOGGLE then
		warn(`[VoxelTouch] "{mode}" is not a fire mode, expected "{HOLD}" or "{TOGGLE}"`)
		return false
	end
	if not entry.Hold then
		warn(`[VoxelTouch] {action} is not a held action, so it has no fire mode`)
		return false
	end
	if entry.Mode == mode then
		return true
	end

	-- the ability is PUT DOWN before the button changes underneath it. a latch left
	-- on across a mode change is an ability still firing with nothing on screen that
	-- can reach it any more.
	self._latched[action] = nil
	self:_press(action, false)

	entry.Mode = mode
	self:_applyMode(entry)
	return true
end

function VoxelTouchController:GetFireMode(action: string): string?
	local entry = self._buttons[action]
	return entry and entry.Mode
end

-- a latch does not survive losing the body that was firing it. respawning with one
-- still set would come back holding an ability the player never re-pressed, and the
-- input controller's own down bookkeeping would agree with it.
function VoxelTouchController:_releaseAll()
	table.clear(self._touches)
	table.clear(self._latched)
	self:_setJump(false)

	local held = {}
	for action in self._holding do
		table.insert(held, action)
	end
	for _, action in held do
		self:_press(action, false)
	end
end

-- the hit tested half of hold to aim.
--
-- a touch that begins inside an inactive button starts its action and keeps it for
-- as long as that finger lives, wherever it travels. the finger is free to drag --
-- that IS the aim -- so the release is tracked by input object rather than by
-- whether it ended over the button, which it usually will not have.
function VoxelTouchController:_watchTouches()
	if not self._frame then
		return
	end

	-- ASK ROBLOX WHAT IS UNDER THE FINGER. do not do the arithmetic.
	--
	-- the arithmetic version compared the touch against AbsolutePosition and added
	-- the topbar inset to line the two up. measured, that was backwards: a touch's
	-- Position is already in AbsolutePosition's space, so the correction pushed the
	-- hit rect 58 pixels below the button and the laser could never be pressed at
	-- all. it read as the button being dead rather than as an offset.
	--
	-- GetGuiObjectsAtPosition is the answer to the exact question being asked, and
	-- it also gets right everything the rect never could -- ZIndex order, clipping,
	-- rotation, a button nested under another screen. an inactive button is still
	-- returned, which is what makes hold to aim work: the touch stays unprocessed
	-- so the stock camera turns from it, and this still knows it was pressed.
	--
	-- the list runs topmost first and includes CHILDREN of the button, so each hit
	-- walks up to the frame looking for one that is bound.
	local function hit(position: Vector3)
		local objects = self._gui:GetGuiObjectsAtPosition(position.X, position.Y)
		for _, object in objects do
			local node: Instance? = object
			while node and node ~= self._frame do
				local entry = self._byInstance[node]
				if entry then
					return entry
				end
				node = node.Parent
			end
		end
		return nil
	end

	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end

		-- the frame is hidden on anything that is not a touchscreen. the lookup above
		-- already skips invisible objects, so this is about the DEVICE rather than
		-- the layout: a laptop with both a mouse and a screen should not be firing
		-- abilities from the on screen controls it is not showing.
		if not self._input:IsTouch() then
			return
		end

		-- ONE CLAIM PER FINGER, and it is never reassigned. a second claim on a live
		-- touch is what let a drag hand the laser's finger to the jump button and
		-- strand the laser on.
		if self._touches[input] ~= nil then
			return
		end

		local entry = hit(input.Position)
		if not entry then
			return
		end
		self._touches[input] = entry

		if entry.Jump then
			self:_setJump(true)
		elseif entry.Hold and entry.Mode == HOLD then
			self:_press(entry.Action, true)
		end
		-- a tap waits for the lift. see release.
	end)

	-- ended AND changed-to-ended both matter: a touch cancelled by the system (a
	-- notification, a call) delivers InputEnded and nothing else, and a held ability
	-- with no release latches on with no way to put it down.
	local function release(input)
		local entry = self._touches[input]
		if not entry then
			return
		end
		self._touches[input] = nil

		if entry.Jump then
			self:_setJump(false)
			return
		end

		if entry.Hold and entry.Mode == HOLD then
			self:_press(entry.Action, false)
			return
		end

		-- a TAP only counts if the finger is still on the button it started on, which
		-- is what Activated used to mean and is worth keeping: sliding off to think
		-- better of it should cancel, not fire.
		if hit(input.Position) == entry then
			if entry.Hold then
				self:_toggleFire(entry.Action)
			else
				self:_tap(entry.Action)
			end
		end
	end
	UserInputService.InputEnded:Connect(release)
	UserInputService.TouchEnded:Connect(function(input)
		release(input)
	end)
end

function VoxelTouchController:_press(action: string, began: boolean): boolean
	if began == (self._holding[action] == true) then
		return false
	end
	self._holding[action] = began or nil
	local fired = self._input:Trigger(action, began)

	-- a HELD ability still carries a state label, and its state is whether the finger
	-- is down AND the press was allowed. the lobby refuses these, and a label that
	-- reads On over an ability nothing is doing is worse than no label -- the player
	-- reads it as broken rather than as a rule.
	--
	-- flight's label comes from the flight controller's own signal instead, because
	-- that one can be turned off by things other than the button: landing, the round
	-- ending, the lobby.
	if Mobile.Toggle[action] and Mobile.Hold[action] then
		self:SetToggle(action, began and fired)
	end

	return fired
end

-- a tap is a press and a release in one, because everything downstream is written
-- against began/ended pairs. sending only the press would leave a toggle's release
-- handler waiting forever, and the input controller's own down bookkeeping would
-- think the action was still held.
function VoxelTouchController:_tap(action: string)
	self._input:Trigger(action, true)
	self._input:Trigger(action, false)
end

-- Jump is a REQUEST, not a command. the humanoid grants it from the states that can
-- jump and ignores it in freefall, which is the whole difference between this and the
-- ChangeState it replaced -- and the whole reason the button could be spammed into
-- flight before.
--
-- it is re-asserted every frame while held, because the humanoid clears the flag as
-- it takes off. without that a held button is one jump; with it, holding jumps again
-- on landing exactly as holding space does.
-- the jump, taken from Parkour World's virtual spacebar, which solved this already.
--
-- ChangeState is INSTANT and unconditional. that is what makes a tap work: there is
-- no flag for the release to take back and no waiting for the humanoid to read one.
-- Humanoid.Jump has neither property -- it is a request read on the humanoid's own
-- step, so a press and a release inside the same frame cancelled each other and the
-- tap did nothing at all.
--
-- what stops it being spammed into free flight is this list, not the engine. the
-- first version called ChangeState with no gate, and every tap in mid air jumped
-- again. asking GetState first is the whole fix, and it is cheap enough to run every
-- frame of a hold.
--
-- Landed is in the list on purpose: it is the state for the moment after touching
-- down, and including it is what lets a HELD button jump again on landing the way
-- holding space does. Climbing is here so a truss is not a dead end -- it cannot be
-- exploited, since reaching it needs contact with something to climb.
local JUMP_STATES = {
	[Enum.HumanoidStateType.Running] = true,
	[Enum.HumanoidStateType.RunningNoPhysics] = true,
	[Enum.HumanoidStateType.Landed] = true,
	[Enum.HumanoidStateType.Climbing] = true,
}

function VoxelTouchController:_tryJump(): boolean
	local humanoid = self:_humanoid()
	if not humanoid or not JUMP_STATES[humanoid:GetState()] then
		return false
	end

	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	return true
end

function VoxelTouchController:_setJump(down: boolean)
	if down and not self._jumpHeld then
		local leap = ControllerLoader:Get("VoxelLeapController")
		if leap then leap:Jump() end
	end
	self._jumpHeld = down or nil

	if not down then
		if self._jumpStep then
			self._jumpStep:Disconnect()
			self._jumpStep = nil
		end
		return
	end

	-- the tap, answered on the press itself and not on some later frame
	self:_tryJump()

	if self._jumpStep then
		return
	end

	-- and the hold, which is the same gated attempt every frame. it costs one
	-- GetState on a frame where the answer is no, and nothing else -- no flag is
	-- left set, so releasing the button has nothing to undo.
	self._jumpStep = RunService.Heartbeat:Connect(function()
		self:_tryJump()
	end)
end

function VoxelTouchController:IsJumpHeld(): boolean
	return self._jumpHeld == true
end

function VoxelTouchController:_humanoid(): Humanoid?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- the state labels on the buttons that carry one, driven from the same signals the
-- desktop rows use so the two can never disagree about whether flight is on.
function VoxelTouchController:_labels()
	local player = Players.LocalPlayer
	local function movement()
		local entry = self._buttons.MovementAbility
		if entry then
			self:_press("MovementAbility", false)
			entry.Hold = require(Shared.Config.Kit).Is(player, "Movement", "Leap")
			entry.Mode = HOLD
			self:_applyMode(entry)
		end
		-- THE ABILITY BUTTON IS A TAP FOR THE GRAB, not a latch.
		--
		-- the action ships as a Toggle for the laser, which is a beam you hold on. the
		-- grab is a press with a consequence, and a latched button for it reads as being
		-- stuck on -- which is the toggling that was asked to go away.
		local ability = self._buttons.Ability
		if ability then
			local grabbing = require(Shared.Config.Kit).Is(player, "Ability", "Grab")
			self:_press("Ability", false)
			ability.Hold = not grabbing
			ability.Mode = HOLD
			self:_applyMode(ability)
		end
		self:SetToggle("Ability", false)

		self:SetToggle("MovementAbility", false)

		-- the icons ride the same refresh: a hero change swaps which ability is on the
		-- button, and the picture has to move with the name rather than a beat later
		self:_heroIcons()
	end
	-- BOTH ATTRIBUTES: the session override, and the equipped hero. either one changes
	-- whether this button is a hold or a tap, and a button left in the wrong mode reads
	-- as an input that does not respond.
	player:GetAttributeChangedSignal(VoxelConfig.Leap.MovementAttribute):Connect(movement)
	player:GetAttributeChangedSignal(GameCache.Heroes.Attribute):Connect(movement)
	movement()
	-- every label starts at Off FIRST, so the authored placeholder text is replaced
	-- on the way in and nothing reaches the player reading whatever was typed into it
	-- in the explorer. the live sources are wired after, and overwrite it.
	for action in Mobile.Toggle do
		self:SetToggle(action, false)
	end

	local flight = ControllerLoader:Get("VoxelFlightController")
	if flight and flight.ActiveChanged then
		flight.ActiveChanged:Connect(function(active: boolean)
			self:SetToggle("MovementAbility", active)
		end)
		self:SetToggle("MovementAbility", flight:IsActive())
	end

	self:_shiftLockIcon()
end

-- the shift lock button wears its own state.
--
-- it had no state at all before: the button was authored with one image and nothing
-- ever wrote it, so it showed the unlocked padlock the whole time shift lock was on.
--
-- THE OFF IMAGE IS THE AUTHORED ONE, read once here rather than named in config, so
-- restyling the button in Studio needs no code change -- see Mobile.ShiftLockOnImage.
function VoxelTouchController:_shiftLockIcon()
	local entry = self._buttons["ShiftLock"]
	local button = entry and entry.Button
	if not button or not button:IsA("ImageButton") or not Mobile.ShiftLockOnImage then
		return
	end

	local off = button.Image
	local function draw(on: boolean)
		button.Image = if on then Mobile.ShiftLockOnImage else off
	end

	self._input.ShiftLockChanged:Connect(draw)
	draw(self._input:IsShiftLocked())
end

-- the picture on each slot-backed touch button, for whichever hero is equipped.
--
-- driven off the same SLOT_OF map the captions use, so an action with no kit slot is
-- left alone entirely -- Punch and ShiftLock are the same button whoever is holding it.
-- a caption this action is wearing for a reason of ITS OWN, which wins over the kit's.
--
-- the kit can say which ability is on a button; it cannot say what that ability is
-- doing right now. the grab uses this to read "Punch to Throw!" while the player's
-- hands are full -- a state Kit.Caption has no way to know about.
--
-- nil clears it and the kit caption comes back.
function VoxelTouchController:Override(action: string, text: string?)
	self._overrides = self._overrides or {}
	if self._overrides[action] == text then
		return
	end
	self._overrides[action] = text
	self:SetToggle(action, (self._toggleOn and self._toggleOn[action]) or false)
end

function VoxelTouchController:_heroIcons()
	local player = Players.LocalPlayer
	for action, slot in SLOT_OF do
		local entry = self._buttons[action]
		if entry and entry.Icon then
			entry.Icon.Image = Kit.Icon(player, slot) or entry.Authored or entry.Icon.Image
		end
	end
end

function VoxelTouchController:SetToggle(action: string, on: boolean)
	local entry = self._buttons[action]
	local word = Mobile.Toggle[action]
	if not entry or not entry.Label or not word then
		return
	end
	if not entry.Label:IsA("TextLabel") then
		return
	end

	-- THE ABILITY NAMES ITSELF. this was a hardcoded "is it leap", which meant the
	-- ability button went on saying Laser for a hero carrying the grab -- and the same
	-- branch would have been needed again for every slot and every new ability.
	--
	-- the caption is built in Kit so this and the desktop row cannot disagree about it.
	-- remembered so an override can re-render this row without being told the state
	self._toggleOn = self._toggleOn or {}
	self._toggleOn[action] = on

	local slot = SLOT_OF[action]
	entry.Label.Text = (self._overrides and self._overrides[action])
		or (slot and Kit.Caption(Players.LocalPlayer, slot, on))
		or `{word} ({on and "On" or "Off"})`

	local colour = Mobile.ToggleColor
	if colour then
		entry.Label.TextColor3 = if on then colour.On else colour.Off
	end
end

return VoxelTouchController
