--!nonstrict
-- KartLobbyView (client, ui 05.11): the data part of the lobby HUD, shared by KartLobby.client.luau (game) and the
-- Hoarcekat story ReplicatedStorage.UI.stories.KartLobby (no game). Changes only data, as KartLobby always did:
-- Text of coins / level, Level Fill X size, the PLAY arrow bob offset, Visible of the lobby's own Timer/Players/Feed
-- (hidden since 05.11 — the combat HUD shows them). The look lives in the place: StarterGui.KartLobby.
local Tpl = require(script.Parent:WaitForChild("Hud"):WaitForChild("Tpl"))

local View = {}

-- gui = the ScreenGui copy (game) or a Frame holding the template's children (story)
function View.Bind(gui: Instance)
	local root = Tpl.Find(gui, "Root")
	local row = Tpl.Find(root, "Players")
	local feed = Tpl.Find(root, "Feed")
	local level = Tpl.Find(root, "Level")
	local play = Tpl.Find(root, "Play")
	local v = {
		root = root,
		timerLbl = Tpl.Find(root, "Timer.Label"),
		row = row,
		slotTpl = Tpl.Find(row, "Slot_Template"),
		feed = feed,
		rowTpl = Tpl.Find(feed, "Row_Template"),
		menu = Tpl.Find(root, "Menu"),
		offers = Tpl.Find(root, "Offers"),
		coinsLbl = Tpl.Find(root, "Coins.Amount"),
		level = level,
		levelFill = level:FindFirstChild("Fill", true),
		play = play,
		playBtn = Tpl.Find(play, "Button"),
		arrow = play:FindFirstChild("Arrow") or play:FindFirstChild("NEED_ICON_PlayArrow"),
	}
	v.slotTpl.Visible, v.rowTpl.Visible = false, false
	return v
end

-- 05.11 (Daniil): timer / portraits / feed come from the combat HUD (CombatHud) — the lobby's copies stay hidden
function View.HideMatchCopies(v)
	for _, n in { "Timer", "Players", "Feed" } do
		local f = v.root:FindFirstChild(n)
		if f and f:IsA("GuiObject") then
			f.Visible = false
		end
	end
end

function View.Comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function View.SetCoins(v, n: number)
	v.coinsLbl.Text = View.Comma(n)
end

-- account level; nil values keep the template text (as in the game while the server has no Level / XP)
function View.SetLevel(v, lv: number?, xp: number?, need: number?)
	if lv then
		v.level.Number.Text = tostring(lv)
	end
	if xp and need and need > 0 then
		v.level.Text.Text = ("%d / %d"):format(xp, need)
		if v.levelFill then
			local sz = Tpl.Base(v.levelFill, "Size")
			v.levelFill.Size = UDim2.new(math.clamp(xp / need, 0, 1), 0, sz.Y.Scale, sz.Y.Offset)
		end
	end
end

-- arrow bob over PLAY (template position + offset; Daniil's Position stays the base)
function View.Bob(v, clock: number)
	local arrow = v.arrow
	if arrow then
		local base = Tpl.Base(arrow, "Position")
		local bob = math.abs(math.sin(clock * 4)) * -0.06
		arrow.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale + bob, base.Y.Offset)
	end
end

-- story only (the game does not set badges yet): Menu.<item>.Badge.Text
function View.SetBadge(v, item: string, text: string?)
	local it = v.menu:FindFirstChild(item)
	local b = it and it:FindFirstChild("Badge")
	local t = b and b:FindFirstChild("Text")
	if t and t:IsA("TextLabel") then
		t.Text = text or t.Text
	end
end

return View
