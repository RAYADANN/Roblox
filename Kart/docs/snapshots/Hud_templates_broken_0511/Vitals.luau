--!nonstrict
-- Vitals (client, ui): bottom-centre HP bar (lag chunk, colour by %, damage flash, invulnerable blink, shield border)
-- with the growth level tile, bottom-left coins earned this match (count-up, +N floaters, spill on loss).
-- Template: KartHUD.Root.Play.HP {Bar{Lag, Fill}, Amount, Flash, Level{Label}} and Play.Coins {Icon, Amount,
-- Float_Template, Spill_Template}; colours as HP attributes ColorFull/ColorHalf/ColorEmpty/ShieldColor/ShieldThickness.
-- Code changes only: Fill/Lag Size.X (fill share), Fill colour by HP %, Fill transparency blink, Flash
-- transparency, HP border colour/thickness while shielded, Amount/Level texts + Level Visible (KING colour),
-- Coins.Amount text, floaters/spills (clones). Temporary pop/shake always return to Daniil's values.
-- Reads own kart HP/MaxHP/MatchCoins/GrowthLevel/Invulnerable/Shield.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Tpl = require(script.Parent.Tpl)

local Vitals = {}
local AT = Theme.AT

local hpBox, hpBorder, hpFill, hpLag, hpText, levelPill, levelText, hurtFlash
local coinBox, coinIcon, coinText, floatTpl, spillTpl
local shownHP, shownMax = -1, -1
local coinTarget, coinShown, coinFrom, coinT0 = 0, 0, 0, 0
local lastCoins: number? = nil
local lagToken = 0

local LEVEL_TEXT = { [1] = "LV.1", [2] = "LV.2", [3] = "KING" }

function Vitals.Bind(play: Frame)
	hpBox = Tpl.Find(play, "HP")
	hpBorder = hpBox:FindFirstChild("Border") or hpBox:FindFirstChildOfClass("UIStroke")
	hpFill = Tpl.Find(hpBox, "Bar.Fill")
	hpLag = Tpl.Find(hpBox, "Bar.Lag")
	hpText = Tpl.Find(hpBox, "Amount")
	hurtFlash = Tpl.Find(hpBox, "Flash")
	levelPill = Tpl.Find(hpBox, "Level")
	levelText = Tpl.Find(levelPill, "Label")
	levelPill.Visible = false
	coinBox = Tpl.Find(play, "Coins")
	coinIcon = Tpl.Find(coinBox, "Icon")
	coinText = Tpl.Find(coinBox, "Amount")
	floatTpl = Tpl.Find(coinBox, "Float_Template")
	spillTpl = Tpl.Find(coinBox, "Spill_Template")
	floatTpl.Visible, spillTpl.Visible = false, false
	-- remember Daniil's values before the first change
	Tpl.Base(hpFill, "BackgroundTransparency")
	Tpl.Base(hurtFlash, "BackgroundTransparency")
	Tpl.Base(levelPill, "BackgroundColor3")
	if hpBorder then
		Tpl.Base(hpBorder, "Color")
		Tpl.Base(hpBorder, "Thickness")
	end
end

local function hpColor(f: number): Color3
	local full = Tpl.Attr(hpBox, "ColorFull", AT.Colors.sell)
	local half = Tpl.Attr(hpBox, "ColorHalf", AT.Colors.gold)
	local empty = Tpl.Attr(hpBox, "ColorEmpty", AT.Hud.saleRed)
	if f > 0.5 then
		return half:Lerp(full, (f - 0.5) / 0.5)
	end
	return empty:Lerp(half, f / 0.5)
end

local function share(gui: GuiObject, f: number): UDim2
	local s = gui.Size
	return UDim2.new(f, 0, s.Y.Scale, s.Y.Offset)
end

local function floater(text: string, gain: boolean)
	local t = Tpl.Clone(floatTpl, coinBox, "Float")
	local p0 = floatTpl.Position
	t.Text = text
	if not gain then
		t.TextColor3 = Tpl.Attr(floatTpl, "LossColor", AT.Hud.saleRed)
		local g = t:FindFirstChildOfClass("UIGradient")
		if g then
			g:Destroy()
		end
		local s = t:FindFirstChildOfClass("UIStroke")
		if s then
			s.Color = Tpl.Attr(floatTpl, "LossStrokeColor", AT.Hud.titleShadow)
		end
		t.Position = p0 + UDim2.fromOffset(0, 22)
	end
	Ui.Pop(t, 1.5, 0.25)
	Ui.Tween(t, 0.9, { Position = gain and (p0 + UDim2.fromOffset(0, -44)) or (p0 + UDim2.fromOffset(0, 56)) }, Enum.EasingStyle.Quad)
	task.delay(0.5, function()
		Ui.FadeWord(t, 0.4)
		task.delay(0.45, function()
			t:Destroy()
		end)
	end)
end

-- small cash stacks burst out of the icon (loss)
local function spill(n: number)
	local p0 = spillTpl.Position
	for i = 1, math.clamp(n, 3, 7) do
		local c = Tpl.Clone(spillTpl, coinBox, "Spill")
		local a = math.rad(-150 + i * 22 + math.random(-8, 8))
		local d = math.random(40, 70)
		Ui.Tween(c, 0.55, { Position = p0 + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d) }, Enum.EasingStyle.Quad)
		task.delay(0.3, function()
			Ui.FadeGroup(c, 0.3, true)
		end)
	end
end

function Vitals.Update(kart: Instance?, now: number)
	local hp = kart and kart:GetAttribute("HP") or 0
	local maxHP = kart and kart:GetAttribute("MaxHP") or 100
	maxHP = math.max(1, maxHP)
	hp = math.clamp(hp, 0, maxHP)
	if hp ~= shownHP or maxHP ~= shownMax then
		local f = hp / maxHP
		local dropped = shownHP >= 0 and hp < shownHP and maxHP == shownMax
		Ui.Tween(hpFill, 0.12, { Size = share(hpFill, f), BackgroundColor3 = hpColor(f) })
		lagToken += 1
		local tok = lagToken
		if dropped then
			hurtFlash.BackgroundTransparency = 0.35
			Ui.Tween(hurtFlash, 0.35, { BackgroundTransparency = Tpl.Base(hurtFlash, "BackgroundTransparency") })
			Ui.Shake(hpBox, 6, 0.25)
			task.delay(0.35, function()
				if tok == lagToken then
					Ui.Tween(hpLag, 0.4, { Size = share(hpLag, f) })
				end
			end)
		else
			Ui.Tween(hpLag, 0.12, { Size = share(hpLag, f) })
			if shownHP >= 0 and hp > shownHP then
				Ui.Pop(hpBox, 1.06, 0.2)
			end
		end
		hpText.Text = ("%d / %d"):format(math.ceil(hp), maxHP)
		shownHP, shownMax = hp, maxHP
	end
	local shield = kart and kart:GetAttribute("Shield") == true
	if hpBorder then
		hpBorder.Color = shield and Tpl.Attr(hpBox, "ShieldColor", AT.Colors.primaryHi) or Tpl.Base(hpBorder, "Color")
		hpBorder.Thickness = shield and Tpl.Attr(hpBox, "ShieldThickness", 3) or Tpl.Base(hpBorder, "Thickness")
	end
	local invul = kart and kart:GetAttribute("Invulnerable") == true
	local baseT = Tpl.Base(hpFill, "BackgroundTransparency")
	hpFill.BackgroundTransparency = invul and ((math.floor(now * 8) % 2 == 0) and 0.45 or baseT) or baseT

	-- growth level
	local lvl = kart and kart:GetAttribute("GrowthLevel") or 0
	if LEVEL_TEXT[lvl] then
		if not levelPill.Visible or levelText.Text ~= LEVEL_TEXT[lvl] then
			levelText.Text = LEVEL_TEXT[lvl]
			levelPill.BackgroundColor3 = lvl >= 3 and Tpl.Attr(levelPill, "KingColor", AT.Hud.badgeRed) or Tpl.Base(levelPill, "BackgroundColor3")
			levelPill.Visible = true
			Ui.Pop(levelPill, 1.6, 0.35)
		end
	else
		levelPill.Visible = false
	end

	-- coins: count up/down over 0.45 s, + floater on gain, shake + spill on loss
	local coins = kart and kart:GetAttribute("MatchCoins") or 0
	if lastCoins == nil then
		lastCoins, coinShown, coinTarget = coins, coins, coins
		coinText.Text = tostring(coins)
	elseif coins ~= lastCoins then
		local delta = coins - lastCoins
		local live = workspace:GetAttribute("MatchPhase") == "Play"
		if not live then
			-- match reset / payout: no juice, just count
		elseif delta > 0 then
			floater("+" .. delta, true)
			Ui.Pop(coinIcon, AT.Motion.POP_PEAK + 0.16, AT.Motion.POP.Time)
		else
			floater(tostring(delta), false)
			Ui.Shake(coinBox, 9, 0.35)
			spill(math.floor(-delta / 10))
		end
		coinFrom, coinTarget, coinT0 = coinShown, coins, now
		lastCoins = coins
	end
	if coinShown ~= coinTarget then
		local k = math.clamp((now - coinT0) / 0.45, 0, 1)
		k = 1 - (1 - k) ^ 3
		local v = math.floor(coinFrom + (coinTarget - coinFrom) * k + 0.5)
		if k >= 1 then
			v = coinTarget
		end
		if v ~= coinShown then
			coinShown = v
			coinText.Text = tostring(v)
		end
		if k >= 1 and coinTarget > coinFrom then
			Ui.Pop(coinText, AT.Motion.POP_PEAK, 0.2)
		end
	end
end

function Vitals.Reset()
	lastCoins = nil
	shownHP, shownMax = -1, -1
end

return Vitals
