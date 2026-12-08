--!nonstrict
-- CardSlot (client, ui): big round card button bottom-right. Ring = rarity colour, 3D icon (ViewportFrame),
-- name chip above, roulette while CardRolling, idle pulse when a card is ready, squash on every shot.
-- Touch: this button IS the fire button — it calls KartInput.FirePressed() and hides KartInput's FIRE button
-- (agreement with coder-kart, see docs/reports/ui.md). PC: display only (LMB / Space fire through KartInput).
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

local CardSlot = {}
local D = 156

local holder, ring, face, icon, empty, chip, chipText, hint, glow, touchBtn
local shownCard = nil
local rolling = false
local rollEnd = 0
local KartInput = nil

function CardSlot.Build(root: Frame, kartInput)
	KartInput = kartInput
	holder = Ui.Frame(root, "Card", UDim2.fromOffset(D, D), UDim2.new(1, -28, 1, -26), nil, 1)
	holder.AnchorPoint = Vector2.new(1, 1)

	glow = Ui.Circle(holder, "Glow", D + 26, UDim2.fromScale(0.5, 0.5), Theme.White, 0)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.BackgroundTransparency = 1

	ring = Ui.Circle(holder, "Ring", D, UDim2.fromScale(0.5, 0.5), Theme.Muted, 0)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	Ui.Stroke(ring, 4, Theme.Ink)
	Ui.Shade(ring, 0, 0.35)

	face = Ui.Circle(ring, "Face", D - 22, UDim2.fromScale(0.5, 0.5), Color3.fromRGB(40, 46, 92), 0)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	Ui.Stroke(face, 3, Theme.Ink)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(110, 120, 200), Color3.fromRGB(30, 30, 70))
	g.Rotation = 90
	g.Parent = face

	icon = Icons.Card(face, "Icon", UDim2.fromScale(0.92, 0.92), UDim2.fromScale(0.04, 0.04), nil, 40)
	empty = Ui.Text(face, "Empty", "?", UDim2.fromScale(1, 1), UDim2.new(), Theme.Muted, Theme.Size.Huge)
	empty.TextTransparency = 0.35

	chip = Ui.Panel(holder, "Chip", UDim2.fromOffset(0, 34), UDim2.new(0.5, 0, 0, -6), Theme.Panel, 17)
	chip.AnchorPoint = Vector2.new(0.5, 1)
	chip.AutomaticSize = Enum.AutomaticSize.X
	local cp = Instance.new("UIPadding")
	cp.PaddingLeft, cp.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	cp.Parent = chip
	chipText = Ui.Text(chip, "T", "", UDim2.fromOffset(0, 34), UDim2.new(), Theme.White, Theme.Size.Small)
	chipText.AutomaticSize = Enum.AutomaticSize.X
	chip.Visible = false

	hint = Ui.Panel(holder, "Hint", UDim2.fromOffset(64, 28), UDim2.new(0, -2, 1, 2), Theme.Ink, 8)
	hint.AnchorPoint = Vector2.new(0, 1)
	Ui.Text(hint, "T", "LMB", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Tiny)
	hint.Visible = false

	-- touch: invisible button over the whole slot (bigger than the ring = easier to hit)
	touchBtn = Instance.new("TextButton")
	touchBtn.Name = "Tap"
	touchBtn.Text = ""
	touchBtn.BackgroundTransparency = 1
	touchBtn.AutoButtonColor = false
	touchBtn.Size = UDim2.new(1, 24, 1, 24)
	touchBtn.Position = UDim2.fromOffset(-12, -12)
	touchBtn.ZIndex = 10
	touchBtn.Visible = false
	touchBtn.Parent = holder
	touchBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			if KartInput and KartInput.FirePressed then
				KartInput.FirePressed()
			end
		end
	end)
	if KartInput and KartInput.Fire then
		KartInput.Fire.Event:Connect(function()
			Ui.Squash(ring)
		end)
	end
end

local function show(cardId: string?, pop: boolean)
	local info = Theme.Card(cardId)
	Icons.SetCard(icon, info and cardId or nil)
	empty.Visible = info == nil
	ring.BackgroundColor3 = info and info.Color or Color3.fromRGB(120, 126, 156)
	chip.Visible = info ~= nil and not rolling
	if info then
		chipText.Text = string.upper(info.Name)
		chip.BackgroundColor3 = info.Color:Lerp(Theme.Ink, 0.35)
	end
	if pop then
		Ui.Pop(ring, 1.35, 0.32)
		if chip.Visible then
			Ui.Pop(chip, 1.4, 0.3)
		end
	end
end

-- roulette through `deck` for `time` s, landing on `final` (nil = keep spinning until Update sees the card)
function CardSlot.Roll(deck: { string }, final: string?, time: number?)
	if rolling then
		return
	end
	rolling = true
	rollEnd = os.clock() + (time or 0.8)
	chip.Visible = false
	task.spawn(function()
		local i, step = math.random(1, #deck), 0.05
		while rolling and (os.clock() < rollEnd - 0.06) do
			i = i % #deck + 1
			Icons.SetCard(icon, deck[i])
			empty.Visible = false
			ring.BackgroundColor3 = Theme.Card(deck[i]).Color
			Ui.Pop(face, 1.12, step)
			task.wait(step)
			step = math.min(step * 1.18, 0.16)
		end
		rolling = false
		if final then
			shownCard = final
			show(final, true)
		else
			shownCard = "__force"
		end
	end)
end

function CardSlot.Update(kart: Instance?, now: number, touchMode: boolean, deck: { string })
	local card = kart and kart:GetAttribute("Card") or ""
	local isRolling = kart and kart:GetAttribute("CardRolling") == true
	if isRolling and not rolling then
		CardSlot.Roll(deck, nil, 30) -- spins until the server sets Card / clears CardRolling
	elseif rolling and not isRolling and rollEnd - os.clock() > 1 then
		rollEnd = os.clock() -- server finished: land now
	end
	if not rolling and card ~= (shownCard or "") then
		local had = shownCard ~= nil and shownCard ~= ""
		shownCard = card
		show(card ~= "" and card or nil, card ~= "" or had)
	end
	-- idle: glow ring breathes while a card is ready (the only idle element on the HUD)
	local ready = not rolling and card ~= ""
	if ready then
		local info = Theme.Card(card)
		glow.BackgroundColor3 = info and info.Color or Theme.White
		glow.BackgroundTransparency = 0.55 + 0.35 * (math.cos(now * math.pi) * 0.5 + 0.5)
	else
		glow.BackgroundTransparency = 1
	end
	hint.Visible = ready and not touchMode
	touchBtn.Visible = touchMode
	ring.BackgroundTransparency = 0
	face.BackgroundTransparency = 0
	-- touch: our slot replaces KartInput's FIRE button visually
	if touchMode and KartInput and KartInput.TouchGui then
		local f = KartInput.TouchGui:FindFirstChild("Fire")
		if f and f.Visible then
			f.Visible = false
		end
	end
end

function CardSlot.SetSize(d: number)
	holder.Size = UDim2.fromOffset(d, d)
	ring.Size = UDim2.fromOffset(d, d)
	face.Size = UDim2.fromOffset(d - 22, d - 22)
	glow.Size = UDim2.fromOffset(d + 26, d + 26)
end

function CardSlot.Holder()
	return holder
end

return CardSlot
