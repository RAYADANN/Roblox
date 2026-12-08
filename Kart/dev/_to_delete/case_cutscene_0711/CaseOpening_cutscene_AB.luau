--!nonstrict
-- CaseOpening (client, vfx 07.11 v2 — after «кат-сцены — мусор»): the case-opening cut-scene, bar = top games 2026
-- (Brawl Stars Starr Drop / new-skin reveal, RIVALS / Sniper Arena sky reveal — docs/references/case_open/).
-- Two looks behind ONE API (Daniil picks), same 3D scene code:
--   A "screen"     — bright full-screen rarity background (UiTheme dots) + the 3D scene in a full-screen ViewportFrame:
--                    case, block rays (WedgeParts), item. UI sparkles / stars (particles do not render in a ViewportFrame).
--   B "sky"        — the camera flies to a stage high in the sky; the same scene in the world: neon block rays,
--                    live particles (ReplicatedStorage.Assets.Vfx.Case = FxTemplate templates from the V5 packs), bloom.
-- Beats (both): case drops in → shakes; the background / rays / title climb rarity by rarity (COMMON → RARE → … →
-- the drop, Brawl Stars style) with a kick + sound on every step → lid bursts open (white flash, rays burst, sparks)
-- → x1: the item flies out with an overshoot and spins (kart = 3D model; skill / kill effect = card with NEED_ICON),
-- big rarity title, name, NEW! / DUPLICATE +N BUCKS. x3 / x10: grid, cards pop fast, the best one last and bigger.
-- Mythic: rainbow rays + title, extra burst, longer. Tap: during the climb → straight to the open; on the reveal → close.
-- API (coder contract, docs/reports/shop_backend_0711.md):
--   CaseOpening.Variant = "A" | "B"
--   CaseOpening.Play(result, onDone?, opts?) → Promise (resolves after cleanup; promise:cancel() stops at once)
--     result = CaseResult { caseId, items = { { kind = "Skill"|"KillFx"|"Kart", id, rarity, isNew, refund }, ... } }
--     opts = { variant = "A"|"B", parent = Instance (stories: draw the UI in this frame) }
--   CaseOpening.IsPlaying() → bool
-- Sound points: sfx(<name>) plays ReplicatedStorage.Assets.Sfx.CaseOpening.<name> when it exists (sound role):
--   Drop, Shake (loop), Step (each rarity step, pitch rises), Open, OpenMythic, Reveal, Card, BestCard.
-- Everything (gui, scene, particles, connections, camera, lighting, hidden HUD) is restored in cleanup.
-- Case models: ReplicatedStorage.Assets.Cases.<SkillCase|EffectCase|CarCase|DemonicCase> (client copy of
-- ServerStorage.CaseModels made by tools/sync_case_models.luau; Demonic gets live fire). Nothing is uploaded.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local FxTemplate = require(Shared:WaitForChild("FxTemplate"))
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local KillFxConfig = require(Shared:WaitForChild("KillFxConfig"))
local BucksShopConfig = require(Shared:WaitForChild("BucksShopConfig"))
local Style = require(script.Parent:WaitForChild("util"):WaitForChild("Style"))
local ItemModels = require(script.Parent.util:WaitForChild("ItemModels"))
local Promise = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Promise"))

local CaseOpening = {}
CaseOpening.Variant = "B"

-- shop case id → 3D model in Assets.Cases
CaseOpening.CaseModel = {
	SkillCase = "SkillCase",
	KillFxCase = "EffectCase",
	EffectCase = "EffectCase",
	BucksCarCase = "CarCase",
	CarCase = "CarCase",
	KartCase = "DemonicCase",
	RobuxCase = "DemonicCase",
	DemonicCase = "DemonicCase",
}

CaseOpening.StepTime = 0.6 -- s between two rarity steps of the climb
CaseOpening.Hold = { Common = 3.5, Rare = 3.5, Epic = 4, Legendary = 4.5, Mythic = 6 } -- x1 reveal auto-close
CaseOpening.SkyStage = Vector3.new(0, 2600, 0) -- B: where the sky stage is built (client-only parts)
-- screenshots / tuning only (nil in the game): shake = fixed climb length, pauseAfterOpen = s after the lid opens,
-- hold = reveal wait
CaseOpening.Debug = { shake = nil, pauseAfterOpen = nil, hold = nil, freezeFx = nil } -- freezeFx: pillar / burst glow stay

local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GLOW = "rbxassetid://243664672" -- soft glow (pack flash texture)
local FLARE = "rbxassetid://8037777212" -- 4-point flare (Euphoric pack)
local STAR = "rbxassetid://75774547395433" -- cartoon star (ItemBox pack)
local RANK = Style.RarityRank
local ORDER = Style.RarityOrder

-- bright saturated backgrounds per rarity (top → bottom). Never dark (style guide).
CaseOpening.Bg = {
	Common = { rgb(150, 240, 255), rgb(30, 175, 235) },
	Rare = { rgb(125, 195, 255), rgb(35, 100, 245) },
	Epic = { rgb(220, 150, 255), rgb(140, 55, 240) },
	Legendary = { rgb(255, 228, 95), rgb(255, 135, 25) },
	Mythic = { rgb(255, 135, 195), rgb(215, 40, 150) },
}
local RAINBOW = { rgb(255, 80, 60), rgb(255, 200, 60), rgb(130, 226, 86), rgb(90, 160, 255), rgb(205, 90, 255) }

---------------------------------------------------------------------------------------------------------------------
-- helpers
local function rarityOf(it): string
	return (it and it.rarity and RANK[it.rarity]) and it.rarity or "Common"
end
local function bgOf(r: string)
	return CaseOpening.Bg[r] or CaseOpening.Bg.Common
end
local function tintSeq(r: string): ColorSequence
	if r == "Mythic" then
		return Style.Rainbow
	end
	local c = bgOf(r)[2]
	return ColorSequence.new(bgOf(r)[1]:Lerp(WHITE, 0.4), c)
end

local function itemName(it): string
	if it.kind == "Skill" then
		local c = CardConfig.Cards[it.id]
		return c and c.Name or Style.Spaced(it.id)
	elseif it.kind == "KillFx" then
		local f = KillFxConfig.ById[it.id]
		return f and f.name or Style.Spaced(it.id)
	end
	for _, c in BucksShopConfig.BucksCars do
		if c.id == it.id then
			return c.name
		end
	end
	return Style.Spaced(it.id)
end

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

local function backOut(a: number, s: number?): number
	s = s or 1.70158
	return 1 + (s + 1) * (a - 1) ^ 3 + s * (a - 1) ^ 2
end

local function caseModel(caseId: string): Model?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	local f = a and a:FindFirstChild("Cases")
	local name = CaseOpening.CaseModel[caseId] or caseId
	local m = f and (f:FindFirstChild(name) or f:FindFirstChild("SkillCase"))
	return m and m:Clone() or nil
end

-- template copy recoloured to a rarity (emitters with attribute Tint = "Rarity"); caller destroys it
local function tinted(name: string, r: string): Instance?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	local v = a and a:FindFirstChild("Vfx")
	local f = v and v:FindFirstChild("Case")
	local t = f and f:FindFirstChild(name)
	if not t then
		return nil
	end
	local c = t:Clone()
	for _, e in c:GetDescendants() do
		if e:IsA("ParticleEmitter") and e:GetAttribute("Tint") == "Rarity" then
			e.Color = tintSeq(r)
		end
	end
	return c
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
		return c
	end
	return nil
end

---------------------------------------------------------------------------------------------------------------------
-- UI pieces

-- UI burst of flares + cartoon stars from `pos` (scale coords of `parent`), slow down, spin, shrink
local function sparkles(parent, pos: Vector2, color: Color3, n: number, z: number, reach: number?)
	for i = 1, n do
		local ang = (i / n + math.random() * 0.06) * math.pi * 2
		local d = (reach or 0.32) * (0.5 + math.random() * 0.7)
		local star = i % 3 == 0
		local s = star and (0.035 + math.random() * 0.035) or (0.05 + math.random() * 0.07)
		local g = new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = star and STAR or FLARE,
			ImageColor3 = star and color:Lerp(WHITE, 0.25 + math.random() * 0.4) or WHITE,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(pos.X, pos.Y),
			Size = UDim2.fromScale(s, s),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Rotation = math.random(-30, 30),
			ZIndex = z,
		}, parent)
		local t = 0.6 + math.random() * 0.5
		local dx, dy = math.cos(ang) * d * 0.62, math.sin(ang) * d
		tween(g, t, { Position = UDim2.fromScale(pos.X + dx, pos.Y + dy), Rotation = g.Rotation + (star and 200 or 0) }, Enum.EasingStyle.Quart)
		tween(g, t, { ImageTransparency = 1, Size = UDim2.fromScale(s * 0.25, s * 0.25) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(t + 0.05, function()
			g:Destroy()
		end)
	end
end

local function flash(parent, color: Color3, z: number, strength: number?)
	local f = new("Frame", {
		Name = "Flash",
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1 - (strength or 1),
		ZIndex = z,
	}, parent)
	tween(f, 0.1, { BackgroundColor3 = color:Lerp(WHITE, 0.55) }, Enum.EasingStyle.Linear)
	tween(f, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	task.delay(0.5, function()
		f:Destroy()
	end)
end

-- the item card (skills / kill effects — icon = NEED_ICON until Daniil gives the icons; karts in the grid: 3D model)
local function card(parent, it, size: UDim2, pos: UDim2, z: number)
	local r = rarityOf(it)
	local bg = bgOf(r)
	local c = new("Frame", {
		Name = "Card",
		BackgroundColor3 = WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = size,
		Position = pos,
		ZIndex = z,
	}, parent)
	new("UIAspectRatioConstraint", { AspectRatio = 0.78 }, c)
	new("UICorner", { CornerRadius = UDim.new(0.08, 0) }, c)
	UiTheme.ApplyGradient(c, { bg[1], bg[2] }, 90)
	local stroke = new("UIStroke", { Color = WHITE, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
	if r == "Mythic" then
		new("UIGradient", { Color = Style.Rainbow }, stroke)
	end
	new("ImageLabel", {
		BackgroundTransparency = 1,
		Image = UiTheme.Assets.Dots,
		ImageTransparency = UiTheme.Alpha.DotsCard,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(40, 40),
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
	}, c)
	-- kind
	label(c, it.kind == "Kart" and "KART" or (it.kind == "KillFx" and "KILL FX" or "SKILL"), UDim2.fromScale(0.8, 0.11), UDim2.fromScale(0.5, 0.09), WHITE, 2, z + 3)
	-- icon area
	local box = new("Frame", {
		Name = "IconBox",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromScale(0.78, 0.55),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.7,
		ZIndex = z + 2,
	}, c)
	new("UICorner", { CornerRadius = UDim.new(0.1, 0) }, box)
	local filled = false
	if it.kind == "Kart" then
		local vf = new("ViewportFrame", {
			Name = "Icon",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1.15, 1.15),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Ambient = rgb(170, 170, 190),
			LightColor = WHITE,
			LightDirection = Vector3.new(-1, -1.4, -0.6),
			ZIndex = z + 3,
		}, box)
		filled = ItemModels.fill(vf, "Kart", it.id, 1)
		if not filled then
			vf:Destroy()
		end
	end
	if not filled then
		label(box, "NEED_ICON", UDim2.fromScale(0.86, 0.2), UDim2.fromScale(0.5, 0.5), WHITE, 2, z + 3)
	end
	label(c, itemName(it), UDim2.fromScale(0.9, 0.14), UDim2.fromScale(0.5, 0.85), WHITE, 3, z + 3)
	return c
end

-- big rarity title at the top (white → rarity fill, dark-hue outline, tilted). :set(r) climbs with a punch.
local function title(root, z: number, conns)
	local l = new("TextLabel", {
		Name = "RarityTitle",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.14),
		Size = UDim2.fromScale(0.95, 0.18),
		Rotation = -4,
		Text = "",
		TextScaled = true,
		FontFace = Style.Font,
		TextColor3 = WHITE,
		ZIndex = z,
	}, root)
	local stroke = new("UIStroke", { Thickness = 6, LineJoinMode = Enum.LineJoinMode.Round }, l)
	local grad = new("UIGradient", { Rotation = 90 }, l)
	local cur
	local tR = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		if cur == "Mythic" then
			tR += dt
			grad.Rotation = 90
			grad.Offset = Vector2.new(0, 0)
			local k = (tR * 0.8) % 1
			local kp = {}
			for i = 0, 4 do
				local c = RAINBOW[(math.floor(k * 5) + i) % 5 + 1]
				table.insert(kp, ColorSequenceKeypoint.new(i / 4, c:Lerp(WHITE, 0.15)))
			end
			grad.Color = ColorSequence.new(kp)
		end
	end))
	local T = {}
	function T.set(r: string, big: boolean?)
		cur = r
		l.Text = string.upper(Style.RarityName(r)) .. (big and "!" or "")
		local bg = bgOf(r)
		grad.Color = ColorSequence.new(WHITE, bg[1]:Lerp(WHITE, 0.2))
		stroke.Color = bg[2]:Lerp(BLACK, 0.45)
		local s = scaleOf(l)
		s.Scale = big and 1.6 or 1.35
		tween(s, big and 0.5 or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		l.Rotation = -4 + (math.random() - 0.5) * 4
	end
	T.label = l
	return T
end

-- name + NEW! / DUPLICATE +N BUCKS under the item
local function caption(parent, it, z: number)
	local box = new("Frame", {
		Name = "Caption",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.fromScale(0.9, 0.2),
		ZIndex = z,
	}, parent)
	local name = label(box, itemName(it), UDim2.fromScale(1, 0.48), UDim2.fromScale(0.5, 0.24), WHITE, 5, z)
	pop(name, 0.45, 0.2)
	local tag = new("Frame", {
		Name = "Tag",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.76),
		Size = UDim2.fromScale(0.3, 0.36),
		BackgroundColor3 = WHITE,
		ZIndex = z,
	}, box)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, tag)
	new("UIAspectRatioConstraint", { AspectRatio = it.isNew and 2.8 or 5.4 }, tag)
	if it.isNew then
		UiTheme.ApplyGradient(tag, UiTheme.Button.Buy.Fill, 90)
		new("UIStroke", { Color = UiTheme.Button.Buy.Edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tag)
		label(tag, "NEW!", UDim2.fromScale(0.82, 0.78), UDim2.fromScale(0.5, 0.5), WHITE, 3, z + 1, UiTheme.Button.Buy.TextStroke)
	else
		UiTheme.ApplyGradient(tag, UiTheme.Section.Orange.Card, 90)
		new("UIStroke", { Color = rgb(110, 45, 15), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tag)
		label(tag, ("DUPLICATE  +%d"):format(it.refund or 0), UDim2.fromScale(0.72, 0.72), UDim2.fromScale(0.43, 0.5), WHITE, 3, z + 1, rgb(110, 45, 15))
		new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = UiTheme.Assets.Bucks,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.89, 0.5),
			Size = UDim2.fromScale(1.2, 1.2),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = z + 1,
		}, tag)
	end
	tag.Visible = false
	task.delay(0.25, function()
		if tag.Parent then
			tag.Visible = true
			pop(tag, 0.4, 0.2)
		end
	end)
	return box
end

local function hint(parent, z: number, conns)
	local h = label(parent, "Tap to continue", UDim2.fromScale(0.5, 0.04), UDim2.fromScale(0.5, 0.955), WHITE, 3, z)
	local t = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		t += dt
		h.TextTransparency = 0.15 + 0.3 * (0.5 + 0.5 * math.sin(t * 4))
	end))
	return h
end

-- x3 / x10: grid of every drop, worst → best, cards pop in fast, the best one last, bigger, with a flash
local function grid(S, root, items, z: number)
	local sorted = table.clone(items)
	table.sort(sorted, function(a, b)
		return (RANK[rarityOf(a)] or 1) < (RANK[rarityOf(b)] or 1)
	end)
	local n = #sorted
	local cols = n <= 3 and n or (n <= 8 and 4 or 5)
	local rows = math.ceil(n / cols)
	local ch = n <= 3 and 0.36 or 0.25 -- card height (screen-height units)
	local area = new("Frame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.56),
		Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = z,
	}, root)
	for i, it in sorted do
		if S.dead then
			return
		end
		local row = math.floor((i - 1) / cols)
		local inRow = math.min(cols, n - row * cols)
		local col = (i - 1) % cols
		local x = 0.5 + (col - (inRow - 1) / 2) * ch * 0.86
		local y = 0.5 + (row - (rows - 1) / 2) * ch * 1.08
		local isBest = i == n
		local r = rarityOf(it)
		if isBest then
			S.wait(0.25, true)
			flash(root, bgOf(r)[2], z + 30, 0.8)
			sparkles(area, Vector2.new(x, y), bgOf(r)[2], r == "Mythic" and 26 or 16, z + 20, ch * 1.6)
			sfx("BestCard", root)
		else
			sfx("Card", root, 1 + i * 0.04)
		end
		local c = card(area, it, UDim2.fromScale(ch * 0.78, ch), UDim2.fromScale(x, y), z + (isBest and 6 or 2))
		local s = scaleOf(c)
		s.Scale = 0.1
		tween(s, isBest and 0.5 or 0.3, { Scale = isBest and 1.18 or 1 }, Enum.EasingStyle.Back)
		c.Rotation = (math.random() - 0.5) * 16
		tween(c, 0.35, { Rotation = 0 }, Enum.EasingStyle.Back)
		if not isBest then
			sparkles(area, Vector2.new(x, y), bgOf(r)[2], 5, z + 10, ch * 0.7)
		end
		if it.isNew then
			local t = label(c, "NEW!", UDim2.fromScale(0.5, 0.13), UDim2.fromScale(0.84, 0.02), rgb(170, 255, 120), 3, c.ZIndex + 6, UiTheme.Button.Buy.Edge)
			t.Rotation = 12
		elseif it.refund and it.refund > 0 then
			label(c, ("+%d"):format(it.refund), UDim2.fromScale(0.5, 0.12), UDim2.fromScale(0.5, 1.06), rgb(255, 230, 120), 3, c.ZIndex + 6, rgb(110, 45, 15))
		end
		S.wait(isBest and 0 or (n > 5 and 0.1 or 0.18), true)
	end
	return area
end

---------------------------------------------------------------------------------------------------------------------
-- 3D scene (shared by A and B): case, block rays, item

-- radial rays from WedgeParts (2 wedges = 1 isosceles ray), in the plane facing -Z (the camera). Returns ray model.
local function makeRays(parent, centre: Vector3, n: number, len: number, width: number, neon: boolean): Model
	local m = Instance.new("Model")
	m.Name = "Rays"
	for i = 0, n - 1 do
		local th = i / n * math.pi * 2
		local d = Vector3.new(math.cos(th), math.sin(th), 0)
		local X = Vector3.new(0, 0, 1)
		local Y = d:Cross(X)
		local L = i % 2 == 0 and len or len * 0.78
		local W = i % 2 == 0 and width or width * 0.7
		for s = -1, 1, 2 do
			local w = new("WedgePart", {
				Anchored = true,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
				Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic,
				Size = Vector3.new(0.05, W / 2, L),
				CFrame = CFrame.fromMatrix(centre + d * (L / 2) + Y * (W / 4) * s, X * s, Y * s, d),
			}, m)
			w:SetAttribute("Alt", i % 2 == 1)
		end
	end
	m.WorldPivot = CFrame.new(centre)
	m.Parent = parent
	return m
end

local function colorRays(m: Model, r: string, transp: number, neon: boolean)
	local bg = bgOf(r)
	local i = 0
	for _, p in m:GetChildren() do
		i += 1
		local alt = p:GetAttribute("Alt")
		local c
		if r == "Mythic" then
			c = RAINBOW[(math.floor((i - 1) / 2) % #RAINBOW) + 1]:Lerp(WHITE, neon and 0.1 or 0.45)
		else
			c = (neon and bg[2]:Lerp(WHITE, 0.25) or bg[1]:Lerp(WHITE, 0.55))
		end
		p.Color = alt and c:Lerp(WHITE, 0.25) or c
		p.Transparency = alt and math.min(1, transp + 0.15) or transp
	end
end

-- move the model's pivot to its bounding-box centre (ScaleTo / PivotTo then work around the centre)
local function centrePivot(m: Model)
	local bb = m:GetBoundingBox()
	if m.PrimaryPart then
		m.PrimaryPart.PivotOffset = m.PrimaryPart.CFrame:ToObjectSpace(bb)
	else
		m.WorldPivot = bb
	end
end

local function scaleModelTo(m: Model, maxSize: number)
	local _, size = m:GetBoundingBox()
	local k = maxSize / math.max(size.X, size.Y, size.Z, 0.01)
	pcall(function()
		m:ScaleTo(m:GetScale() * k)
	end)
end

-- card in 3D (B): the UI card on a thin part, front + back
local function cardPart(it, parent): Model
	local m = Instance.new("Model")
	m.Name = "CardItem"
	local p = new("Part", {
		Name = "Card",
		Size = Vector3.new(3.6, 4.6, 0.12),
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, m)
	m.PrimaryPart = p
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = new("SurfaceGui", { Face = face, PixelsPerStud = 90, LightInfluence = 0, Brightness = 1.2, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud }, p)
		card(sg, it, UDim2.fromScale(0.98, 0.98), UDim2.fromScale(0.5, 0.5), 2)
	end
	m.Parent = parent
	return m
end

local function shakeCF(t: number, a: number): CFrame
	local amp = math.rad(1.5 + 10 * a * a)
	local f = 10 + 18 * a
	return CFrame.new(0, math.abs(math.sin(t * f * 0.5)) * 0.3 * a, 0)
		* CFrame.Angles(math.sin(t * f * 1.3) * amp * 0.35, math.sin(t * f * 0.7) * amp * 0.3, math.sin(t * f) * amp)
end

local function openLid(m: Model, t: number, conns)
	local lid = m:FindFirstChild("Lid")
	if not (lid and lid.PrimaryPart) then
		return
	end
	local hinge0 = lid:GetPivot()
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = math.clamp((os.clock() - t0) / t, 0, 1)
		-- the lid is blown off: flies up and back, tumbling, out of frame
		local e = 1 - (1 - a) ^ 2
		if lid.Parent then
			lid:PivotTo(hinge0 * CFrame.new(0, 13 * e, 4 * e) * CFrame.Angles(math.rad(420 * e), 0, math.rad(35 * e)))
		end
		if a >= 1 then
			conn:Disconnect()
		end
	end)
	table.insert(conns, conn)
end

---------------------------------------------------------------------------------------------------------------------
-- session: gui root, tap, waits, cleanup

local function session(opts, onDone)
	local S = { dead = false, tap = false, conns = {}, trash = {}, handles = {}, restore = {} }
	local root
	if opts.parent then
		root = new("Frame", { Name = "CaseOpening", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 50 }, opts.parent)
	else
		local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
		for _, g in pg:GetChildren() do -- hide the game HUD while the scene plays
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
	local btn = new("TextButton", { Name = "Tap", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 999, AutoButtonColor = false }, root)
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
		S.wait(0.4) -- ignore taps meant for the previous step
		S.tap = false
		local t0 = os.clock()
		while not S.dead and not S.tap and os.clock() - t0 < maxT do
			task.wait()
		end
		S.tap = false
	end
	function S.fx(name: string, r: string, cf: CFrame)
		local t = tinted(name, r)
		if not t then
			return nil
		end
		local h = FxTemplate.play(t, cf)
		t:Destroy()
		if h then
			table.insert(S.handles, h)
		end
		return h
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
		for _, h in S.handles do
			pcall(h.Stop)
			task.delay(2.5, function() -- Debris does not run in Edit (stories): drop the attachments ourselves
				for _, p in h.Parts or {} do
					pcall(p.Destroy, p)
				end
			end)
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

local function outro(S)
	if S.dead then
		return S.finish()
	end
	local cover = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 900 }, S.root)
	tween(cover, 0.2, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad)
	task.wait(0.22)
	S.finish()
end

local function best(items)
	local b = items[1]
	for _, it in items do
		if (RANK[rarityOf(it)] or 1) > (RANK[rarityOf(b)] or 1) then
			b = it
		end
	end
	return b
end

---------------------------------------------------------------------------------------------------------------------
-- the cut-scene (variant = "A" | "B")

local function run(S, result, variant: string)
	local items = result.items
	local top = best(items)
	local r = rarityOf(top)
	local mythic = r == "Mythic"
	local isA = variant == "A"
	local root = S.root
	local P = isA and Vector3.zero or CaseOpening.SkyStage
	local running = RunService:IsRunning()
	local step = (running and not isA) and RunService.RenderStepped or RunService.Heartbeat
	local ladder = {} -- rarities the climb passes: Common … r
	for i = 1, RANK[r] or 1 do
		table.insert(ladder, ORDER[i])
	end
	local cur = ladder[1]

	-- background (A: UI gradient + dots + glow; B: sky + colour correction)
	local bgGrad, bgC1, bgC2
	local cc
	if isA then
		local bg = new("Frame", { Name = "Bg", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, root)
		bgGrad = new("UIGradient", { Rotation = 90 }, bg)
		bgC1, bgC2 = bgOf(cur)[1], bgOf(cur)[2]
		bgGrad.Color = ColorSequence.new(bgC1, bgC2)
		new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = UiTheme.Assets.Dots,
			ImageTransparency = UiTheme.Alpha.DotsCard,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(UiTheme.DotsRef * 0.35, UiTheme.DotsRef * 0.35),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
		}, bg)
		new("ImageLabel", {
			Name = "CentreGlow",
			BackgroundTransparency = 1,
			Image = GLOW,
			ImageTransparency = 0.25,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.48),
			Size = UDim2.fromScale(1.3, 1.3),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = 2,
		}, bg)
		bg.BackgroundTransparency = 1
		tween(bg, 0.25, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad)
	else
		local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
		if dof and dof.Enabled then
			dof.Enabled = false
			table.insert(S.restore, function()
				dof.Enabled = true
			end)
		end
		cc = new("ColorCorrectionEffect", { Name = "CaseOpeningCC", Brightness = 0.02, Contrast = 0.05, Saturation = 0.2 }, Lighting)
		table.insert(S.trash, cc)
	end

	-- 3D world: A = WorldModel in a full-screen ViewportFrame, B = folder in workspace
	local world, cam
	if isA then
		local vf = new("ViewportFrame", {
			Name = "Scene",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Ambient = rgb(175, 175, 190),
			LightColor = WHITE,
			LightDirection = Vector3.new(0.35, -1, 0.8),
			ZIndex = 3,
		}, root)
		world = new("WorldModel", {}, vf)
		cam = new("Camera", { FieldOfView = 40 }, vf)
		vf.CurrentCamera = cam
	else
		world = new("Folder", { Name = "_CaseOpeningScene" }, workspace)
		table.insert(S.trash, world)
		cam = workspace.CurrentCamera
		local saved = { cf = cam.CFrame, fov = cam.FieldOfView, type = cam.CameraType, subject = cam.CameraSubject, focus = cam.Focus }
		table.insert(S.restore, function()
			cam.CameraType = saved.type
			cam.CameraSubject = saved.subject
			cam.FieldOfView = saved.fov
			cam.CFrame = saved.cf
			cam.Focus = saved.focus
		end)
		if running then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local key = new("Part", { Name = "Key", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.lookAt(P + Vector3.new(-5, 9, -10), P + Vector3.new(0, 1.5, 0)) }, world)
		new("SpotLight", { Color = rgb(255, 246, 230), Brightness = 2.5, Range = 26, Angle = 55, Face = Enum.NormalId.Front }, key)
	end

	-- title
	local T = title(root, 40, S.conns)
	T.set(cur)

	-- rays behind the case
	local raysAt = P + Vector3.new(0, 2, 14)
	local rays = makeRays(world, raysAt, 16, isA and 46 or 52, isA and 9 or 10, not isA)
	local rayT = isA and 0.35 or 0.45
	colorRays(rays, cur, 0.5, not isA)
	local ray = { ang = 0, speed = 0.35, scale = 0.7 }
	pcall(function()
		rays:ScaleTo(ray.scale)
	end)

	-- light on the case (B) / glow
	local light = new("Part", { Name = "Light", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(P + Vector3.new(0, 2.5, -3)) }, world)
	local pl = new("PointLight", { Color = WHITE, Brightness = isA and 0 or 1, Range = 16, Shadows = false }, light)

	-- the case
	local m = caseModel(result.caseId)
	local base = CFrame.new(P)
	if m then
		m.Parent = world
		m:PivotTo(base * CFrame.new(0, 9, 0))
	end

	-- camera rig
	local camS = { look = P + Vector3.new(0, 1.8, 0), from = P + Vector3.new(0, 3, -13), fov = isA and 40 or 46, shake = 0, kick = 0 }
	local flyFrom = isA and camS.from or P + Vector3.new(7, 10, -30)
	local tFly = os.clock()
	table.insert(S.conns, step:Connect(function(dt)
		local a = math.clamp((os.clock() - tFly) / 0.65, 0, 1)
		local from = flyFrom:Lerp(camS.from, 1 - (1 - a) ^ 4)
		local sh = camS.shake + camS.kick
		camS.kick = math.max(0, camS.kick - dt * 1.5)
		local j = sh > 0 and Vector3.new((math.random() - 0.5) * sh, (math.random() - 0.5) * sh, 0) or Vector3.zero
		cam.CFrame = CFrame.lookAt(from + j, camS.look)
		cam.FieldOfView = camS.fov
		-- rays
		ray.ang += dt * ray.speed
		rays:PivotTo(CFrame.new(raysAt) * CFrame.Angles(0, 0, ray.ang))
		-- background colour (A)
		if bgGrad then
			local tc = bgOf(cur)
			local k = math.min(1, dt * 10)
			bgC1, bgC2 = bgC1:Lerp(tc[1], k), bgC2:Lerp(tc[2], k)
			bgGrad.Color = ColorSequence.new(bgC1, bgC2)
		end
	end))
	if not isA then
		local cover = new("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 80 }, root)
		tween(cover, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	end

	-- case drops in (overshoot bounce)
	local tDrop = os.clock()
	local dropping = true
	local dropConn = step:Connect(function()
		local a = math.clamp((os.clock() - tDrop) / 0.45, 0, 1)
		if m and m.Parent and dropping then
			m:PivotTo(base * CFrame.new(0, 9 * (1 - backOut(a, 1.4)), 0))
		end
	end)
	table.insert(S.conns, dropConn)
	S.wait(0.42)
	dropConn:Disconnect()
	dropping = false
	camS.kick = 0.25
	sfx("Drop", root)
	if m then
		m:PivotTo(base)
	end

	-- the climb: shake grows; every StepTime the rarity steps up (background, rays, title, kick)
	local nSteps = #ladder - 1
	local climbT = CaseOpening.Debug.shake or (0.7 + CaseOpening.StepTime * nSteps + (mythic and 0.5 or 0))
	local stepAt = {}
	for i = 1, nSteps do
		stepAt[i] = (CaseOpening.Debug.shake and climbT / (nSteps + 1) or (0.45 + CaseOpening.StepTime * (i - 1))) * (CaseOpening.Debug.shake and i or 1)
	end
	local stepDone = 0
	local bump = 0
	local charge = (not isA) and S.fx("Charge", cur, base * CFrame.new(0, 1.6, 0)) or nil
	local shakeSnd = sfx("Shake", root)
	local function doStep(i: number)
		stepDone = i
		cur = ladder[i + 1]
		T.set(cur, i == nSteps)
		colorRays(rays, cur, 0.5 - 0.06 * i, not isA)
		ray.speed = 0.35 + 0.25 * i
		bump = 1
		camS.kick = 0.18 + 0.05 * i
		flash(root, bgOf(cur)[2], 60, 0.35)
		sparkles(root, Vector2.new(0.5, 0.15), bgOf(cur)[1], 8, 45, 0.25)
		sfx("Step", root, 1 + 0.12 * i)
		if pl then
			pl.Color = bgOf(cur)[2]
		end
		if cc then
			tween(cc, 0.2, { TintColor = WHITE:Lerp(bgOf(cur)[1], 0.25) })
		end
		if charge then
			charge.Stop()
			charge = S.fx("Charge", cur, base * CFrame.new(0, 1.6, 0))
		end
	end
	local t0 = os.clock()
	local climb = step:Connect(function(dt)
		local t = os.clock() - t0
		local a = math.clamp(t / climbT, 0, 1)
		while stepDone < nSteps and t >= stepAt[stepDone + 1] do
			doStep(stepDone + 1)
		end
		bump = math.max(0, bump - dt * 5)
		if m and m.Parent then
			local lvl = math.clamp((stepDone + a) / (nSteps + 1) + 0.15, 0, 1)
			m:PivotTo(base * CFrame.new(0, bump * bump * 0.9, 0) * shakeCF(t, lvl))
		end
		camS.fov = (isA and 40 or 46) - 5 * a
		camS.shake = 0.06 * a * a
		pl.Brightness = (isA and 0 or 1) + 4 * a * a
	end)
	table.insert(S.conns, climb)
	S.wait(0.35)
	S.tap = false
	S.wait(climbT - 0.35, true)
	climb:Disconnect()
	if shakeSnd then
		shakeSnd:Stop()
	end
	if charge then
		charge.Stop()
	end
	if S.dead then
		return
	end
	if stepDone < nSteps then -- tapped: jump to the drop
		doStep(nSteps)
	end
	if m then
		m:PivotTo(base)
	end
	S.wait(0.12) -- anticipation: a beat of stillness

	-- OPEN
	sfx(mythic and "OpenMythic" or "Open", root)
	if m then
		openLid(m, 0.75, S.conns)
	end
	flash(root, bgOf(r)[2], 70, 1)
	camS.kick = 0.45
	camS.fov = (isA and 40 or 46) + 6
	local tf = os.clock()
	table.insert(S.conns, step:Connect(function()
		local a = math.clamp((os.clock() - tf) / 0.6, 0, 1)
		camS.fov = (isA and 40 or 46) + 6 - 8 * (1 - (1 - a) ^ 3)
		-- rays burst: scale 0.7 → 1.2 → 1, spin fast → slow
		local s = 0.7 + 0.5 * backOut(a, 3)
		if math.abs(s - ray.scale) > 0.003 then
			ray.scale = s
			pcall(function()
				rays:ScaleTo(s)
			end)
		end
		ray.speed = 3.2 - 2.9 * a
	end))
	colorRays(rays, r, rayT, not isA)
	-- light pillar out of the open case (square, stud style): wide colour block + white core, shoot up, thin out
	for i, w in { 3.2, 1.6 } do
		local pillar = new("Part", {
			Name = "Pillar",
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Material = Enum.Material.Neon,
			Color = i == 1 and bgOf(r)[1]:Lerp(WHITE, 0.3) or WHITE,
			Transparency = i == 1 and 0.35 or 0.1,
			Size = Vector3.new(w, 0.2, w * 0.7),
			CFrame = base * CFrame.new(0, 2.3, 0),
		}, world)
		tween(pillar, 0.22, { Size = Vector3.new(w, 26, w * 0.7), CFrame = base * CFrame.new(0, 2.3 + 13, 0) }, Enum.EasingStyle.Quart)
		task.delay(0.3, function()
			if pillar.Parent and not CaseOpening.Debug.freezeFx then
				tween(pillar, 0.55, { Size = Vector3.new(0.1, 26, 0.1), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end)
	end
	pl.Color = bgOf(r)[2]
	pl.Brightness = isA and 0 or 6
	if not isA then
		S.fx("Burst", r, base * CFrame.new(0, 2.6, -0.2))
		if mythic then
			S.fx("Mythic", r, base * CFrame.new(0, 3, 0))
		end
		if cc then
			cc.Brightness = 0.3
			tween(cc, 0.6, { Brightness = 0.02 }, Enum.EasingStyle.Quad)
		end
	end
	local burst = new("ImageLabel", {
		Name = "BurstGlow",
		BackgroundTransparency = 1,
		Image = GLOW,
		ImageColor3 = WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.3, 0.3),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 4,
	}, root)
	tween(burst, 0.5, { Size = UDim2.fromScale(1.8, 1.8), ImageTransparency = CaseOpening.Debug.freezeFx and 0.3 or 1 }, Enum.EasingStyle.Quad)
	task.delay(0.55, function()
		if not CaseOpening.Debug.freezeFx then
			burst:Destroy()
		end
	end)
	sparkles(root, Vector2.new(0.5, 0.45), bgOf(r)[2], mythic and 30 or 18, 30, 0.55)
	if mythic then
		task.delay(0.22, function()
			if not S.dead then
				flash(root, rgb(150, 90, 255), 70, 0.7)
				sparkles(root, Vector2.new(0.5, 0.45), rgb(90, 200, 255), 20, 30, 0.6)
			end
		end)
	end
	S.wait(CaseOpening.Debug.pauseAfterOpen or 0.28)

	-- the case falls out of frame
	local tc = os.clock()
	table.insert(S.conns, step:Connect(function()
		local a = math.clamp((os.clock() - tc) / 0.55, 0, 1)
		if m and m.Parent then
			m:PivotTo(base * CFrame.new(0, -12 * a * a, 0))
		end
	end))

	if #items > 1 then
		S.tap = false
		T.label.Position = UDim2.fromScale(0.5, 0.11)
		grid(S, root, items, 10)
		if S.dead then
			return
		end
		hint(root, 90, S.conns)
		S.hold(mythic and 9 or 7)
		return outro(S)
	end

	-- x1: the item flies out with an overshoot and spins
	local it = items[1]
	local itemPos = P + Vector3.new(0, 4.3, 0)
	local im
	if it.kind == "Kart" then
		im = ItemModels.kart(it.id)
	end
	local isCard3D = false
	local uiCard
	if im then
		for _, d in im:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			end
		end
		im.Parent = world
		scaleModelTo(im, 5.6)
	elseif not isA then
		im = cardPart(it, world)
		isCard3D = true
	end
	sfx("Reveal", root)
	if im then
		centrePivot(im)
		local full = im:GetScale()
		pcall(function()
			im:ScaleTo(full * 0.2)
		end)
		local tr = os.clock()
		local yaw = 0
		local k0 = 0.2
		table.insert(S.conns, step:Connect(function(dt)
			local t = os.clock() - tr
			local a = math.clamp(t / 0.7, 0, 1)
			local e = backOut(a, 2.2)
			local pos = (P + Vector3.new(0, 1.6, 0)):Lerp(itemPos, e) + Vector3.new(0, math.sin(t * 2) * 0.15 * math.min(1, a), 0)
			local k = 0.2 + 0.8 * backOut(a, 2.6)
			if math.abs(k - k0) > 0.002 then
				k0 = k
				pcall(function()
					im:ScaleTo(full * k)
				end)
			end
			local rot
			if isCard3D then
				yaw += dt * (14 * (1 - a) ^ 2)
				rot = CFrame.Angles(0, math.pi + yaw + (a >= 1 and math.sin(t * 1.5) * 0.35 or 0), 0)
			else
				yaw += dt * (1.2 + 9 * (1 - a) ^ 2)
				rot = CFrame.Angles(math.rad(-10), yaw, 0)
			end
			im:PivotTo(CFrame.new(pos) * rot)
			camS.look = (P + Vector3.new(0, 1.8, 0)):Lerp(itemPos + Vector3.new(0, -0.5, 0), math.min(1, a * 1.3))
			light.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, -3.5))
		end))
	else
		-- A, skill / kill effect: the UI card flies out of the case
		uiCard = card(root, it, UDim2.fromScale(0.42 * 0.78, 0.42), UDim2.fromScale(0.5, 0.52), 20)
		uiCard.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local s = scaleOf(uiCard)
		s.Scale = 0.15
		tween(s, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(uiCard, 0.6, { Position = UDim2.fromScale(0.5, 0.42) }, Enum.EasingStyle.Back)
		uiCard.Rotation = -25
		tween(uiCard, 0.6, { Rotation = 0 }, Enum.EasingStyle.Back)
		local tb = os.clock()
		task.delay(0.6, function()
			if S.dead or not uiCard.Parent then
				return
			end
			table.insert(S.conns, RunService.Heartbeat:Connect(function()
				local t = os.clock() - tb
				uiCard.Position = UDim2.fromScale(0.5, 0.42 + math.sin(t * 2.2) * 0.008)
				uiCard.Rotation = math.sin(t * 1.6) * 3
			end))
		end)
	end
	S.wait(0.55)
	if not isA then
		S.fx("Aura", r, CFrame.new(itemPos))
	end
	caption(root, it, 30)
	-- idle sparkles around the item
	local acc = 0
	table.insert(S.conns, RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc > (mythic and 0.22 or 0.45) then
			acc = 0
			sparkles(root, Vector2.new(0.5 + (math.random() - 0.5) * 0.25, 0.42 + (math.random() - 0.5) * 0.2), bgOf(r)[1], 2, 25, 0.12)
		end
	end))
	hint(root, 90, S.conns)
	S.hold(CaseOpening.Hold[r] or 3.5)
	outro(S)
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
		local variant = opts.variant or CaseOpening.Variant
		task.spawn(function()
			local ok, err = pcall(run, S, result, variant == "A" and "A" or "B")
			if not ok then
				warn("[CaseOpening] " .. tostring(err))
			end
			S.finish()
		end)
	end)
end

return CaseOpening
