--!nonstrict
-- Vitals (client, ui): bottom-centre HP bar (lag chunk, colour by %, damage flash, invulnerable blink) with growth
-- level pill, bottom-left coins earned this match (MatchCoins: count-up, +N gain floaters). v6: no bounty, no coin loss.
-- Reads own kart HP/MaxHP/MatchCoins/GrowthLevel/Invulnerable/Dead.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local Vitals = {}
local BAR_W, BAR_H = 480, 44

local hpBox, hpFill, hpLag, hpText, levelPill, levelText, bountyPill, bountyText
local coinBox, coinIcon, coinText
local shownHP, shownMax = -1, -1
local coinTarget, coinShown, coinFrom, coinT0 = 0, 0, 0, 0
local lastCoins: number? = nil
local lagToken = 0
local hurtFlash

local LEVEL_TEXT = { [1] = "LV.1", [2] = "LV.2", [3] = "KING" }

function Vitals.Build(root: Frame)
	-- HP
	hpBox = Ui.Panel(root, "HP", UDim2.fromOffset(BAR_W, BAR_H), UDim2.new(0.5, 0, 1, -22), Theme.Ink, 12)
	hpBox.AnchorPoint = Vector2.new(0.5, 1)
	hpBox.ClipsDescendants = false
	local track = Ui.Frame(hpBox, "Track", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), Color3.fromRGB(46, 40, 72), 0)
	Ui.Round(track, 9)
	track.ClipsDescendants = true
	hpLag = Ui.Frame(track, "Lag", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, 0)
	Ui.Round(hpLag, 9)
	hpFill = Ui.Frame(track, "Fill", UDim2.fromScale(1, 1), UDim2.new(), Theme.Green, 0)
	Ui.Round(hpFill, 9)
	Ui.Shade(hpFill, 0, 0.3)
	local shine = Ui.Frame(hpFill, "Shine", UDim2.new(1, -12, 0.28, 0), UDim2.new(0, 6, 0.1, 0), Theme.White, 0.6)
	Ui.Round(shine)
	hpText = Ui.Text(hpBox, "T", "100 / 100", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Mid)
	hpText.ZIndex = 3
	hurtFlash = Ui.Frame(hpBox, "Flash", UDim2.fromScale(1, 1), UDim2.new(), Theme.Red, 1)
	Ui.Round(hurtFlash, 12)
	hurtFlash.ZIndex = 4

	levelPill = Ui.Panel(hpBox, "Level", UDim2.fromOffset(84, 34), UDim2.new(0, -8, 0.5, 0), Theme.Gold, 17)
	levelPill.AnchorPoint = Vector2.new(1, 0.5)
	levelText = Ui.Text(levelPill, "T", "LV.1", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Small, true)
	levelPill.Visible = false

	bountyPill = Ui.Panel(hpBox, "Bounty", UDim2.fromOffset(0, 32), UDim2.new(0.5, 0, 0, -8), Theme.Boss, 16)
	bountyPill.AnchorPoint = Vector2.new(0.5, 1)
	bountyPill.AutomaticSize = Enum.AutomaticSize.X
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.VerticalAlignment = Enum.VerticalAlignment.Center
	bl.Padding = UDim.new(0, 6)
	bl.SortOrder = Enum.SortOrder.LayoutOrder
	bl.Parent = bountyPill
	local bp = Instance.new("UIPadding")
	bp.PaddingLeft, bp.PaddingRight = UDim.new(0, 14), UDim.new(0, 10)
	bp.Parent = bountyPill
	bountyText = Ui.Text(bountyPill, "T", "", UDim2.fromOffset(0, 32), UDim2.new(), Theme.White, Theme.Size.Tiny)
	bountyText.AutomaticSize = Enum.AutomaticSize.X
	bountyText.LayoutOrder = 1
	Ui.Coin(bountyPill, 22, UDim2.new()).LayoutOrder = 2
	bountyPill.Visible = false

	-- coins on board
	coinBox = Ui.Frame(root, "Coins", UDim2.fromOffset(300, 84), UDim2.new(0, 20, 1, -18), nil, 1)
	coinBox.AnchorPoint = Vector2.new(0, 1)
	coinIcon = Ui.Coin(coinBox, 72, UDim2.new(0, 36, 0.5, 0))
	coinIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	coinText = Ui.Text(coinBox, "T", "0", UDim2.new(1, -84, 1, 0), UDim2.fromOffset(84, 0), Theme.Coin, Theme.Size.Huge)
	coinText.TextXAlignment = Enum.TextXAlignment.Left
end

local function hpColor(f: number): Color3
	if f > 0.5 then
		return Theme.Yellow:Lerp(Theme.Green, (f - 0.5) / 0.5)
	end
	return Theme.Red:Lerp(Theme.Yellow, f / 0.5)
end

local function floater(text: string, color: Color3, up: boolean)
	local t = Ui.Text(coinBox, "Float", text, UDim2.fromOffset(160, 40), UDim2.fromOffset(84, up and -10 or 14), color, Theme.Size.Mid)
	t.TextXAlignment = Enum.TextXAlignment.Left
	Ui.Pop(t, 1.6, 0.25)
	Ui.Tween(t, 0.9, { Position = UDim2.fromOffset(84, up and -64 or 56) }, Enum.EasingStyle.Quad)
	task.delay(0.5, function()
		Ui.FadeWord(t, 0.4)
		task.delay(0.45, function()
			t:Destroy()
		end)
	end)
end

-- small coins burst out of the icon (loss)
local function spill(n: number)
	for i = 1, math.clamp(n, 3, 7) do
		local c = Ui.Coin(coinBox, 22, UDim2.fromOffset(19, 24))
		local a = math.rad(-150 + i * 22 + math.random(-8, 8))
		local d = math.random(50, 90)
		Ui.Tween(c, 0.55, { Position = UDim2.fromOffset(19 + math.cos(a) * d, 24 + math.sin(a) * d) }, Enum.EasingStyle.Quad)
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
	st.Color = shield and Theme.Cyan or Theme.Ink
	st.Thickness = shield and 6 or 4
	local invul = kart and kart:GetAttribute("Invulnerable") == true
	hpFill.BackgroundTransparency = invul and ((math.floor(now * 8) % 2 == 0) and 0.45 or 0) or 0

	-- growth / bounty
	local lvl = kart and kart:GetAttribute("GrowthLevel") or 0
	if LEVEL_TEXT[lvl] then
		if not levelPill.Visible or levelText.Text ~= LEVEL_TEXT[lvl] then
			levelText.Text = LEVEL_TEXT[lvl]
			levelPill.BackgroundColor3 = lvl >= 3 and Theme.Boss or Theme.Gold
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
		local live = workspace:GetAttribute("MatchPhase") == "Play"
		if not live then
			-- match reset / payout: no gain/loss juice, just count
		elseif delta > 0 then
			floater("+" .. delta, Theme.Coin, true)
			Ui.Pop(coinIcon, 1.35, 0.3)
		else
			floater(tostring(delta), Theme.Red, false)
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
			Ui.Pop(coinText, 1.15, 0.2)
		end
	end
end

function Vitals.Reset()
	lastCoins = nil
	shownHP, shownMax = -1, -1
end

return Vitals
