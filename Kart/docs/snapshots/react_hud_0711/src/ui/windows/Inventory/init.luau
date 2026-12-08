--!nonstrict
-- Inventory (ui-react 07.11): the inventory window — React version of the old StarterGui.KartInventory.
-- Turquoise (UiTheme.Windows.Inventory). Tabs Karts / Skills / Kill Effects on top, each shows ONLY its page (no shared
-- scroll); preview of the selected item on the left with the turning model; EQUIP → PlayerDataContext.equip (game:
-- Net.Equip). Equipped items: glow ring + EQUIPPED tag in the grid; Skills: the deck (4 slots) is a row on top of the
-- page. EQUIP on a skill with a full deck → pick mode: tap the slot to replace. Locked → GET IN SHOP (game: closes the
-- inventory, opens the Robux shop) / LOCKED (story).
-- Props (from App): args = { tab = "Karts" | "Skills" | "KillFx" }, visible, onClosed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
local ui = script.Parent.Parent -- init: script = Inventory
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local usePlayerData = require(ui.hooks.usePlayerData)
local useWindows = require(ui.hooks.useWindows)
local Items = require(script.Items)
local Preview = require(script.Preview)
local Page = require(script.Page)

local e = React.createElement

-- the window body (inside Window, so it gets the accent + fade from context)
local function Body(props)
	local pd = usePlayerData()
	local windows = useWindows()
	local d = pd.data
	local tab, setTab = React.useState(props.tab or "Karts")
	local selected, setSelected = React.useState(function()
		return Items.defaultId(props.tab or "Karts", d)
	end)
	local pickId, setPick = React.useState(nil)

	local items = React.useMemo(function()
		return Items.list(tab, d)
	end, { tab, d })
	local item = Items.find(items, selected)

	local function selectTab(id)
		if id ~= tab then
			setTab(id)
			setSelected(Items.defaultId(id, d))
			setPick(nil)
		end
	end
	local function select(it)
		setSelected(it.id)
		if pickId and it.id ~= pickId then
			setPick(nil)
		end
	end
	local function equip(it)
		if not it or not it.owned or it.equipped then
			return
		end
		setSelected(it.id)
		if it.kind == "Skill" and #d.deck >= Items.DeckSize then
			setPick(if pickId == it.id then nil else it.id) -- second press cancels
			return
		end
		setPick(nil)
		pd.equip(it.kind, it.id)
	end
	local function onSlot(i)
		if pickId then
			pd.equip("Skill", pickId, i)
			setPick(nil)
		elseif d.deck[i] then
			setSelected(d.deck[i])
		end
	end

	-- main button of the preview
	local button
	if item then
		if item.equipped then
			button = { look = "equipped", text = item.slot and ("IN DECK · SLOT " .. item.slot) or "EQUIPPED", disabled = true }
		elseif item.owned then
			if pickId == item.id then
				button = { look = "gift", text = "PICK A SLOT", onActivated = function() equip(item) end }
			else
				button = { look = "equip", onActivated = function() equip(item) end }
			end
		elseif windows.openLegacy then
			button = {
				look = "shop",
				onActivated = function()
					windows.close("Inventory")
					task.delay(UiTheme.Motion.CloseTime + 0.05, windows.openLegacy, "KartShop")
				end,
			}
		else
			button = { look = "locked", disabled = true }
		end
	end

	return e(React.Fragment, nil, {
		Tabs = e(Tabs, {
			tabs = Items.Tabs,
			active = tab,
			onSelect = selectTab,
			position = UDim2.fromOffset(446, 32),
		}),
		Preview = e(Preview, { item = item, button = button, fade = windows.fade }),
		["Page_" .. tab] = e(Page, { -- new key per tab → the page re-mounts (slide-in + cards appear)
			tab = tab,
			items = items,
			data = d,
			selectedId = item and item.id,
			pickId = pickId,
			fade = windows.fade,
			onSelect = select,
			onEquip = equip,
			onSlot = onSlot,
		}),
	})
end

local function Inventory(props)
	local windows = useWindows()
	local args = props.args or {}
	return e(Window, {
		id = "Inventory",
		title = "INVENTORY",
		visible = props.visible,
		onClosed = props.onClosed,
		onClose = function()
			windows.close("Inventory")
		end,
	}, {
		Body = e(Body, { tab = args.tab }),
	})
end

return Inventory
