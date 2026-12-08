--!nonstrict
-- CardSlot (client, ui): big round card button bottom-right. Ring = rarity colour, 3D icon (ViewportFrame),
-- name chip above, roulette while CardRolling, idle pulse when a card is ready, squash on every shot.
-- Touch: this button IS the fire button — it calls KartInput.FirePressed() and hides KartInput's FIRE button
-- (agreement with coder-kart, see docs/reports/ui.md). PC: display only (LMB / Space fire through KartInput).
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)

local CardSlot = {}
local AT = Theme.AT
local D = 112 -- design px, 720p base

local holder, bob, bobScale, ring, face, icon, empty, chip, chipText, rarityText, hint, glow, touchBtn
local shownCard = nil
local rolling = false
local rollEnd = 0
local KartInput = nil

function CardSlot.Build(root: Frame, kartInput)
	KartInput = kartInput
	shownCard, rolling, rollEnd = nil, false, 0 -- fresh state per build (a story may build again)
	holder = Ui.Frame(root, "Card", UDim2.fromOffset(D, D), UDim2.new(1, -22, 1, -34), nil, 1)
	holder.AnchorPoint = Vector2.new(1, 1)
	-- idle layer (HudIcon attention: soft pulse + wobble) — the only idle element on the HUD
	bob = Ui.Frame(holder, "Bob", UDim2.fromScale(1, 1), UDim2.new(), nil, 1)
	bobScale = Instance.new("UIScale")
	bobScale.Name = "Idle"
	bobScale.Parent = bob

	glow = Ui.Frame(bob, "Glow", UDim2.new(1, 18, 1, 18), UDim2.fromScale(0.5, 0.5), AT.Colors.white, 1)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	Ui.Round(glow, AT.Radius.panel + 6)

	-- stud tile in the rarity colour (AnimeTycoon stud buttons), black outline
	ring = Ui.Stud(bob, "Ring", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), AT.Colors.bg4, AT.Radius.panel, 20)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Outline.Thickness = 3

	-- icon window: dark navy (bg4 → bg1), radius 10, black outline
	face = Ui.Frame(ring, "Face", UDim2.new(1, -20, 1, -20), UDim2.fromScale(0.5, 0.5), AT.Colors.bg4, 0)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.ZIndex = 2
	Ui.Round(face, AT.Radius.chip)
	local fs = Instance.new("UIStroke")
	fs.Color = AT.Hud.titleShadow
	fs.Thickness = AT.Stroke.thick
	fs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	fs.Parent = face
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(AT.Colors.bg4:Lerp(AT.Colors.white, 0.25), AT.Colors.bg1)
	g.Rotation = 90
	g.Parent = face

	icon = Icons.Card(face, "Icon", UDim2.fromScale(0.94, 0.94), UDim2.fromScale(0.03, 0.03), nil, 40)
	icon.ZIndex = 3
	empty = Ui.Label(face, "Empty", "?", UDim2.fromScale(1, 1), UDim2.new(), AT.Colors.textSub, AT.Text.Huge)
	empty.ZIndex = 3

	-- rarity above, name below the tile (HudIcon label: FredokaOne + black outline)
	rarityText = Ui.Label(holder, "Rarity", "", UDim2.new(1, 40, 0, 20), UDim2.new(0.5, 0, 0, -4), AT.Hud.titleWhite, AT.Text.Tiny, true)
	rarityText.AnchorPoint = Vector2.new(0.5, 1)
	rarityText.ZIndex = 6
	chip = Ui.Frame(holder, "Chip", UDim2.new(1, 60, 0, 26), UDim2.new(0.5, 0, 1, 4), nil, 1)
	chip.AnchorPoint = Vector2.new(0.5, 0)
	chipText = Ui.Label(chip, "T", "", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Small, true)
	chipText.ZIndex = 6
	chip.Visible = false

	-- PC key hint: small dark chip on the tile corner
	hint = Ui.Chip(holder, "Hint", UDim2.fromOffset(46, 22), UDim2.new(0, -10, 0, -6), AT.Colors.bgChip, 0)
	hint.ZIndex = 7
	local ht = Ui.Label(hint, "T", "LMB", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny, true)
	ht.ZIndex = 8
	hint.Visible = false

	-- touch: invisible button over the whole slot (bigger than the tile = easier to hit)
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
	Ui.HoverPress(touchBtn, holder) -- press 0.94 / release (useHoverPress)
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
	ring.BackgroundColor3 = info and info.Color or AT.Colors.bg4
	chip.Visible = info ~= nil and not rolling
	rarityText.Visible = info ~= nil and not rolling
	if info then
		chipText.Text = string.upper(info.Name)
		rarityText.Text = string.upper(Theme.Rarity[info.Rarity] and Theme.Rarity[info.Rarity].Name or info.Rarity)
		rarityText.TextColor3 = info.Color:Lerp(AT.Hud.titleWhite, 0.2)
	end
	if pop then
		Ui.Pop(ring, 1.3, AT.Motion.POP.Time)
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
	rarityText.Visible = false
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
	-- idle (HudIcon attention): soft pulse + small wobble + rarity glow while a card is ready
	local ready = not rolling and card ~= ""
	if ready then
		local info = Theme.Card(card)
		local A = AT.Motion.ATTENTION
		local w = 0.5 + 0.5 * math.sin(now * A.speed * 0.5)
		glow.BackgroundColor3 = info and info.Color or AT.Colors.white
		glow.BackgroundTransparency = 0.5 + 0.4 * (1 - w)
		bobScale.Scale = 1 + A.pulse * 0.4 * w
		bob.Rotation = A.wobbleDeg * 0.3 * math.sin(now * A.speed * 0.42)
	else
		glow.BackgroundTransparency = 1
		bobScale.Scale = 1
		bob.Rotation = 0
	end
	hint.Visible = ready and not touchMode
	touchBtn.Visible = touchMode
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
end

function CardSlot.Holder()
	return holder
end

return CardSlot
