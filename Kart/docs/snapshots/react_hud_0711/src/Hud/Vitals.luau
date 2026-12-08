--!nonstrict
-- Vitals (client, ui): bottom-centre HP bar (lag chunk, colour by %, damage flash, invulnerable blink) with growth
-- level pill, bottom-left coins earned this match (MatchCoins: count-up, +N gain floaters). v6: no bounty, no coin loss.
-- Reads own kart HP/MaxHP/MatchCoins/GrowthLevel/Invulnerable/Dead.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World) -- workspace (game) or MockData (Hoarcekat story)

local Vitals = {}
local AT = Theme.AT
local BAR_W, BAR_H = 340, 30 -- design px, 720p base

local hpBox, hpFill, hpLag, hpText, levelPill, levelText, bountyPill
local coinBox, coinIcon, coinText
local shownHP, shownMax = -1, -1
local coinTarget, coinShown, coinFrom, coinT0 = 0, 0, 0, 0
local lastCoins: number? = nil
local lagToken = 0
local hurtFlash

local LEVEL_TEXT = { [1] = "LV.1", [2] = "LV.2", [3] = "KING" }

local function pill(gui: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = gui
end

function Vitals.Build(root: Frame)
	shownHP, shownMax, lastCoins, lagToken = -1, -1, nil, 0 -- fresh state per build (a story may build again)
	coinTarget, coinShown, coinFrom, coinT0 = 0, 0, 0, 0
	-- HP: dark chip + ProgressBar (pill track bg3, pill fill), FredokaOne numbers
	hpBox = Ui.Chip(root, "HP", UDim2.fromOffset(BAR_W, BAR_H), UDim2.new(0.5, 0, 1, -14), AT.Colors.bgChip, 0.05, BAR_H // 2)
	hpBox.AnchorPoint = Vector2.new(0.5, 1)
	hpBox.ClipsDescendants = false
	local track = Ui.Frame(hpBox, "Track", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), AT.Colors.bg3, 0)
	pill(track)
	track.ClipsDescendants = true
	hpLag = Ui.Frame(track, "Lag", UDim2.fromScale(1, 1), UDim2.new(), AT.Colors.white, 0)
	pill(hpLag)
	hpFill = Ui.Frame(track, "Fill", UDim2.fromScale(1, 1), UDim2.new(), AT.Colors.sell, 0)
	pill(hpFill)
	local fg = Instance.new("UIGradient")
	fg.Rotation = 90
	fg.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
	fg.Parent = hpFill
	local shine = Ui.Frame(hpFill, "Shine", UDim2.new(1, -12, 0.26, 0), UDim2.new(0, 6, 0.12, 0), AT.Colors.white, 0.65)
	pill(shine)
	hpText = Ui.Label(hpBox, "T", "100 / 100", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Small)
	hpText.ZIndex = 3
	hurtFlash = Ui.Frame(hpBox, "Flash", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.saleRed, 1)
	pill(hurtFlash)
	hurtFlash.ZIndex = 4

	-- growth level: small stud tile on the left of the bar
	levelPill = Ui.Stud(hpBox, "Level", UDim2.fromOffset(64, 28), UDim2.new(0, -8, 0.5, 0), AT.Colors.gold, 8, 12)
	levelPill.AnchorPoint = Vector2.new(1, 0.5)
	levelText = Ui.Label(levelPill, "T", "LV.1", UDim2.fromScale(1, 1), UDim2.new(), AT.Hud.titleWhite, AT.Text.Tiny, true)
	levelText.ZIndex = 2
	levelPill.Visible = false

	bountyPill = Ui.Frame(hpBox, "Bounty", UDim2.fromOffset(0, 0), UDim2.new(), nil, 1) -- v6: no bounty (kept as a stub)
	bountyPill.Visible = false

	-- coins this match: MoneyDisplay 1:1 — cash icon + green number with the dark green outline
	coinBox = Ui.Frame(root, "Coins", UDim2.fromOffset(250, 56), UDim2.new(0, 16, 1, -10), nil, 1)
	coinBox.AnchorPoint = Vector2.new(0, 1)
	coinIcon = Ui.Image(coinBox, "Icon", AT.Assets.moneyIcon, UDim2.fromOffset(78, 78), UDim2.new(0, 36, 0.5, 0))
	coinIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	coinIcon.ZIndex = 2
	coinText = Ui.Money(Ui.Label(coinBox, "T", "0", UDim2.new(1, -80, 1, 0), UDim2.fromOffset(80, 0), nil, AT.Text.Huge, true, AT.Hud.moneyStroke))
	coinText.TextXAlignment = Enum.TextXAlignment.Left
	coinText.ZIndex = 3
end

local function hpColor(f: number): Color3
	if f > 0.5 then
		return AT.Colors.gold:Lerp(AT.Colors.sell, (f - 0.5) / 0.5)
	end
	return AT.Hud.saleRed:Lerp(AT.Colors.gold, f / 0.5)
end

local function floater(text: string, gain: boolean)
	local t = Ui.Label(coinBox, "Float", text, UDim2.fromOffset(160, 34), UDim2.fromOffset(80, gain and -8 or 14), nil, AT.Text.Mid, false, gain and AT.Hud.moneyStroke or nil)
	if gain then
		Ui.Money(t)
	else
		t.TextColor3 = AT.Hud.saleRed
	end
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 4
	Ui.Pop(t, 1.5, 0.25)
	Ui.Tween(t, 0.9, { Position = UDim2.fromOffset(80, gain and -52 or 48) }, Enum.EasingStyle.Quad)
	task.delay(0.5, function()
		Ui.FadeWord(t, 0.4)
		task.delay(0.45, function()
			t:Destroy()
		end)
	end)
end

-- small cash stacks burst out of the icon (loss)
local function spill(n: number)
	for i = 1, math.clamp(n, 3, 7) do
		local c = Ui.Image(coinBox, "Spill", AT.Assets.moneyIcon, UDim2.fromOffset(22, 22), UDim2.fromOffset(25, 17))
		c.ZIndex = 4
		local a = math.rad(-150 + i * 22 + math.random(-8, 8))
		local d = math.random(40, 70)
		Ui.Tween(c, 0.55, { Position = UDim2.fromOffset(25 + math.cos(a) * d, 17 + math.sin(a) * d) }, Enum.EasingStyle.Quad)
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
		Ui.Tween(hpFill, 0.12, { Size = UDim2.fromScale(f, 1), BackgroundColor3 = hpColor(f) })
		lagToken += 1
		local tok = lagToken
		if dropped then
			hurtFlash.BackgroundTransparency = 0.35
			Ui.Tween(hurtFlash, 0.35, { BackgroundTransparency = 1 })
			Ui.Shake(hpBox, 6, 0.25)
			task.delay(0.35, function()
				if tok == lagToken then
					Ui.Tween(hpLag, 0.4, { Size = UDim2.fromScale(f, 1) })
				end
			end)
		else
			Ui.Tween(hpLag, 0.12, { Size = UDim2.fromScale(f, 1) })
			if shownHP >= 0 and hp > shownHP then
				Ui.Pop(hpBox, 1.06, 0.2)
			end
		end
		hpText.Text = ("%d / %d"):format(math.ceil(hp), maxHP)
		shownHP, shownMax = hp, maxHP
	end
	local shield = kart and kart:GetAttribute("Shield") == true
	local st = hpBox:FindFirstChildOfClass("UIStroke")
	st.Color = shield and AT.Colors.primaryHi or AT.Colors.dockBorder
	st.Thickness = shield and 3 or AT.Stroke.medium
	local invul = kart and kart:GetAttribute("Invulnerable") == true
	hpFill.BackgroundTransparency = invul and ((math.floor(now * 8) % 2 == 0) and 0.45 or 0) or 0

	-- growth / bounty
	local lvl = kart and kart:GetAttribute("GrowthLevel") or 0
	if LEVEL_TEXT[lvl] then
		if not levelPill.Visible or levelText.Text ~= LEVEL_TEXT[lvl] then
			levelText.Text = LEVEL_TEXT[lvl]
			levelPill.BackgroundColor3 = lvl >= 3 and AT.Hud.badgeRed or AT.Colors.gold
			levelPill.Visible = true
			Ui.Pop(levelPill, 1.6, 0.35)
		end
	else
		levelPill.Visible = false
	end
	bountyPill.Visible = false -- v6 (04.11): no bounty

	-- coins: count up/down over 0.45 s, + floater on gain, shake + spill on loss
	local coins = kart and kart:GetAttribute("MatchCoins") or 0
	if lastCoins == nil then
		lastCoins, coinShown, coinTarget = coins, coins, coins
		coinText.Text = tostring(coins)
	elseif coins ~= lastCoins then
		local delta = coins - lastCoins
		local live = World.Attr("MatchPhase") == "Play"
		if not live then
			-- match reset / payout: no gain/loss juice, just count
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
