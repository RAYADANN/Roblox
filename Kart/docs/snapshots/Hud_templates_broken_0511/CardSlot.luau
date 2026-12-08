--!nonstrict
-- CardSlot (client, ui): card button bottom-right. Template KartHUD.Root.Play.Card {Bob{Idle, Glow, Frame{Face{Icon,
-- Empty}}}, Rarity, CardName, Hint{Label}, Tap} (Daniil edits it in Studio). States: empty (Empty «?», Frame = template
-- colour), roulette (icons flip, Frame = each card's rarity colour), card (Frame = rarity colour, Rarity + CardName shown),
-- idle pulse + rarity Glow while a card is ready, squash on every shot.
-- Code changes only: Frame.BackgroundColor3 (rarity), Icon model, Empty/Rarity/CardName/Hint/Tap Visible, Rarity/CardName
-- Text, Rarity.TextColor3 (rarity), Glow colour/transparency, Idle.Scale, Bob.Rotation, Card.Size × TouchScale on touch.
-- Touch: this button IS the fire button — it calls KartInput.FirePressed() and hides KartInput's FIRE button.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local Tpl = require(script.Parent.Tpl)

local CardSlot = {}
local AT = Theme.AT

local holder, baseSize, bob, bobScale, ring, face, icon, empty, nameText, rarityText, hint, glow, touchBtn
local shownCard = nil
local rolling = false
local rollEnd = 0
local KartInput = nil

function CardSlot.Bind(play: Frame, kartInput)
	KartInput = kartInput
	holder = Tpl.Find(play, "Card")
	baseSize = holder.Size
	bob = Tpl.Find(holder, "Bob")
	bobScale = Tpl.Find(bob, "Idle")
	glow = Tpl.Find(bob, "Glow")
	ring = Tpl.Find(bob, "Frame")
	face = Tpl.Find(ring, "Face")
	icon = Tpl.Find(face, "Icon")
	empty = Tpl.Find(face, "Empty")
	rarityText = Tpl.Find(holder, "Rarity")
	nameText = Tpl.Find(holder, "CardName")
	hint = Tpl.Find(holder, "Hint")
	touchBtn = Tpl.Find(holder, "Tap")
	Tpl.Base(ring, "BackgroundColor3")
	Tpl.Base(glow, "BackgroundTransparency")
	Tpl.Base(bob, "Rotation")
	Icons.Spin(icon, Tpl.Attr(icon, "SpinSpeed", 40))
	rarityText.Visible, nameText.Visible, hint.Visible, touchBtn.Visible = false, false, false, false

	Ui.HoverPress(touchBtn, holder) -- press 0.94 / release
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
	ring.BackgroundColor3 = info and info.Color or Tpl.Base(ring, "BackgroundColor3")
	nameText.Visible = info ~= nil and not rolling
	rarityText.Visible = info ~= nil and not rolling
	if info then
		nameText.Text = string.upper(info.Name)
		rarityText.Text = string.upper(Theme.Rarity[info.Rarity] and Theme.Rarity[info.Rarity].Name or info.Rarity)
		rarityText.TextColor3 = info.Color:Lerp(AT.Hud.titleWhite, 0.2)
	end
	if pop then
		Ui.Pop(ring, 1.3, AT.Motion.POP.Time)
		if nameText.Visible then
			Ui.Pop(nameText, 1.4, 0.3)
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
	nameText.Visible = false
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
		rollEnd = os.clock()
	end
	if not rolling and card ~= (shownCard or "") then
		local had = shownCard ~= nil and shownCard ~= ""
		shownCard = card
		show(card ~= "" and card or nil, card ~= "" or had)
	end
	-- idle: soft pulse + small wobble + rarity glow while a card is ready
	local ready = not rolling and card ~= ""
	if ready then
		local info = Theme.Card(card)
		local A = AT.Motion.ATTENTION
		local w = 0.5 + 0.5 * math.sin(now * A.speed * 0.5)
		glow.BackgroundColor3 = info and info.Color or AT.Colors.white
		glow.BackgroundTransparency = 0.5 + 0.4 * (1 - w)
		bobScale.Scale = 1 + A.pulse * 0.4 * w
		bob.Rotation = Tpl.Base(bob, "Rotation") + A.wobbleDeg * 0.3 * math.sin(now * A.speed * 0.42)
	else
		glow.BackgroundTransparency = Tpl.Base(glow, "BackgroundTransparency")
		bobScale.Scale = 1
		bob.Rotation = Tpl.Base(bob, "Rotation")
	end
	hint.Visible = ready and not touchMode
	touchBtn.Visible = touchMode
	if touchMode and KartInput and KartInput.TouchGui then
		local f = KartInput.TouchGui:FindFirstChild("Fire")
		if f and f.Visible then
			f.Visible = false
		end
	end
end

-- touch: Daniil's size × TouchScale (bigger target for the thumb); PC: Daniil's size
function CardSlot.SetTouch(touch: boolean)
	local k = touch and Tpl.Attr(holder, "TouchScale", 120 / 112) or 1
	holder.Size = UDim2.new(baseSize.X.Scale * k, baseSize.X.Offset * k, baseSize.Y.Scale * k, baseSize.Y.Offset * k)
end

function CardSlot.Holder()
	return holder
end

return CardSlot
