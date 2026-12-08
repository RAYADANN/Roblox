--!nonstrict
-- KartShop (client, ui, 05.11): shop window 1:1 with Daniil's video reference (docs/references/shop/,
-- docs/reports/ui_shop.md). The look lives in the PLACE: StarterGui.KartShop {Open, Close, Dim, Window{UIScale,
-- Left{Logo, Title, Tabs{Pill, Tab_<Id>{Hover, Label}}}, Close{Button}, Scroll{Content{Section_<Id>{Header, Card_N}}}}}
-- — Daniil edits it by hand (Ctrl+S); rebuild: tools/shop_build.luau. This code only: opens/closes, scales the
-- window (UIScale), switches tabs (pill + smooth scroll), lights the tab of the section in view, animates cards in,
-- writes prices from ProductConfig and prompts the purchase when the id there is > 0; gift buttons only print.
-- Ambient FX (ui 05.11, 2nd task) — one Heartbeat, connected only while the window is open: Daniil's dot texture
-- crawls diagonally (Dim + Coins cards + pill), "Shine" bands sweep cards / price buttons / the pill / «VIP Pass»,
-- the rainbow x10 button and 1% slot rotate their gradients, the VIP glow + gold frame pulse.
-- Every knob is an attribute on the ScreenGui KartShop (read live): see docs/reports/ui_shop.md.
-- Open from any client script: PlayerGui.KartShop.Open:Fire()  or  :Fire("Coins")  (section id: VIP/Bundles/Cases/Coins; VIP = «Game Passes»).
-- Studio preview without the lobby: workspace attribute ShopPreview = true opens it.
-- 05.11 (stories): all the window logic moved to KartShopView.luau (same code, Mount(gui, opts)) so the Hoarcekat
-- stories (ReplicatedStorage.UI.stories.KartShop*) show the very same window without the game.
local Players = game:GetService("Players")

local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))
local View = require(script.Parent:WaitForChild("KartShopView"))

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = Tpl.Screen("KartShop")
gui.Enabled = false
local shop = View.Mount(gui, { player = player, playerGui = pg })
local open, close = shop.open, shop.close

Tpl.Find(gui, "Open").Event:Connect(open)
Tpl.Find(gui, "Close").Event:Connect(close)
if workspace:GetAttribute("ShopPreview") then
	task.delay(2, open)
end
workspace:GetAttributeChangedSignal("ShopPreview"):Connect(function()
	if workspace:GetAttribute("ShopPreview") then
		open()
	else
		close()
	end
end)
