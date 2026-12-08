--!nonstrict
-- CaseOpening (client, ui/vfx 07.11 v2): case roulette 1:1 with the Sniper Arena frames Daniil approved
-- (docs/references/gameplay/case_roulette/01..03 + docs/references/gameplay/README.md: what we take / skip).
-- All sizes below are the reference pixels of a 1920x1080 frame; K = screen scale (min(W/1920, H/1080)), the layout
-- lives on a centred 1920x1080 "stage" (the roulette bands span the whole screen width, as in frame 02).
--   1. ODDS (frame 01): case icon + case name on top, a panel with the reward cards (chance % on top, rarity line,
--      name), under it the Open / Open 3 / Open 10 buttons — the bought one is pressed, then the spin starts.
--      Skipped from the frame (README): Skip Anim / Auto Open, Wear Info, guarantee bar, Owned, disclaimer.
--   2. SPIN (frame 02): a full-width translucent band, square cards (168 px, pitch 184), white pointer line in the
--      centre (4 px, 8 px past the band), green SKIP under it. x3: 3 bands stacked; x10: 2 columns × 5 bands
--      (no multi-open frame in the reference — extrapolated, same card look).
--   3. WIN (frame 03): the item big in 3D in the centre, top plate (small card + name + "Rarity [Case]" in the rarity
--      colour), right plate NEW! / DUPLICATE +N (in place of the Mint Condition plate), bottom NEXT k/N and red X.
--      No SELL / Reroll / Rename / Source / Market Info (README). NEXT goes to the next item, the last NEXT and X close.
-- Daniil's rule: name + rarity on EVERY card, readable (the centred line above the name, in the rarity colour).
-- Karts: 3D in ViewportFrames; skills: their HUD models (ItemModels.fill); kill effects: NEED_ICON (icons only Daniil).
-- Preload: kart LODs + every strip card are built while the odds window shows (under it, so the viewports render),
-- the spin only moves ready cards — x10 never starts with empty cards.
-- API (coder contract, docs/reports/shop_backend_0711.md) unchanged:
--   CaseOpening.Play(result, onDone?, opts?) → Promise (resolves after cleanup; promise:cancel() stops at once)
--     result = CaseResult { caseId, items = { { kind = "Skill"|"KillFx"|"Kart", id, rarity, isNew, refund }, ... } }
--     opts = { parent = Instance (stories: draw in this frame) }
--   CaseOpening.IsPlaying() → bool
-- Sound points (sound role): ReplicatedStorage.Assets.Sfx.CaseOpening.<Open|Tick|Stop|Win|WinMythic|Card>.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))
local KartConfig = require(Shared:WaitForChild("KartConfig"))
local BucksShopConfig = require(Shared:WaitForChild("BucksShopConfig"))
local Style = require(script.Parent:WaitForChild("util"):WaitForChild("Style"))
local ItemModels = require(script.Parent.util:WaitForChild("ItemModels"))
local Promise = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Promise"))

local CaseOpening = {}

CaseOpening.Spin = { x1 = 5.2, first = 3.6, last = 5.2 } -- s: x1 band; multi bands stop from `first` to `last`
CaseOpening.Cards = 46 -- cards per band (the winner is near the end)
CaseOpening.Odds = 1.3 -- s the odds window shows before the bought Open button is pressed (at least)
CaseOpening.OddsPerCard = 0.014 -- s per band card to warm up (x10 ≈ 190 cards → ≈ 2.7 s)
-- screenshots / tests only (nil in the game): spin = band time, hold = auto NEXT after this many s (nil = wait for
-- NEXT, as in the reference), stopAt = freeze the bands at this share of the spin, odds = odds window time
CaseOpening.Debug = { spin = nil, hold = nil, stopAt = nil, odds = nil }

local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local RANK = Style.RarityRank

-- bright rarity backgrounds of the cards (top → bottom), never dark (docs/style-guide.md)
CaseOpening.Bg = {
	Common = { rgb(165, 240, 255), rgb(40, 180, 235) },
	Rare = { rgb(130, 200, 255), rgb(40, 105, 245) },
	Epic = { rgb(225, 155, 255), rgb(145, 60, 240) },
	Legendary = { rgb(255, 230, 100), rgb(255, 140, 30) },
	Mythic = { rgb(255, 140, 200), rgb(220, 45, 155) },
}

-- reference layout, px of the 1920x1080 frames (measured by pixel, docs/reports/vfx_case_opening.md)
local REF = {
	card = 168, -- square card, frames 01 and 02
	-- 01 odds window
	oddsIcon = { x = -180, y = 77, s = 95 }, -- case icon centre (x from the screen centre)
	oddsTitle = { x = -115, y = 100, size = 44 }, -- case name, left edge
	oddsPanel = { x = -673, y = 166, w = 1346, h = 748 },
	oddsGrid = { x = 52, y = 9, pitch = 179 }, -- first card's top-left inside the panel, step
	oddsBtn = { y = 969, w = 202, h = 65, step = 242, size = 38 },
	-- 02 spin
	band = 212, bandY = 486, -- band height, band centre y
	pitch = 184,
	pointer = { w = 4, over = 8 },
	skip = { y = 993, w = 136, h = 45, size = 28 },
	cardText = 19, -- name / rarity / chance text size on a 168 px card
	-- 03 win
	plate = { y = 62, w = 360, h = 103, icon = 85, name = 30, sub = 24 },
	status = { x = 741, y = 197, w = 366, h = 153, title = 36, sub = 28 },
	model = { y = 600, w = 1500, h = 720, fill = 0.72 },
	next = { y = 994, w = 162, h = 45, size = 26 },
	close = { x = -825, w = 90, h = 45 },
}

---------------------------------------------------------------------------------------------------------------------
-- data
local function rarityOf(it): string
	return (it and it.rarity and RANK[it.rarity]) and it.rarity or "Common"
end
local function bgOf(r: string)
	return CaseOpening.Bg[r] or CaseOpening.Bg.Common
end

local function bucksCar(id)
	for _, c in BucksShopConfig.BucksCars do
		if c.id == id then
			return c
		end
	end
	return nil
end

local function itemRarity(kind: string, id: string): string
	if kind == "Skill" then
		local c = CardConfig.Cards[id]
		return c and c.Rarity or "Common"
	elseif kind == "KillFx" then
		local f = KillFxConfig.ById[id]
		return f and f.rarity or "Common"
	end
	local b = bucksCar(id)
	if b then
		return b.rarity
	end
	local k = KartConfig.Cars[id]
	return k and k.Rarity or "Common"
end

local function itemName(it): string
	if it.kind == "Skill" then
		local c = CardConfig.Cards[it.id]
		return c and c.Name or Style.Spaced(it.id)
	elseif it.kind == "KillFx" then
		local f = KillFxConfig.ById[it.id]
		return f and f.name or Style.Spaced(it.id)
	end
	local b = bucksCar(it.id)
	return b and b.name or Style.Spaced(it.id)
end

local function caseInfo(caseId: string)
	local c = BucksShopConfig.ById and BucksShopConfig.ById[caseId]
	if c then
		return c
	end
	local rc = BucksShopConfig.RobuxCase
	if rc and rc.id == caseId then
		return rc
	end
	return nil
end

-- the case's reward pool { {kind,id,rarity,chance} } (chances in %); falls back to the result's own items
local function pool(result)
	local info = caseInfo(result.caseId)
	local p = {}
	if info and info.rewards then
		for _, r in info.rewards do
			table.insert(p, { kind = info.kind, id = r.id, rarity = itemRarity(info.kind, r.id), chance = r.chance })
		end
	end
	if #p == 0 then
		local seen = {}
		for _, it in result.items do
			if not seen[it.kind .. it.id] then
				seen[it.kind .. it.id] = true
				table.insert(p, { kind = it.kind, id = it.id, rarity = rarityOf(it), chance = 100 / #result.items })
			end
		end
	end
	return p, info
end

local function roll(p, rng: Random)
	local total = 0
	for _, e in p do
		total += e.chance
	end
	local x = rng:NextNumber() * total
	for _, e in p do
		x -= e.chance
		if x <= 0 then
			return e
		end
	end
	return p[#p]
end

local function pct(c: number): string
	if c >= 10 or c == math.floor(c) then
		return ("%d%%"):format(math.floor(c + 0.5))
	end
	return c >= 1 and ("%.1f%%"):format(c) or ("%.2f%%"):format(c)
end

---------------------------------------------------------------------------------------------------------------------
-- gui helpers
local function tween(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local function new(class: string, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

-- text with the theme outline; size = TextSize in px (shrinks to fit the box when the text is longer)
local function text(parent, s: string, size: number, boxSize: UDim2, pos: UDim2, opts)
	opts = opts or {}
	local l = new("TextLabel", {
		Name = opts.name or "Text",
		BackgroundTransparency = 1,
		AnchorPoint = opts.anchor or Vector2.new(0.5, 0.5),
		Size = boxSize,
		Position = pos,
		Text = s,
		TextScaled = true,
		FontFace = Style.Font,
		TextColor3 = opts.color or UiTheme.Text.Color,
		TextXAlignment = opts.align or Enum.TextXAlignment.Center,
		ZIndex = opts.z or 20,
	}, parent)
	new("UITextSizeConstraint", { MaxTextSize = math.max(1, math.floor(size + 0.5)), MinTextSize = 1 }, l)
	new("UIStroke", { Color = opts.stroke or Style.Ink, Thickness = math.max(1, opts.strokeW or size * 0.09), LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

local function scaleOf(o: GuiObject): UIScale
	return o:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, o)
end

local function dots(parent, tile: number, transp: number, z: number)
	return new("ImageLabel", {
		Name = "Dots",
		BackgroundTransparency = 1,
		Image = UiTheme.Assets.Dots,
		ImageTransparency = transp,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(tile, tile),
		Size = UDim2.fromScale(1, 1),
		ZIndex = z,
	}, parent)
end

local function sfx(name: string, parent: Instance, speed: number?)
	local a = ReplicatedStorage:FindFirstChild("Assets")
	local f = a and a:FindFirstChild("Sfx")
	f = f and f:FindFirstChild("CaseOpening")
	local s = f and f:FindFirstChild(name)
	if s and s:IsA("Sound") then
		local c = s:Clone()
		c.PlaybackSpeed = (speed or 1) * c.PlaybackSpeed
		c.Parent = parent
		c:Play()
		c.Ended:Once(function()
			c:Destroy()
		end)
	end
end

-- a theme button (green Open / SKIP / NEXT, red X): fill top → bottom, dark rim, white text
local function button(parent, label: string, fill, edge: Color3, ts: Color3, size: number, w: number, h: number, pos: UDim2, z: number)
	local b = new("TextButton", {
		Name = "Btn_" .. label,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(w, h),
		ZIndex = z,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, math.max(2, h * 0.12)) }, b)
	UiTheme.ApplyGradient(b, fill, 90)
	new("UIStroke", { Color = edge, Thickness = math.max(1, h * 0.06), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	text(b, label, size, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.5, 0.5), { z = z + 1, stroke = ts })
	return b
end

local GREEN = UiTheme.Button.Buy
local GREEN_DARK = { GREEN.Fill[2]:Lerp(BLACK, 0.35), GREEN.Fill[3]:Lerp(BLACK, 0.5) } -- NEXT (darker than Open, frame 03)
local RED = UiTheme.Button.Close

-- karts: one stripped model per id and detail level, cards clone it. Band cards are small and many (x10): LOD with
-- only the biggest parts.
local kartTemplates = {}
local function kartTemplate(id: string, maxParts: number?)
	local key = id .. "|" .. tostring(maxParts or 0)
	local t = kartTemplates[key]
	if t == nil then
		t = (KartConfig.Cars[id] and ItemModels.kart(id)) or false
		if t and maxParts then
			local parts = {}
			for _, d in t:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(parts, d)
				end
			end
			if #parts > maxParts then
				table.sort(parts, function(a, b)
					return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
				end)
				for i = maxParts + 1, #parts do
					parts[i]:Destroy()
				end
			end
		end
		kartTemplates[key] = t
	end
	return t
end

-- 3D item into a viewport: kart (LOD) / skill model; false → caller draws NEED_ICON
local function modelInto(vf: ViewportFrame, it, fill: number, lod: number?): boolean
	if it.kind == "Kart" then
		local t = kartTemplate(it.id, lod)
		if not t then
			return false
		end
		local m = t:Clone()
		m.Name = "Icon"
		m.Parent = vf
		ItemModels.frame(vf, m, fill)
		return true
	elseif it.kind == "Skill" then
		return (pcall(ItemModels.fill, vf, "Skill", it.id, fill))
	end
	return false
end

-- the rarity line of a card / plate: rarity colour (Mythic: rainbow), dark outline
local function rarityText(parent, r: string, s: string, size: number, boxSize: UDim2, pos: UDim2, z: number, align)
	local l = text(parent, s, size, boxSize, pos, { name = "Rarity", z = z, color = r == "Mythic" and WHITE or Style.RarityColor(r), stroke = Style.Ink, align = align })
	if r == "Mythic" then
		new("UIGradient", { Color = Style.Rainbow }, l)
	end
	return l
end

-- item card, square `s` px (frames 01 / 02): rarity fill + white rim, 3D model, chance on top (odds window only),
-- rarity line + name at the bottom. opts = { chance = number?, lod = number?, z = number }
local function card(parent, it, s: number, opts)
	opts = opts or {}
	local z = opts.z or 10
	local r = rarityOf(it)
	local bg = bgOf(r)
	local u = s / REF.card
	local c = new("Frame", { Name = "Card", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromOffset(s, s), ZIndex = z }, parent)
	c:SetAttribute("Item", it.kind .. ":" .. it.id) -- tests: which item this card shows
	UiTheme.ApplyGradient(c, { bg[1], bg[2] }, 90)
	local rim = new("UIStroke", { Color = WHITE, Thickness = math.max(1, 3 * u), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
	if r == "Mythic" then
		new("UIGradient", { Color = Style.Rainbow }, rim)
	end
	dots(c, 26 * u, UiTheme.Alpha.DotsCard, z + 1)
	local ts = REF.cardText * u
	local vf = new("ViewportFrame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, opts.chance and 0.45 or 0.4),
		Size = UDim2.fromScale(1, 0.66),
		Ambient = rgb(175, 175, 190),
		LightColor = WHITE,
		LightDirection = Vector3.new(-1, -1.4, -0.6),
		ZIndex = z + 2,
	}, c)
	if not modelInto(vf, it, 0.95, opts.lod) then
		vf:Destroy()
		text(c, "NEED_ICON", ts * 0.9, UDim2.fromScale(0.9, 0.14), UDim2.fromScale(0.5, 0.42), { z = z + 2, stroke = bg[2]:Lerp(BLACK, 0.5) })
	end
	if opts.chance then -- frame 01: "12.375%" centred on top
		text(c, pct(opts.chance), ts, UDim2.fromScale(0.9, 0.15), UDim2.fromScale(0.5, 0.1), { name = "Chance", z = z + 4 })
	end
	-- frame 02: the centred line above the name (there "[#?]") carries the rarity; name at the bottom
	rarityText(c, r, string.upper(Style.RarityName(r)), ts, UDim2.fromScale(0.94, 0.14), UDim2.fromScale(0.5, 0.765), z + 4)
	text(c, itemName(it), ts, UDim2.fromScale(0.96, 0.15), UDim2.fromScale(0.5, 0.9), { name = "Name", z = z + 4 })
	return c
end

---------------------------------------------------------------------------------------------------------------------
-- session: gui root, waits, cleanup

local function session(opts, onDone)
	local S = { dead = false, tap = false, conns = {}, trash = {}, restore = {} }
	local root
	if opts.parent then
		root = new("Frame", { Name = "CaseOpening", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 50 }, opts.parent)
	else
		local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
		for _, g in pg:GetChildren() do -- hide the game HUD while the roulette plays
			if g:IsA("ScreenGui") and g.Enabled then
				g.Enabled = false
				table.insert(S.restore, function()
					g.Enabled = true
				end)
			end
		end
		local sg = new("ScreenGui", { Name = "CaseOpening", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, pg)
		table.insert(S.trash, sg)
		root = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, sg)
	end
	table.insert(S.trash, root)
	S.root = root
	function S.wait(t: number, skippable: boolean?): boolean
		local t0 = os.clock()
		while os.clock() - t0 < t do
			if S.dead or (skippable and S.tap) then
				return true
			end
			task.wait()
		end
		return false
	end
	local done = false
	function S.finish()
		if done then
			return
		end
		done = true
		S.dead = true
		for _, c in S.conns do
			c:Disconnect()
		end
		for i = #S.restore, 1, -1 do
			pcall(S.restore[i])
		end
		for _, o in S.trash do
			pcall(o.Destroy, o)
		end
		if onDone then
			task.spawn(onDone)
		end
	end
	return S
end

---------------------------------------------------------------------------------------------------------------------
-- one band (frame 02)

local function easeSpin(u: number): number
	return 1 - (1 - u) ^ 4
end

-- lane = band `f` (absolute px box inside `parent`), cards virtualised: only the cards in view are placed, the
-- others wait parked outside the band (not Visible=false: the viewport keeps its rendered picture)
local function makeLane(parent, box: Rect, items, win: number, cardS: number, K: number, z: number, lod: number?)
	local lane = { items = items, win = win, cards = {}, pool = {}, offset = 0, done = false }
	local bandH = box.Height
	local f = new("Frame", {
		Name = "Band",
		BackgroundColor3 = UiTheme.Color.Panel,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(box.Min.X, box.Min.Y),
		Size = UDim2.fromOffset(box.Width, bandH),
		ClipsDescendants = true,
		ZIndex = z,
	}, parent)
	for i, y in { 0, 1 } do -- thin light edges top / bottom (frame 02)
		new("Frame", { Name = "Edge" .. i, BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, math.max(1, 2 * K)), ZIndex = z + 30 }, f)
	end
	local strip = new("Frame", { Name = "Strip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1 }, f)
	-- pointer: white line, 4 px, 8 px past the band top and bottom (frame 02)
	local ptr = new("Frame", {
		Name = "Pointer",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(box.Min.X + box.Width / 2, box.Min.Y + bandH / 2),
		Size = UDim2.fromOffset(math.max(2, REF.pointer.w * K), bandH + 2 * REF.pointer.over * bandH / REF.band),
		ZIndex = z + 40,
	}, parent)
	lane.frame, lane.strip, lane.ptr = f, strip, ptr
	lane.cw = cardS
	lane.pitch = cardS * REF.pitch / REF.card
	lane.w = box.Width
	function lane.cx(i: number): number
		return (i - 0.5) * lane.pitch - lane.offset
	end
	local function park(c)
		c.Position = UDim2.fromOffset(-4 * cardS, bandH / 2)
	end
	function lane.render()
		local first = math.max(1, math.floor((lane.offset - lane.pitch) / lane.pitch))
		local last = math.min(#items, math.ceil((lane.offset + lane.w + lane.pitch) / lane.pitch))
		for i, c in lane.cards do
			if i < first or i > last then
				park(c)
				local k = items[i].kind .. items[i].id
				lane.pool[k] = lane.pool[k] or {}
				table.insert(lane.pool[k], c)
				lane.cards[i] = nil
			end
		end
		for i = first, last do
			local c = lane.cards[i]
			if not c then
				local pk = lane.pool[items[i].kind .. items[i].id]
				c = pk and table.remove(pk)
				if not c then
					c = card(strip, items[i], cardS, { lod = lod, z = z + 2 })
					c.AnchorPoint = Vector2.new(0.5, 0.5)
				end
				lane.cards[i] = c
			end
			c.Position = UDim2.fromOffset(lane.cx(i), bandH / 2)
		end
	end
	-- build every card the whole spin will need now (while the odds window covers the bands), so no viewport is
	-- created mid-spin: walk the offsets from start to target and keep the pool
	function lane.prewarm(from: number, to: number)
		local step = lane.pitch
		local n = math.max(1, math.ceil(math.abs(to - from) / step))
		for s = 0, n do
			lane.offset = from + (to - from) * s / n
			lane.render()
		end
		lane.offset = from
		lane.render()
		-- the pooled cards stay inside the band (overlapping, under the odds window) until the spin starts: a
		-- viewport draws its model only while it is on screen, parked-but-drawn cards come back ready
		local i = 0
		for _, list in lane.pool do
			for _, c in list do
				i += 1
				c.Position = UDim2.fromOffset((i % 9 + 0.5) * lane.w / 9, bandH / 2)
			end
		end
	end
	function lane.parkPool()
		for _, list in lane.pool do
			for _, c in list do
				park(c)
			end
		end
	end
	return lane
end

---------------------------------------------------------------------------------------------------------------------
-- the scene

local function run(S, result)
	local items = result.items
	local n = #items
	local root = S.root
	local p, info = pool(result)
	local rng = Random.new()
	local lod = n > 3 and 40 or 110

	-- kart LODs before anything shows (one per frame)
	for _, e in p do
		if e.kind == "Kart" and not S.dead then
			kartTemplate(e.id, lod)
			task.wait()
		end
	end
	if S.dead then
		return
	end

	local rs = root.AbsoluteSize
	local K = math.min(rs.X / 1920, rs.Y / 1080)
	local cx = rs.X / 2
	local oy = (rs.Y - 1080 * K) / 2 -- stage top
	local function X(x: number): number -- reference x (from the screen centre) → px
		return cx + x * K
	end
	local function Y(y: number): number -- reference y (from the frame top) → px
		return oy + y * K
	end

	-- the scene behind is darkened (README: «у нас — затемнённая сцена»)
	local dim = new("Frame", { Name = "Dim", BackgroundColor3 = UiTheme.Color.InkDeep, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	tween(dim, 0.25, { BackgroundTransparency = 0.5 }, Enum.EasingStyle.Quad)

	-- 1. ODDS WINDOW (frame 01) ---------------------------------------------------------------------------------------
	local odds = new("Frame", { Name = "Odds", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 100 }, root)
	-- cover for the bands while the odds window shows (same dim colour, opaque: the bands render under it)
	local cover = new("Frame", { Name = "Cover", BackgroundColor3 = UiTheme.Color.Panel, BackgroundTransparency = 0, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 100 }, odds)
	local caseName = info and info.name or Style.Spaced(result.caseId or "Case")
	local caseR = info and info.rarity or (p[#p] and p[#p].rarity) or "Rare"
	-- body: everything of frame 01, moved down so the (shorter) group is centred vertically
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 105 }, odds)
	-- title: case icon + name, the pair centred on the screen (frame 01)
	local ic = REF.oddsIcon
	local tt = REF.oddsTitle
	local icon = new("Frame", { Name = "CaseIcon", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(X(ic.x), Y(ic.y)), Size = UDim2.fromOffset(ic.s * K, ic.s * K), ZIndex = 110 }, body)
	UiTheme.ApplyGradient(icon, Style.RarityFill(caseR), 90)
	new("UIStroke", { Color = WHITE, Thickness = math.max(1, 3 * K), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, icon)
	text(icon, "NEED_ICON", 16 * K, UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.5, 0.5), { z = 111 }) -- case art: Daniil's
	local title = text(body, caseName, tt.size * K, UDim2.fromOffset(900 * K, tt.size * 1.2 * K), UDim2.fromOffset(X(tt.x), Y(tt.y)), { name = "Title", anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left, z = 110, strokeW = 3 * K })
	task.defer(function()
		if title.Parent then
			local gap = (tt.x - ic.x - ic.s / 2) * K
			local w = ic.s * K + gap + title.TextBounds.X
			local left = cx - w / 2
			icon.Position = UDim2.fromOffset(left + ic.s * K / 2, Y(ic.y))
			title.Position = UDim2.fromOffset(left + ic.s * K + gap, Y(tt.y))
		end
	end)
	-- panel: card size, step and padding of frame 01; fitted to our 5 rewards and centred (the reference panel is
	-- sized for 9+ items and a guarantee bar we do not have)
	local pp = REF.oddsPanel
	local g = REF.oddsGrid
	local perRow = math.min(#p, math.floor((pp.w - g.x * 2 + (g.pitch - REF.card)) / g.pitch))
	local rowsN = math.ceil(#p / perRow)
	local pw = g.x * 2 + (perRow - 1) * g.pitch + REF.card
	local ph = g.x + (rowsN - 1) * g.pitch + REF.card + g.x
	local panel = new("Frame", { Name = "Panel", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(X(0), Y(pp.y)), Size = UDim2.fromOffset(pw * K, ph * K), ZIndex = 105 }, body)
	new("UICorner", { CornerRadius = UDim.new(0, 8 * K) }, panel)
	UiTheme.ApplyGradient(panel, UiTheme.Section.Blue.Card, 90)
	new("UIStroke", { Color = WHITE, Thickness = math.max(1, 3 * K), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel)
	dots(panel, UiTheme.DotsRef and UiTheme.DotsRef * 0.3 or 40, UiTheme.Alpha.DotsCard, 105)
	local groupTop = REF.oddsIcon.y - REF.oddsIcon.s / 2
	local groupH = REF.oddsPanel.y + ph + 23 + REF.oddsBtn.h - groupTop
	body.Position = UDim2.fromOffset(0, ((1080 - groupH) / 2 - groupTop) * K)
	for i, e in p do
		local col = (i - 1) % perRow
		local row = (i - 1) // perRow
		local c = card(panel, e, REF.card * K, { chance = e.chance, lod = lod, z = 107 })
		c.Position = UDim2.fromOffset((g.x + col * g.pitch) * K, (g.x + row * g.pitch) * K)
	end
	-- Open / Open 3 / Open 10 (our amounts); the bought one gets pressed
	local amounts = { 1, 3, 10 }
	local ob = REF.oddsBtn
	local pressed
	for i, a in amounts do
		local b = button(body, a == 1 and "Open" or ("Open %d"):format(a), GREEN.Fill, GREEN.Edge, GREEN.TextStroke, ob.size * K, ob.w * K, ob.h * K, UDim2.fromOffset(X((i - 2) * ob.step), Y(pp.y + ph + 23 + ob.h / 2)), 110)
		if a == n then
			pressed = b
		end
		b.Activated:Connect(function()
			S.tap = true
		end)
	end
	scaleOf(odds).Scale = 0.94
	tween(scaleOf(odds), UiTheme.Motion.OpenTime, { Scale = 1 }, Enum.EasingStyle.Back)
	sfx("Open", root)
	-- odds cards first (they show at once), then the band cards and the win models under the cover
	-- bands (built first, under the odds window, so their viewports render before the spin) ------------------------
	local bandLayer = new("Frame", { Name = "Bands", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, root)
	local boxes = {}
	if n <= 3 then
		local h = REF.band * K
		local gap = 16 * K
		local total = n * h + (n - 1) * gap
		local top = Y(REF.bandY) - (n == 1 and h / 2 or total / 2)
		for i = 1, n do
			table.insert(boxes, Rect.new(0, top + (i - 1) * (h + gap), rs.X, top + (i - 1) * (h + gap) + h))
		end
	else
		local rows = math.ceil(n / 2)
		local gap = 12 * K
		local avail = (REF.skip.y - REF.skip.h / 2 - 20 - 40) * K -- from y 40 to above SKIP
		local h = math.min(REF.band * K, (avail - (rows - 1) * gap) / rows)
		local top = Y(40) + (avail - (rows * h + (rows - 1) * gap)) / 2
		local half = rs.X / 2
		for i = 1, n do
			local col = (i - 1) // rows
			local row = (i - 1) % rows
			local x0 = col * half + (col == 1 and gap / 2 or 0)
			table.insert(boxes, Rect.new(x0, top + row * (h + gap), x0 + half - gap / 2, top + row * (h + gap) + h))
		end
	end
	local lanes = {}
	local N = CaseOpening.Cards
	for li, it in items do
		local box = boxes[li]
		local cardS = box.Height * REF.card / REF.band
		local list = {}
		local winIdx = N - 5 + rng:NextInteger(0, 2)
		for i = 1, N do
			if i == winIdx then
				list[i] = it
			else
				local e = roll(p, rng)
				list[i] = { kind = e.kind, id = e.id, rarity = e.rarity }
			end
		end
		local lane = makeLane(bandLayer, box, list, winIdx, cardS, K, 6, lod)
		lane.T = CaseOpening.Debug.spin or (n == 1 and CaseOpening.Spin.x1 or (CaseOpening.Spin.first + (CaseOpening.Spin.last - CaseOpening.Spin.first) * (li - 1) / math.max(1, n - 1)))
		lane.start = lane.pitch * 2 - lane.w / 2 -- card 3 under the pointer
		local jitter = (rng:NextNumber() - 0.5) * lane.cw * 0.7
		lane.target = (lane.win - 0.5) * lane.pitch - lane.w / 2 + jitter
		lane.last = math.floor((lane.start + lane.w / 2) / lane.pitch)
		lane.prewarm(lane.start, lane.target)
		table.insert(lanes, lane)
		task.wait()
		if S.dead then
			return
		end
	end

	-- big win viewports (frame 03), one per won item id, full detail: built now and drawn under the odds cover, so the
	-- reveal never waits for the model to appear
	local bigLayer = new("Frame", { Name = "BigPreload", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, root)
	local bigs = {}
	local mm = REF.model
	for _, it in items do
		local key = it.kind .. ":" .. it.id
		if bigs[key] == nil and not S.dead then
			local big = new("ViewportFrame", {
				Name = "Model",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(X(0), Y(mm.y)),
				Size = UDim2.fromOffset(mm.w * K, mm.h * K),
				Ambient = rgb(175, 175, 190),
				LightColor = WHITE,
				LightDirection = Vector3.new(-1, -1.4, -0.6),
				ZIndex = 4,
			}, bigLayer)
			local has = false
			if it.kind == "Kart" then
				local t = kartTemplate(it.id, nil)
				if t then
					local m = t:Clone()
					m.Name = "Icon"
					m.Parent = big
					ItemModels.frame(big, m, mm.fill)
					has = true
				end
			elseif it.kind == "Skill" then
				has = (pcall(ItemModels.fill, big, "Skill", it.id, mm.fill))
			end
			if not has then
				big:Destroy()
			end
			bigs[key] = has and big or false
			task.wait()
		end
	end

	S.tap = false
	-- the odds window also covers the viewport warm-up: Roblox draws only a few new viewports per frame, so many band
	-- cards (x10 ≈ 190) need longer than a single band (Play 07.11: 1.3 s left x10 cards empty)
	local cardCount = 0
	for _, lane in lanes do
		for _, list in lane.pool do
			cardCount += #list
		end
		for _ in lane.cards do
			cardCount += 1
		end
	end
	S.wait(CaseOpening.Debug.odds or math.max(CaseOpening.Odds, cardCount * CaseOpening.OddsPerCard), true)
	if S.dead then
		return
	end
	if pressed then
		local s = scaleOf(pressed)
		tween(s, 0.08, { Scale = 0.9 }, Enum.EasingStyle.Quad)
		S.wait(0.1)
		tween(s, 0.12, { Scale = 1 }, Enum.EasingStyle.Back)
		S.wait(0.15)
	end
	odds:Destroy()
	bigLayer.Visible = false -- drawn once under the cover; shown again on its win page
	for _, lane in lanes do
		lane.parkPool()
	end

	-- 2. SPIN (frame 02) ----------------------------------------------------------------------------------------------
	local sk = REF.skip
	local skipBtn = button(root, "SKIP", GREEN.Fill, GREEN.Edge, GREEN.TextStroke, sk.size * K, sk.w * K, sk.h * K, UDim2.fromOffset(X(0), Y(sk.y)), 60)
	S.tap = false
	skipBtn.Activated:Connect(function()
		S.tap = true
	end)
	local t0 = os.clock()
	local skipping = false
	local lastTick = 0
	local stopped = 0
	local freeze = CaseOpening.Debug.stopAt
	local function land(lane)
		lane.done = true
		lane.offset = lane.target
		lane.render()
		stopped += 1
		sfx("Stop", root)
	end
	local spinConn = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if S.tap and not skipping then
			skipping = true
			for _, lane in lanes do
				if not lane.done then
					lane.skipFrom, lane.skipT0 = lane.offset, now
				end
			end
		end
		for li, lane in lanes do
			if not lane.done then
				local t = now - t0
				if lane.skipFrom then
					local u = math.clamp((now - lane.skipT0) / 0.3, 0, 1)
					lane.offset = lane.skipFrom + (lane.target - lane.skipFrom) * easeSpin(u)
					if u >= 1 then
						land(lane)
					end
				elseif freeze and t >= lane.T * freeze then
					-- screenshot freeze
				elseif t < lane.T then
					lane.offset = lane.start + (lane.target - lane.start) * easeSpin(t / lane.T)
				else
					land(lane)
				end
				local idx = math.floor((lane.offset + lane.w / 2) / lane.pitch)
				if idx ~= lane.last then
					lane.last = idx
					if li == 1 and now - lastTick > 0.035 and not lane.skipFrom then
						lastTick = now
						sfx("Tick", root)
					end
				end
				if not lane.done then
					lane.render()
				end
			end
		end
	end)
	table.insert(S.conns, spinConn)
	while not S.dead and stopped < #lanes do
		task.wait()
	end
	spinConn:Disconnect()
	if S.dead then
		return
	end
	skipBtn:Destroy()
	S.wait(0.6)
	if S.dead then
		return
	end
	bandLayer:Destroy()

	-- 3. WIN, one page per item (frame 03) ----------------------------------------------------------------------------
	local closeAll = false
	for k, it in items do
		if S.dead or closeAll then
			return
		end
		local r = rarityOf(it)
		local page = new("Frame", { Name = "Win", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 100 }, root)
		sfx(r == "Mythic" and "WinMythic" or "Win", root)
		-- big 3D model in the centre (full detail, preloaded)
		local big = bigs[it.kind .. ":" .. it.id]
		local has = big and true or false
		if big then
			big.ZIndex = 101
			big.Visible = true
			big.Parent = page
		else
			text(page, "NEED_ICON", 48 * K, UDim2.fromOffset(600 * K, 60 * K), UDim2.fromOffset(X(0), Y(REF.model.y)), { z = 101 })
		end
		local bs = scaleOf(has and big or page)
		bs.Scale = 0.85
		tween(bs, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		-- top plate: small card + name + "Rarity [Case]" in the rarity colour
		local pl = REF.plate
		local plate = new("Frame", { Name = "Plate", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(X(0), Y(pl.y)), Size = UDim2.fromOffset(pl.w * K, pl.h * K), ZIndex = 102 }, page)
		UiTheme.ApplyGradient(plate, UiTheme.Section.Blue.Card, 90)
		new("UIStroke", { Color = WHITE, Thickness = math.max(1, 3 * K), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plate)
		local mini = card(plate, it, pl.icon * K, { lod = lod, z = 103 })
		mini.AnchorPoint = Vector2.new(0, 0.5)
		mini.Position = UDim2.new(0, 9 * K, 0.5, 0)
		for _, d in mini:GetChildren() do -- the mini card is the icon only (name / rarity are on the plate)
			if d:IsA("TextLabel") then
				d:Destroy()
			end
		end
		local tx = (pl.icon + 18) * K
		local tw = pl.w * K - tx - 8 * K
		local nameColor = r == "Mythic" and WHITE or Style.RarityColor(r)
		local nl = text(plate, itemName(it), pl.name * K, UDim2.fromOffset(tw, pl.name * 1.2 * K), UDim2.fromOffset(tx, 36 * K), { name = "Name", anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left, z = 104, color = nameColor })
		if r == "Mythic" then
			new("UIGradient", { Color = Style.Rainbow }, nl)
		end
		rarityText(plate, r, ("%s [%s]"):format(Style.RarityName(r), caseName), pl.sub * K, UDim2.fromOffset(tw, pl.sub * 1.2 * K), UDim2.fromOffset(tx, 73 * K), 104, Enum.TextXAlignment.Left).AnchorPoint = Vector2.new(0, 0.5)
		-- right plate: NEW! / DUPLICATE +N (in place of the condition plate of frame 03)
		local st = REF.status
		local sp = new("Frame", { Name = "Status", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(X(st.x), Y(st.y)), Size = UDim2.fromOffset(st.w * K, st.h * K), ZIndex = 102 }, page)
		UiTheme.ApplyGradient(sp, UiTheme.Section.Blue.Card, 90)
		new("UIStroke", { Color = WHITE, Thickness = math.max(1, 3 * K), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sp)
		if it.isNew then
			text(sp, "[NEW!]", st.title * K, UDim2.fromScale(0.9, 0.34), UDim2.fromScale(0.5, 0.5), { name = "New", z = 103, color = rgb(170, 255, 120), stroke = GREEN.Edge })
		else
			text(sp, "[DUPLICATE]", st.title * K, UDim2.fromScale(0.9, 0.3), UDim2.fromScale(0.5, 0.3), { name = "Dup", z = 103, color = UiTheme.Section.Orange.Header, stroke = rgb(110, 45, 15) })
			local refund = text(sp, ("+%d"):format(it.refund or 0), st.sub * K, UDim2.fromScale(0.5, 0.24), UDim2.fromScale(0.46, 0.7), { name = "Refund", z = 103, color = UiTheme.Section.Orange.Header, stroke = rgb(110, 45, 15), align = Enum.TextXAlignment.Right })
			refund.AnchorPoint = Vector2.new(1, 0.5)
			refund.Position = UDim2.fromScale(0.62, 0.7)
			new("ImageLabel", { Name = "Bucks", BackgroundTransparency = 1, Image = UiTheme.Assets.Bucks, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.64, 0.7), Size = UDim2.fromOffset(st.sub * 1.4 * K, st.sub * 1.4 * K), ZIndex = 103 }, sp)
		end
		-- bottom: NEXT k/N (centre), red X (left)
		local nx = REF.next
		local nextBtn = button(page, ("NEXT %d/%d"):format(k, n), GREEN_DARK, GREEN.Edge, GREEN.TextStroke, nx.size * K, nx.w * K, nx.h * K, UDim2.fromOffset(X(0), Y(nx.y)), 110)
		local cl = REF.close
		local xBtn = button(page, "X", RED.Fill, RED.Edge, RED.TextStroke, nx.size * 1.3 * K, cl.w * K, cl.h * K, UDim2.fromOffset(X(cl.x), Y(nx.y)), 110)
		local go = false
		nextBtn.Activated:Connect(function()
			go = true
		end)
		xBtn.Activated:Connect(function()
			go, closeAll = true, true
		end)
		local tStart = os.clock()
		while not S.dead and not go do
			if CaseOpening.Debug.hold and os.clock() - tStart >= CaseOpening.Debug.hold then
				break
			end
			task.wait()
		end
		sfx("Card", root, 1 + k * 0.04)
		if big then
			big.Parent = bigLayer
			big.ZIndex = 4
			big.Visible = false
		end
		page:Destroy()
	end
end

---------------------------------------------------------------------------------------------------------------------

local playing = 0
function CaseOpening.IsPlaying(): boolean
	return playing > 0
end

function CaseOpening.Play(result, onDone: (() -> ())?, opts)
	opts = opts or {}
	return Promise.new(function(resolve, _, onCancel)
		playing += 1
		local S = session(opts, function()
			playing -= 1
			if onDone then
				onDone()
			end
			resolve()
		end)
		onCancel(S.finish)
		if not (result and result.items and #result.items > 0) then
			warn("[CaseOpening] empty result")
			S.finish()
			return
		end
		task.spawn(function()
			local ok, err = pcall(run, S, result)
			if not ok then
				warn("[CaseOpening] " .. tostring(err))
			end
			S.finish()
		end)
	end)
end

return CaseOpening
