--!nonstrict
-- Cosmetics (Snowboard ui v4, 10.11): models for the LOCKER / case / level-up previews. Read-only: clones of
-- ReplicatedStorage.Assets (3d-gear: Assets.Gear.<Category>.<Id> Accessory | Folder Left/Right; Assets.BoardParts
-- Deck_<Board>_<Graphic> / Binding_<Id>; Assets.Boards.<Id>). Nothing is uploaded, nothing touches the server.
-- Names / rarities / slots always come from CosmeticConfig (Bridge.Cfg.Cosmetics) — Asset (or Id) = model name.
--   Cosmetics.list(slot) → items of a slot, rarity then name
--   Cosmetics.gear(item) → Model of the accessory (Handles posed as on a rider at the origin) | nil
--   Cosmetics.board(boardId, custom) → Model: board with the constructor applied (Deck_* + Binding_*) | placeholder
--   Cosmetics.rider(equipped) → Model: the player's character clone (game) or a block mannequin (stories), wearing
--                               `equipped` = { [slot] = id }
--   Cosmetics.fx(item) → Model: procedural look of an effect (trail streak / landing ring / uber sparks / finisher burst)
--   Cosmetics.model(item, ctx) → any of the above by the item's slot kind; Cosmetics.hasDeck(boardId, item)
--   Cosmetics.icon(item | id) → the item's flat icon (CosmeticConfig Icon, "rbxassetid://…") | nil (fx-icons 12.11)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Style = require(ui.util.Style)
local HeadFit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HeadFit"))

local Cosmetics = {}
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local rgb = Color3.fromRGB

local function cfg()
	return Bridge.Cfg.Cosmetics
end

local function assets(name: string): Instance?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	return a and a:FindFirstChild(name)
end

local function strip(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound")
			or d:IsA("Constraint") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
end

function Cosmetics.icon(it): string?
	if type(it) == "string" then
		it = cfg().ById[it]
	end
	local icon = it and it.Icon
	return if type(icon) == "string" and icon ~= "" then icon else nil
end

function Cosmetics.list(slot: string)
	local out = {}
	for _, it in cfg().List do
		if it.Slot == slot and it.Approved ~= false then -- vfx-cosmetics: Approved=false ждёт «да» Daniil
			table.insert(out, it)
		end
	end
	table.sort(out, function(a, b)
		local ra, rb = Style.RarityRank[a.Rarity] or 0, Style.RarityRank[b.Rarity] or 0
		if ra ~= rb then
			return ra < rb
		end
		return a.Name < b.Name
	end)
	return out
end

-- how the player gets an item that is not owned: "cash" | "robux" | "level" | "case" | "vip"
function Cosmetics.source(it, level: number)
	local s = it.Source
	if s == "Shop" then
		if it.Level and level < it.Level then
			return "level"
		end
		return "cash"
	elseif s == "Robux" then
		return "robux"
	elseif s == "Level" then
		return "level"
	elseif s == "VIP" then
		return "vip"
	end
	return "case"
end

---------------------------------------------------------------------------------------------------------------------
-- gear
local function findGear(it): Instance?
	local g = assets("Gear")
	if not g then
		return nil
	end
	return g:FindFirstChild(it.Asset or it.Id, true)
end

-- move a whole accessory so its attachment sits on `target` (world CFrame); welded children follow
local function pose(acc: Instance, target: CFrame)
	local h = acc:FindFirstChild("Handle")
	if not (h and h:IsA("BasePart")) then
		return
	end
	local att
	for _, c in h:GetChildren() do
		if c:IsA("Attachment") then
			att = c
			break
		end
	end
	local rel = {}
	for _, d in acc:GetDescendants() do
		if d:IsA("BasePart") and d ~= h then
			rel[d] = h.CFrame:ToObjectSpace(d.CFrame)
		end
	end
	local cf = if att then target * att.CFrame:Inverse() else target
	h.CFrame = cf
	for p, r in rel do
		p.CFrame = cf * r
	end
end

-- R15 body attachments relative to the HumanoidRootPart (3d_gear.md), used by the mannequin
local BODY = {
	HatAttachment = CFrame.new(0, 2.176, 0),
	FaceFrontAttachment = CFrame.new(0, 1.586, -0.581),
	NeckAttachment = CFrame.new(0, 1.049, 0),
	BodyBackAttachment = CFrame.new(0, -0.012, 0.502),
	LeftGripAttachment = CFrame.new(-1.5, -1.008, 0) * CFrame.Angles(-math.pi / 2, 0, 0),
	RightGripAttachment = CFrame.new(1.5, -1.008, 0) * CFrame.Angles(-math.pi / 2, 0, 0),
}

local function accessories(src: Instance): { Instance }
	if src:IsA("Accessory") then
		return { src }
	end
	local out = {}
	for _, d in src:GetDescendants() do
		if d:IsA("Accessory") then
			table.insert(out, d)
		end
	end
	return out
end

local function attName(acc: Instance): string?
	local h = acc:FindFirstChild("Handle")
	local a = h and h:FindFirstChildWhichIsA("Attachment")
	return a and a.Name
end

-- body attachment by name: on the body parts / mannequin root first (not inside the avatar's own accessories)
local function bodyAttachment(body: Model, name: string): Instance?
	for _, p in body:GetChildren() do
		if p:IsA("BasePart") then
			local a = p:FindFirstChild(name)
			if a then
				return a
			end
		end
	end
	return body:FindFirstChild(name, true)
end

-- dress `body` (Model with attachments named like R15) with gear item `it`
local function wear(body: Model, it)
	local src = findGear(it)
	if not src then
		return false
	end
	local c = src:Clone()
	strip(c)
	for _, acc in accessories(c) do
		local name = attName(acc)
		if it.Slot == "Head" and acc:IsA("Accessory") then
			-- поверх шляпы/волос аватара, как на сервере (Util/Gear); лучи — по живому персонажу (клон анкерный, вне мира)
			local p = Bridge.Player
			local live = p and typeof(p) == "Instance" and p.Character or nil
			HeadFit.Prepare(body, acc, live)
		end
		local target = name and bodyAttachment(body, name)
		if target and target:IsA("Attachment") then
			pose(acc, target.WorldCFrame)
		end
	end
	c.Parent = body
	return true
end

function Cosmetics.gear(it): Model?
	local src = findGear(it)
	if not src then
		return nil
	end
	local m = Instance.new("Model")
	local c = src:Clone()
	strip(c)
	for _, acc in accessories(c) do
		local name = attName(acc)
		pose(acc, BODY[name or ""] or CFrame.new())
	end
	c.Parent = m
	return m
end

---------------------------------------------------------------------------------------------------------------------
-- rider
local function part(m: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = m
	return p
end

-- neutral mannequin (stories / no character): R15 proportions, snow-suit colours
local function mannequin(): Model
	local m = Instance.new("Model")
	m.Name = "Rider"
	local suit, pants, skin = rgb(90, 170, 235), rgb(34, 44, 78), rgb(236, 205, 180)
	local root = part(m, "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(), suit)
	root.Transparency = 1
	m.PrimaryPart = root
	local head = part(m, "Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.6, 0), skin)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1, 1, 1)
	mesh.Parent = head
	part(m, "UpperTorso", Vector3.new(2, 1.5, 1), CFrame.new(0, 0.28, 0), suit)
	part(m, "LowerTorso", Vector3.new(2, 0.5, 1), CFrame.new(0, -0.72, 0), pants)
	part(m, "LeftArm", Vector3.new(1, 2.1, 1), CFrame.new(-1.5, -0.04, 0), suit:Lerp(BLACK, 0.12))
	part(m, "RightArm", Vector3.new(1, 2.1, 1), CFrame.new(1.5, -0.04, 0), suit:Lerp(BLACK, 0.12))
	part(m, "LeftLeg", Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0), pants)
	part(m, "RightLeg", Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0), pants)
	for name, cf in BODY do
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = cf
		a.Parent = root
	end
	return m
end

local function characterClone(): Model?
	local p = Bridge.Player
	local char = p and typeof(p) == "Instance" and p.Character
	if not (char and char:FindFirstChild("HumanoidRootPart")) then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local ok, c = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not (ok and c) then
		return nil
	end
	for _, d in c:GetDescendants() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") ~= nil then
			d:Destroy()
		elseif d:IsA("Folder") and d:GetAttribute("SnowGear") ~= nil then
			d:Destroy()
		end
	end
	-- remove the board / anything that is not the body
	for _, d in c:GetChildren() do
		if d:IsA("Model") or d:IsA("Tool") then
			d:Destroy()
		end
	end
	local hum = c:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
		end
	end
	strip(c)
	local hrp = c:FindFirstChild("HumanoidRootPart")
	c.PrimaryPart = hrp
	-- stand upright at the origin, facing −Z
	c:PivotTo(CFrame.new())
	hrp.Transparency = 1
	return c
end

local function hideHats(): boolean
	local p = Bridge.Player
	return p ~= nil and typeof(p) == "Instance" and p:GetAttribute("Setting_HideHats") == true
end

-- equipped = { [slot] = id } (rider slots only are used)
function Cosmetics.rider(equipped): Model
	local body = characterClone() or mannequin()
	local C = cfg()
	for _, slot in C.RiderSlots do
		local id = equipped[slot]
		local it = id and id ~= "" and C.ById[id]
		if it then
			-- avatar hats/hair stay on (the helmet sits on top, as in the game); only the player's «Hide Hats» option
			-- hides them — exactly what client/HatHide does on the live character
			if slot == "Head" and hideHats() then
				for _, d in body:GetChildren() do
					if d:IsA("Accessory") and table.find(C.SlotHides[slot] or {}, d.AccessoryType) then
						d:Destroy()
					end
				end
			end
			wear(body, it)
		end
	end
	return body
end

---------------------------------------------------------------------------------------------------------------------
-- board + constructor
local function boardParts(): Instance?
	return assets("BoardParts")
end

-- the Deck_<board>_<graphic> model for this board and graphic item, or nil (no deck art for that board)
local function deckFor(boardId: string, it): Model?
	local bp = boardParts()
	if not bp then
		return nil
	end
	local key = it and (it.Asset or it.Id) or nil
	if key then
		local direct = bp:FindFirstChild(key, true)
		if direct and direct:IsA("Model") and (direct:GetAttribute("Board") == boardId) then
			return direct
		end
		local g = key:match("^Deck_[^_]+_(.+)$") or key:gsub("^Gfx", "")
		local byName = bp:FindFirstChild(("Deck_%s_%s"):format(boardId, g), true)
		if byName and byName:IsA("Model") then
			return byName
		end
		for _, d in bp:GetDescendants() do
			if d:IsA("Model") and d:GetAttribute("Kind") == "Graphic" and d:GetAttribute("Board") == boardId then
				local gr = d:GetAttribute("Graphic")
				if gr == g or gr == it.Name or ("Gfx" .. tostring(gr)) == it.Id then
					return d
				end
			end
		end
		return nil
	end
	-- any deck of this board (for bindings without a graphic)
	for _, d in bp:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("Kind") == "Graphic" and d:GetAttribute("Board") == boardId then
			return d
		end
	end
	return nil
end

function Cosmetics.hasDeck(boardId: string, it): boolean
	return deckFor(boardId, it) ~= nil
end

local function bindingFor(it): Model?
	local bp = boardParts()
	if not (bp and it) then
		return nil
	end
	local key = it.Asset or it.Id
	local m = bp:FindFirstChild(key, true) or bp:FindFirstChild("Binding_" .. (key:gsub("^Bind", "")), true)
	if m and m:IsA("Model") then
		return m
	end
	for _, d in bp:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("Kind") == "Binding" and (d:GetAttribute("DisplayName") == it.Name or d.Name == "Binding_" .. it.Name) then
			return d
		end
	end
	return nil
end

local function placeholderBoard(boardId: string): Model
	local b = Bridge.Cfg.Boards.ById[boardId]
	local c = Style.RarityColor(b and b.Rarity or "Common")
	local m = Instance.new("Model")
	local deck = part(m, "Deck", Vector3.new(1.5, 0.16, 5.6), CFrame.new(), c)
	m.PrimaryPart = deck
	for _, s in { -1, 1 } do
		local tip = part(m, "Tip", Vector3.new(1.5, 1.5, 0.16), CFrame.new(0, 0.05, s * 2.8) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(90)), c, Enum.PartType.Cylinder)
		tip.Size = Vector3.new(0.16, 1.5, 1.5)
	end
	part(m, "Stripe", Vector3.new(0.3, 0.02, 5), CFrame.new(0, 0.09, 0), WHITE)
	return m
end

-- custom = { graphic, edgeColor, bindings, sticker } (Store.BoardCustom shape; "" = default)
function Cosmetics.board(boardId: string, custom): Model
	custom = custom or {}
	local C = cfg()
	local gIt = custom.graphic and custom.graphic ~= "" and C.ById[custom.graphic] or nil
	local bIt = custom.bindings and custom.bindings ~= "" and C.ById[custom.bindings] or nil
	local eIt = custom.edgeColor and custom.edgeColor ~= "" and C.ById[custom.edgeColor] or nil
	local boards = assets("Skis") -- SKI: Assets.Boards → Assets.Skis
	local base = boards and boards:FindFirstChild(boardId)
	local m
	local deckSrc = (gIt or bIt) and deckFor(boardId, gIt)
	if deckSrc then
		m = deckSrc:Clone()
		strip(m)
		if not gIt and base then -- bindings only: keep the board's own art on the bare deck (same UV layout)
			local deck = m:FindFirstChild("Deck", true)
			local mesh = base:FindFirstChildWhichIsA("MeshPart", true)
			if deck and deck:IsA("MeshPart") and mesh then
				pcall(function()
					deck.TextureID = mesh.TextureID
				end)
			end
		end
		local bind = bindingFor(bIt) or bindingFor({ Id = "Binding_Classic", Name = "Classic" })
		if bind then
			local b = bind:Clone()
			strip(b)
			b:PivotTo(m:GetPivot())
			b.Parent = m
		end
	elseif base and base:IsA("Model") then
		m = base:Clone()
		strip(m)
	else
		m = placeholderBoard(boardId)
	end
	if eIt and eIt.Color then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and (d:GetAttribute("BoardSlot") == "Edge" or d.Name == "Edge") then
				d.Color = eIt.Color
			end
		end
	end
	return m
end

---------------------------------------------------------------------------------------------------------------------
-- effects: there are no effect models — a small procedural look per slot in the item's colour (rarity colour)
function Cosmetics.fx(it): Model
	local pv = assets("FxPreview") -- optional vfx models Assets.FxPreview.<Asset|Id>
	local src = pv and pv:FindFirstChild(it.Asset or it.Id)
	if src then
		local c = src:Clone()
		strip(c)
		if not c:IsA("Model") then
			local w = Instance.new("Model")
			c.Parent = w
			c = w
		end
		return c
	end
	local m = Instance.new("Model")
	local c = it.Color or Style.RarityColor(it.Rarity)
	local hi = c:Lerp(WHITE, 0.45)
	local board = Cosmetics.board(Bridge.Cfg.Boards.Default or "Ski01", nil)
	local slot = it.Slot
	if slot == "Trail" then
		board:PivotTo(CFrame.new(0, 0, 0))
		board.Parent = m
		for i = 1, 6 do
			local p = part(m, "Trail", Vector3.new(1.2 - i * 0.12, 0.12, 2.2), CFrame.new(0, 0.1, 2.8 + i * 2.1), if i % 2 == 1 then hi else c)
			p.Material = Enum.Material.Neon
			p.Transparency = 0.1 + i * 0.12
		end
	elseif slot == "Landing" then
		board:PivotTo(CFrame.new(0, 0.6, 0))
		board.Parent = m
		for i = 1, 3 do
			local r = part(m, "Ring", Vector3.new(0.12, 3 + i * 2.2, 3 + i * 2.2), CFrame.new(0, -0.2 + i * 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), if i == 1 then hi else c, Enum.PartType.Cylinder)
			r.Material = Enum.Material.Neon
			r.Transparency = 0.25 + i * 0.2
		end
	elseif slot == "UberFx" then
		board:PivotTo(CFrame.new())
		board.Parent = m
		local rng = Random.new(#it.Id)
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2
			local d = 2.2 + rng:NextNumber() * 1.6
			local p = part(m, "Spark", Vector3.one * (0.3 + rng:NextNumber() * 0.4), CFrame.new(math.cos(a) * d, 0.6 + rng:NextNumber() * 2.5, math.sin(a) * d) * CFrame.Angles(a, a * 2, 0), if i % 3 == 0 then hi else c)
			p.Material = Enum.Material.Neon
		end
	else -- CrashFinisher
		board:Destroy()
		local core = part(m, "Core", Vector3.one * 1.6, CFrame.new(), hi, Enum.PartType.Ball)
		core.Material = Enum.Material.Neon
		local rng = Random.new(#it.Id + 7)
		for i = 1, 16 do
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 1), rng:NextNumber(-1, 1)).Unit
			local p = part(m, "Shard", Vector3.new(0.35, 0.35, 1.2), CFrame.lookAt(dir * 3, dir * 6), if i % 2 == 0 then hi else c)
			p.Material = Enum.Material.Neon
		end
	end
	return m
end

---------------------------------------------------------------------------------------------------------------------
-- one entry point for cards: ctx = { board = boardId } for board parts
function Cosmetics.model(it, ctx): Model?
	local kind = cfg().SlotKind(it.Slot)
	if kind == "Rider" then
		return Cosmetics.gear(it)
	elseif kind == "Fx" then
		return Cosmetics.fx(it)
	elseif kind == "Board" then
		local board = ctx and ctx.board or Bridge.Cfg.Boards.Default or "Ski01"
		local custom = {}
		if it.Slot == "Graphic" then
			custom.graphic = it.Id
		elseif it.Slot == "Bindings" then
			custom.bindings = it.Id
		elseif it.Slot == "EdgeColor" then
			custom.edgeColor = it.Id
		end
		if it.Slot == "Graphic" and not deckFor(board, it) then
			-- show it on a board that has the art
			for _, b in { "Ski01", "Ski02" } do
				if deckFor(b, it) then
					return Cosmetics.board(b, custom)
				end
			end
		end
		return Cosmetics.board(board, custom)
	end
	return nil
end

return Cosmetics
