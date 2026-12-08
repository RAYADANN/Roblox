local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local GameCache = require(Shared.Config.GameCache)
local Remotes = require(Shared.Remotes.Remotes)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Hud = GameCache.Hud
local Rebirths = (GameCache.Progression and GameCache.Progression.RebirthText) or {}
local Sources = GameCache.MultiplierSources

local VoxelHudController = {
	Name = "VoxelHudController",
}

-- bound by name, and a missing element warns once rather than erroring every push.
--
-- the template is the user's and gets rearranged; a renamed label should cost that
-- one label, not the whole hud.
local function bind(root: Instance?, path: string): Instance?
	local node = root
	for part in string.gmatch(path, "[^%.]+") do
		node = node and node:FindFirstChild(part)
	end
	if not node then
		warn(`[Hud] no element at {path}, it will not update`)
	end
	return node
end

function VoxelHudController:Init()
	-- one pop level per element, keyed by the label itself
	self._pops = {}
end

function VoxelHudController:Start()
	-- CONNECTED FIRST, before anything that yields, and the server is told only once
	-- a listener genuinely exists.
	--
	-- the loader starts every controller with task.spawn, so ControllerLoader:Start()
	-- returns before a single one has run -- announcing readiness from the bootstrap
	-- did it while every controller was still inside WaitForChild, which is the same
	-- race one step further along. the listener has to be the thing that says it is
	-- listening.
	--
	-- the snapshot is idempotent state rather than events, so holding the latest one
	-- and applying it after binding loses nothing.
	Remotes.Unreliable("VoxelHud").OnClientEvent:Connect(function(state)
		self._state = state
		if self._bound then
			self:_apply(state)
		end
	end)
	Remotes.Event("VoxelHudReady"):FireServer()

	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local main = gui:WaitForChild("MainUI", 180)
	if not main then
		warn("[Hud] no MainUI in PlayerGui, hud is off")
		return
	end

	local hud = main:WaitForChild("HUD", 10)
	if not hud then
		return
	end

	self._level = bind(hud, "Bottom.Bar.Level")
	self._requirement = bind(hud, "Bottom.Bar.Requirement")
	self._progress = bind(hud, "Bottom.Bar.Progress")
	self._strength = bind(hud, "Bottom.Bar.TotalStrength")
	-- the strength TOTAL, hidden rather than written. the source list replaced it --
	-- see _apply. still bound so turning it back on is uncommenting one line rather
	-- than rediscovering where it lives.
	--
	-- spelled this way in the template. matching it rather than correcting it,
	-- because the name in the place is the contract
	self._strengthMult = bind(hud, "Bottom.Bar.StrengthMulitplier")
	if self._strengthMult then
		(self._strengthMult :: any).Visible = false
	end
	-- HIDDEN FOR GOOD. it is a notification now, not a label that lives on screen --
	-- see _milestones. the instance is left in place rather than deleted because it is
	-- the ui author's, and hiding it is reversible from here in one line if the
	-- permanent version is ever wanted back.
	self._rebirthText = bind(hud, "Bottom.Bar.RebirthText")
	if self._rebirthText then
		(self._rebirthText :: any).Visible = false
	end

	-- the "!" badge on the rebirth button.
	--
	-- a STANDING state, not an announcement -- it is up for as long as a rebirth is
	-- available and goes the moment one is taken. that is the opposite of the
	-- notification in _milestones, which fires once and leaves, and the two are
	-- deliberately both present: the notification is what tells you it JUST became
	-- true, the badge is what reminds you it still is.
	--
	-- authored Visible = false, and it is the only button of the four with one.
	self._rebirthBadge = bind(hud, "LeftSide.BottomButtons.RebirthButton.Notification")

	self._cash = bind(hud, "LeftSide.CashLabelBackground.CashText")
	self._cashMult = bind(hud, "LeftSide.CashLabelBackground.CashMultiplier")

	-- TWO LISTS, SPLIT BY WHERE THE MULTIPLIER CAME FROM.
	--
	-- left is the robux server boost. right is rebirths and upgrades. that is the
	-- whole of it -- three rows at most, and usually two.
	--
	-- everything else that multiplies is deliberately unlisted rather than absent:
	-- gamepasses, tiers, potions, friends, the golden map and events all still apply
	-- and are all still in the totals above. GameCache.MultiplierSources holds the
	-- allow list and the reasoning.
	--
	-- strength only. cash has one line already and its sources are the same handful
	-- these are showing.
	self._sourceLists = {
		Server = self:_list(bind(hud, "Bottom.Bar.ServerMultipliers")),
		Personal = self:_list(bind(hud, "Bottom.Bar.PersonalMultipliers")),
	}

	self._earnings = bind(hud, "TopBar.Earnings")
	self._destroyed = bind(hud, "TopBar.Level")
	self._nextMap = bind(hud, "TopBar.NextMapStatus")
	self._goldenMap = bind(hud, "TopBar.GoldenMapStatus")

	-- the blue fill behind the percent. named Frame in the template, and it is the
	-- only child carrying a solid background -- everything else on the bar is text
	-- or a transparent overlay.
	--
	-- it shipped at 0.718 wide, a mock so the bar reads as a bar in the explorer.
	-- the same trap as Progress below: that width is not full, it is decoration.
	self._destroyedFill = bind(hud, "TopBar.Frame")
	self._destroyedHeight = if self._destroyedFill
		then (self._destroyedFill :: any).Size.Y
		else UDim.new(1, 0)

	-- full is 1, NOT whatever the template shipped with.
	--
	-- the authored Progress was 0.568 wide, a half filled mock so the bar reads as
	-- a bar in the explorer. taking that as full meant a maxed level rendered at 57
	-- percent and every fraction underneath was scaled down to match -- the bar
	-- could never reach its own end.
	--
	-- only the height is kept from the template, since that is genuine layout.
	self._height = if self._progress then self._progress.Size.Y else UDim.new(1, 0)

	RunService.RenderStepped:Connect(function(delta)
		self:_popStep(delta)
		self:_climb(delta)
	end)

	-- bound now, so anything that arrived while the gui was still replicating is
	-- drawn immediately rather than waited out for another quarter second
	self._bound = true
	if self._state then
		self:_apply(self._state)
	end
end

local function write(label: Instance?, text: string)
	if label and (label :: any).Text ~= text then
		(label :: any).Text = text
	end
end

-- where a reward icon should fly to, per currency.
--
-- the CONTROLLER owns this rather than the reward system reaching into the template
-- by path, because these labels are already bound here and the paths are already
-- allowed to move -- two places binding the same element by name is two places to
-- fix when the template is rearranged.
-- cash flies to MAP EARNINGS, not to the cash counter.
--
-- earnings is the number that belongs to this round, so it is the one a pickup from
-- this round is evidence of -- the cash total is a lifetime figure that happens to go
-- up. it also reads better: earnings is on the top bar with room around it, where the
-- counter is boxed into the corner.
function VoxelHudController:Anchor(kind: string): Instance?
	if kind == "Cash" then
		return self._earnings
	end
	return self._strength
end

-- a pickup landed. pop the cash label and the strength bar.
--
-- driven from the pickup arriving rather than from the state push, and the two are
-- NOT the same moment: the push is periodic and idempotent, so tying the pop to it
-- would fire on a schedule instead of on the thing the player just watched fly into
-- their chest. that disconnect is the whole problem this exists to fix.
-- PER ELEMENT, now that the two currencies land in different places.
--
-- one shared level popped all three labels together, which was harmless while every
-- pickup credited the same corner. it is wrong the moment cash arrives at earnings
-- and strength at the total: the label that did not receive anything would jump too,
-- and a pop that fires for something else is noise pretending to be feedback.
function VoxelHudController:Pulse(kind: string?)
	local element = if kind then self:Anchor(kind) else self._cash
	if not element then
		return
	end
	self._pops[element] = 1
end

-- the scale lives on a UIScale of our own rather than on any the template already
-- has. a second modifier on an element that has one gets swallowed, and the cash
-- label is exactly the sort of thing that picks up hover juice later.
local function scaler(element: Instance?): UIScale?
	if not element then
		return nil
	end
	local existing = element:FindFirstChild("RewardPop")
	if existing and existing:IsA("UIScale") then
		return existing
	end
	local scale = Instance.new("UIScale")
	scale.Name = "RewardPop"
	scale.Parent = element
	return scale
end

-- the NUMBERS pop, never the bar.
--
-- scaling the progress fill was wrong twice over: it is a measurement, and a
-- measurement that changes size means something other than what it reads, so the eye
-- takes the pop as the value moving. it also grows from its own anchor rather than
-- about its centre, so a bar swells off its own track.
function VoxelHudController:_popStep(delta: number)
	self._scales = self._scales or {}
	local done

	for element, level in self._pops do
		level = math.max(level - delta * Hud.PopDecay, 0)
		self._pops[element] = level

		-- a sine over the decay, so it swells and settles rather than snapping big
		-- and easing back. one hump, not a bounce -- pickups arrive in a stream and a
		-- bouncing label under a stream turns into a vibration.
		local scale = self._scales[element] or scaler(element)
		if scale then
			self._scales[element] = scale
			scale.Scale = 1 + math.sin(level * math.pi) * Hud.PopScale
		end

		if level <= 0 then
			done = done or {}
			table.insert(done, element)
		end
	end

	for _, element in done or {} do
		self._pops[element] = nil
	end
end

-- the number CLIMBS to the pushed value instead of snapping to it.
--
-- the pickups take about half a second to arrive, so a snapping number has already
-- finished changing before the first one lands and there is nothing left for the
-- collection to be the cause of. climbing makes the two the same event.
--
-- it snaps anyway past a threshold: a rebirth, a purchase or joining a server in
-- progress are step changes, and watching a counter grind through a million is not
-- juice, it is a wait.
function VoxelHudController:_climb(delta: number)
	local state = self._state
	if not state then
		return
	end

	self._shown = self._shown or {}

	-- one climb, three numbers. the bar is deliberately not among them -- it tracks
	-- the strength value and follows it there, so climbing it separately would have
	-- the fill and the number disagreeing about the same quantity mid tween.
	local function toward(key: string, value: number): number
		local shown = self._shown[key]
		if not shown or math.abs(value - shown) > math.max(value, 1) * Hud.SnapShare then
			self._shown[key] = value
		else
			shown += (value - shown) * math.clamp(delta * Hud.ClimbRate, 0, 1)
			self._shown[key] = if math.abs(value - shown) < 0.5 then value else shown
		end
		return self._shown[key]
	end

	-- written on BOTH paths. returning early from the snap left these labels to a
	-- writer that no longer exists, since _apply handed them over to this function
	-- -- so a variant that turned climbing off would have frozen the numbers on
	-- screen rather than reverting to the old behaviour.
	write(self._cash, `${Format.Abbreviate(toward("Cash", state.Cash))}`)
	write(self._strength, `Power: {Format.Abbreviate(toward("Strength", state.Strength))}`)
	write(self._earnings, `Map Earnings: ${Format.Abbreviate(toward("Bank", state.Bank))}`)
end

-- a source list, reduced to its template and a pool.
--
-- the authored row is kept and HIDDEN rather than destroyed, because it carries the
-- font, size, stroke and colour somebody chose in the explorer -- every row is cloned
-- from it, so restyling the list is editing one label and nothing else.
function VoxelHudController:_list(frame: Instance?)
	if not frame then
		return nil
	end
	local template = frame:FindFirstChildWhichIsA("TextLabel")
	if not template then
		warn(`[Hud] {frame.Name} has no TextLabel to use as a row template`)
		return nil
	end
	template.Visible = false
	return { Frame = frame, Template = template, Rows = {} }
end

-- ROWS ARE REUSED, never rebuilt.
--
-- these push four times a second, and destroying and recreating a handful of labels
-- at that rate is churn the layout has to resolve every time. the row count only
-- changes when a source appears or expires, so the common push touches nothing but
-- the text.
-- one breakdown in, both lists out.
--
-- Breakdown answers with a DICTIONARY of source name to value, so it is flattened,
-- split by group and ordered here. sorting comes from config rather than from
-- whatever order the table happened to hash into -- rows that reshuffle between
-- pushes are unreadable however correct each one is.
-- MORE THAN ONE CATEGORY, INTO ONE SET OF LISTS.
--
-- each row already prints which multiplier it is -- "x6 Strength | Rebirth" -- so cash
-- rows can sit in the same column and say so themselves. what does NOT work is calling
-- this once per category: the lists are keyed by group alone, so the second call
-- overwrote the first rather than adding to it.
--
-- CASH IS SERVER ROWS ONLY, and that is a judgement rather than a limitation. cash has
-- its own Upgrade and Rebirth entries, and showing those would put a second "Rebirth"
-- and a second "Upgrade" in the personal column saying different numbers about the same
-- two things -- which reads as a bug. the server column is where a cash bonus is news:
-- it is temporary, it came from outside the player, and nothing else on screen says it.
local CATEGORY_ORDER = { Strength = 1, Cash = 2 }

-- seconds two clocks may differ by and still count as the same window.
--
-- the admin grant writes Strength and Cash as two separate calls, so their expiries are
-- a second apart whenever the pair straddles a tick. that is the same grant, and a row
-- that refuses to merge because of it would be right about the data and wrong about the
-- player.
local CLOCK_SLACK = 2

local function sameClock(a: number?, b: number?): boolean
	if a == nil or b == nil then
		return a == b
	end
	return math.abs(a - b) <= CLOCK_SLACK
end

-- ONE SOURCE SAYING THE SAME NUMBER TWICE IS ONE ROW.
--
-- the admin multiplier applies to Strength and Cash independently, so granting both put
-- two rows on screen that differed by a single word -- "Admin x2 Strength" above
-- "Admin x2 Cash" -- for what a player experiences as one boost. merged, it reads
-- "Admin x2" and covers both.
--
-- THEY ONLY MERGE WHEN THE MULTIPLIER AND THE CLOCK BOTH AGREE. granted apart -- x5
-- strength beside x2 cash, or one an hour after the other -- they stay separate rows
-- with their categories back, because then the category is the only thing that says
-- which number belongs to which.
local function collapse(rows: { any }): { any }
	local out = {}

	for _, row in rows do
		local twin = nil
		for _, kept in out do
			if kept.Source == row.Source and kept.Value == row.Value and sameClock(kept.Seconds, row.Seconds) then
				twin = kept
				break
			end
		end

		if twin then
			-- the category is what distinguished them, and it is now wrong to print:
			-- the row stands for both
			twin.Category = nil
		else
			table.insert(out, row)
		end
	end

	return out
end

function VoxelHudController:_sources(breakdowns)
	local grouped = { Server = {}, Personal = {} }

	for _, entry in breakdowns do
		for source, value in entry.Sources or {} do
			local spec = Sources[source]
			-- GROUP IS THE ALLOW LIST, so no group means no row. it used to be a default
			-- into the left column, which showed every source there was under its raw key
			-- -- see GameCache.MultiplierSources for why that was traded away.
			--
			-- a hidden source is still applied and still inside the totals. this decides
			-- what gets a LINE, not what counts.
			local group = spec and spec.Group
			local allowed = group and (not entry.ServerOnly or group == "Server")
			local into = allowed and grouped[group]
			if into then
				local clocks = entry.Seconds
				table.insert(into, {
					Source = source,
					Value = value,
					Category = entry.Category,
					Seconds = clocks and clocks[source] or nil,
				})
			end
		end
	end

	for group, rows in grouped do
		rows = collapse(rows)
		table.sort(rows, function(a, b)
			-- category first, so the strength block keeps the order it has always had and
			-- cash arrives underneath it instead of interleaving
			local mine = CATEGORY_ORDER[a.Category] or 99
			local theirs = CATEGORY_ORDER[b.Category] or 99
			if mine ~= theirs then
				return mine < theirs
			end

			local left = Sources[a.Source]
			local right = Sources[b.Source]
			local first = left and left.Order or 99
			local second = right and right.Order or 99
			if first == second then
				return a.Source < b.Source
			end
			return first < second
		end)
		self:_fillList(group, rows)
	end
end

function VoxelHudController:_fillList(group: string, rows: { any })
	local list = self._sourceLists and self._sourceLists[group]
	if not list then
		return
	end

	for index, row in rows do
		local label = list.Rows[index]
		if not label then
			label = list.Template:Clone()
			label.Name = `Source{index}`
			label.LayoutOrder = index
			label.Parent = list.Frame
			list.Rows[index] = label
		end

		local spec = Sources[row.Source]
		local amount = if spec and spec.Style == "Percent"
			then `+{Format.Multiplier((row.Value - 1) * 100)}%`
			else `x{Format.Multiplier(row.Value)}`

		-- the raw key when nothing names it. an unlabelled source reading "Potion2"
		-- is somebody's cue to add a line to config; one that silently vanished is a
		-- multiplier the player is being given and never told about.
		local name = spec and spec.Label or row.Source

		-- a merged row has no category left to name, and printing one would be a lie
		-- about which half of the boost it means
		local categoryName = if row.Category == "Strength" then "Power" else row.Category
		local category = if categoryName then ` {categoryName}` else ""

		-- A ROW THAT RUNS OUT LEADS WITH ITS NAME AND ENDS WITH ITS CLOCK.
		--
		-- the name moves to the front so the trailing slot belongs to the countdown,
		-- which is the half that changes -- and so two grants running at once stay
		-- apart: "Admin x2 Strength" and "Admin x2 Cash" are one word different, and
		-- that word is gone if the category sits behind the label.
		--
		-- rows with no expiry are unchanged. only these ever had a clock to show.
		if row.Seconds then
			write(label, `{name} {amount}{category} | {Format.Clock(row.Seconds)}`)
		else
			write(label, `{amount}{category} | {name}`)
		end
		label.Visible = true
	end

	for index = #rows + 1, #list.Rows do
		list.Rows[index].Visible = false
	end
end

function VoxelHudController:_apply(state)
	write(self._level, `Level {state.Level}`)
	-- strength, cash and earnings are all written by _climb, which owns them for the
	-- same reason: two writers on one label means the periodic push stamps the final
	-- number over the climb every time it lands, which is the snap this removes with
	-- a stutter added.
	-- no TOTAL for strength. the split is above it and the two said the same thing in
	-- two shapes -- a player reading x15 next to x5 and x3 has to work out whether it
	-- is a third source or the product of the other two, which is a question the hud
	-- was creating rather than answering.
	--
	-- the label itself is left in the template, hidden, because it is authored art and
	-- this is a presentation choice rather than a dead element.

	-- the cash label is NOT written here. _climb owns it, and two writers on one
	-- label means the periodic push stamps the final number over the climb every
	-- time it arrives -- which is the snap this exists to remove, just stuttering.
	write(self._cashMult, `Cash Multiplier: x{Format.Multiplier(state.CashMult)}`)

	-- SECONDS PER SOURCE, keyed the same way Breakdown is, so a row finds its own
	-- countdown by the name it already carries. a source with no entry has no expiry
	-- and simply does not get a clock.
	local admin = state.AdminBoostLeft
	local strengthClocks = {
		AdminBoost = admin and admin.Strength or nil,
		ServerBoost = if (state.ServerBoostLeft or 0) > 0 then state.ServerBoostLeft else nil,
	}
	local cashClocks = { AdminBoost = admin and admin.Cash or nil }

	self:_sources({
		{ Category = "Strength", Sources = state.StrengthSources, Seconds = strengthClocks },
		-- server rows only -- see _sources for why cash's own Upgrade and Rebirth are
		-- deliberately left out of the personal column
		{ Category = "Cash", Sources = state.CashSources, ServerOnly = true, Seconds = cashClocks },
	})

	-- everyone's damage, not this player's, and carried to two decimals against an
	-- explicit "/ 100%" so the scale is on screen.
	--
	-- a map is millions of cells and a whole server flattening buildings for a round
	-- is a few percent of it, so math.floor read 0% for the entire round and looked
	-- broken. it was not -- 0.63% was a real score with the decimals thrown away.
	local destroyed = math.clamp(state.Destroyed, 0, 1)
	write(self._destroyed, `{string.format("%.2f", destroyed * 100)}% / 100%`)

	if self._destroyedFill then
		self._destroyedFill.Size =
			UDim2.new(destroyed, 0, self._destroyedHeight.Scale, self._destroyedHeight.Offset)
	end

	-- MAX only at the true end of the ladder, which is now a much rarer thing.
	--
	-- this used to read MAX the moment rebirth became available, because those were
	-- the same event -- the level froze there. levels are uncapped now, so the bar
	-- keeps filling long past the rebirth requirement and MAX means what it says:
	-- there is no more xp defined to earn.
	local share
	if state.Capped then
		write(self._requirement, "MAX")
		share = 1
	else
		write(self._requirement, `{Format.Abbreviate(state.Into)}/{Format.Abbreviate(state.Need)}`)
		share = math.clamp(state.Into / math.max(state.Need, 1), 0, 1)
	end

	if self._progress then
		self._progress.Size = UDim2.new(share, 0, self._height.Scale, self._height.Offset)
	end

	self:_milestones(state)

	self:_rotation(state)
end

-- rebirth becoming available, and hitting the ceiling: said ONCE, when it happens.
--
-- these were a permanent red line above the xp bar. a message that never leaves stops
-- being read -- it turns into furniture within a minute, so the moment it starts
-- applying is the one moment nobody notices it. as a notification it is an event.
--
-- the BAR still reads MAX at the ceiling and that stays. a bar describing itself is
-- not an announcement, and it is the thing a player looks at to ask "why has this
-- stopped moving".
--
-- EDGES, not states. the snapshot lands four times a second, so anything testing the
-- flag directly would say it 240 times a minute.
function VoxelHudController:_milestones(state)
	local can = state.CanRebirth == true
	local capped = state.Capped == true

	-- the badge tracks the STATE, with no edge and no seeding -- it is simply on
	-- whenever a rebirth is available. that is why it survives a rejoin where the
	-- notification below does not: a player who comes back still eligible sees the
	-- badge immediately, even though there was no transition to announce.
	if self._rebirthBadge then
		(self._rebirthBadge :: any).Visible = can
	end

	-- THE FIRST SNAPSHOT ONLY SEEDS. a player who joins already capped, or already
	-- eligible, is in that state because of what they did last session -- announcing
	-- it on arrival would greet every returning player with news they already have.
	if self._milestoneSeeded then
		local notify = ControllerLoader:Get("VoxelNotifyController")

		-- capped first, and only one of the two per change. a hero reaching the
		-- ceiling has necessarily passed the requirement too, so firing both would
		-- put the invitation underneath the ceiling notice on the same frame.
		if notify then
			if capped and not self._wasCapped then
				notify:Show(Rebirths.Capped or "Max Level!", Rebirths.CappedStyle or "Special")
			elseif can and not self._wasCanRebirth then
				notify:Show(Rebirths.Available or "Rebirth Available!", Rebirths.AvailableStyle or "Good")
			end
		end
	end

	self._milestoneSeeded = true
	self._wasCanRebirth = can
	self._wasCapped = capped
end

-- the two map labels on the top bar.
--
-- both read from the round timer rather than a clock of their own, so the map
-- countdown and the round countdown can never disagree -- they are the same number.
function VoxelHudController:_rotation(state)
	if self._nextMap then
		write(self._nextMap, if state.NextMap
			then `{state.NextMap} in: {Format.Time(math.max(state.TimeLeft, 0))}`
			else "")
	end

	if not self._goldenMap then
		return
	end

	-- during a golden round it says so instead of counting down to itself
	if state.Golden then
		write(self._goldenMap, "GOLDEN MAP ACTIVE (X5 Earnings)")
	elseif state.GoldenIn and state.GoldenIn <= 0 then
		-- the clock has run out and the flag is armed, so the gold lands at the next
		-- swap. saying NEXT MAP rather than sitting on 0:00 is the honest reading --
		-- the countdown was to the trigger, and the trigger has happened
		write(self._goldenMap, "GOLDEN MAP NEXT (X5 Earnings)")
	elseif state.GoldenIn and state.GoldenIn < math.huge then
		write(self._goldenMap, `Golden Map in: {Format.Time(state.GoldenIn)} (X5 Earnings)`)
	else
		write(self._goldenMap, "")
	end
end

return VoxelHudController
