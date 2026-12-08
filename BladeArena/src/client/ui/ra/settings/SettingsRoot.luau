--!strict
-- Корень окна Settings (ScreenGui SettingsUI, монтирует client/settings/SettingsClient). Открыто, пока страница лобби
-- = "Settings" (LobbyClient: док лобби, клавиша Settings/P, в матче тоже). Валюта — из LoadoutController.
-- Действия — SettingsClient (set/reset/setBind/…); Quality дополнительно ставит пресет (Cfg.QualityPreset).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local PageFrame = require(script.Parent.Parent.lobby.parts.PageFrame)
local Cfg = require(script.Parent.SettingsConfig)
local SettingsPage = require(script.Parent.SettingsPage)
local e = React.createElement

export type Props = { settings: any, lobby: any?, loadout: any? }

local function useSub(src: any?, pick: (any) -> any, def: any): any
	local st, setSt = React.useState(if src then pick(src.getState()) else def)
	React.useEffect(function()
		if not src then
			return nil
		end
		setSt(pick(src.getState()))
		return src.subscribe(function(s: any)
			setSt(pick(s))
		end)
	end, {})
	return st
end

local function SettingsRoot(props: Props)
	local open = useSub(props.lobby, function(s: any)
		return s.page == "Settings"
	end, false)
	local money = useSub(props.loadout, function(s: any)
		return { coins = s.coins or 0, gems = s.gems or 0 }
	end, { coins = 0, gems = 0 })
	local settings = useSub(props.settings, function(s: any)
		return s.settings
	end, props.settings.get())
	local mounted = PageFrame.usePresence(open, 0.16)

	local sc = props.settings
	local actions = React.useMemo(function()
		return {
			set = function(section: string, key: string, value: any)
				if section == "graphics" and key == "quality" and sc.setMany then
					local preset = Cfg.QualityPreset[value] or {}
					local changes = { graphics = table.clone(preset.graphics or {}), effects = table.clone(preset.effects or {}) }
					changes.graphics.quality = value
					sc.setMany(changes)
				else
					sc.set(section, key, value)
				end
			end,
			reset = sc.reset,
			setBind = sc.setBind,
			setFriendTicked = sc.setFriendTicked,
			setAllFriends = sc.setAllFriends,
		}
	end, {})

	if not mounted then
		return nil
	end
	return e(SettingsPage, {
		visible = open,
		settings = settings,
		actions = actions,
		coins = money.coins,
		gems = money.gems,
		onClose = sc.close,
		onPlus = if props.lobby
			then function()
				props.lobby.openPage("Shop")
			end
			else nil,
	})
end

return SettingsRoot
