--!nonstrict
-- Index (ui v1): the pet catalogue, world by world (GDD §6: 6 pets per world, 42 + exclusives). World pills in the
-- body (7 worlds don't fit the header), 3 × 2 grid: picture stub, name, rarity tag, base income. Pets that stand on
-- my base right now are lit with «Owned ×N»; the rest are dimmed «?». NB: the data has no «ever discovered» list —
-- a real collection index needs it from coder-systems (question in docs/reports/ui_v1.md).
-- Args: { world }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Window = require(ui.components.Window)
local Tabs = require(ui.components.Tabs)
local Scroll = require(ui.components.Scroll)
local Panel = require(ui.components.Panel)
local Text = require(ui.components.Text)
local Icon = require(ui.components.Icon)
local RarityTag = require(ui.components.RarityTag)
local useData = require(ui.hooks.useData)

local e = React.createElement

local function owned(): { [string]: number }
	local out = {}
	for _, it in Bridge.MyItems() do
		if it.kind == "Pet" then
			out[it.pet] = (out[it.pet] or 0) + 1
		end
	end
	return out
end

local function PetTile(props)
	local p, n = props.pet, props.count
	local have = n > 0
	return e(Panel, {
		kind = "Card",
		layoutOrder = props.order,
		top = if have then nil else Theme.Darken(Theme.Color.CardTop, 0.45),
		bot = if have then nil else Theme.Darken(Theme.Color.CardBot, 0.45),
	}, {
		Pic = e(Panel, { kind = "Inset", size = UDim2.new(1, -24, 0, 130), position = UDim2.fromOffset(12, 12), radius = 12 }, {
			Icon = e(Icon, { id = "Pet", size = UDim2.fromOffset(96, 96), position = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5) }),
			Owned = have and e(Text, {
				text = "x" .. n,
				textSize = Theme.Size.Body + 2,
				color = Theme.Color.Gold,
				size = UDim2.fromOffset(60, 30),
				position = UDim2.new(1, -8, 0, 6),
				anchor = Vector2.new(1, 0),
				xAlign = Enum.TextXAlignment.Right,
			}) or nil,
		}),
		Name = e(Text, {
			text = p.Name,
			textSize = Theme.Size.Big - 2,
			scaled = true,
			size = UDim2.new(1, -16, 0, 34),
			position = UDim2.fromOffset(8, 150),
		}),
		Tag = e(RarityTag, { rarity = p.Rarity, position = UDim2.new(0.5, 0, 0, 190), anchor = Vector2.new(0.5, 0), textSize = 18 }),
		Inc = e(Text, {
			text = Format.PerSec(p.Income),
			textSize = Theme.Size.Body,
			color = Theme.Color.Cash,
			stroke = Theme.Color.CashStroke,
			size = UDim2.new(1, -16, 0, 28),
			position = UDim2.fromOffset(8, 230),
		}),
	})
end

local function Index(props)
	useData.bases()
	local worlds = Bridge.Cfg.Pet.Worlds
	local world, setWorld = React.useState(props.args and props.args.world or worlds[1].Id)
	local have = owned()
	local tabs = {}
	for i, w in worlds do
		local info = Bridge.Cfg.World.ById[w.Id]
		tabs[i] = { id = w.Id, label = info and info.Name or w.Id, style = Theme.TabColors[(i - 1) % #Theme.TabColors + 1] }
	end
	local list = {}
	local got = 0
	for _, p in Bridge.Cfg.Pet.List do
		if (have[p.Id] or 0) > 0 then
			got += 1
		end
	end
	for i, p in Bridge.Cfg.Pet.ByWorld[world] or {} do
		list[p.Id] = e(PetTile, { pet = p, count = have[p.Id] or 0, order = i })
	end
	return e(Window, {
		title = "Index",
		size = Vector2.new(1080, 680),
		visible = props.visible,
		onClose = props.onClose,
		onClosed = props.onClosed,
		header = e(Text, {
			text = ("On your base: %d / %d"):format(got, #Bridge.Cfg.Pet.List),
			textSize = Theme.Size.Body + 4,
			autoX = true,
			size = UDim2.new(0, 0, 1, 0),
		}),
	}, {
		Worlds = e("ScrollingFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 70),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 6,
			BorderSizePixel = 0,
		}, {
			Tabs = e(Tabs, { tabs = tabs, selected = world, onSelect = setWorld, height = 48, position = UDim2.fromOffset(6, 4) }),
		}),
		[world] = e("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -76), Position = UDim2.fromOffset(0, 76) }, {
			Grid = e(Scroll, { grid = Vector2.new(300, 270), gap = 16 }, list),
		}),
	})
end

return Index
