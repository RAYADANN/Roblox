--!strict
-- Инвентарь / экипировка: вкладки BLADE / PISTOL / TECHNIQUE, сетка карточек (цвет = редкость,
-- не открытые — затемнены с LOCKED), справа — выбранный предмет крупно и EQUIP.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local SkinCatalog = require(ReplicatedStorage.shared.data.SkinCatalog)
local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local WeaponView = require(script.Parent.Parent.kit.WeaponView)
local Window = require(script.Parent.Parent.kit.Window)
local GameButton = require(script.Parent.Parent.kit.GameButton)
local ItemCard = require(script.Parent.Parent.kit.ItemCard)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local RARITY_ORDER = { Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Limited = 6 }
local TABS = {
	{ id = "BladeSkin", label = "BLADE" },
	{ id = "GunSkin", label = "PISTOL" },
	{ id = "Technique", label = "TECHNIQUE" },
}

type Entry = { id: string, name: string, rarity: string, icon: string, owned: boolean, subtitle: string? }

local function entries(slot: string, pr: Types.Profile): { Entry }
	local out: { Entry } = {}
	if slot == "Technique" then
		for _, id in CombatConfig.TechniqueOrder do
			local def = TechniqueConfig[id]
			if def then
				table.insert(out, {
					id = id,
					name = def.name,
					rarity = "Epic",
					icon = "tech_" .. id,
					owned = pr.ownedTechniques[id] == true or def.priceGems == 0,
					subtitle = "TECHNIQUE",
				})
			end
		end
		return out
	end
	for id, skin in SkinCatalog do
		if skin.slot == slot then
			table.insert(out, { id = id, name = skin.name, rarity = skin.rarity :: string, icon = "skin_" .. id, owned = pr.ownedSkins[id] == true })
		end
	end
	table.sort(out, function(a, b)
		if a.owned ~= b.owned then
			return a.owned
		end
		if a.rarity ~= b.rarity then
			return (RARITY_ORDER[a.rarity] or 0) > (RARITY_ORDER[b.rarity] or 0)
		end
		return a.name < b.name
	end)
	return out
end

local function TabButton(p: { label: string, active: boolean, order: number, onClick: () -> () }): React.Node
	return e(GameButton, {
		text = p.label,
		color = if p.active then "blue" else "grey",
		width = 150,
		height = 44,
		textSize = theme.TextSize.small,
		selected = p.active,
		order = p.order,
		onClick = p.onClick,
	})
end

export type Props = {
	profile: Types.Profile,
	onEquip: (slot: string, id: string) -> (),
	onClose: () -> (),
	initialTab: string?,
}

local function InventoryWindow(p: Props): React.Node
	local tab, setTab = React.useState(p.initialTab or "BladeSkin")
	local list = entries(tab, p.profile)
	local equippedId = (p.profile.equipped :: any)[tab]
	local selected, setSelected = React.useState(nil :: string?)
	local sel: Entry? = nil
	for _, en in list do
		if en.id == (selected or equippedId) then
			sel = en
		end
	end
	sel = sel or list[1]

	local tabs: { [string]: React.Node } = { List = Ui.list("x", theme.Space.sm, Enum.HorizontalAlignment.Left) }
	for i, t in TABS do
		tabs[t.id] = e(TabButton, {
			label = t.label,
			active = tab == t.id,
			order = i,
			onClick = function()
				setTab(t.id)
				setSelected(nil)
			end,
		})
	end

	local grid: { [string]: React.Node } = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(138, 170),
			CellPadding = UDim2.fromOffset(12, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Pad = Ui.pad(6),
	}
	for i, en in list do
		local isEq = en.id == equippedId
		grid[en.id] = e(ItemCard, {
			itemId = en.id,
			name = en.name,
			rarity = en.rarity,
			icon = en.icon,
			subtitle = en.subtitle,
			width = 138,
			height = 170,
			order = i,
			selected = sel ~= nil and sel.id == en.id,
			dimmed = not en.owned,
			badge = if isEq then "EQUIPPED" elseif not en.owned then "LOCKED" else nil,
			badgeColor = if isEq then theme.Colors.green else theme.Colors.grey,
			onClick = function()
				setSelected(en.id)
			end,
		})
	end

	local action: React.Node = nil
	if sel then
		local r = theme.Rarity[sel.rarity] or theme.Rarity.Common
		local isEq = sel.id == equippedId
		action = e("Frame", {
			BackgroundColor3 = theme.Colors.winBody2,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 60),
			Size = UDim2.new(0, 250, 1, -60),
		}, {
			Corner = Ui.corner(theme.Radius.card),
			Edge = Ui.stroke(r.fill, 3),
			Icon = e(WeaponView, { id = sel.id, icon = sel.icon, size = 150, anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 14) }),
			Name = Ui.text({
				text = string.upper(sel.name),
				size = theme.TextSize.body,
				stroke = theme.Stroke.text,
				wrap = true,
				boxSize = UDim2.new(1, -16, 0, 48),
				position = UDim2.fromOffset(8, 170),
			}),
			Rar = Ui.text({
				text = sel.subtitle or r.label,
				size = theme.TextSize.small,
				color = r.fill,
				stroke = 1.5,
				boxSize = UDim2.new(1, 0, 0, 20),
				position = UDim2.fromOffset(0, 218),
			}),
			Btn = e(GameButton, {
				text = if isEq then "EQUIPPED" elseif sel.owned then "EQUIP" else "LOCKED",
				color = if isEq or not sel.owned then "grey" else "green",
				disabled = isEq or not sel.owned,
				width = 218,
				height = 56,
				anchor = Vector2.new(0.5, 1),
				position = UDim2.new(0.5, 0, 1, -14),
				onClick = function()
					p.onEquip(tab, sel.id)
				end,
			}),
		})
	end

	return e(Window, { title = "Inventory", accent = "blue", width = 900, height = 560, onClose = p.onClose }, {
		Tabs = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52) }, tabs),
		Grid = e("ScrollingFrame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 60),
			Size = UDim2.new(1, -266, 1, -60),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = theme.Colors.white,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, grid),
		Detail = action,
	})
end

return InventoryWindow
