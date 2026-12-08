--!nonstrict
-- HudRoot (ui-hud 07.11): the whole non-window UI of the game in React — three layers (own ScreenGuis in the game,
-- names kept so KartShop / App can hide them by Enabled):
--   «CombatHud»  DisplayOrder 5 — Board (timer, portraits, KING), kill feed, centre words + hurt edge; in a match also
--                HP / bucks (Vitals) and the skill slot (CardSlot); the podium at the end. In the lobby only timer /
--                portraits / feed (Daniil 05.11: same look in the lobby and in the match).
--   «KartLobby»  DisplayOrder 4 — lobby tiles / offers / bucks / level / PLAY (Lobby) while in the lobby.
--   «KartDeath»  DisplayOrder 6 — REVENGE / RESPAWN (Death) while my kart is Dead (not on the podium).
-- Lead 07.11: windows open only in the lobby — when the match starts (lobby → not lobby) or I die, the open window
-- (WindowStore) and the old KartShop close.
-- Data: useMatch (workspace / MockData through Hud/World), HudBus (Hud API events), PlayerDataContext (bucks).
-- Props (stories only): lobby = { badges, level }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local WindowStore = require(ui.WindowStore)
local FxClock = require(ui.util.FxClock)
local usePlayerData = require(ui.hooks.usePlayerData)
local HudContext = require(script.Parent.HudContext)
local HudBus = require(script.Parent.HudBus)
local useMatch = require(script.Parent.useMatch)
local Layer = require(script.Parent.Layer)
local Canvas = require(script.Parent.Canvas)
local Board = require(script.Parent.Board)
local Feed = require(script.Parent.Feed)
local Vitals = require(script.Parent.Vitals)
local CardSlot = require(script.Parent.CardSlot)
local Words = require(script.Parent.Words)
local Podium = require(script.Parent.Podium)
local Lobby = require(script.Parent.Lobby)
local Death = require(script.Parent.Death)
local MapVote = require(script.Parent.MapVote) -- coder flow 07.11
local World = require(script.Parent.Parent.Parent:WaitForChild("Hud"):WaitForChild("World"))

local e = React.createElement

local ROW_W, FEED_W = 568, 300

local function useTouch(kartInput)
	local touch, setTouch = React.useState(UserInputService.TouchEnabled)
	React.useEffect(function()
		local acc = 0
		return FxClock.add(function(_, dt)
			acc += dt
			if acc < 0.5 then
				return
			end
			acc = 0
			local t = UserInputService.TouchEnabled
				or (kartInput ~= nil and kartInput.TouchGui ~= nil and kartInput.TouchGui.Enabled) or false
			setTouch(t)
		end)
	end, { kartInput })
	return touch
end

local function podiumEntries(snap)
	local byName = {}
	for _, d in snap.karts do
		byName[d.name] = d
	end
	local out = {}
	local top = HudBus.podiumTop
	if top and #top > 0 then
		for _, t in top do
			local k = byName[tostring(t.Kart)]
			table.insert(out, {
				name = tostring(t.Kart),
				display = t.Name or (k and k.display) or tostring(t.Kart),
				kills = t.Kills or (k and k.kills) or 0,
				bucks = t.Coins or (k and k.coins) or 0, -- server podium field Top[i].Coins = BUCKS earned (MatchCoins)
				color = k and k.color,
				face = k and k.face,
			})
		end
	else
		for _, d in snap.karts do
			table.insert(out, { name = d.name, display = d.display, kills = d.kills, bucks = d.coins, color = d.color, face = d.face })
		end
	end
	return out
end

local function HudRoot(props)
	local ctx = React.useContext(HudContext)
	local snap = useMatch()
	local pd = usePlayerData()
	local touch = useTouch(ctx.kartInput)
	local podiumN, setPodiumN = React.useState(0)
	React.useEffect(function()
		return HudBus.on(function(kind)
			if kind == "podium" then
				setPodiumN(function(n)
					return n + 1
				end)
			end
		end)
	end, {})

	local my = snap.my
	local podium = snap.phase == "Podium"
	local dead = my ~= nil and my.dead and not podium
	local lobby = snap.lobby

	-- windows only in the lobby: close on match start / death
	local prev = React.useRef({ lobby = lobby, dead = dead })
	React.useEffect(function()
		local p = prev.current
		if (p.lobby and not lobby) or (dead and not p.dead) then
			WindowStore.close()
			if ctx.closeShop then
				ctx.closeShop()
			end
		end
		if dead and not p.dead and ctx.actions then
			ctx.actions.reset()
		end
		prev.current = { lobby = lobby, dead = dead }
	end, { lobby, dead })

	local killKey = dead and tostring(my.respawnAt) or ""

	return e(React.Fragment, nil, {
		CombatHud = not ctx.noCombatHud and e(Layer, { name = "CombatHud", displayOrder = 5 }, {
			Canvas = e(Canvas, {
				mode = "hud",
				render = function(dw, dh, tier)
					-- narrow screen: the feed goes under the ranking row (3 rows); in the lobby it stays top-right with
					-- 3 rows so it ends above the offers column
					local compact = not lobby and dw < ROW_W + 2 * (FEED_W + 24)
					local hasKing = snap.boss ~= nil
					local kids = {
						Words = e(Words, { hideFlash = podium }),
						Board = e(Board, { snap = snap, visible = not podium }),
						Feed = not podium and e(Feed, {
							position = compact and UDim2.new(1, -12, 0, hasKing and 216 or 170) or UDim2.new(1, -16, 0, 12),
							maxRows = (compact or lobby) and 3 or 5,
						}) or nil,
					}
					if not lobby and not podium and my then
						kids.Vitals = e(Vitals, { my = my, live = snap.phase == "Play" })
						kids.Card = e(CardSlot, {
							card = my.card,
							rolling = my.rolling,
							deck = snap.deck,
							touch = touch,
							kartInput = ctx.kartInput,
						})
					end
					-- coder flow 07.11: in the game the podium is a 3D cut-scene on workspace.PodiumStage (captions over the
					-- winners); this window stays for the stories and for a place without a stage
					local stage3d = not World.IsMock() and workspace:FindFirstChild("PodiumStage") ~= nil
					if podium and not stage3d then
						local entries = podiumEntries(snap)
						local myPlace, myBucks = my and my.rank, my and my.coins
						for i, en in entries do
							if en.name == snap.me then
								myPlace = myPlace or i
								myBucks = en.bucks
							end
						end
						kids.Podium = e(Podium, {
							key = "Podium" .. podiumN,
							entries = entries,
							myPlace = my and myPlace,
							myKills = my and my.kills,
							myBucks = myBucks,
							dw = dw,
							dh = dh,
							tier = tier,
						})
					end
					return kids
				end,
			}),
		}) or nil,
		KartLobby = e(Layer, { name = "KartLobby", displayOrder = 4 }, {
			Canvas = lobby and e(Canvas, {
				mode = "tall",
				render = function()
					return {
						Lobby = e(Lobby, {
							playerData = pd and pd.data,
							badges = props.lobby and props.lobby.badges,
							level = props.lobby and props.lobby.level,
						}),
						MapVote = snap.phase == "Lobby" and e(MapVote, { mock = props.mapVote }) or nil, -- coder flow 07.11
					}
				end,
			}) or nil,
		}),
		KartDeath = e(Layer, { name = "KartDeath", displayOrder = 6 }, {
			Canvas = dead and e(Canvas, {
				mode = "tall",
				render = function()
					return {
						[killKey] = e(Death, {
							respawnAt = my.respawnAt,
							killer = my.killer,
							revengeOn = (ctx.actions and ctx.actions.revengeOn) or (not ctx.actions and props.revengeOn ~= false),
							onRespawn = ctx.actions and ctx.actions.respawn or function()
								print("[Death] RESPAWN pressed (story)")
							end,
							onRevenge = ctx.actions and ctx.actions.revenge or function()
								print("[Death] REVENGE pressed (story)")
							end,
						}),
					}
				end,
			}) or nil,
		}),
	})
end

return HudRoot
