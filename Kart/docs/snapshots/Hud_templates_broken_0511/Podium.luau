--!nonstrict
-- Podium (client, ui): end-of-match screen (MatchPhase == "Podium"). Template StarterGui.KartPodium.Root.Podium
-- {Fit{FitScale, Win{Bar{Title}, Body{Stage{P1, P2, P3}, Mine{Label}}}}, Confetti_Template} (Daniil edits it).
-- Pedestals are static: P1/P2/P3 each {Block{Number, Stats{Kills, Cash, Coins}}, Head{Ring{Avatar}, Crown?, PlayerName}}.
-- Code changes only: Podium.Visible + backdrop fade (to Daniil's transparency), P*.Visible, Stats/PlayerName/Mine texts,
-- Avatar, Mine text colour = place colour (Mine attributes), FitScale.Scale (window fits the screen), rise animation
-- (Block starts below and tweens back to Daniil's position), confetti clones.
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local Tpl = require(script.Parent.Tpl)

local Podium = {}
local AT = Theme.AT
local screen, fit, fitScale, win, stage, mine, mineLbl, confTpl
local peds = {} -- [place] = { p, block, head, home }
local shown = false
local CONFETTI = { AT.Colors.gold, AT.Colors.primary, AT.Hud.saleRed, AT.Colors.sell, Color3.fromRGB(180, 100, 255), AT.Colors.white }
local FRAC = { phone = "PhoneFrac", tablet = "TabletFrac", desktop = "DesktopFrac" }
local FRAC_DEFAULT = { phone = Vector2.new(0.92, 0.88), tablet = Vector2.new(0.76, 0.84), desktop = Vector2.new(0.6, 0.8) }

function Podium.Bind(root: Frame)
	screen = Tpl.Find(root, "Podium")
	fit = Tpl.Find(screen, "Fit")
	fitScale = Tpl.Find(fit, "FitScale")
	win = Tpl.Find(fit, "Win")
	stage = Tpl.Find(win, "Body.Stage")
	mine = Tpl.Find(win, "Body.Mine")
	mineLbl = Tpl.Find(mine, "Label")
	confTpl = Tpl.Find(screen, "Confetti_Template")
	confTpl.Visible = false
	local title = win:FindFirstChild("Bar") and win.Bar:FindFirstChild("Title")
	if title then
		Tpl.TitleSync(title)
	end
	for place = 1, 3 do
		local p = Tpl.Find(stage, "P" .. place)
		local block = Tpl.Find(p, "Block")
		peds[place] = { p = p, block = block, head = Tpl.Find(p, "Head"), home = block.Position }
	end
	Tpl.Base(screen, "BackgroundTransparency")
	Tpl.Base(mineLbl, "TextColor3")
	screen.Visible = false
end

local function fill(place: number, e)
	local d = peds[place]
	d.p.Visible = true
	local stats = d.block:FindFirstChild("Stats")
	if stats then
		local k, c = stats:FindFirstChild("Kills"), stats:FindFirstChild("Coins")
		if k then
			k.Text = tostring(e.Kills or 0) .. " KO"
		end
		if c then
			c.Text = tostring(e.Coins or 0)
		end
	end
	local name = d.head:FindFirstChild("PlayerName")
	if name then
		name.Text = tostring(e.Name or "?")
	end
	local av = d.head:FindFirstChild("Ring") and d.head.Ring:FindFirstChild("Avatar")
	if av then
		if e.Kart then
			Icons.SetAvatar(av, e.Kart)
		else
			av:SetAttribute("Kart", nil)
			av.Img.Visible = false
			av.Letter.Visible = true
			av.Letter.Text = utf8.char(utf8.codepoint(tostring(e.Name or "?"), 1, 1))
		end
	end
	-- rise: start one block height lower (clipped by P), then back to Daniil's position
	local h = d.block.Size.Y.Offset + d.block.Size.Y.Scale * d.p.Size.Y.Offset
	d.block.Position = d.home + UDim2.fromOffset(0, h)
	d.head.Visible = false
end

local function confetti()
	for i = 1, 40 do
		local c = Tpl.Clone(confTpl, screen, "Conf")
		local sz = confTpl.Size
		c.Size = UDim2.fromOffset(sz.X.Offset * (0.8 + math.random() * 0.5), sz.Y.Offset * (0.8 + math.random() * 0.4))
		c.Position = UDim2.new(math.random(), 0, confTpl.Position.Y.Scale, confTpl.Position.Y.Offset)
		c.BackgroundColor3 = CONFETTI[i % #CONFETTI + 1]
		c.Rotation = math.random(0, 360)
		local t = 2.2 + math.random() * 1.6
		task.delay(math.random() * 0.8, function()
			Ui.Tween(c, t, { Position = c.Position + UDim2.new(math.random(-10, 10) / 100, 0, 1.1, 0), Rotation = c.Rotation + math.random(-540, 540) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			task.delay(t, function()
				c:Destroy()
			end)
		end)
	end
end

-- entries: best first, { Kart = Model?, Name, Kills, Coins }; myKart/myPlace for the own line
function Podium.Show(entries, myKart: Instance?, myPlace: number?)
	if shown then
		return
	end
	shown = true
	screen.Visible = true
	screen.BackgroundTransparency = 1
	Ui.Tween(screen, AT.Motion.FADE.Time, { BackgroundTransparency = Tpl.Base(screen, "BackgroundTransparency") })
	Ui.Appear(win)
	for place = 1, 3 do
		if entries[place] then
			fill(place, entries[place])
		else
			peds[place].p.Visible = false
		end
	end
	-- rise 3rd → 2nd → 1st
	for _, place in { 3, 2, 1 } do
		local d = peds[place]
		if entries[place] then
			task.delay((3 - place) * 0.35 + 0.2, function()
				Ui.Tween(d.block, 0.45, { Position = d.home }, Enum.EasingStyle.Back)
				task.delay(0.3, function()
					d.head.Visible = true
					Ui.Pop(d.head, 1.7, 0.35)
					if place == 1 then
						confetti()
					end
				end)
			end)
		end
	end
	if myKart and myPlace then
		local coins = myKart:GetAttribute("MatchCoins") or 0
		for _, e in entries do
			if e.Kart == myKart and e.Coins then
				coins = e.Coins
			end
		end
		mineLbl.Text = ("YOU #%d   ·   %d KO   ·   +%d coins banked"):format(myPlace, myKart:GetAttribute("Kills") or 0, coins)
		mineLbl.TextColor3 = mine:GetAttribute("Place" .. myPlace .. "Color") or Tpl.Base(mineLbl, "TextColor3")
		mine.Visible = true
		Ui.Pop(mine, AT.Motion.POP_PEAK + 0.16, AT.Motion.POP.Time)
	else
		mine.Visible = false
	end
end

-- modalFitScale: the whole window scales to fit the tier's share of the screen (never above Daniil's size)
function Podium.Layout(designW: number, designH: number, tier: string?)
	local key = tier or "desktop"
	local f = Tpl.Attr(fit, FRAC[key] or "DesktopFrac", FRAC_DEFAULT[key] or FRAC_DEFAULT.desktop)
	local w, h = math.max(1, win.Size.X.Offset), math.max(1, win.Size.Y.Offset)
	fitScale.Scale = math.min(designW * f.X / w, designH * f.Y / h, 1)
end

function Podium.Hide()
	if not shown then
		return
	end
	shown = false
	screen.Visible = false
	for _, d in peds do
		d.block.Position = d.home
		d.head.Visible = true
	end
end

function Podium.IsShown(): boolean
	return shown
end

return Podium
