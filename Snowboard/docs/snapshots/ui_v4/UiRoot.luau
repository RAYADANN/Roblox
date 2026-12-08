--!nonstrict
-- UiRoot (Snowboard ui 09.11): everything that is not a window, by RunClient phase:
--   «SnowLobby» (DisplayOrder 4)  Lobby / Starting      — lobby HUD (tiles, Cash, drop-in hint — v2: no PLAY)
--   «SnowRide»  (DisplayOrder 5)  Countdown / Riding / Crashed — ride HUD, countdown, bone popups, touch controls
--   «SnowResults» (DisplayOrder 22) Results             — results window (AGAIN / LOBBY)
--   «SnowToast» (DisplayOrder 30)                        — toasts (shop replies)
-- Also: closes any open window when a run starts; ZoneLocked → ZONES window on that zone; ShopReply → toast.
-- Props: playerGui.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent
local Bridge = require(ui.Bridge)
local Style = require(ui.util.Style)
local WindowStore = require(ui.WindowStore)
local WindowContext = require(ui.context.WindowContext)
local usePhase = require(ui.hooks.usePhase)
local useSignal = require(ui.hooks.useSignal)
local Toast = require(ui.components.Toast)
local Canvas = require(ui.hud.Canvas)
local Layer = require(ui.hud.Layer)
local Lobby = require(ui.hud.Lobby)
local RideHud = require(ui.hud.RideHud)
local Countdown = require(ui.hud.Countdown)
local BonePopups = require(ui.hud.BonePopups)
local TouchControls = require(ui.hud.TouchControls)
local Results = require(ui.windows.Results)
local Theme = require(ui.Theme)

local e = React.createElement

local ERR = {
	NoCash = "Not enough Cash",
	Owned = "Already yours",
	RobuxOnly = "Get it in the SHOP",
	Locked = "Unlock the zone before it first",
	NotReady = "Come back later",
	Busy = "One moment...",
	NotLoaded = "Loading your data...",
}

local function useTouch()
	local t, setT = React.useState(UserInputService.TouchEnabled)
	useSignal(UserInputService.LastInputTypeChanged, function(kind)
		if kind == Enum.UserInputType.Touch then
			setT(true)
		elseif kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Gamepad1 then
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
		elseif r.action == "ClaimDaily" then
			Toast.show(("+%s Cash!"):format(Style.Commas(r.amount or 0)), "ok")
		elseif r.action == "Robux" then
			Toast.show("Thank you!", "ok")
		end
	elseif r.action ~= "Run" then
		local text = ERR[r.error or ""] or "Something went wrong"
		if r.error == "NoCash" and r.amount then
			text = ("Need %s more Cash"):format(Style.Commas(r.amount))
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
	useSignal(Bridge.Run.ZoneLocked, function(zone)
		WindowStore.open("Zones", { focus = zone })
	end)
	useSignal(Bridge.Run.OffTrack, function()
		Toast.show("Off the track!", "bad")
	end)
	React.useEffect(function()
		Bridge.Run.SetResultsUi(true)
		-- daily reward ready on join → open the calendar once (like Kart)
		local shown = false
		local function check()
			if shown or not Bridge.Store.Data then
				return
			end
			shown = true
			if Bridge.Daily().ready and Bridge.Run.Phase() == "Lobby" and not WindowStore.isOpen() then
				task.delay(1.5, function()
					if Bridge.Run.Phase() == "Lobby" and not WindowStore.isOpen() then
						WindowStore.open("Daily")
					end
				end)
			end
		end
		check()
		local c = Bridge.Store.DataChanged:Connect(check)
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
				render = function()
					return { Lobby = e(Lobby, { phase = phase }) }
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
						Bones = e(BonePopups, { phase = phase, position = UDim2.fromOffset(36, 210) }),
					}
				end,
			}) or nil,
		}),
		SnowResults = e(Layer, { name = "SnowResults", displayOrder = 22, playerGui = pg }, {
			Host = e(ResultsHost, { touch = touch }),
		}),
		SnowToast = e(Layer, { name = "SnowToast", displayOrder = 30, playerGui = pg }, {
			Canvas = e(Canvas, {
				mode = "hud",
				render = function()
					return { Host = e(Toast.Host) }
				end,
			}),
		}),
	})
end

return UiRoot
