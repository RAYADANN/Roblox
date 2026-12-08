--!strict
-- Кейс: OFFER (кейс + видимые шансы каждого предмета + OPEN за гемы) → ROLL (кейс трясётся)
-- → вспышка → REVEAL (предмет крупно, цвет редкости, NEW!/дубль) → CLAIM. Шансы — CaseLogic.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local CaseConfig = require(ReplicatedStorage.shared.data.CaseConfig)
local CaseLogic = require(ReplicatedStorage.shared.data.CaseLogic)
local SkinCatalog = require(ReplicatedStorage.shared.data.SkinCatalog)
local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Parent.kit.Ui)
local Icon = require(script.Parent.Parent.kit.Icon)
local Window = require(script.Parent.Parent.kit.Window)
local GameButton = require(script.Parent.Parent.kit.GameButton)
local ItemCard = require(script.Parent.Parent.kit.ItemCard)
local usePop = require(script.Parent.Parent.kit.usePop)
local Types = require(script.Parent.Parent.types)

local e = React.createElement

local DUP_SHARE = 0.4 -- дубль → 40% цены гемами (ShopManager)

export type Props = {
	caseId: string?,
	profile: Types.Profile,
	-- открыть кейс (сеть): cb(itemId, err)
	openCase: (caseId: string, cb: (itemId: string?, err: string?) -> ()) -> (),
	onClose: () -> (),
	-- для сторис: сразу показать фазу
	previewPhase: string?,
	previewItem: string?,
}

local function Reveal(p: { itemId: string, duplicate: boolean, price: number, onClaim: () -> () }): React.Node
	local skin = SkinCatalog[p.itemId]
	local rarity = if skin then skin.rarity else "Rare"
	local r = theme.Rarity[rarity] or theme.Rarity.Common
	local pop = usePop(p.itemId, 0.3, 0.4)
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, {
		Title = Ui.text({
			text = if p.duplicate then "DUPLICATE!" else "NEW ITEM!",
			size = theme.TextSize.title,
			color = if p.duplicate then theme.Colors.textSub else theme.Colors.yellow,
			stroke = theme.Stroke.textBig,
			boxSize = UDim2.new(1, 0, 0, 40),
		}),
		Card = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 50),
			Size = UDim2.fromOffset(230, 270),
		}, {
			Pop = e("UIScale", { ref = pop }),
			C = e(ItemCard, {
				itemId = p.itemId,
				name = if skin then skin.name else p.itemId,
				rarity = rarity,
				icon = "skin_" .. p.itemId,
				width = 230,
				height = 270,
				selected = true,
			}),
		}),
		Rar = Ui.text({
			text = r.label,
			size = theme.TextSize.large,
			color = r.fill,
			stroke = theme.Stroke.textBig,
			boxSize = UDim2.new(1, 0, 0, 30),
			position = UDim2.fromOffset(0, 330),
		}),
		Dup = if p.duplicate
			then Ui.text({
				text = string.format("Converted to +%s gems", Ui.fmtInt(math.floor(p.price * DUP_SHARE))),
				size = theme.TextSize.small,
				face = theme.Face.bold,
				stroke = 1.5,
				boxSize = UDim2.new(1, 0, 0, 20),
				position = UDim2.fromOffset(0, 362),
			})
			else nil,
		Claim = e(GameButton, {
			text = "CLAIM",
			color = "green",
			width = 220,
			height = 60,
			anchor = Vector2.new(0.5, 1),
			position = UDim2.fromScale(0.5, 1),
			onClick = p.onClaim,
		}),
	})
end

local function CaseWindow(p: Props): React.Node
	local caseId = p.caseId or "Starter"
	local def = CaseConfig[caseId]
	local phase, setPhase = React.useState(p.previewPhase or "offer")
	local item, setItem = React.useState(p.previewItem)
	local dup, setDup = React.useState(false)
	local shake, setShake = React.useState(0)
	local flashRef = React.useRef(nil :: Frame?)

	-- тряска кейса во время ROLL
	React.useEffect(function()
		if phase ~= "roll" then
			setShake(0)
			return
		end
		local alive = true
		task.spawn(function()
			local t0 = os.clock()
			while alive do
				setShake(math.sin((os.clock() - t0) * 38) * math.min(10, (os.clock() - t0) * 9))
				task.wait(1 / 30)
			end
		end)
		return function()
			alive = false
		end
	end, { phase })

	local function flash()
		local f = flashRef.current
		if f then
			f.BackgroundTransparency = 0
			TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		end
	end

	local function open()
		local wasOwned = table.clone(p.profile.ownedSkins)
		setPhase("roll")
		local started = os.clock()
		p.openCase(caseId, function(itemId, err)
			task.delay(math.max(0, 1.3 - (os.clock() - started)), function()
				if itemId == nil then
					setPhase("offer")
					return
				end
				setItem(itemId)
				setDup(wasOwned[itemId] == true)
				flash()
				setPhase("reveal")
			end)
		end)
	end

	local chances = CaseLogic.itemChances(def :: any)
	local grid: { [string]: React.Node } = {
		Grid = e("UIGridLayout", {
			CellSize = UDim2.fromOffset(150, 172),
			CellPadding = UDim2.fromOffset(12, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	local order = 0
	for _, tier in def.tiers do
		for _, id in tier.items do
			order += 1
			local skin = SkinCatalog[id]
			grid[id] = e(ItemCard, {
				itemId = id,
				name = if skin then skin.name else id,
				rarity = tier.rarity,
				icon = "skin_" .. id,
				width = 150,
				height = 172,
				order = order,
				big = string.format("%.1f%%", (chances[id] or 0) * 100),
				badge = if p.profile.ownedSkins[id] then "OWNED" else nil,
				badgeColor = theme.Colors.grey,
			})
		end
	end

	local affordable = p.profile.gems >= def.priceGems
	local left = e("Frame", {
		BackgroundColor3 = theme.Colors.winBody2,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 260, 1, 0),
	}, {
		Corner = Ui.corner(theme.Radius.card),
		Edge = Ui.stroke(theme.Colors.purple, 3),
		Case = e("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 20),
			Size = UDim2.fromOffset(180, 180),
			Rotation = shake,
		}, { I = e(Icon, { name = "case_" .. caseId, size = 180 }) }),
		Name = Ui.text({
			text = string.upper(def.name),
			size = theme.TextSize.large,
			stroke = theme.Stroke.textBig,
			boxSize = UDim2.new(1, 0, 0, 30),
			position = UDim2.fromOffset(0, 214),
		}),
		Hint = Ui.text({
			text = if phase == "roll" then "Opening..." else "Odds are shown on every item",
			size = theme.TextSize.tiny,
			face = theme.Face.bold,
			color = theme.Colors.textSub,
			boxSize = UDim2.new(1, 0, 0, 18),
			position = UDim2.fromOffset(0, 248),
		}),
		Open = e(GameButton, {
			text = Ui.fmtInt(def.priceGems),
			icon = "gem",
			color = "green",
			width = 220,
			height = 60,
			disabled = not affordable or phase == "roll",
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -14),
			onClick = open,
		}),
		OpenLabel = Ui.text({
			text = "OPEN FOR",
			size = theme.TextSize.small,
			stroke = 1.5,
			boxSize = UDim2.new(1, 0, 0, 20),
			anchor = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -80),
		}),
	})

	return e(Window, { title = "Cases", accent = "purple", width = 900, height = 560, onClose = if phase == "roll" then nil else p.onClose }, {
		Offer = if phase ~= "reveal"
			then e(React.Fragment, nil, {
				Left = left,
				Grid = e("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(276, 0),
					Size = UDim2.new(1, -276, 1, 0),
				}, grid),
			})
			else nil,
		Reveal = if phase == "reveal" and item
			then e(Reveal, {
				itemId = item,
				duplicate = dup,
				price = def.priceGems,
				onClaim = function()
					setPhase("offer")
				end,
			})
			else nil,
		Flash = e("Frame", {
			ref = flashRef,
			BackgroundColor3 = theme.Colors.white,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(-16, -16),
			Size = UDim2.new(1, 32, 1, 32),
			ZIndex = 20,
		}),
	})
end

return CaseWindow
