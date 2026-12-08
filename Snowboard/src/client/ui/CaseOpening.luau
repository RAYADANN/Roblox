--!nonstrict
-- CaseOpening (Snowboard ui v4, 10.11): the case roulette of Kart (Kart/src/client/ui/CaseOpening.luau, Daniil:
-- «открытие кейсов — рулеткой») adapted to Snowboard: items = CosmeticConfig (gear / effects / board parts), 3D in the
-- cards through util/Cosmetics (Assets.Gear / BoardParts / Boards models; effects — procedural look), rarities of the game
-- (Common / Uncommon / Rare / Epic / Legendary), strip chances = CosmeticConfig.Cases[].Odds split over the pool,
-- duplicates show «DUPLICATE +N» with the Cash bill, x10 shows «EPIC+ GUARANTEED» (pity: CosmeticConfig PityEvery = 10 →
-- any 10 opens in a row hold an Epic+).
-- One strip per opened case (x1 / x3 / x10: 2 columns × 5), ease-out ~5 s with a small overshoot, a tick on every card,
-- the winner grows / glows / flashes in its rarity colour; x3 / x10 end with the summary grid (best last, bigger).
-- Tap / SKIP: the strips jump to their stops; on the result: close.
-- API:  CaseOpening.Play(result, onDone?, opts?) → Promise   result = RunClient.CaseOpened CaseResult
--         { caseId, items = { { id, rarity, isNew, refund } } };  opts = { parent = Instance } (stories)
--       CaseOpening.IsPlaying() → bool
-- v7 (shop v7, Монетизация v5): pool and chances from CaseConfig (Bridge.Cfg.Cases: the same % the CONTENTS window and
-- the server roll use), board items (Secret Case: Kind = "Board" → Cosmetics.board), rarity Secret (black-rainbow
-- shimmer: card rim, plate letters, «SECRET!» title, rainbow flashes), x10 line «<PityMin>+ GUARANTEED» from CaseConfig.
-- Sound points (sound role): ReplicatedStorage.Assets.Sfx.CaseOpening.<Open|Tick|Stop|Win|WinMythic|Card|BestCard>.
-- Textures GLOW / FLARE / STAR are the same Toolbox textures the Kart roulette uses (nothing new uploaded).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiTheme = require(script.Parent:WaitForChild("Theme"))
local Bridge = require(script.Parent:WaitForChild("Bridge"))
local Style = require(script.Parent:WaitForChild("util"):WaitForChild("Style"))
local Cosmetics = require(script.Parent.util:WaitForChild("Cosmetics"))
local Promise = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Promise"))

local CaseOpening = {}

CaseOpening.Spin = { x1 = 5.2, first = 3.6, last = 5.2 } -- s: x1 strip; multi strips stop from `first` to `last`
CaseOpening.Cards = 46 -- cards per strip (the winner is near the end)
CaseOpening.StripSpare = 3 -- fix-1119: cards past the screen edge after the winner / before the start
CaseOpening.Hold = { Common = 3.5, Uncommon = 3.5, Rare = 3.5, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7 } -- x1 result auto-close
-- screenshots / tuning only (nil in the game): spin = strip time, hold = result wait, stopAt = freeze the strips at
-- this share of the spin (0..1) for a screenshot
CaseOpening.Debug = { spin = nil, hold = nil, stopAt = nil }
CaseOpening.WarmMin = 0.35 -- s the window shows still before the spin (its pop-in); more when many cards warm up
CaseOpening.WarmPerCard = 0.012 -- s per strip card (x10 ≈ 2.5 s: start + stop zone drawn; full x10 would need ~8 s)
-- item box on a card (share of the card): the model fills its projected box to `fill` of this viewport (big items)
CaseOpening.Icon = { y = 0.35, w = 1.0, h = 0.64, fill = 0.92 }

local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GLOW = "rbxassetid://243664672" -- soft glow (pack flash texture)
local FLARE = "rbxassetid://8037777212" -- 4-point flare (Euphoric pack)
local STAR = "rbxassetid://75774547395433" -- cartoon star (ItemBox pack)
local RANK = Style.RarityRank

-- bright rarity backgrounds (top → bottom), never dark (docs/style-guide.md)
CaseOpening.Bg = {
	Common = { rgb(215, 224, 238), rgb(140, 156, 186) },
	Uncommon = { rgb(170, 245, 150), rgb(60, 185, 70) },
	Rare = { rgb(130, 200, 255), rgb(40, 105, 245) },
	Epic = { rgb(225, 155, 255), rgb(145, 60, 240) },
	Legendary = { rgb(255, 230, 100), rgb(255, 140, 30) },
	Mythic = { rgb(255, 150, 168), rgb(255, 59, 92) }, -- v6: #FF3B5C
	Secret = { rgb(92, 64, 140), rgb(18, 10, 30) }, -- v7: violet → black, the rim / letters carry the rainbow
}

---------------------------------------------------------------------------------------------------------------------
-- data
local function cfg()
	return Bridge.Cfg.Cosmetics
end

local function boardOf(id)
	return id and not cfg().ById[id] and Bridge.Cfg.Boards.ById[id] or nil
end

local function rarityOf(it): string
	if it and it.rarity and RANK[it.rarity] then
		return it.rarity
	end
	local c = it and (cfg().ById[it.id] or Bridge.Cfg.Boards.ById[it.id])
	return c and c.Rarity or "Common"
end
local function bgOf(r: string)
	return CaseOpening.Bg[r] or CaseOpening.Bg.Common
end

local function itemName(it): string
	local c = cfg().ById[it.id] or Bridge.Cfg.Boards.ById[it.id]
	return c and c.Name or Style.Spaced(it.id)
end

local function caseInfo(caseId: string)
	local cases = Bridge.Cfg.Cases
	return (cases and cases.ById[caseId]) or cfg().CaseById[caseId]
end

-- the case's pool { {kind,id,rarity,chance} } (chance %: rarity weight split evenly over the pool items of that rarity,
-- only rarities present in the pool count); falls back to the result's own items
local function pool(result)
	local info = caseInfo(result.caseId)
	local p = {}
	if info and info.Items then -- v7: CaseConfig — chances exactly as shown in CONTENTS and rolled by the server
		for _, it in info.Items do
			table.insert(p, { kind = it.Kind, id = it.Id, rarity = it.Rarity, chance = it.Chance })
		end
	elseif info then
		local items = cfg().Pool(info.Id)
		local count, total = {}, 0
		for _, it in items do
			count[it.Rarity] = (count[it.Rarity] or 0) + 1
		end
		for r, n in count do
			if n > 0 then
				total += info.Odds[r] or 0
			end
		end
		for _, it in items do
			local w = info.Odds[it.Rarity] or 0
			table.insert(p, { kind = "Item", id = it.Id, rarity = it.Rarity, chance = if total > 0 then w / total * 100 / count[it.Rarity] else 0 })
		end
	end
	if #p == 0 then
		for _, it in result.items do
			table.insert(p, { kind = "Item", id = it.id, rarity = rarityOf(it), chance = 100 / #result.items })
		end
	end
	return p, info and { name = info.Name, pityMin = info.PityMin or "Epic", guarantee = info.Guarantee } or nil
end

local function chanceOf(p, it): number?
	for _, e in p do
		if e.id == it.id then
			return e.chance
		end
	end
	return nil
end

local function pct(c: number): string
	if c >= 10 then
		return ("%d%%"):format(math.floor(c + 0.5))
	end
	return c >= 1 and ("%.1f%%"):format(c) or ("%.2f%%"):format(c)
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

local function label(parent, text, size: UDim2, pos: UDim2, color: Color3?, stroke: number?, z: number?, strokeColor: Color3?)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = size,
		Position = pos,
		Text = text,
		TextScaled = true,
		FontFace = Style.Font,
		TextColor3 = color or UiTheme.Text.Color,
		ZIndex = z or 20,
	}, parent)
	new("UIStroke", { Color = strokeColor or Style.Ink, Thickness = stroke or 3, LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

local function scaleOf(o: GuiObject): UIScale
	return o:FindFirstChildOfClass("UIScale") or new("UIScale", { Scale = 1 }, o)
end

local function pop(o: GuiObject, t: number?, from: number?)
	local s = scaleOf(o)
	s.Scale = from or 0.4
	tween(s, t or 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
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

-- sfx-rewards 19.11: roulette sounds come from SfxConfig through Audio/Sfx (the old Assets.Sfx.CaseOpening folder does
-- not exist in the place). Open stays silent; Tick `speed` = pitch (follows the strip speed), Win* by rarity.
local SfxMod: any = nil
do
	local client = script:FindFirstAncestor("Client")
	local au = client and client:FindFirstChild("Audio")
	local sf = au and au:FindFirstChild("Sfx")
	if sf and sf:IsA("ModuleScript") then
		local ok, m = pcall(require, sf)
		SfxMod = if ok then m else nil
	end
end
local CASE_KEY = { Tick = "CaseTick", Stop = "CaseStop", Card = "CaseCard" }
local WIN_KEY = { Common = "CaseWinCommon", Uncommon = "CaseWinCommon", Rare = "CaseWinRare", Epic = "CaseWinEpic", Legendary = "CaseWinLegendary", Mythic = "CaseWinMythic", Secret = "CaseWinMythic" }

local function sfx(name: string, _parent: Instance?, speed: number?, rarity: string?)
	local key = if name == "Win" or name == "WinMythic" or name == "BestCard" then WIN_KEY[rarity or (name == "WinMythic" and "Mythic" or "Common")] else CASE_KEY[name]
	if key and SfxMod and SfxMod.Play then
		local isWin = WIN_KEY[rarity or ""] == key
		task.delay(if isWin then 0.2 else 0, function() -- the win stinger enters after the stop «ding», not on top of it
			pcall(SfxMod.Play, key, { pitch = speed })
			if key == "CaseWinMythic" then
				pcall(SfxMod.Play, "MusicHit", { volume = 0.6 })
			end
		end)
	end
end

-- UI burst of flares + cartoon stars from `pos` (scale coords of `parent`)
local function sparkles(parent, pos: Vector2, color: Color3, n: number, z: number, reach: number?)
	for i = 1, n do
		local ang = (i / n + math.random() * 0.06) * math.pi * 2
		local d = (reach or 0.3) * (0.5 + math.random() * 0.7)
		local star = i % 3 == 0
		local s = star and (0.03 + math.random() * 0.03) or (0.045 + math.random() * 0.06)
		local g = new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = star and STAR or FLARE,
			ImageColor3 = star and color:Lerp(WHITE, 0.2 + math.random() * 0.4) or WHITE,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(pos.X, pos.Y),
			Size = UDim2.fromScale(s, s),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Rotation = math.random(-30, 30),
			ZIndex = z,
		}, parent)
		local t = 0.6 + math.random() * 0.5
		tween(g, t, { Position = UDim2.fromScale(pos.X + math.cos(ang) * d * 0.62, pos.Y + math.sin(ang) * d), Rotation = g.Rotation + (star and 200 or 0) }, Enum.EasingStyle.Quart)
		tween(g, t, { ImageTransparency = 1, Size = UDim2.fromScale(s * 0.25, s * 0.25) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(t + 0.05, function()
			g:Destroy()
		end)
	end
end

local function flash(parent, color: Color3, z: number, strength: number?)
	local f = new("Frame", {
		Name = "Flash",
		BackgroundColor3 = color:Lerp(WHITE, 0.45),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1 - (strength or 0.6),
		ZIndex = z,
	}, parent)
	tween(f, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	task.delay(0.55, function()
		f:Destroy()
	end)
end

-- one stripped model per item (Cosmetics), cards clone it
local templates = {}
local function template(id: string)
	local t = templates[id]
	if t == nil and Cosmetics.icon(id) then -- fx-icons: flat icon, no 3D model needed
		templates[id] = false
		return false
	end
	if t == nil then
		local it = cfg().ById[id]
		local ok, m = pcall(function()
			if not it and boardOf(id) then -- v7: Secret Case boards
				return Cosmetics.board(id, {})
			end
			return it and Cosmetics.model(it, nil)
		end)
		t = (ok and m) or false
		templates[id] = t
	end
	return t
end

-- camera so the model's PROJECTED visible parts fill `fill` of the viewport (aspect = width / height): big items on the
-- cards (ItemModels.frame fits the bounding sphere of the whole model incl. invisible hitboxes → the item looks small).
-- `dir` = camera direction from the model. Cached per `key` (clones of one template sit at the same place).
local KART_DIR = Vector3.new(0.75, 0.42, -0.78).Unit
local fitCache = {}
local function fitModel(vf: ViewportFrame, model: Instance, fill: number, aspect: number, dir: Vector3?, key: string?)
	local ck = key and (key .. "|" .. aspect .. "|" .. fill)
	local hit = ck and fitCache[ck]
	if not hit then
		local parts = {}
		if model:IsA("BasePart") then
			table.insert(parts, model)
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				table.insert(parts, d)
			end
		end
		if #parts == 0 then
			return
		end
		local look = CFrame.lookAt(dir or KART_DIR, Vector3.zero) -- orientation only
		local right, up, back = look.RightVector, look.UpVector, -look.LookVector
		local pts = {}
		local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
		for _, part in parts do
			local h = part.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local q = part.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
						local x, y = q:Dot(right), q:Dot(up)
						table.insert(pts, q)
						minX, maxX, minY, maxY = math.min(minX, x), math.max(maxX, x), math.min(minY, y), math.max(maxY, y)
					end
				end
			end
		end
		-- the projected box's centre: pick the point on the view axis through it (depth = mean of the points)
		local depth = 0
		for _, q in pts do
			depth += q:Dot(back)
		end
		depth /= #pts
		local c = right * (minX + maxX) / 2 + up * (minY + maxY) / 2 + back * depth
		local tanV = math.tan(math.rad(15)) * fill
		local tanH = tanV * aspect
		local d = 0
		for _, q in pts do
			local r = q - c
			d = math.max(d, r:Dot(back) + math.abs(r:Dot(right)) / tanH, r:Dot(back) + math.abs(r:Dot(up)) / tanV)
		end
		hit = { cf = CFrame.lookAt(c + back * d, c), c = c }
		if ck then
			fitCache[ck] = hit
		end
	end
	local cam = vf.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = hit.cf
	cam.Parent = vf
	vf.CurrentCamera = cam
	vf:SetAttribute("Center", hit.c)
end

-- 3D item into a card viewport; false → name only
local ITEM_DIR = Vector3.new(0.75, 0.55, -0.9).Unit
local function modelInto(vf: ViewportFrame, it, aspect: number, _lod: number?): boolean
	local t = template(it.id)
	if not t then
		return false
	end
	local m = t:Clone()
	m.Name = "Icon"
	m.Parent = vf
	fitModel(vf, m, CaseOpening.Icon.fill, aspect, ITEM_DIR, "I" .. it.id)
	return true
end

-- rarity plate along the card bottom (RarityPlate look, flat: rarity colour 20 % darker; Mythic: #FF3B5C), white
-- rarity name with the rarity's dark edge; the lower half carries the card's corner
local function rarityPlate(c: Frame, r: string, h: number, z: number)
	local plate = new("Frame", { Name = "RarityPlate", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, h), ZIndex = z }, c)
	local col = bgOf(r)[2]:Lerp(BLACK, 0.2)
	local top = new("Frame", { Name = "Top", BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.5), ZIndex = z }, plate)
	local bot = new("Frame", { Name = "Bottom", BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z }, plate)
	new("UICorner", { CornerRadius = UDim.new(0.32, 0) }, bot) -- = the card's 0.08 of its width
	local l = label(plate, string.upper(Style.RarityName(r)), UDim2.fromScale(0.92, 0.8), UDim2.fromScale(0.5, 0.5), WHITE, 2, z + 1, Style.RarityEdge(r))
	if r == "Secret" then -- v7: black plate, rainbow letters
		top.BackgroundColor3, bot.BackgroundColor3 = rgb(10, 6, 18), rgb(10, 6, 18)
		new("UIGradient", { Color = Style.SecretText }, l)
	end
	return plate
end

-- an item card (w = 0.8 h). opts = { chance = number?, lod = number? }: rarity fill + white rim, big 3D item, name,
-- rarity plate, chance small in the top-right corner
local function card(parent, it, z: number, opts)
	opts = opts or {}
	local r = rarityOf(it)
	local bg = bgOf(r)
	local c = new("Frame", { Name = "Card", BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z }, parent)
	c:SetAttribute("Item", it.id) -- tests: which item this card shows
	new("UICorner", { CornerRadius = UDim.new(0.08, 0) }, c)
	UiTheme.ApplyGradient(c, { bg[1], bg[2] }, 90)
	local stroke = new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
	if r == "Mythic" then
		new("UIGradient", { Color = Style.MythicSweep }, stroke)
	elseif r == "Secret" then
		stroke.Thickness = 4
		new("UIGradient", { Color = Style.SecretSweep, Rotation = 35 }, stroke)
	end
	dots(c, 26, UiTheme.Alpha.DotsCard, z + 1)
	new("ImageLabel", { -- soft light behind the item
		BackgroundTransparency = 1,
		Image = GLOW,
		ImageTransparency = 0.45,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromScale(1.1, 0.8),
		ZIndex = z + 1,
	}, c)
	local ic = CaseOpening.Icon
	local img = Cosmetics.icon(it.id) -- fx-icons 12.11: flat icon (CosmeticConfig Icon) instead of the 3D look
	if img then
		new("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Image = img,
			ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, ic.y),
			Size = UDim2.fromScale(ic.w * ic.fill, ic.h * ic.fill),
			ZIndex = z + 3,
		}, c)
	end
	local vf = (not img) and new("ViewportFrame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, ic.y),
		Size = UDim2.fromScale(ic.w, ic.h),
		Ambient = rgb(175, 175, 190),
		LightColor = WHITE,
		LightDirection = Vector3.new(-1, -1.4, -0.6),
		ZIndex = z + 3,
	}, c)
	if vf and not modelInto(vf, it, 0.8 * ic.w / ic.h, opts.lod) then
		if vf.Parent then
			vf:Destroy()
		end
		label(c, string.upper(itemName(it)), UDim2.fromScale(0.86, 0.13), UDim2.fromScale(0.5, ic.y), WHITE, 2, z + 3, bg[2]:Lerp(BLACK, 0.5))
	end
	label(c, itemName(it), UDim2.fromScale(0.92, 0.12), UDim2.fromScale(0.5, 0.725), WHITE, 2, z + 4)
	rarityPlate(c, r, 0.2, z + 4)
	if opts.chance then
		label(c, pct(opts.chance), UDim2.fromScale(0.36, 0.085), UDim2.fromScale(0.79, 0.07), WHITE, 2, z + 4)
	end
	return c
end

-- "MYTHIC!": every letter its own rainbow colour, the colours run along the word (RichText)
local RAINBOW = { rgb(255, 59, 92), rgb(255, 120, 140), rgb(255, 236, 240), rgb(255, 120, 140), rgb(255, 59, 92), rgb(220, 30, 70) } -- v6: red/white glint (was rainbow)
local SECRET_RAINBOW = { rgb(255, 90, 110), rgb(255, 210, 80), rgb(120, 255, 160), rgb(90, 190, 255), rgb(210, 120, 255), rgb(255, 255, 255) } -- v7
local function rainbowLetters(S, l: TextLabel, secret: boolean?)
	local word = l.Text
	local RAINBOW = if secret then SECRET_RAINBOW else RAINBOW
	l.RichText = true
	local stroke = l:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if secret then rgb(8, 4, 14) else rgb(90, 10, 30)
	end
	local t = 0
	local function paint()
		local out = {}
		for i = 1, #word do
			local u = (i - 1) / #RAINBOW + t
			local k = (u % 1) * #RAINBOW
			local a = math.floor(k)
			local col = RAINBOW[a + 1]:Lerp(RAINBOW[(a + 1) % #RAINBOW + 1], k - a)
			table.insert(out, ('<font color="#%s">%s</font>'):format(col:ToHex(), word:sub(i, i)))
		end
		l.Text = table.concat(out)
	end
	paint()
	table.insert(S.conns, RunService.Heartbeat:Connect(function(dt)
		t = (t + dt * 0.35) % 1
		paint()
	end))
end

---------------------------------------------------------------------------------------------------------------------
-- session: gui root, tap, waits, cleanup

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
	local btn = new("TextButton", { Name = "Tap", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 1, AutoButtonColor = false })
	-- fix-1119 (Daniil: «после приза третий звук — хлопки»): the full-screen tap catcher is not a button for the ear —
	-- without this every tap (skip / continue) added the UI click (Audio/Sfx hooks every GuiButton) on top of the prize
	btn:SetAttribute("NoClickSfx", true)
	btn.Parent = root
	btn.Activated:Connect(function()
		S.tap = true
	end)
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
	function S.hold(maxT: number)
		maxT = CaseOpening.Debug.hold or maxT
		S.tap = false
		S.wait(0.4)
		S.tap = false
		local t0 = os.clock()
		while not S.dead and not S.tap and os.clock() - t0 < maxT do
			task.wait()
		end
		S.tap = false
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
-- one strip

local function easeSpin(u: number): number
	return 1 - (1 - u) ^ 4
end

-- lane = { frame, items, win (index), offset, target, ... }; built inside `holder`
local function makeLane(S, holder, items, win: number, p, z: number)
	local lane = { items = items, win = win, cards = {}, offset = 0, done = false }
	local f = new("Frame", {
		Name = "Lane",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
		ZIndex = z,
	}, holder)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, f)
	local strip = new("Frame", { Name = "Strip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1 }, f)
	-- fade at both ends (window colour → transparent)
	for i, side in { 0, 1 } do
		local e = new("Frame", {
			Name = "Fade" .. i,
			BackgroundColor3 = UiTheme.Section.Blue.Card[2],
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(side, 0),
			Position = UDim2.fromScale(side, 0),
			Size = UDim2.fromScale(0.16, 1),
			ZIndex = z + 30,
		}, f)
		new("UIGradient", { Transparency = NumberSequence.new(side == 0 and 0 or 1, side == 0 and 1 or 0) }, e)
	end
	-- pointer: a thin (2 px) yellow line, a block diamond on top and bottom (half clipped by the strip); hidden on stop
	local ptr = new("Frame", { Name = "Pointer", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 4, 1, 0), ZIndex = z + 40 }, holder)
	local line = new("Frame", { Name = "Line", BackgroundColor3 = rgb(255, 230, 80), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 2, 1, 0), ZIndex = z + 40 }, ptr)
	new("UIStroke", { Color = Style.Ink, Thickness = 1, Transparency = 0.35 }, line)
	local tips = {}
	for i, y in { 0, 1 } do
		local d = new("Frame", {
			BackgroundColor3 = rgb(255, 230, 80),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromScale(0.16, 0.16),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Rotation = 45,
			ZIndex = z + 41,
		}, f)
		new("UIStroke", { Color = Style.Ink, Thickness = 3 }, d)
		tips[i] = d
	end
	lane.frame, lane.strip, lane.ptr, lane.tips, lane.line = f, strip, ptr, tips, line
	-- the pointer fades out when the strip stops (the winner stays alone)
	function lane.hidePointer()
		tween(line, 0.25, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		tween(line:FindFirstChildOfClass("UIStroke"), 0.25, { Transparency = 1 }, Enum.EasingStyle.Quad)
		for _, d in tips do
			tween(d, 0.25, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			tween(d:FindFirstChildOfClass("UIStroke"), 0.25, { Transparency = 1 }, Enum.EasingStyle.Quad)
		end
	end
	function lane.metrics(k: number)
		local a = f.AbsoluteSize / k -- unscaled px (the window may still be popping in through its UIScale)
		local ch = math.max(10, a.Y * 0.84)
		local cw = ch * 0.8
		lane.ch, lane.cw, lane.gap, lane.pitch, lane.w = ch, cw, ch * 0.04, cw + ch * 0.04, a.X
	end
	-- card i centre x (px, lane space) for an offset
	function lane.cx(i: number): number
		return (i - 0.5) * lane.pitch - lane.offset
	end
	-- cards are pooled per item: a card that leaves the strip is parked outside it (clipped, not Visible=false — the
	-- viewport keeps its drawn model) and reused by the next card of the same item
	lane.pool = {}
	local function park(c)
		c.Position = UDim2.new(0, -4 * lane.cw, 0.5, 0)
	end
	function lane.render()
		local first = math.max(1, math.floor((lane.offset - lane.pitch) / lane.pitch))
		local last = math.min(#items, math.ceil((lane.offset + lane.w + lane.pitch) / lane.pitch))
		for i, c in lane.cards do
			if i < first or i > last then
				park(c)
				local k = items[i].id
				lane.pool[k] = lane.pool[k] or {}
				table.insert(lane.pool[k], c)
				lane.cards[i] = nil
			end
		end
		for i = first, last do
			local c = lane.cards[i]
			if not c then
				local pk = lane.pool[items[i].id]
				c = pk and table.remove(pk)
				if not c then
					c = card(strip, items[i], z + 2, { chance = chanceOf(p, items[i]), lod = lane.lod })
					c.AnchorPoint = Vector2.new(0.5, 0.5)
					c.Size = UDim2.fromOffset(lane.cw, lane.ch)
				end
				c.ZIndex = z + 2
				lane.cards[i] = c
			end
			c.Position = UDim2.new(0, lane.cx(i), 0.5, 0)
		end
	end
	-- preload: build every card the spin will need now; the spare ones wait right behind the visible cards (lower
	-- ZIndex, opaque cards in front), so Roblox draws their viewports before they come into view. Roblox draws only
	-- ~25 new viewports per second (Studio 07.11), so the cards are built in the order they are needed: phase 1 the
	-- start (all lanes), phase 2 the stop zone around the winner (the slow part everybody watches), phase 3 the fast
	-- middle; the first-built get drawn first.
	function lane.prewarm(phase: number, from: number, to: number)
		if phase == 1 then
			lane.offset = from
			lane.render()
		elseif phase == 2 then
			lane.offset = to
			lane.render()
		elseif phase == 3 then
			local steps = math.max(1, math.ceil(math.abs(to - from) / lane.pitch))
			for s = 0, steps do
				lane.offset = from + (to - from) * s / steps
				lane.render()
			end
		else -- back to the start, spares behind the visible cards
			lane.offset = from
			lane.render()
			local slots = {}
			for i in lane.cards do
				local x = lane.cx(i)
				if x >= lane.cw / 2 and x <= lane.w - lane.cw / 2 then -- fully inside the strip
					table.insert(slots, i)
				end
			end
			table.sort(slots)
			local k, count = 0, 0
			for _, list in lane.pool do
				for _, c in list do
					k += 1
					c.ZIndex = z + 1
					c.Position = UDim2.new(0, lane.cx(slots[(k - 1) % #slots + 1]), 0.5, 0)
				end
			end
			for _ in lane.cards do
				count += 1
			end
			return count + k
		end
		return 0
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
-- the roulette

local function run(S, result)
	local items = result.items
	local n = #items
	local root = S.root
	local p, info = pool(result)
	local rng = Random.new()
	local best = items[1]
	for _, it in items do
		if (RANK[rarityOf(it)] or 1) > (RANK[rarityOf(best)] or 1) then
			best = it
		end
	end
	local bestR = rarityOf(best)
	local lod = nil
	for i, e in p do -- item models before anything shows (a few per frame)
		if not S.dead then
			template(e.id)
			if i % 4 == 0 then
				task.wait()
			end
		end
	end
	if S.dead then
		return
	end

	-- light dim + window
	local dim = new("Frame", { Name = "Dim", BackgroundColor3 = UiTheme.Color.InkDeep, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, root)
	tween(dim, 0.25, { BackgroundTransparency = 0.5 }, Enum.EasingStyle.Quad)
	local cols = n > 5 and 2 or 1
	local rows = math.ceil(n / cols)
	local winH = n == 1 and 0.36 or (rows <= 3 and 0.62 or 0.8)
	local win = new("Frame", {
		Name = "Window",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, n == 1 and 0.47 or 0.5),
		Size = UDim2.fromScale(0.94, winH),
		ZIndex = 5,
	}, root)
	new("UISizeConstraint", { MaxSize = Vector2.new(1180, math.huge) }, win)
	new("UICorner", { CornerRadius = UDim.new(0, 18) }, win)
	UiTheme.ApplyGradient(win, UiTheme.Section.Blue.Card, 90)
	new("UIStroke", { Color = WHITE, Thickness = 4, Transparency = 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, win)
	dots(win, UiTheme.DotsRef * 0.3, UiTheme.Alpha.DotsCard, 5)
	pop(win, 0.35, 0.7)
	local popT0 = os.clock()
	sfx("Open", root)
	-- header pill: case name (+ xN)
	local caseName = string.upper(info and info.name or Style.Spaced(result.caseId or "Case")) .. (n > 1 and ("  x%d"):format(n) or "")
	local pill = new("Frame", {
		Name = "Header",
		BackgroundColor3 = WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0.42, 0, 0, 54),
		ZIndex = 8,
	}, win)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pill)
	UiTheme.ApplyGradient(pill, UiTheme.Section.Orange.Pill, 0)
	new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
	label(pill, caseName, UDim2.fromScale(0.9, 0.72), UDim2.fromScale(0.5, 0.5), WHITE, 3, 9)
	if n >= 10 then -- pity: any 10 opens in a row hold a PityMin+ (CaseConfig PityEvery / PityMin)
		local g = label(win, if info and info.guarantee then "SECRET GUARANTEED" else string.upper(info and info.pityMin or "Epic") .. "+ GUARANTEED", UDim2.new(0.3, 0, 0, 26), UDim2.new(0.5, 0, 0, 44), rgb(235, 200, 255), 2, 9, rgb(60, 20, 100))
		g.Name = "Pity"
	end

	-- lanes
	local area = new("Frame", { Name = "Lanes", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, n == 1 and 0.565 or 0.54), Size = UDim2.fromScale(0.96, n == 1 and 0.74 or 0.79), ZIndex = 6 }, win)
	local lanes = {}
	local N = CaseOpening.Cards
	for li, it in items do
		local col = (li - 1) // rows
		local row = (li - 1) % rows
		local holder = new("Frame", {
			Name = "LaneHolder" .. li,
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(col / cols + (cols > 1 and 0.01 or 0), row / rows + 0.02 / rows),
			Size = UDim2.fromScale(1 / cols - (cols > 1 and 0.02 or 0), 1 / rows - 0.04 / rows),
			ZIndex = 6,
		}, area)
		local list = {}
		local winIdx = N - 5 + rng:NextInteger(0, 2)
		for i = 1, N do
			if i == winIdx then
				list[i] = it
			else
				local e = roll(p, rng)
				list[i] = { kind = e.kind or "Item", id = e.id, rarity = e.rarity }
			end
		end
		local lane = makeLane(S, holder, list, winIdx, p, 7)
		lane.lod = lod
		lane.T = n == 1 and (CaseOpening.Debug.spin or CaseOpening.Spin.x1)
			or (CaseOpening.Debug.spin or (CaseOpening.Spin.first + (CaseOpening.Spin.last - CaseOpening.Spin.first) * (li - 1) / math.max(1, n - 1)))
		table.insert(lanes, lane)
	end
	task.wait() -- sizes are known after one frame
	local warmT0 = os.clock()
	local warmCards = 0
	for _, lane in lanes do
		lane.metrics(math.max(0.05, scaleOf(win).Scale))
		-- fix-1119 (Daniil: «видно, что лента кончается»): the strip looks endless — after the winner and before the
		-- start card at least half the lane width of cards (+ StripSpare for the jitter / overshoot), measured on this
		-- screen (phone, 16:9, 21:9 — the lane width in cards differs)
		local need = math.ceil(lane.w / 2 / lane.pitch) + CaseOpening.StripSpare
		for _ = 1, need - (#lane.items - lane.win) do
			local e = roll(p, rng)
			table.insert(lane.items, { kind = e.kind or "Item", id = e.id, rarity = e.rarity })
		end
		local lead = math.max(0, need - 2) -- 2 cards were before the start card
		for _ = 1, lead do
			local e = roll(p, rng)
			table.insert(lane.items, 1, { kind = e.kind or "Item", id = e.id, rarity = e.rarity })
		end
		lane.win += lead
		lane.offset = lane.pitch * (2 + lead) - lane.w / 2 -- card 3 + lead under the pointer
		lane.start = lane.offset
		local jitter = (rng:NextNumber() - 0.5) * lane.cw * 0.6
		lane.target = (lane.win - 0.5) * lane.pitch - lane.w / 2 + jitter
		lane.over = lane.cw * (0.14 + rng:NextNumber() * 0.08)
		lane.last = math.floor((lane.offset + lane.w / 2) / lane.pitch)
		lane.wig = 0
	end
	for phase = 1, 4 do -- preload in the order the cards are needed (see lane.prewarm)
		for _, lane in lanes do
			warmCards += lane.prewarm(phase, lane.start, lane.target)
			if phase == 3 then
				task.wait()
			end
		end
		task.wait()
		if S.dead then
			return
		end
	end

	-- x3 / x10: the summary grid cards are built now too (full detail), behind the window (root ZIndex 4 < window 5),
	-- worst → best, the best one last and bigger; revealed one by one after the spin
	local gridCards = {}
	local sorted
	if n > 1 then
		S.wait(0.37 - (os.clock() - popT0)) -- the window at full size first: the cards hide exactly behind it
		if S.dead then
			return
		end
		sorted = table.clone(items)
		table.sort(sorted, function(a, b)
			return (RANK[rarityOf(a)] or 1) < (RANK[rarityOf(b)] or 1)
		end)
		local k = math.max(0.05, scaleOf(win).Scale)
		local winAbs = win.AbsoluteSize / k
		local origin = win.AbsolutePosition + win.AbsoluteSize / 2 - winAbs / 2 - root.AbsolutePosition
		local gcols = n <= 3 and n or 5
		local grows = math.ceil(n / gcols)
		local gh = n <= 3 and 0.62 or 0.38 -- card height, share of the window (x10 fits inside it)
		local chPx = winAbs.Y * gh
		local cwPx = chPx * 0.8
		local pitchX = n <= 3 and 1.12 or 1.08
		for i, it in sorted do
			local row = (i - 1) // gcols
			local inRow = math.min(gcols, n - row * gcols)
			local col = (i - 1) % gcols
			local x = winAbs.X / 2 + (col - (inRow - 1) / 2) * cwPx * pitchX
			local y = winAbs.Y * (n <= 3 and 0.55 or 0.53) + (row - (grows - 1) / 2) * chPx * 1.08
			local c = card(root, it, 4, {})
			c.Name = "GridCard" .. i
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			c.Size = UDim2.fromOffset(cwPx, chPx)
			c.Position = UDim2.fromOffset(origin.X + x, origin.Y + y)
			if it.isNew then
				local tl = label(c, "NEW!", UDim2.fromScale(0.55, 0.14), UDim2.fromScale(0.8, 0.04), rgb(170, 255, 120), 3, 10, UiTheme.Button.Buy.Edge)
				tl.Rotation = 12
			elseif it.refund and it.refund > 0 then
				local tl = label(c, ("+%d"):format(it.refund), UDim2.fromScale(0.5, 0.12), UDim2.fromScale(0.8, 0.05), rgb(255, 232, 120), 3, 10, rgb(110, 45, 15))
				tl.Rotation = 8
			end
			gridCards[i] = c -- (not counted in the warm-up: they show after the spin, ≥ 3.6 s later)
		end
	end
	-- the window stays still while the new viewports get drawn (x1 ≈ its pop-in, x10 ≈ 2 s), then the spin
	S.wait(math.max(CaseOpening.WarmMin, warmCards * CaseOpening.WarmPerCard) - (os.clock() - warmT0))
	if S.dead then
		return
	end
	for _, lane in lanes do
		lane.parkPool()
	end

	-- SKIP (x3 / x10; tap anywhere works for every count)
	local skipBtn
	if n > 1 then
		skipBtn = new("TextButton", {
			Name = "Skip",
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = WHITE,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 1, 0),
			Size = UDim2.new(0.16, 0, 0, 50),
			ZIndex = 12,
		}, win)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, skipBtn)
		UiTheme.ApplyGradient(skipBtn, UiTheme.Section.Orange.Card, 90)
		new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, skipBtn)
		label(skipBtn, "SKIP", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.5, 0.5), WHITE, 3, 13)
		skipBtn.Activated:Connect(function()
			S.tap = true
		end)
	end

	-- spin all lanes
	S.tap = false
	local t0 = os.clock()
	local skipping = false
	local lastTick = 0
	local stopped = 0
	local freeze = CaseOpening.Debug.stopAt
	local function land(lane)
		lane.done = true
		stopped += 1
		sfx("Stop", root)
		lane.hidePointer()
		local c = lane.cards[lane.win]
		if c then
			lane.winCard = c
		end
	end
	local spinConn = RunService.Heartbeat:Connect(function(dt)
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
				local over = lane.target + lane.over
				if lane.skipFrom then
					local u = math.clamp((now - lane.skipT0) / 0.3, 0, 1)
					lane.offset = lane.skipFrom + (lane.target - lane.skipFrom) * easeSpin(u)
					if u >= 1 then
						land(lane)
					end
				elseif freeze and t >= lane.T * freeze then
					-- screenshot freeze: hold here
				elseif t < lane.T then
					lane.offset = lane.start + (over - lane.start) * easeSpin(t / lane.T)
				else
					-- small overshoot settles back
					local u = math.clamp((t - lane.T) / 0.35, 0, 1)
					lane.offset = over - lane.over * (1 - (1 - u) ^ 2)
					if u >= 1 then
						land(lane)
					end
				end
				-- tick when a card edge passes the pointer
				local idx = math.floor((lane.offset + lane.w / 2) / lane.pitch)
				if idx ~= lane.last then
					lane.last = idx
					lane.wig = 1
					if li == 1 and now - lastTick > 0.035 and not lane.skipFrom then
						-- pitch follows the real strip speed (cards / s): slows down together with the strip
						local v = math.abs(lane.offset - (lane.prevOff or lane.offset)) / math.max(dt, 1 / 240) / lane.pitch
						lastTick = now
						sfx("Tick", root, 0.8 + 0.5 * math.clamp(v / 30, 0, 1))
					end
				end
				lane.prevOff = lane.offset
				lane.render()
			end
			-- pointer tips flick on every tick
			lane.wig = math.max(0, lane.wig - dt * 8)
			lane.tips[1].Rotation = 45 + 18 * lane.wig
			lane.tips[2].Rotation = 45 - 18 * lane.wig
		end
	end)
	table.insert(S.conns, spinConn)

	-- each lane: celebrate its winner when it lands
	local celebrated = {}
	local function celebrate()
		for li, lane in lanes do
			if lane.done and not celebrated[li] then
				celebrated[li] = true
				local c = lane.winCard or lane.cards[lane.win]
				local r = rarityOf(lane.items[lane.win])
				if c then
					c.ZIndex = 30
					for _, d in c:GetDescendants() do
						if d:IsA("GuiObject") then
							d.ZIndex += 25
						end
					end
					local s = scaleOf(c)
					tween(s, 0.35, { Scale = n == 1 and 1.12 or 1.06 }, Enum.EasingStyle.Back)
					local g = new("ImageLabel", {
						Name = "WinGlow",
						BackgroundTransparency = 1,
						Image = GLOW,
						ImageColor3 = bgOf(r)[1],
						ImageTransparency = 1,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = c.Position,
						Size = UDim2.fromOffset(lane.cw * 2.2, lane.ch * 1.6),
						ZIndex = 8,
					}, lane.strip)
					tween(g, 0.3, { ImageTransparency = 0.05 })
					-- the other cards fade back
					for i, oc in lane.cards do
						if i ~= lane.win then
							local veil = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = oc.ZIndex + 20 }, oc)
							new("UICorner", { CornerRadius = UDim.new(0.08, 0) }, veil)
							tween(veil, 0.3, { BackgroundTransparency = 0.62 }) -- lighter than before: the others stay readable
						end
					end
					local ap = c.AbsolutePosition + c.AbsoluteSize / 2 - root.AbsolutePosition
					local rs = root.AbsoluteSize
					sparkles(root, Vector2.new(ap.X / rs.X, ap.Y / rs.Y), if r == "Secret" then rgb(220, 170, 255) else bgOf(r)[2], n == 1 and (if r == "Secret" then 40 elseif r == "Mythic" then 28 else 16) or (r == "Secret" and 14 or 6), 60, n == 1 and 0.4 or 0.15)
				end
				if r == "Secret" then -- v7: rainbow flash chain (any count)
					for k, col in { rgb(255, 80, 110), rgb(255, 210, 80), rgb(110, 255, 160), rgb(90, 180, 255), rgb(200, 110, 255) } do
						task.delay((k - 1) * 0.12, function()
							if not S.dead then
								flash(root, col, 55, 0.7)
							end
						end)
					end
					sfx("WinMythic", root, nil, "Secret")
				elseif n == 1 then
					flash(root, bgOf(r)[2], 55, r == "Mythic" and 0.85 or 0.55)
					sfx("Win", root, nil, r)
					if r == "Mythic" then
						task.delay(0.25, function()
							if not S.dead then
								flash(root, rgb(150, 90, 255), 55, 0.6)
							end
						end)
					end
				end
			end
		end
	end
	while not S.dead and stopped < #lanes do
		celebrate()
		task.wait()
	end
	celebrate()
	spinConn:Disconnect()
	if S.dead then
		return
	end
	if skipBtn then
		skipBtn.Visible = false
	end

	if n == 1 then
		-- result: big rarity title above the window, name + tag below
		local it = items[1]
		local r = rarityOf(it)
		local bg = bgOf(r)
		local t = label(root, string.upper(Style.RarityName(r)) .. "!", UDim2.fromScale(0.9, 0.15), UDim2.fromScale(0.5, 0.14), WHITE, 6, 60, bg[2]:Lerp(BLACK, 0.45))
		t.Rotation = -3
		if r == "Mythic" or r == "Secret" then
			rainbowLetters(S, t, r == "Secret")
		else
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, bg[1]:Lerp(WHITE, 0.15)) }, t)
		end
		pop(t, 0.5, 1.8)
		local name = label(root, itemName(it), UDim2.fromScale(0.9, 0.09), UDim2.fromScale(0.5, 0.735), WHITE, 5, 60)
		pop(name, 0.45, 0.3)
		local tag = new("Frame", { Name = "Tag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.835), Size = UDim2.fromScale(0.3, 0.07), BackgroundColor3 = WHITE, ZIndex = 60 }, root)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tag)
		new("UIAspectRatioConstraint", { AspectRatio = it.isNew and 2.8 or 5.4 }, tag)
		if it.isNew then
			UiTheme.ApplyGradient(tag, UiTheme.Button.Buy.Fill, 90)
			new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tag)
			label(tag, "NEW!", UDim2.fromScale(0.82, 0.78), UDim2.fromScale(0.5, 0.5), WHITE, 3, 61, UiTheme.Button.Buy.TextStroke)
		else
			UiTheme.ApplyGradient(tag, UiTheme.Section.Orange.Card, 90)
			new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tag)
			label(tag, ("DUPLICATE  +%d"):format(it.refund or 0), UDim2.fromScale(0.72, 0.72), UDim2.fromScale(0.43, 0.5), WHITE, 3, 61, rgb(110, 45, 15))
			new("ImageLabel", { BackgroundTransparency = 1, Image = UiTheme.Img.Cash, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.89, 0.5), Size = UDim2.fromScale(1.2, 1.2), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 61 }, tag)
		end
		pop(tag, 0.4, 0.2)
		S.wait(0.2)
	else
		-- x3 / x10: summary grid, worst → best, the best one last and bigger
		S.wait(0.5)
		tween(area, 0.2, { Position = UDim2.fromScale(0.5, 0.6) })
		for _, lane in lanes do
			lane.frame.Visible = false
			lane.ptr.Visible = false
		end
		pill.Visible = false -- the result title takes the header's place
		S.tap = false
		local rs = root.AbsoluteSize
		for i, it in sorted do
			if S.dead then
				return
			end
			local isBest = i == n
			local r = rarityOf(it)
			if isBest then
				S.wait(0.2, true)
				flash(root, bgOf(r)[2], 55, r == "Mythic" and 0.8 or 0.5)
				sfx("BestCard", root, nil, r)
			else
				sfx("Card", root, 1 + i * 0.04)
			end
			local c = gridCards[i] -- built and drawn behind the window during the warm-up; now in front of it
			c.ZIndex = isBest and 30 or 12
			local s = scaleOf(c)
			s.Scale = 0.1
			tween(s, isBest and 0.5 or 0.28, { Scale = isBest and 1.16 or 1 }, Enum.EasingStyle.Back)
			c.Rotation = (math.random() - 0.5) * 14
			tween(c, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
			local ap = c.AbsolutePosition + c.AbsoluteSize / 2 - root.AbsolutePosition
			sparkles(root, Vector2.new(ap.X / rs.X, ap.Y / rs.Y), bgOf(r)[2], isBest and 18 or 5, 60, isBest and 0.35 or 0.12)
			S.wait(isBest and 0 or (n > 5 and 0.08 or 0.15), true)
		end
		-- the best rarity on the window's top edge (in place of the header pill)
		local winTop = (win.AbsolutePosition.Y + win.AbsoluteSize.Y / 2 - root.AbsolutePosition.Y) / rs.Y - winH / 2
		local t = label(root, string.upper(Style.RarityName(bestR)) .. "!", UDim2.fromScale(0.6, 0.085), UDim2.fromScale(0.5, winTop + 0.004), WHITE, 5, 60, bgOf(bestR)[2]:Lerp(BLACK, 0.45))
		if bestR == "Mythic" or bestR == "Secret" then
			rainbowLetters(S, t, bestR == "Secret")
		else
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, bgOf(bestR)[1]) }, t)
		end
		pop(t, 0.45, 1.6)
	end

	local h = label(root, "Tap to continue", UDim2.fromScale(0.5, 0.04), UDim2.fromScale(0.5, 0.955), WHITE, 3, 90)
	local th = 0
	table.insert(S.conns, RunService.Heartbeat:Connect(function(dt)
		th += dt
		h.TextTransparency = 0.15 + 0.3 * (0.5 + 0.5 * math.sin(th * 4))
	end))
	S.hold(n == 1 and (CaseOpening.Hold[rarityOf(items[1])] or 3.5) or 8)
	if S.dead then
		return
	end
	local cover = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 900 }, root)
	tween(win, 0.2, { Position = win.Position + UDim2.fromScale(0, 0.03) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(cover, 0.2, { BackgroundTransparency = 0.3 }, Enum.EasingStyle.Quad)
	task.wait(0.2)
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
			if not opts.parent then -- analytics 14.11: рулетка досмотрена (не сторис)
				pcall(function()
					require(script.Parent.Parent:WaitForChild("Analytics")).CaseReveal(result)
				end)
			end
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
