--!nonstrict
-- PetCard (ui v1): card of MY pet on the base (Grow a Garden 2 «Pet Info» + Lucky Block upgrade sign «Level 5 → 6»):
-- picture well (stub until a ViewportFrame render of the model), name, rarity tag (rainbow for Godly / Secret),
-- mutation tag, Level before → after, income before → after, green «Upgrade $X» (main action, shine) and «Sell $Y».
-- Opened by the «Manage» prompt on my pet (world/ItemTags). Args: { slot }. The slot emptied (sold / stolen) → closes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Format = require(ui.util.Format)
local Window = require(ui.components.Window)
local Button = require(ui.components.Button)
local Text = require(ui.components.Text)
local Panel = require(ui.components.Panel)
local Icon = require(ui.components.Icon)
local BeforeAfter = require(ui.components.BeforeAfter)
local RarityTag = require(ui.components.RarityTag)
local C = require(ui.components.Corner)
local useData = require(ui.hooks.useData)

local e = React.createElement

local function PetCard(props)
	local d = useData.player()
	-- selling is one tap away from losing a rare pet: the first tap arms «Sure?» for 3 s, the second sells
	local armed, setArmed = React.useState(false)
	React.useEffect(function()
		if not armed then
			return nil
		end
		local th = task.delay(3, function()
			setArmed(false)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, { armed })
	useData.bases()
	local slot = props.args and props.args.slot or 0
	local it = Bridge.MyItem(slot)
	local P = Bridge.Cfg.Pet
	local cfg = it and it.kind == "Pet" and P.ById[it.pet]

	React.useEffect(function()
		if not cfg and props.onClose then
			props.onClose() -- sold / stolen / unpacked into something else
		end
		return nil
	end, { cfg ~= nil and cfg ~= false })

	if not cfg then
		return e(Window, { title = "Pet", size = Vector2.new(820, 500), visible = props.visible, onClose = props.onClose, onClosed = props.onClosed })
	end

	local cashMult = d and d.cashMult or 1
	local lvl = it.level
	local mut = it.mutation
	local inc = P.Income(it.pet, lvl, mut) * cashMult
	local cost = P.UpgradeCost(it.pet, lvl)
	local incNext = P.Income(it.pet, lvl + 1, mut) * cashMult
	local sell = P.SellPrice(it.pet, lvl, mut)
	local cash = d and d.cash or 0

	return e(Window, {
		title = "Pet Info",
		size = Vector2.new(860, 520),
		visible = props.visible,
		onClose = props.onClose,
		onClosed = props.onClosed,
	}, {
		Pic = e(Panel, { kind = "Inset", size = UDim2.fromOffset(250, 250), position = UDim2.fromOffset(4, 4) }, {
			Icon = e(Icon, { id = "Pet", size = UDim2.fromOffset(170, 170), position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) }),
		}),
		Info = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -290, 0, 260), Position = UDim2.fromOffset(282, 0) }, {
			List = C.list(Enum.FillDirection.Vertical, 10, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top),
			Name = e(Text, {
				text = cfg.Name,
				textSize = 54,
				size = UDim2.new(1, 0, 0, 62),
				xAlign = Enum.TextXAlignment.Left,
				thickness = 4,
				layoutOrder = 1,
			}),
			Tags = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 2 }, {
				List = C.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Left),
				Rarity = e(RarityTag, { rarity = cfg.Rarity, layoutOrder = 1, textSize = 24 }),
				Mut = if mut ~= "None" then e(RarityTag, { rarity = mut, mutation = true, layoutOrder = 2, textSize = 24 }) else nil,
				Robux = if it.robux then e(RarityTag, { rarity = "Legendary", text = "Exclusive", layoutOrder = 3, textSize = 24 }) else nil,
			}),
			Lvl = e(BeforeAfter, {
				label = "Level",
				before = tostring(lvl),
				after = if cost then tostring(lvl + 1) else "MAX",
				style = "Orange",
				icon = "Upgrade",
				width = 540,
				height = 60,
				layoutOrder = 3,
			}),
			Inc = e(BeforeAfter, {
				before = Format.PerSec(inc),
				after = if cost then Format.PerSec(incNext) else "MAX",
				style = "Green",
				icon = "Cash",
				width = 540,
				height = 60,
				layoutOrder = 4,
			}),
		}),
		Buttons = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 96), Position = UDim2.new(0, 0, 1, -100) }, {
			List = C.list(Enum.FillDirection.Horizontal, 24),
			Upgrade = e(Button, {
				text = if cost then "Upgrade " .. Format.Money(cost) else "Max level",
				icon = if cost then "Upgrade" else nil,
				style = "Green",
				disabled = cost == nil or cash < cost,
				shine = cost ~= nil and cash >= cost,
				size = UDim2.fromOffset(420, 84),
				layoutOrder = 1,
				onClick = function()
					Bridge.Systems.UpgradePet(slot)
				end,
			}),
			Sell = e(Button, {
				text = if armed then "Sure? " .. Format.Money(sell) else "Sell " .. Format.Money(sell),
				icon = "Sell",
				style = if armed then "Orange" else "Red",
				size = UDim2.fromOffset(300, 84),
				layoutOrder = 2,
				onClick = function()
					if armed then
						setArmed(false)
						Bridge.Systems.SellPet(slot)
					else
						setArmed(true)
					end
				end,
			}),
		}),
	})
end

return PetCard
