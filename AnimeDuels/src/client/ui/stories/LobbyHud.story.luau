--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.LobbyHud — Лобби-HUD: уровень, гемы с +, меню слева, ожидание на площадке

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local mount = require(script.Parent.mount)
local Mocks = require(script.Parent.Mocks)
local LobbyHud = require(script.Parent.Parent.lobby.LobbyHud)
local WeaponBar = require(script.Parent.Parent.hud.WeaponBar)

-- state "Lobby" — подсказка; "Queued" — ожидание соперника; "Countdown" (team = nil) — старт матча.
return mount.scaled(React.createElement(React.Fragment, nil, {
	Lobby = React.createElement(LobbyHud, {
		profile = Mocks.profile(),
		match = Mocks.match("Queued", { team = nil, endsAt = workspace:GetServerTimeNow() + 14 }),
		menuBadges = { Cases = true },
		onOpen = function(id) print("open", id) end,
		onAddGems = function() print("add gems") end,
		onLeavePad = function() print("leave") end,
	}),
	Weapons = React.createElement(WeaponBar, { combat = Mocks.combat({ gunCd = 0, techCd = 0, techLeft = 0 }), showKeys = true, showTech = true }),
}))
