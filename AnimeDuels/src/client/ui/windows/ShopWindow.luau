--!strict
-- Магазин техник: карточки в ряд (иконка, название, перезарядка, описание),
-- внизу — зелёная цена с иконкой гема / EQUIP / EQUIPPED. Мало гемов — цена серая.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local theme = require(script.Parent.Parent.theme)
local Content = require(script.Parent.Parent.content)
local Ui = require(script.Parent.Parent.kit.Ui)
local Icon = require(script.Parent.Parent.kit.Icon)
local Window = require(script.Parent.Parent.kit.Window)
local GameButton = require(script.Parent.Parent.kit.GameButton)
local usePop = require(script.Parent.Parent.kit.usePop)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local CARD_W, CARD_H = 268, 400

export type Props = {
	profile: Types.Profile,
	onBuy: (id: string) -> (),
	onEquip: (slot: string, id: string) -> (),
	onClose: () -> (),
}

local function Card(p: { id: string, order: number, profile: Types.Profile, onBuy: (string) -> (), onEquip: (string, string) -> () }): React.Node
	local def = TechniqueConfig[p.id]
	local pop = usePop(p.id, 0.8, 0.24 + p.order * 0.04)
	local owned = p.profile.ownedTechniques[p.id] == true or def.priceGems == 0
	local equipped = p.profile.equipped.Technique == p.id
	local affordable = p.profile.gems >= def.priceGems
	local style = theme.Button.purple

	local button: React.Node
	if equipped then
		button = e(GameButton, { text = "EQUIPPED", color = "grey", width = CARD_W - 32, height = 56, disabled = true, selected = true })
	elseif owned then
		button = e(GameButton, {
			text = "EQUIP",
			color = "blue",
			width = CARD_W - 32,
			height = 56,
			onClick = function()
				p.onEquip("Technique", p.id)
			end,
		})
	else
		button = e(GameButton, {
			text = Ui.fmtInt(def.priceGems),
			icon = "gem",
			color = "green",
			width = CARD_W - 32,
			height = 56,
			disabled = not affordable,
			onClick = function()
				p.onBuy(p.id)
			end,
		})
	end

	return e("Frame", {
		Name = "Tech_" .. p.id,
		BackgroundColor3 = style.fill,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		LayoutOrder = p.order,
	}, {
		Pop = e("UIScale", { ref = pop }),
		Corner = Ui.corner(theme.Radius.card),
		Sheen = Ui.sheen(0.35),
		Edge = Ui.stroke(if equipped then theme.Colors.white else style.dark, if equipped then 4 else 3),
		Icon = e(Icon, { name = "tech_" .. p.id, size = 112, anchor = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 16) }),
		Name = Ui.text({
			text = string.upper(def.name),
			size = theme.TextSize.large,
			stroke = theme.Stroke.textBig,
			boxSize = UDim2.new(1, -16, 0, 30),
			position = UDim2.fromOffset(8, 140),
		}),
		Cd = Ui.text({
			text = string.format("COOLDOWN %ds", def.cooldown),
			size = theme.TextSize.tiny,
			color = theme.Colors.yellow,
			stroke = 1.5,
			boxSize = UDim2.new(1, 0, 0, 18),
			position = UDim2.fromOffset(0, 174),
		}),
		Desc = Ui.text({
			text = Content.TechniqueDesc[p.id] or "",
			size = theme.TextSize.small,
			face = theme.Face.bold,
			stroke = 1.5,
			wrap = true,
			yAlign = Enum.TextYAlignment.Top,
			boxSize = UDim2.new(1, -32, 0, 90),
			position = UDim2.fromOffset(16, 204),
		}),
		Owned = if owned and not equipped
			then Ui.text({
				text = "OWNED",
				size = theme.TextSize.tiny,
				color = theme.Colors.green,
				stroke = 1.5,
				boxSize = UDim2.fromOffset(80, 18),
				position = UDim2.fromOffset(10, 10),
				xAlign = Enum.TextXAlignment.Left,
			})
			else nil,
		Buy = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -14),
			Size = UDim2.fromOffset(CARD_W - 32, 56),
		}, { B = button }),
	})
end

local function ShopWindow(p: Props): React.Node
	local cards: { [string]: React.Node } = {
		List = Ui.list("x", theme.Space.md, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top),
	}
	for i, id in CombatConfig.TechniqueOrder do
		if TechniqueConfig[id] then
			cards[id] = e(Card, { id = id, order = i, profile = p.profile, onBuy = p.onBuy, onEquip = p.onEquip })
		end
	end
	return e(Window, { title = "Shop", accent = "yellow", width = 900, height = 540, onClose = p.onClose }, {
		Tab = Ui.text({
			text = "TECHNIQUES",
			size = theme.TextSize.body,
			stroke = theme.Stroke.text,
			xAlign = Enum.TextXAlignment.Left,
			boxSize = UDim2.fromOffset(300, 24),
		}),
		Gems = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(240, 24),
		}, {
			List = Ui.list("x", 6, Enum.HorizontalAlignment.Right),
			Icon = e(Icon, { name = "gem", size = 22, order = 1 }),
			N = Ui.text({ text = Ui.fmtInt(p.profile.gems), size = theme.TextSize.body, autoX = true, order = 2 }),
		}),
		Cards = e("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 36),
			Size = UDim2.new(1, 0, 1, -36),
		}, cards),
	})
end

return ShopWindow
