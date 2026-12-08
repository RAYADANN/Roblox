--!strict
-- HUD матча v4 — повтор Revolver Arena (docs/references/ui/ra_full/RA_UI_SPEC.md, раздел C) для ножей.
-- Чистая отрисовка state + actions (тот же стор/ArenaBridge, что у прежнего ArenaHud, который выключен
-- флагом UiConfig.HudVersion). ОДИН адаптивный UI: HudCanvas (UIScale по экрану, ×1,4 на тач-экранах);
-- на телефоне скрыты только подсказки клавиш и слот, счётчик ножей — над полосой XP (правый низ занят кнопками).
-- Мобильные кнопки — прежние компоненты arena/*; голосование — VoteBoard (ui-vote 30.11).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)

local ArenaTypes = require(script.Parent.Parent.arena.ArenaTypes)
local ArenaMotion = require(script.Parent.Parent.arena.Motion)
local UiConfig = require(script.Parent.Parent.arena.UiConfig)
local useLayout = require(script.Parent.Parent.hooks.useLayout)
local MobileControls = require(script.Parent.Parent.arena.mobile.MobileControls)
local VoteBoard = require(script.VoteBoard) -- ui-vote 30.11: голосование RA 1:1 (прежний arena/screens/MapVoteScreen не используется)
local MatchEnd = require(script.MatchEnd)

local HudKit = require(script.HudKit)
local HudCanvas = require(script.HudCanvas)
local TopBar = require(script.TopBar)
local KillFeed = require(script.KillFeed)
local KillBanner = require(script.KillBanner)
local Crosshair = require(script.Crosshair)
local StreakFlame = require(script.StreakFlame)
local AmmoKnives = require(script.AmmoKnives)
local WeaponSlot = require(script.WeaponSlot)
local XpBar = require(script.XpBar)
local LevelRoulette = require(script.LevelRoulette)
local KeyHints = require(script.KeyHints)
local DeathCard = require(script.DeathCard)
local Scoreboard = require(script.Scoreboard)
local LobbyButton = require(script.LobbyButton)
local CoinBank = require(script.CoinBank)
local FpsPing = require(script.FpsPing)
local SettingsBridge = require(script.Parent.settings.Bridge)
local Crosshair_COIN_Y = 106 -- = Crosshair.COIN_GAIN_Y: точка «🪙 +N» под прицелом

-- perf-match 30.11: любой dispatch (бросок → Ammo, убийство → Kill/Score/Streak/Coins, хит, прицел) раньше
-- перерисовывал весь HUD (~1,5 тыс. инстансов, 9–20 мс на убийство в Studio). Листья — React.memo: компонент
-- перерисовывается, только если поменялись его пропсы (время — через binding clock, ререндер для него не нужен).
-- Studio A/B: workspace.BA_PerfLegacy = true или "match" — без memo, как раньше (переключается на лету).
local RunService = game:GetService("RunService")
local function memoOff(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match")
end
local PLAIN = {
	TopBar = TopBar, KillFeed = KillFeed, KillBanner = KillBanner, Crosshair = Crosshair, StreakFlame = StreakFlame,
	AmmoKnives = AmmoKnives, WeaponSlot = WeaponSlot, XpBar = XpBar, LevelRoulette = LevelRoulette, KeyHints = KeyHints,
	DeathCard = DeathCard, Scoreboard = Scoreboard, LobbyButton = LobbyButton, FpsPing = FpsPing, CoinBank = CoinBank.Component,
}
local MEMO: { [string]: any } = {}
for k, c in PLAIN do
	MEMO[k] = React.memo(c :: any)
end
-- perf-match2 30.11: HUD живого не размонтируется при смерти/респауне (было ~35 мс монтажа ~290 GUI на респаун
-- и −300 GUI на смерть) — группа AliveGroup остаётся смонтированной и прячется Visible. Карточка смерти после
-- первой смерти тоже остаётся смонтированной (скрыта, часы заморожены) — следующая смерть = ререндер, не монтаж.
-- Studio A/B: workspace.BA_PerfLegacy = "match2" (только эти правки) или true/"match" — как было.
local function keepOff(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match" or v == "match2")
end
local STILL_CLOCK = React.createBinding(0) -- скрытой карточке смерти: привязки не пересчитываются каждый кадр
local function pick(): { [string]: any }
	return if memoOff() then PLAIN :: any else MEMO
end

local e = React.createElement

export type Props = {
	state: ArenaTypes.State,
	actions: ArenaTypes.Actions,
	forceTouch: boolean?,
}

local EDGE = 22 -- поле от края экрана, design px (RA ≈1,1 %)

-- Свой ScreenGui (ZIndexBehavior = Sibling: слои HUD v4 считаются относительно родителя). GameUI — Global,
-- в нём остаются мобильные кнопки, итоги и голосование (DisplayOrder выше — кнопки поверх HUD).
local function useHudGui(): ScreenGui?
	local gui, setGui = React.useState(nil :: ScreenGui?)
	React.useEffect(function()
		local player = Players.LocalPlayer
		if not player then
			return nil
		end
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return nil
		end
		local g = Instance.new("ScreenGui")
		g.Name = "HudV4"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.ScreenInsets = Enum.ScreenInsets.None
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.DisplayOrder = 19
		g.Parent = pg
		setGui(g)
		return function()
			g:Destroy()
		end
	end, {})
	return gui
end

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

local function HudV4(props: Props)
	local layout = useLayout()
	local clock = ArenaMotion.useClock()
	local hudGui = useHudGui()
	local hudCfg = SettingsBridge.useSettings().hud -- Settings → HUD (ui-settings 22.11)
	local state = props.state
	local actions = props.actions
	local touch = if props.forceTouch ~= nil then props.forceTouch else layout.isTouch
	local playing = state.phase == "Playing" or state.phase == "None"
	local alive = state.alive

	local sbVisible = playing and state.scoreboardOpen and not state.editControls
	local sbRender, sbClosing = HudKit.usePresence(sbVisible, 0.08)
	local lastRows = HudKit.useLast(if sbVisible then (if #state.scoreRows > 0 then state.scoreRows else fallbackRows(state)) else nil)
	local deathVisible = playing and not alive and state.death ~= nil
	local deathRender, deathClosing = HudKit.usePresence(deathVisible, 0.25)
	local lastDeath = HudKit.useLast(state.death)

	local outer: { [string]: any } = {}

	local C = pick() -- perf-match: memo-версии листьев (или прежние в Studio A/B)
	local canvas = e(HudCanvas, {
		touch = touch,
		render = function(m: HudCanvas.Metrics)
			local c: { [string]: any } = {}
			if not playing then
				return c
			end
			local bottomPad = EDGE + (if touch then 8 else 0)
			c.Lobby = e(C.LobbyButton, {
				x = m.topbarX + 10,
				y = m.topbarY,
				touch = touch,
				onClick = actions.toLobby,
			})
			c.Top = e(C.TopBar, {
				clock = clock,
				endsAt = state.endsAt,
				mode = state.mode,
				top = state.top,
				you = state.you,
				scoreboardOpen = state.scoreboardOpen,
				y = 22,
			})
			c.Feed = if not hudCfg.killFeed then nil else e(C.KillFeed, {
				feed = state.feed,
				clock = clock,
				position = UDim2.new(1, -EDGE, 0, 42),
			})
			if state.levelUp and alive then
				c["Roulette" .. state.levelUp.id] = e(C.LevelRoulette, { levelUp = state.levelUp, clock = clock, y = 238 })
			end
			local keep = not keepOff()
			local a: { [string]: any } = if keep then {} else c
			if alive or keep then
				a.Crosshair = e(C.Crosshair, { clock = clock, hitAt = state.hitAt, hitHead = state.hitHead, rewards = state.rewards, knives = state.knives })
				a.Banner = e(C.KillBanner, {
					banner = state.banner,
					killLines = state.killLines,
					lineLife = UiConfig.KillLineTime,
					clock = clock,
					-- ПК: под прицелом (RA). Телефон: над прицелом, 0,8, без строк наград — внизу по центру
					-- стоят счётчик ножей и XP, между ними и прицелом крупный баннер не помещается
					bottom = if touch then m.h * 0.70 else 300,
					scale = if touch then 0.8 else 1,
					lines = not touch,
				})
				if state.streak >= 2 then
					a.Streak = e(C.StreakFlame, { streak = state.streak, clock = clock, x = EDGE })
				end
				if not state.scoreboardOpen then
					a.Xp = e(C.XpBar, {
						level = state.level,
						xp = state.xp,
						need = state.xpNeed,
						levelUpAt = state.levelUpAt,
						clock = clock,
						width = if touch then 400 else 440,
						-- RA: низ полосы 3 % от низа экрана (под ней подпись кейса); телефон — выше, над кнопками
						position = UDim2.new(0.5, -20, 1, if touch then -bottomPad - 52 else -34),
					})
					if not touch and hudCfg.keyHints then
						a.Keys = e(C.KeyHints, {
							aiming = state.aiming,
							reloading = state.reloading,
							position = UDim2.new(0, EDGE, 1, -bottomPad), -- RA: низ чипов 2 % от низа
						})
					end
				end
			end
			if keep then
				c.Alive = e("Frame", {
					Name = "AliveGroup",
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Visible = alive,
				}, a)
			end
			-- нож-счётчик и слот: ПК — справа снизу (RA); телефон — счётчик над полосой XP, слот скрыт (там кнопки)
			c.Ammo = e(C.AmmoKnives, {
				knives = state.knives,
				capacity = state.capacity,
				reloading = state.reloading,
				clock = clock,
				position = if touch then UDim2.new(0.5, 0, 1, -bottomPad - 112) else UDim2.new(1, -EDGE, 1, -bottomPad - 140),
				anchor = if touch then Vector2.new(0.5, 1) else Vector2.new(1, 1),
			})
			if not touch then
				c.Slot = e(C.WeaponSlot, {
					weapon = state.weapon,
					position = UDim2.new(1, -EDGE, 1, -bottomPad - 10),
					anchor = Vector2.new(1, 1),
				})
			end
			local deathProps = lastDeath and {
				death = lastDeath,
				closingAt = deathClosing,
				clock = if deathRender then clock else STILL_CLOCK,
				touch = touch,
				onRespawn = actions.respawn,
				onLobby = actions.toLobby,
				bottom = if touch then bottomPad + 60 else 52, -- RA k10: низ кнопок 4,8 % от низа
			}
			if deathProps and (deathRender or keep) then
				local card = e(C.DeathCard, deathProps)
				c.Death = if keep
					then e("Frame", { Name = "DeathGroup", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = deathRender, ZIndex = 1 }, { Card = card })
					else card
			end
			-- Банк монет: слева сверху под кнопкой Lobby; монеты своего убийства летят сюда из точки под прицелом
			c.Coins = e(C.CoinBank, {
				coins = state.coins,
				bursts = state.coinBursts,
				clock = clock,
				x = EDGE,
				y = m.topbarY + 23 + 16,
				from = Vector2.new(m.w / 2, m.h / 2 + Crosshair_COIN_Y),
			})
			if hudCfg.fps then
				c.Fps = e(C.FpsPing, { position = UDim2.fromOffset(EDGE, m.topbarY + 23 + 16 + 64) })
			end
			if sbRender and lastRows then
				c.Scoreboard = e(C.Scoreboard, {
					rows = lastRows,
					mode = state.mode,
					endsAt = state.endsAt,
					clock = clock,
					closingAt = sbClosing,
					touch = touch,
					y = math.floor(m.h * 0.17),
					canvasH = m.h,
					onEditControls = if touch then function()
						actions.setEditControls(true)
					end else nil,
					onLoadout = if touch then actions.openLoadout else nil,
					onClose = if touch then function()
						actions.setScoreboard(false)
					end else nil,
				})
			end
			return c
		end,
	})
	if hudGui then
		outer.Canvas = ReactRoblox.createPortal({ HudCanvas = canvas }, hudGui)
	end

	if playing and touch and (alive or state.editControls) then
		outer.Mobile = e(MobileControls, {
			actions = actions,
			aiming = state.aiming,
			scoreboardOpen = state.scoreboardOpen,
			editing = state.editControls,
		})
	end

	-- Конец матча (ui-victory 27.11): подиум топ-3 + итоги + награды (MatchEnd; прежний ResultsScreen не используется).
	-- Смонтирован всегда — считает монеты матча; рисует только в фазе Results.
	outer.Results = e(MatchEnd, { state = state, actions = actions, clock = clock, touch = touch })
	local vote = state.vote
	if state.phase == "Voting" and vote then
		outer.Vote = e(VoteBoard.Board, { vote = vote, clock = clock, touch = touch, onVote = actions.vote })
	end

	return e("Frame", {
		Name = "ArenaHudV4",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, outer)
end

return HudV4
