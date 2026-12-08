--!strict
-- Registry (ui-react 07.11): window id → component. A window component gets props { args, visible, onClosed } and
-- renders components/Window around its body (see windows/Inventory/init.luau). Ids = keys of UiTheme.Windows.
-- New window: add windows/<Name>/init.luau, register it here, give it an accent in Shared/UiTheme.Windows.
local Registry = {
	Inventory = require(script.Parent.Inventory),
	BucksShop = require(script.Parent.BucksShop), -- ui-react 07.11 (windows task)
	Settings = require(script.Parent.Settings),
	Rewards = require(script.Parent.Rewards),
	DailyRewards = require(script.Parent.DailyRewards), -- login calendar, no lobby button
}

return Registry
