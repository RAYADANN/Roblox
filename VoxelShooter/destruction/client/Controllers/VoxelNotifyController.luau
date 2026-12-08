local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local Remotes = require(Shared.Remotes.Remotes)
local Motion = require(script.Parent.Parent.UI.Motion)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Config = GameCache.Notifications or { Duration = 3, Max = 4, DedupeWindow = 4 }

local VoxelNotifyController = {
	Name = "VoxelNotifyController",
}

-- the transient message strip.
--
-- ONE hidden label in the template, cloned per slot. the labels the UI author left
-- in there were scratch copies of the same thing, not per-slot art -- cloning is the
-- right call precisely because nothing about slot two differs from slot one.
--
-- cloned rather than built, so the strip keeps whatever font, stroke and sizing was
-- authored and none of it lives in code.
function VoxelNotifyController:Start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local main = gui:WaitForChild("MainUI", 180)
	local hud = main and main:FindFirstChild("HUD")
	local frame = hud and hud:FindFirstChild("Notifications")
	if not frame then
		warn("[Notify] no HUD.Notifications, messages will not show")
		return
	end

	local template = frame:FindFirstChild("Template") or frame:FindFirstChildWhichIsA("TextLabel")
	if not template then
		warn("[Notify] HUD.Notifications holds no TextLabel to clone as a slot")
		return
	end
	template.Visible = false

	-- THE CONTAINER IS SHOWN HERE, and this is the whole feature working or not.
	--
	-- it ships Visible = false -- the only frame under HUD that does -- so every slot
	-- this controller shows was being drawn inside a hidden parent. nothing errored,
	-- the labels reported Visible = true when asked, and the strip was simply never on
	-- screen. checking a child's own flag is not evidence it renders; the parent chain
	-- is part of the answer and I verified the wrong half of it for most of a session.
	--
	-- asserted rather than assumed, so it does not matter which state the template is
	-- saved in next. the frame has BackgroundTransparency 1 and no border, so an empty
	-- strip draws nothing of its own.
	frame.Visible = true

	self._pool = {}
	for index = 1, Config.Max do
		local label = template:Clone()
		label.Name = "Slot" .. index
		label.Visible = false
		label.Parent = frame
		table.insert(self._pool, label)
	end

	-- LayoutOrder drives the UIListLayout, so a slot can be moved to the bottom of
	-- the strip without touching its position
	self._active = {}
	self._order = 0

	-- labels currently shrinking away, and the token each shrink was started with. a
	-- reclaimed label is removed from here, which is what stops its own tween hiding
	-- it a moment after it has been re-shown.
	self._fading = {}

	Remotes.Event("VoxelNotify").OnClientEvent:Connect(function(text, kind)
		if type(text) == "string" then
			self:Show(text, type(kind) == "string" and kind or nil)
		end
	end)
end

-- the colour a kind paints a label, applied to the text and its stroke together.
--
-- written on every show rather than once at clone time, because slots are RECYCLED --
-- the label that just said "You can't afford this!" in red is the same instance the
-- next message gets, and a kind that only set colour on creation would leave a
-- success line reading red.
-- the style a kind resolves to, or nil when styling is switched off entirely.
--
-- pulled out because the SOUND needs the same answer the colour does -- resolving it
-- twice, in two places, is how the two would eventually disagree about what "Special"
-- means.
local function styleFor(kind: string?)
	local styles = Config.Styles
	if not styles then
		return nil
	end
	return styles[kind or ""] or styles[Config.DefaultStyle or "Deny"]
end

local function paint(label: TextLabel, kind: string?)
	local style = styleFor(kind)
	if not style then
		return
	end

	label.TextColor3 = style.Text
	local stroke = label:FindFirstChildWhichIsA("UIStroke")
	if stroke and style.Stroke then
		stroke.Color = style.Stroke
	end
end

-- show a message, or bump the one already saying it.
--
-- the count is the reason this is not just "grab a free label": pressing an
-- unaffordable button four times should read "You can't afford this! (x4)", not
-- print the same line four times and look broken.
--
-- kind is the COLOUR -- "Good", "Deny" or "Special" -- and nothing else about the
-- label. see GameCache.Notifications.Styles.
function VoxelNotifyController:Show(text: string, kind: string?)
	if not self._pool then
		return
	end

	local now = os.clock()

	-- keyed on the TEXT alone, so the same words repeated stay one line whatever kind
	-- they arrive as. two callers sending identical words in different colours is not
	-- a case worth splitting a slot over, and the count is what the player is reading.
	local existing = self._active[text]
	if existing and now < existing.Until then
		existing.Count += 1
		existing.Until = now + Config.DedupeWindow
		existing.Label.Text = `{text} (x{existing.Count})`
		paint(existing.Label, kind or existing.Kind)

		-- a PUNCH, not the full pop. the line is already there and only its count
		-- changed -- re-playing the arrival would read as a new message every time,
		-- which is the exact thing the counter exists to avoid.
		Motion.punch(existing.Label, 1.08)

		-- the sound DOES replay, unlike the pop. pressing an unaffordable button four
		-- times should buzz four times -- that is the feedback that the press
		-- registered at all, and without it a repeat is silent and reads as the button
		-- being dead. the cooldown below is what stops it machine-gunning.
		self:_sound(kind or existing.Kind)

		self:_arm(text, existing)
		return
	end

	local label = self:_slot()
	if not label then
		return
	end

	self._order += 1
	label.LayoutOrder = self._order
	label.Text = text
	paint(label, kind)
	label.Visible = true

	-- POPPED IN from small. the strip is a stack and several lines share the eye at
	-- once, so growing in is what marks this one as the new one without shoving the
	-- others around.
	Motion.popIn(label, Config.PopFrom or 0.55)
	self:_sound(kind)

	local entry = { Label = label, Count = 1, Until = now + Config.DedupeWindow, Text = text, Kind = kind }
	self._active[text] = entry
	self:_arm(text, entry)
end

-- a free slot, or the oldest one recycled.
--
-- recycling rather than dropping the message, because the newest line is the one the
-- player just caused and is the one they are looking for
function VoxelNotifyController:_slot(): TextLabel?
	local shown = 0
	for _ in self._active do
		shown += 1
	end

	if shown < math.min(Config.Max, #self._pool) then
		for _, label in self._pool do
			if not label.Visible then
				return label
			end
		end

		-- nothing genuinely free, but something is on its way out. taken back rather
		-- than dropping the message: a burst arriving as the last one fades is exactly
		-- when the newest line matters, and the alternative is silence.
		for _, label in self._pool do
			if self._fading[label] then
				self:_reclaim(label)
				return label
			end
		end
	end

	local oldestText, oldest
	for key, entry in self._active do
		if not oldest or entry.Label.LayoutOrder < oldest.Label.LayoutOrder then
			oldest, oldestText = entry, key
		end
	end
	if oldestText then
		self:_retire(oldestText)
		return oldest.Label
	end
	return nil
end

-- one timer per message, re-armed on every repeat.
--
-- the token is what makes re-arming work: an earlier delay still fires, sees it is
-- no longer the current one and does nothing, so a repeated message does not vanish
-- on the ORIGINAL message's schedule.
function VoxelNotifyController:_arm(text: string, entry)
	entry.Token = (entry.Token or 0) + 1
	local token = entry.Token

	task.delay(Config.Duration, function()
		local current = self._active[text]
		if current == entry and current.Token == token then
			self:_retire(text)
		end
	end)
end

-- SHRINKS AWAY rather than blinking off.
--
-- the label is still Visible for the length of the shrink, which matters more than it
-- looks: _slot picks free labels by `not Visible`, so a fading one is correctly not
-- handed out mid-animation -- and _fading below is what lets it be RECLAIMED anyway
-- when every slot is busy leaving at once.
function VoxelNotifyController:_retire(text: string)
	local entry = self._active[text]
	if not entry then
		return
	end
	self._active[text] = nil

	local label = entry.Label
	local scale = Motion.scale(label)
	local base = Motion.baseScale(label, scale)

	local token = (self._fadeToken or 0) + 1
	self._fadeToken = token
	self._fading[label] = token

	local tween = Motion.play(scale, { Scale = base * (Config.HideTo or 0.25) }, TweenInfo.new(Config.HideTime or 0.16))
	tween.Completed:Once(function()
		-- checked on landing. the slot may have been reclaimed and re-shown while this
		-- was playing, and hiding it then would blank a line that had just arrived --
		-- the same trap the panel close has.
		if self._fading[label] == token then
			self._fading[label] = nil
			label.Visible = false
			scale.Scale = base
		end
	end)
end

-- the sting for a kind, thinned so a burst is a message rather than a chord.
--
-- ONE COOLDOWN ACROSS ALL KINDS, not one each. several lines can land on the same
-- frame -- a level up crossing an ability unlock and a rebirth becoming available all
-- arrive together -- and three different stings at once is noise however distinct they
-- are individually. the lines all still appear; only the sound is thinned.
--
-- a kind with no Sound is silent by design, and a blank SoundId on the template is
-- silent too, so an unfilled hook costs nothing.
function VoxelNotifyController:_sound(kind: string?)
	local style = styleFor(kind)
	if not style or not style.Sound then
		return
	end

	local now = os.clock()
	if now < (self._nextSound or 0) then
		return
	end
	self._nextSound = now + (Config.SoundCooldown or 0.12)

	local audio = ControllerLoader:Get("VoxelAudioController")
	if audio then
		audio:Play2D(style.Sound)
	end
end

-- claim a label that is on its way out.
--
-- without this, four lines all mid-shrink means _slot finds nothing free and nothing
-- active to recycle, and the fifth message is dropped -- which is precisely when a
-- burst of them is arriving and the newest one matters most.
function VoxelNotifyController:_reclaim(label: TextLabel)
	self._fading[label] = nil
	local scale = Motion.scale(label)
	scale.Scale = Motion.baseScale(label, scale)
end

return VoxelNotifyController
