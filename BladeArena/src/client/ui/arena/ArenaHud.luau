--!strict
-- Все экраны матча из одного состояния (чистая отрисовка: state + actions). Подключение к игре — ArenaRoot,
-- в stories — MockArena. Раскладка HUD как в RA §2 (ПК); на телефоне — структурные отличия по layout.isTouch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.ArenaTypes)
local Motion = require(script.Parent.Motion)
local UiConfig = require(script.Parent.UiConfig)
local tokens = require(script.Parent.tokens)
local useLayout = require(script.Parent.Parent.hooks.useLayout)

local Crosshair = require(script.Parent.hud.Crosshair)
local KeyHints = require(script.Parent.hud.KeyHints)
local KillBanner = require(script.Parent.hud.KillBanner)
local KillFeed = require(script.Parent.hud.KillFeed)
local KnifeAmmo = require(script.Parent.hud.KnifeAmmo)
local MatchTimer = require(script.Parent.hud.MatchTimer)
local StreakBadge = require(script.Parent.hud.StreakBadge)
local TopBoard = require(script.Parent.hud.TopBoard)
local MobileControls = require(script.Parent.mobile.MobileControls)
local DeathScreen = require(script.Parent.screens.DeathScreen)
local MapVoteScreen = require(script.Parent.screens.MapVoteScreen)
local ResultsScreen = require(script.Parent.screens.ResultsScreen)
local Scoreboard = require(script.Parent.screens.Scoreboard)

local e = React.createElement

export type Props = {
	state: ArenaTypes.State,
	actions: ArenaTypes.Actions,
	forceTouch: boolean?, -- stories: показать телефонную раскладку на ПК
}

-- Таблица из топа, пока ArenaBridge не прислал полные строки (stories / первый кадр).
local function fallbackRows(state: ArenaTypes.State): { ArenaTypes.ScoreRow }
	local rows: { ArenaTypes.ScoreRow } = {}
	local youKey = if state.you then state.you.key else nil
	local seen = {}
	local function add(s: ArenaTypes.ScoreEntry)
		if seen[s.key] then
			return
		end
		seen[s.key] = true
		table.insert(rows, {
			key = s.key,
			name = s.name,
			userId = s.userId,
			isBot = s.isBot,
			kills = s.kills,
			deaths = s.deaths,
			streak = s.streak,
			place = s.place,
			isYou = s.key == youKey,
		})
	end
	for _, s in state.top do
		add(s)
	end
	if state.you then
		add(state.you)
	end
	return rows
end

local function ArenaHud(props: Props): React.Node
	local layout = useLayout()
	local clock = Motion.useClock()
	local state = props.state
	local actions = props.actions
	local touch = if props.forceTouch ~= nil then props.forceTouch else layout.isTouch
	local playing = state.phase == "Playing" or state.phase == "None"
	local alive = state.alive
	local edge = layout.px(tokens.Size.edge)
	local top = layout.safeTop + layout.px(8)
	local left = layout.safeLeft + edge

	local children: { [string]: any } = {}

	if playing then
		-- Телефон (низкий экран): таймер слева от топа в одну строку, иначе топ закрывает прицел.
		local tiles = math.min(5, #state.top)
		local you = state.you
		if you and you.place > 5 then
			tiles += 1
		end
		local boardW = tiles * layout.px(tokens.Size.tile + 12)
		children.Timer = e(MatchTimer, {
			clock = clock,
			endsAt = state.endsAt,
			mode = state.mode,
			position = if layout.isPhone
				then UDim2.new(0.5, -math.floor(boardW / 2) - layout.px(16), 0, top + layout.px(12))
				else UDim2.new(0.5, 0, 0, top),
			anchor = if layout.isPhone then Vector2.new(1, 0) else Vector2.new(0.5, 0),
		})
		children.Top = e(TopBoard, {
			top = state.top,
			you = state.you,
			position = UDim2.new(0.5, 0, 0, if layout.isPhone then top else top + layout.px(62)),
		})
		children.Feed = e(KillFeed, {
			feed = state.feed,
			clock = clock,
			maxRows = if touch then 3 else nil, -- телефон: справа сверху кнопки
			position = UDim2.new(1, -edge, 0, top),
		})

		if alive then
			children.Crosshair = e(Crosshair, { clock = clock, hitAt = state.hitAt, rewards = state.rewards })
			children.Banner = e(KillBanner, {
				banner = state.banner,
				killLines = state.killLines,
				clock = clock,
				position = UDim2.fromScale(0.5, 0.62),
			})
			if state.streak >= UiConfig.StreakMinShow then
				children.Streak = e(StreakBadge, {
					streak = state.streak,
					position = UDim2.new(0, left, 0.5, 0),
				})
			end
			children.Ammo = e(KnifeAmmo, {
				knives = state.knives,
				capacity = state.capacity,
				reloading = state.reloading,
				-- ПК: справа снизу (RA). Телефон: правый низ занят кнопками — по центру снизу.
				position = if touch then UDim2.new(0.5, 0, 1, -layout.px(16)) else UDim2.new(1, -edge, 1, -edge),
				anchor = if touch then Vector2.new(0.5, 1) else Vector2.new(1, 1),
			})
			if not touch then
				children.Keys = e(KeyHints, {
					reloading = state.reloading,
					aiming = state.aiming,
					position = UDim2.new(0, left, 1, -edge),
				})
			end
		end

		local death = state.death
		if not alive and death then
			children.Death = e(DeathScreen, {
				death = death,
				clock = clock,
				isTouch = touch,
				onRespawn = actions.respawn,
				onLobby = actions.toLobby,
			})
		end

		if touch and (alive or state.editControls) then
			children.Mobile = e(MobileControls, {
				actions = actions,
				aiming = state.aiming,
				scoreboardOpen = state.scoreboardOpen,
				editing = state.editControls,
			})
		end

		if state.scoreboardOpen and not state.editControls then
			children.Scoreboard = e(Scoreboard, {
				rows = if #state.scoreRows > 0 then state.scoreRows else fallbackRows(state),
				mode = state.mode,
				endsAt = state.endsAt,
				clock = clock,
				isTouch = touch,
				onClose = function()
					actions.setScoreboard(false)
				end,
				onEditControls = function()
					actions.setEditControls(true)
				end,
				onLoadout = actions.openLoadout,
			})
		end
	end

	local results = state.results
	if state.phase == "Results" and results then
		children.Results = e(ResultsScreen, {
			results = results,
			mode = state.mode,
			endsAt = state.endsAt,
			clock = clock,
		})
	end
	local vote = state.vote
	if state.phase == "Voting" and vote then
		children.Vote = e(MapVoteScreen, {
			vote = vote,
			clock = clock,
			isTouch = touch,
			onVote = actions.vote,
		})
	end

	return e("Frame", {
		Name = "ArenaHud",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, children)
end

return ArenaHud
