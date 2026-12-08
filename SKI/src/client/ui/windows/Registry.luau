--!strict
-- Registry (Snowboard ui 09.11): window id → component (props { args, visible, onClosed }). One window at a time
-- (WindowStore). The results screen is NOT here: UiRoot shows it from RunClient.Result (it has no X, only AGAIN / LOBBY).
local Registry = {
	Boards = require(script.Parent.Boards),
	Shop = require(script.Parent.Shop), -- v8: ROBUX SHOP
	CashShop = require(script.Parent.CashShop), -- v8: CASH SHOP (lobby SHOP hut)
	Daily = require(script.Parent.Daily),
	Zones = require(script.Parent.Zones),
	Settings = require(script.Parent.Settings),
	Locker = require(script.Parent.Locker), -- v4: customization (board constructor / rider gear / effects)
	Play = require(script.Parent.Play), -- play-menu: map + start zone → GO
	Offer = require(script.Parent.Offer),
	FreeReward = require(script.Parent.FreeReward), -- group-reward: FREE board for joining the group (+ like) -- offers_onboarding: Limited Offer popup (once after the first run / HUD pill)
}

return Registry
