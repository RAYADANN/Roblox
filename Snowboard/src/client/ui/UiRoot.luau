--!nonstrict
-- UiRoot (Snowboard ui 09.11): everything that is not a window, by RunClient phase:
--   «SnowLobby» (DisplayOrder 4)  Lobby / Starting      — lobby HUD (tiles, Cash, drop-in hint — v2: no PLAY)
--   «SnowRide»  (DisplayOrder 5)  Countdown / Riding / Crashed — ride HUD, countdown, bone popups, touch controls
--   «SnowResults» (DisplayOrder 22) Results             — results window (AGAIN / LOBBY)
--   «SnowMusic» (DisplayOrder 6)  Lobby … Crashed       — v10 music player (hud/MusicPlayer)
--   «SnowToast» (DisplayOrder 30)                        — toasts (shop replies)
-- Also: closes any open window when a run starts; ZoneLocked → ZONES window on that zone; ShopReply → toast.
-- v4 (10.11): crash screen REVIVE (hud/ReviveOffer, SnowRide while Crashed); LevelUp popups (hud/LevelUp, toast layer);
-- CaseOpened → case roulette (ui/CaseOpening, its own ScreenGui); new ShopReply actions BuyItem / EquipItem / Customize /
-- Revive and errors LevelLow / NotForSale / Expired / Limit; podium statue plates (world/PodiumPlates).
-- Props: playerGui.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local EconomyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EconomyConfig")) -- 18.11: LimitedOffer.PopupAfterRuns
local ui = script.Parent
local Bridge = require(ui.Bridge)
local Style = require(ui.util.Style)
local WindowStore = require(ui.WindowStore)
local WindowContext = require(ui.context.WindowContext)
local usePhase = require(ui.hooks.usePhase)
local useSignal = require(ui.hooks.useSignal)
local Toast = require(ui.components.Toast)
local Confetti = require(ui.fx.Confetti) -- confetti-port 14.11: AnimeTycoon purchase confetti 1:1
local Canvas = require(ui.hud.Canvas)
local Layer = require(ui.hud.Layer)
local Lobby = require(ui.hud.Lobby)
local RideHud = require(ui.hud.RideHud)
local Countdown = require(ui.hud.Countdown)
local BonePopups = require(ui.hud.BonePopups)
local TouchControls = require(ui.hud.TouchControls)
local Results = require(ui.windows.Results)
local ReviveOffer = require(ui.hud.ReviveOffer)
local HudConfig = require(ui.hud.HudConfig)
local LevelUp = require(ui.hud.LevelUp)
local CaseOpening = require(ui.CaseOpening)
local PodiumPlates = require(ui.world.PodiumPlates)
local LobbyInteract = require(ui.world.LobbyInteract)
local FreeRewardKiosk = require(ui.world.FreeRewardKiosk)
local Theme = require(ui.Theme)
local MusicPlayer = require(ui.hud.MusicPlayer)
local SettingsStore = require(ui.SettingsStore)
local Players = game:GetService("Players")

local e = React.createElement

local ERR = {
	NoCash = "Not enough Cash",
	Owned = "Already yours",
	RobuxOnly = "Get it in the SHOP",
	Locked = "Unlock the previous start first",
	NotReady = "Come back later",
	Busy = "One moment...",
	NotLoaded = "Loading your profile...",
	LevelLow = "Reach the level first",
	NotForSale = "Not for sale - try cases",
	Expired = "Too late to revive",
	Limit = "No more revives this run",
	NotInGroup = "Join the group first, then press CLAIM again", -- group-reward
	NotConfigured = "Coming soon - the group is not set up yet",
}

-- loading-dataready (19.11): PLAY / GO / AGAIN refusals by the real reason (RunClient.PlayFailed / PlayService).
-- NotLoaded: RunClient waits for the profile and starts again by itself (once).
local PLAY_ERR = {
	NotLoaded = "Loading your profile...",
	Busy = "Can't start right now — try again",
	Timeout = "Connection is slow — try again",
	NoTrack = "This start is not available — pick another",
	BadId = "This start is not available — pick another",
	Other = "Could not start the run — try again",
}

local function itemName(id)
	local it = Bridge.Cfg.Cosmetics and Bridge.Cfg.Cosmetics.ById[id or ""]
	return it and it.Name or "Item"
end

local function useTouch()
	local t, setT = React.useState(UserInputService.TouchEnabled)
	useSignal(UserInputService.LastInputTypeChanged, function(kind)
		if kind == Enum.UserInputType.Touch then
			setT(true)
		elseif kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Gamepad1 then
			-- ui-phone v3 (Daniil 12.11 19:08: «когда начинаю двигаться, плеер увеличивается»): the Studio phone emulator
			-- has TouchEnabled AND KeyboardEnabled → walking with WASD flipped the whole HUD to the PC layout (music
			-- player ×0.82 → ×1 + ⏮, Cash / quests moved). A phone-sized touch screen stays in the touch layout.
			local cam = workspace.CurrentCamera
			if UserInputService.TouchEnabled and cam and Theme.Tier(cam.ViewportSize) == "phone" then
				setT(true)
				return
			end
			setT(UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		end
	end)
	return t
end

local function onReply(r)
	local Boards = Bridge.Cfg.Boards
	if r.ok then
		if r.action == "BuyBoard" then
			local b = Boards.ById[r.id or ""]
			Toast.show(("%s is yours!"):format(b and b.Name or "Board"), "ok")
			Bridge.Run.EquipBoard(r.id) -- a bought board goes straight under the feet
		elseif r.action == "EquipBoard" then
			local b = Boards.ById[r.id or ""]
			Toast.show(("%s equipped"):format(b and b.Name or "Board"), "ok")
		elseif r.action == "UnlockZone" then
			local z = Bridge.Cfg.Economy.Zones[tonumber(r.id) or 0]
			Toast.show(("%s unlocked!"):format(z and z.Name or "Zone"), "ok")
		elseif r.action == "UnlockStart" then -- play_unlocks: the PLAY window plays the unlock animation itself
			local z, l = tostring(r.id or ""):match("^(%d+):(%w+)$")
			local line = z and Bridge.Cfg.Play.Line(tonumber(z), l)
			Toast.show(("%s unlocked!"):format(line and line.Name or "Start"), "ok")
		elseif r.action == "ClaimDaily" then
			local b = Boards.ById[r.id or ""] -- v12: day 7 = board (id = board id), else id = day
			local caseId = tostring(r.id or ""):match("^Case%.(%w+)$") -- ui v13: days 2/4/6 = free case (CaseOpening plays)
			local case = caseId and Bridge.Cfg.Cases.ById[caseId] or nil
			if case then
				Toast.show(("Free %s!"):format(case.Name), "ok")
			elseif b then
				Toast.show(("%s is yours!"):format(b.Name), "ok")
			else
				Toast.show(("+%s Cash!"):format(Style.Commas(r.amount or 0)), "ok")
			end
		elseif r.action == "Robux" or r.action == "Weekly" then
			if r.action == "Robux" then
				-- confetti-port (14.11, Daniil): like AnimeTycoon robux_purchase — server confirmed the grant (products and
				-- game passes; cases / Revive have their own replies) → full-screen confetti; sound ConfettiPop in Audio/Sfx
				Confetti.play({ count = 420 })
			end
			-- v7 shop: name what was bought (ProductConfig key "Board.Comet" / "Bundle.Viper" / "Weekly.TrailVoid"…)
			local kind, id = tostring(r.id or ""):match("^(%a+)%.?([%w_]*)")
			local name = nil
			if kind == "Board" or (r.action == "Weekly" and Boards.ById[r.id or ""]) then
				local b = Boards.ById[id ~= "" and id or r.id]
				name = b and b.Name
			elseif kind == "Bundle" then
				local b = Bridge.Cfg.Bundles and Bridge.Cfg.Bundles.ById[id]
				name = b and b.Name
			elseif kind == "Weekly" then
				local w = Boards.ById[id]
				name = (w and w.Name) or itemName(id)
			elseif kind == "Starter" then
				name = "Starter Pack"
			elseif kind == "Pass" then
				name = ({ VIP = "VIP", CashX2 = "x2 Cash", XpX2 = "x2 XP" })[id]
			elseif r.action == "Weekly" then
				name = itemName(r.id)
			end
			if (r.amount or 0) > 0 and kind == "Cash" then
				Toast.show(("+%s Cash!"):format(Style.Commas(r.amount)), "ok")
			else
				Toast.show(if name then ("%s is yours!"):format(name) else "Thank you!", "ok")
			end
		elseif r.action == "BuyItem" then
			Toast.show(("%s is yours!"):format(itemName(r.id)), "ok")
			local it = Bridge.Cfg.Cosmetics.ById[r.id or ""]
			if it and Bridge.Cfg.Cosmetics.SlotKind(it.Slot) ~= "Board" then
				Bridge.Run.EquipItem(r.id) -- like boards: a bought item goes straight on
			end
		elseif r.action == "EquipItem" then
			if r.id and r.id ~= "" then
				Toast.show(("%s equipped"):format(itemName(r.id)), "ok")
			end
		elseif r.action == "Customize" then
			Toast.show("Board updated", "ok")
		elseif r.action == "Group" then -- group-reward: the FREE window plays the confetti itself
			local b = Boards.ById[r.id or ""]
			Toast.show(("%s is yours!"):format(b and b.Name or "Board"), "ok")
		end
	elseif r.action ~= "Run" then
		local text = ERR[r.error or ""] or "Something went wrong"
		if r.action == "Group" and r.error == "Owned" then
			text = "Already claimed"
		elseif r.action == "Group" and r.error == "Busy" then
			text = "Roblox is busy - press CLAIM again"
		end
		if r.action == "Weekly" and r.error == "Expired" then
			text = "This week's item has changed"
		end
		if r.error == "NoCash" and r.amount then
			text = ("Need %s more Cash"):format(Style.Commas(r.amount))
		elseif r.error == "LevelLow" and r.amount then
			text = ("Reach level %d first"):format(r.amount)
		end
		Toast.show(text, "bad")
	end
end

local function ResultsHost(props)
	local res, setRes = React.useState(nil)
	local visible, setVisible = React.useState(false)
	useSignal(Bridge.Run.Result, function(r)
		if Bridge.Run.Phase() == "Results" and not r.aborted then
			setRes(r)
			setVisible(true)
		end
	end)
	useSignal(Bridge.Run.PhaseChanged, function(p)
		if p ~= "Results" then
			setVisible(false)
		end
	end)
	if not res then
		return nil
	end
	return e(WindowContext.Provider, { value = { accent = Theme.Windows.Results, open = WindowStore.open, close = WindowStore.close } }, {
		[tostring(res.runId)] = e(Results, {
			result = res,
			visible = visible,
			touch = props.touch,
			onClosed = function()
				setRes(nil)
			end,
			onAgain = function()
				setVisible(false)
				Bridge.Run.Again()
			end,
			onLobby = function()
				setVisible(false)
				Bridge.Run.Leave()
			end,
		}),
	})
end

local function UiRoot(props)
	local phase = usePhase()
	local touch = useTouch()
	local pg = props.playerGui

	useSignal(Bridge.Store.ShopReply, onReply)
	useSignal(Bridge.Run.ZoneLocked, function(zone) -- play_unlocks: maps are bought in PLAY (UNLOCK on the map)
		WindowStore.from("Auto").open("Play", { zone = zone })
	end)
	useSignal(Bridge.Run.StartLocked, function(zone, line) -- play_unlocks: a locked start → PLAY on it (UNLOCK)
		WindowStore.from("Auto").open("Play", { zone = zone, line = line })
	end)
	useSignal(Bridge.Run.DropInMenu, function(zone, line) -- v12 (Daniil 12.11): walked into DropIn at the arch → PLAY menu
		WindowStore.from("DropIn").open("Play", { zone = zone, line = line, fromDropIn = true })
	end)
	-- v12 (lead): the PLAY menu opened from DropIn closed (or replaced) → RunClient frees the rider (+ steps back if no start)
	useSignal(WindowStore.changed, function(id, args)
		if not (id == "Play" and args and args.fromDropIn) then
			Bridge.Run.DropInMenuClosed()
		end
	end)
	-- ui-phone-audit (12.11): Roblox's own thumbstick + jump (TouchGui) were drawn over every window on a phone (over the
	-- shop tabs, CLAIM, GO!) and over the ride's own stick / JUMP — hide them while a window is open or a run is on, give
	-- them back in the lobby (game only, not stories)
	local winOpen, setWinOpen = React.useState(WindowStore.isOpen())
	useSignal(WindowStore.changed, function(id)
		setWinOpen(id ~= nil)
	end)
	local rideOn = phase == "Countdown" or phase == "Riding" or phase == "Crashed" or phase == "Results"
	React.useEffect(function()
		if pg then
			pcall(function()
				GuiService.TouchControlsEnabled = not (winOpen or rideOn)
			end)
		end
	end, { winOpen, rideOn } :: { any })
	useSignal(Bridge.Run.PlayFailed, function(err) -- play-menu: PLAY did not start
		if err ~= "Locked" then -- Locked → the PLAY menu opens on the UNLOCK instead
			Toast.show(PLAY_ERR[err or ""] or PLAY_ERR.Other, if err == "NotLoaded" then nil else "bad")
		end
	end)
	useSignal(Bridge.Run.CaseOpened, function(res)
		if res and res.ok and res.items and #res.items > 0 then
			WindowStore.close()
			CaseOpening.Play(res)
		elseif res and not res.ok then
			Toast.show(if res.error == "NoCash" then "Not enough Cash" else "Could not open the case", "bad")
		end
	end)
	useSignal(Bridge.Run.OffTrack, function()
		Toast.show("Off the track!", "bad")
	end)
	React.useEffect(function() -- v4: name plates over the HALL OF FAME statues (game only)
		if pg then
			return PodiumPlates.Start(pg)
		end
		return nil
	end, {})
	React.useEffect(function() -- group-reward: FREE kiosk ProximityPrompt → FreeReward window (world/FreeRewardKiosk)
		if pg then
			return FreeRewardKiosk.Start(pg)
		end
		return nil
	end, {})
	React.useEffect(function() -- walk up to a lobby building → its window opens (world/LobbyInteract)
		if pg then
			return LobbyInteract.Start(pg)
		end
		return nil
	end, {})
	React.useEffect(function()
		Bridge.Run.SetResultsUi(true)
		-- daily reward ready on join → open the calendar once (like Kart).
		-- offers_onboarding (Daniil 19:39): NOT for a newcomer — only when the tutorial is passed (profile TutorialDone,
		-- attribute Setting_TutorialDone from SettingsSync) AND the player already has ≥ 1 finished run (totalRuns at
		-- join). A newcomer gets no DAILY popup in the first session; the badge on the DAILY tile stays.
		local shown = false
		local lp = Players.LocalPlayer
		local function check()
			local tut = lp and lp:GetAttribute("Setting_TutorialDone")
			if shown or not Bridge.Store.Data or tut == nil then
				return -- wait for both the profile and the settings
			end
			shown = true
			local veteran = tut == true and (Bridge.Store.Data.totalRuns or 0) >= 1
			if veteran and Bridge.Daily().ready and Bridge.Run.Phase() == "Lobby" and not WindowStore.isOpen() then
				task.delay(1.5, function()
					if Bridge.Run.Phase() == "Lobby" and not WindowStore.isOpen() then
						WindowStore.from("Auto").open("Daily")
					end
				end)
			end
		end
		check()
		local c = Bridge.Store.DataChanged:Connect(check)
		local c2 = lp and lp:GetAttributeChangedSignal("Setting_TutorialDone"):Connect(check)
		return function()
			c:Disconnect()
			if c2 then
				c2:Disconnect()
			end
		end
	end, {})
	-- offers_onboarding: the Limited Offer popup ONCE — back in the lobby after a finished run (totalRuns ≥ PopupAfterRuns = 4, Daniil 18.11), while the
	-- offer runs and the profile flag OfferSeen is false (SettingsStore default true → nothing before SettingsSync).
	React.useEffect(function()
		local function tryOffer()
			local d = Bridge.Store.Data
			if not d or (d.totalRuns or 0) < (EconomyConfig.Robux.LimitedOffer.PopupAfterRuns or 4) or SettingsStore.get("OfferSeen") ~= false then
				return
			end
			if not (Bridge.Run.OfferSecondsLeft and Bridge.Run.OfferSecondsLeft() > 0) then
				return
			end
			task.delay(1.2, function()
				if Bridge.Run.Phase() == "Lobby" and not WindowStore.isOpen() and SettingsStore.get("OfferSeen") == false then
					SettingsStore.set("OfferSeen", true) -- saved with the settings (Net SaveSettings.offerSeen)
					WindowStore.from("Auto").open("Offer")
				end
			end)
		end
		local prev = Bridge.Run.Phase()
		local c = Bridge.Run.PhaseChanged:Connect(function(p)
			if p == "Lobby" and prev ~= "Lobby" and prev ~= "Starting" then -- back from a run (not the join)
				tryOffer()
			end
			prev = p
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	React.useEffect(function()
		if phase ~= "Lobby" and phase ~= "Starting" then
			WindowStore.close()
		end
	end, { phase })

	local lobby = phase == "Lobby" or phase == "Starting"
	local riding = phase == "Countdown" or phase == "Riding" or phase == "Crashed"
	return e(React.Fragment, nil, {
		SnowLobby = e(Layer, { name = "SnowLobby", displayOrder = 4, playerGui = pg }, {
			Canvas = lobby and e(Canvas, {
				mode = "tall",
				render = function(_, _, tier)
					return { Lobby = e(Lobby, { phase = phase, phone = tier == "phone" }) }
				end,
			}) or nil,
		}),
		SnowRide = e(Layer, { name = "SnowRide", displayOrder = 5, playerGui = pg }, {
			Canvas = riding and e(Canvas, {
				mode = "hud",
				render = function(dw, dh, tier, scale)
					return {
						Touch = touch and phase ~= "Crashed" and e(TouchControls, { dh = dh, scale = scale }) or nil,
						Hud = e(RideHud, { dw = dw, dh = dh, tier = tier, touch = touch, phase = phase }),
						Countdown = e(Countdown),
						-- ui v13 (17.11): no bones on the crash screen (HudConfig.CrashShowsStats)
						Bones = (phase ~= "Crashed" or HudConfig.CrashShowsStats) and e(BonePopups, { phase = phase, tier = tier, dh = dh, position = UDim2.fromOffset(if tier == "phone" then 16 else 28, if tier == "phone" then 200 else 220) }) or nil,
						Revive = e(ReviveOffer, { dw = dw, dh = dh, touch = touch }),
					}
				end,
			}) or nil,
		}),
		-- v10: music player (lobby: full, top right; ride: compact ♪ + ⏭); hidden in Results and while a window is open
		SnowMusic = e(Layer, { name = "SnowMusic", displayOrder = 6, playerGui = pg }, {
			Canvas = (lobby or riding) and e(Canvas, {
				mode = "hud",
				render = function(dw, dh, tier, scale)
					return { Music = e(MusicPlayer, { dw = dw, dh = dh, scale = scale, touch = touch, tier = tier, phase = phase }) }
				end,
			}) or nil,
		}),
		SnowResults = e(Layer, { name = "SnowResults", displayOrder = 22, playerGui = pg, screenInsets = Enum.ScreenInsets.None }, {
			Host = e(ResultsHost, { touch = touch }),
		}),
		SnowToast = e(Layer, { name = "SnowToast", displayOrder = 30, playerGui = pg }, {
			Canvas = e(Canvas, {
				mode = "hud",
				render = function()
					return { Host = e(Toast.Host), LevelUp = e(LevelUp) }
				end,
			}),
		}),
	})
end

return UiRoot
