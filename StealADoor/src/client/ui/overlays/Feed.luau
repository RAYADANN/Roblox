--!nonstrict
-- Feed (ui v1): turns game signals into toasts / windows (renders nothing).
--   Systems.Notify {kind, text}         → toast in the kind colour (server texts as they are)
--   Systems.StealAlert {kind, other…}   → theft toasts (owner alarms are big red)
--   Systems.RebirthDone                 → «Rebirth N! Cash xM» (+ closes the Rebirth window)
--   Systems.OfflineEarnings             → window «Welcome back!»
--   Bridge.ShopRequested (booth prompts) → Speed Shop (Treadmill / Trails tab) or the Robux shop
--   Run.BuyResult ok                    → «Door bought! It's waiting at your base» (errors: the server Notify)
-- PurchaseResult: the server already sends Notify «Thank you for your purchase!» → no second toast.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Format = require(ui.util.Format)
local Context = require(ui.Context)
local Toasts = require(script.Parent.Toasts)
local useSignal = require(ui.hooks.useSignal)

local function itemName(a): string
	if a.lootbox then
		return "lootbox"
	end
	local p = Bridge.Cfg.Pet.ById[a.pet]
	return p and p.Name or "pet"
end

local STEAL = {
	Stolen = { "%s is stealing your %s! Hit them with your bat!", "Alarm" },
	Taking = { "You grabbed %s's %s - run to your base!", "Steal" },
	Dropped = { "You dropped the %s!", "Error" },
	Recovered = { "You got your %s back!", "Success" },
	Returned = { "Your %s is back on your base", "Success" },
	Delivered = { "You stole %s's %s!", "Success" },
	Lost = { "%s stole your %s!", "Alarm" },
}

local function Feed()
	local win = React.useContext(Context.Windows)
	useSignal(Bridge.Systems.Notify, function(n)
		Toasts.show(n.text, n.kind)
	end)
	useSignal(Bridge.Systems.StealAlert, function(a)
		local s = STEAL[a.kind]
		if not s then
			return
		end
		local name = itemName(a)
		local text
		if a.kind == "Dropped" or a.kind == "Recovered" or a.kind == "Returned" then
			text = s[1]:format(name)
		else
			text = s[1]:format(if a.other ~= "" then a.other else "Someone", name)
		end
		Toasts.show(text, s[2], if s[2] == "Alarm" then 4.5 else nil)
	end)
	useSignal(Bridge.Systems.RebirthDone, function(r)
		if win.current == "Rebirth" then
			win.close()
		end
		Toasts.show(("Rebirth %d! Cash %s"):format(r.rebirths, Format.Mult(r.cashMult)), "Success", 4)
	end)
	useSignal(Bridge.Systems.OfflineEarnings, function(o)
		win.open("Offline", { cash = o.cash, seconds = o.seconds })
	end)
	-- v1.1: lobby booths (Lobby.Shops.*) → the matching window / tab
	useSignal(Bridge.ShopRequested, function(name)
		if name == "SpeedShop" then
			win.open("SpeedShop", { tab = "Treadmill" })
		elseif name == "TrailsShop" then
			win.open("SpeedShop", { tab = "Trails" })
		elseif name == "RobuxShop" then
			win.open("Shop", { tab = "Featured" })
		end
	end)
	useSignal(Bridge.Run.BuyResult, function(r)
		if r.ok then
			Toasts.show("Door bought! It's waiting at your base", "Success")
		end
	end)
	return nil
end

return Feed
