--!strict
-- Корень экранов матча в игре: стор + ArenaBridge (сигналы боя/матча) → HUD.
-- UiConfig.HudVersion: "v4" — RA-повтор (ui/ra/hud, этап 2 UI v4); "v1" — прежний ArenaHud (код оставлен, выключен).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaBridge = require(script.Parent.ArenaBridge)
local ArenaHud = require(script.Parent.ArenaHud)
local ArenaStore = require(script.Parent.ArenaStore)
local ArenaTypes = require(script.Parent.ArenaTypes)
local MockArena = require(script.Parent.MockArena)
local UiConfig = require(script.Parent.UiConfig)
local HudV4 = require(script.Parent.Parent.ra.hud)

local function ArenaRoot(): React.Node
	local storeRef = React.useRef(nil :: ArenaStore.Store?)
	if storeRef.current == nil then
		storeRef.current = ArenaStore.new()
	end
	local store = storeRef.current :: ArenaStore.Store
	local state, setState = React.useState(store.getState())
	local actions, setActions = React.useState(MockArena.actions() :: ArenaTypes.Actions)

	React.useEffect(function()
		local unsubscribe = store.subscribe(setState)
		local realActions, stop = ArenaBridge.start(store)
		setActions(realActions)
		setState(store.getState())
		return function()
			unsubscribe()
			stop()
		end
	end, {})

	local hud = if UiConfig.HudVersion == "v4" then HudV4 else ArenaHud
	return React.createElement(hud, { state = state, actions = actions })
end

return ArenaRoot
