--!nonstrict
-- Menu (ui v1): left-side menu buttons 2 × 2 (Lucky Block / Steal An Egg: big square buttons at the left edge, under
-- the left thumb on a phone): Shop (pink, main money button — idle shine), Speed (blue), Rebirth (purple, «!» badge
-- when the next rebirth is affordable), Index (orange). Each opens its window (toggle).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Context = require(ui.Context)
local Button = require(ui.components.Button)
local Text = require(ui.components.Text)
local C = require(ui.components.Corner)
local useData = require(ui.hooks.useData)
local useWave = require(ui.hooks.useWave)

local e = React.createElement

local function rebirthReady(d): boolean
	if not d then
		return false
	end
	local need = Bridge.Cfg.Rebirth.Next(d.rebirths)
	if not need or d.cash < need.Cash then
		return false
	end
	for _, req in need.Pets do
		local n = 0
		for _, it in Bridge.MyItems() do
			local p = it.kind == "Pet" and not it.robux and not it.carried and Bridge.Cfg.Pet.ById[it.pet]
			if p and not p.Exclusive and p.Rarity == req.Rarity then
				n += 1
			end
		end
		if n < req.Count then
			return false
		end
	end
	return true
end

local function Badge(props)
	local t = useWave(true)
	return e("Frame", {
		Size = UDim2.fromOffset(36, 36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 8),
		BackgroundColor3 = Theme.Color.Red,
		ZIndex = 20,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Stroke = C.stroke(Color3.new(1, 1, 1), 3),
		Scale = e("UIScale", {
			Scale = t:map(function(x)
				return 1 + 0.12 * math.max(0, math.sin(x * 6))
			end),
		}),
		Label = e(Text, { text = props.text or "!", textSize = 26, zIndex = 21 }),
	})
end

local ITEMS = {
	{ id = "Shop", label = "Shop", icon = "Shop", style = "Pink", shine = true },
	{ id = "SpeedShop", label = "Speed", icon = "SpeedShop", style = "Blue" },
	{ id = "Rebirth", label = "Rebirth", icon = "Rebirth", style = "Purple" },
	{ id = "Index", label = "Index", icon = "Index", style = "Orange" },
}

local function Menu()
	local win = React.useContext(Context.Windows)
	local d = useData.player()
	useData.bases()
	local ready = rebirthReady(d)
	local children = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(112, 112),
			CellPadding = UDim2.fromOffset(16, 26),
			SortOrder = Enum.SortOrder.LayoutOrder,
			FillDirectionMaxCells = 2,
		}),
	}
	for i, it in ITEMS do
		children[it.id] = e("Frame", { BackgroundTransparency = 1, LayoutOrder = i }, {
			Btn = e(Button, {
				text = it.label,
				icon = it.icon,
				iconOnly = true,
				style = it.style,
				shine = it.shine,
				textSize = 26,
				size = UDim2.fromScale(1, 1),
				onClick = function()
					if win.current == it.id then
						win.close()
					else
						win.open(it.id)
					end
				end,
			}),
			Badge = if it.id == "Rebirth" and ready then e(Badge) else nil,
		})
	end
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(240, 264) }, children)
end

return Menu
