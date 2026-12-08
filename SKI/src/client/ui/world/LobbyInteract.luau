--!strict
-- LobbyInteract (Snowboard ui, v2 zones 11.11): step INTO a lobby zone → its window opens (SHOP / ROBUX SHOP / LOCKER / DAILY / BOARDS …).
-- Single source of truth = zone Parts in workspace (builder: workspace.Lobby.Zone_<Name>) tagged `LobbyInteract`:
--   Opens   (string, required) — window id from ui/windows/Registry ("CashShop", "Shop", "Locker", "Daily", "Boards", …)
--   Section (optional) / Product (optional) — passed to the window as args { section, product }
--   Label   (optional) — text of the hint sign over the zone (default = upper(Opens))
-- Code never depends on zone positions: tag + attributes only; zones that appear later (streaming, builder edits) are
-- picked up via CollectionService signals; attributes / CFrame / Size are re-read on every check.
-- Rules (Daniil 11.11: «открывается на расстоянии, иногда лагает — открывать по входу в зону»):
--   * trigger = HumanoidRootPart position inside the zone box (OBB: CFrame:PointToObjectSpace vs Size/2), polled ~10 Hz;
--     no ProximityPrompt, no Touched;
--   * opens ONCE per entry; re-arms only after exit (hysteresis: exit = outside the box grown by EXIT_MARGIN);
--   * a window already open (any id) → do not open / replace;
--   * leaving the zone does NOT close the window (player closes it, like top games) — CLOSE_ON_EXIT flag;
--   * outside the Lobby phase zones are off; on (re)entering Lobby / respawn the current state is primed without
--     opening, so spawning inside a zone never pops a window.
--   * v9 direct buy (Daniil 16:31 «подхожу к доске — перекидывает в магазин, этого не должно быть»): a zone whose
--     `Product` is a ProductConfig key (lobby PREMIUM BOARDS / Secret Case) does NOT open a window. Instead a
--     ProximityPrompt «BUY <name> — R$ <price>» sits on the item (DiscTop, else the zone), E / tap, HoldDuration 0;
--     triggered → the same Robux path as the shop button (RunClient.BuyProduct → MarketplaceService prompt).
--     Owned (one-time goods) → prompt hidden, sign «OWNED». Product Id = 0 (not created in Roblox yet) → toast
--     «Product not set up yet» + warn (no free Studio grant from the lobby).
--   * v10 (Daniil 16:44): cases are the exception — a `Product` = "Case.*" zone (Secret Case) is NOT direct-buy:
--     stepping in opens its window (ROBUX SHOP, Section "Cases", product → Secret Case card glows), no prompt.
-- LobbyInteract.Start(playerGui) → stop()
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ui = script.Parent.Parent
local Bridge = require(ui.Bridge) :: any
local Style = require(ui.util.Style) :: any
local WindowStore = require(ui.WindowStore)
local Registry = require(ui.windows.Registry) :: any
local Toast = require(ui.components.Toast) :: any
local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig")) :: any

local LobbyInteract = {}

local CONFIG = {
	TAG = "LobbyInteract",
	POLL = 0.1, -- s between zone checks (~10 Hz)
	EXIT_MARGIN = 1.5, -- studs: the box is grown by this for the exit test (no flicker on the border)
	CLOSE_ON_EXIT = false, -- true → leaving the zone closes the window it opened
	HINT_DIST = 48, -- studs: hint sign visible
	SHOW_SIGNS = false, -- v12: hint signs over zones off (Daniil 12.11)
	SIGN_H = 7.5, -- studs above the zone centre (non-product zones)
	PROMPT_DIST = 12, -- studs: direct-buy ProximityPrompt activation distance
	PROMPT_PART = "DiscTop", -- sibling part the prompt sits on (fallback: the zone part)
}
LobbyInteract.CONFIG = CONFIG

local COLOR: { [string]: Color3 } = {
	Locker = Color3.fromRGB(110, 190, 255),
	CashShop = Color3.fromRGB(255, 205, 80),
	Shop = Color3.fromRGB(120, 235, 110), -- ROBUX SHOP
	Daily = Color3.fromRGB(255, 120, 190),
	Boards = Color3.fromRGB(255, 120, 190),
}

type ZoneState = {
	inside: boolean,
	prime: boolean,
	openedId: string?,
	sign: BillboardGui?,
	conn: RBXScriptConnection?,
	prompt: ProximityPrompt?,
	promptKey: string?,
}

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o: any = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function opensOf(part: BasePart): string?
	local opens = part:GetAttribute("Opens")
	if type(opens) == "string" and Registry[opens] then
		return opens
	end
	return nil
end

local function buildSign(zone: BasePart, opens: string, parent: Instance): BillboardGui
	local label = zone:GetAttribute("Label")
	local text = if type(label) == "string" then label else string.upper(opens)
	local color = COLOR[opens] or Color3.fromRGB(120, 200, 255)
	-- product showcase zones (Product attribute): smaller sign above the zone top, not over the spinning model
	local product = zone:GetAttribute("Product") ~= nil
	local gui = new("BillboardGui", {
		Name = "LobbyHint_" .. zone.Name,
		Adornee = zone,
		Size = if product then UDim2.fromOffset(140, 46) else UDim2.fromOffset(190, 70),
		StudsOffsetWorldSpace = Vector3.new(0, if product then zone.Size.Y / 2 + 3 else CONFIG.SIGN_H - zone.Size.Y / 2, 0),
		MaxDistance = CONFIG.HINT_DIST,
		LightInfluence = 0,
		AlwaysOnTop = not product,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, parent)
	local plate = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 0.8),
		BackgroundColor3 = Color3.fromRGB(24, 30, 52),
		BackgroundTransparency = 0.15,
	}, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, plate)
	new("UIStroke", { Color = color, Thickness = 3 }, plate)
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = text,
		TextScaled = true,
		FontFace = Style.Font,
		TextColor3 = Color3.new(1, 1, 1),
	}, plate)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, t)
	new("UIStroke", { Color = Color3.fromRGB(15, 18, 36), Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return gui
end

-- v9: Product attribute that is a real ProductConfig key → direct-buy zone (v10: except cases → open the shop)
local function productOf(part: BasePart): string?
	local key = part:GetAttribute("Product")
	if type(key) == "string" and string.sub(key, 1, 5) ~= "Case." and ProductConfig.Get(key) then
		return key
	end
	return nil
end

local function productName(key: string): string
	local kind, id = string.match(key, "^(%w+)%.(%w+)")
	local Cfg = Bridge.Cfg
	if kind == "Board" and Cfg and Cfg.Boards then
		local ok, b = pcall(function()
			for _, x in Cfg.Boards.List do
				if x.Id == id then
					return x
				end
			end
			return nil
		end)
		if ok and b then
			return b.Name
		end
	elseif kind == "Case" and Cfg and Cfg.Cases and Cfg.Cases.ById[id] then
		return Cfg.Cases.ById[id].Name
	elseif kind == "Pass" then
		return id .. " Pass"
	end
	return id or key
end

-- one-time goods the player already has (cases / Cash packs are never "owned")
local function owned(key: string): boolean
	local p = ProductConfig.Get(key)
	if not (p and p.OneTime) then
		return false
	end
	local Store = Bridge.Store
	local d = Store.Data
	if not d then
		return false
	end
	local kind, id = string.match(key, "^(%w+)%.(%w+)")
	if kind == "Board" then
		return Store.Owns(id)
	elseif kind == "Item" then
		return Store.OwnsItem(id)
	elseif kind == "Bundle" then
		return table.find(d.bundles or {}, id) ~= nil
	elseif kind == "Pass" then
		local field = ({ VIP = "vip", CashX2 = "cashX2", XpX2 = "xpX2" })[id]
		return field ~= nil and d[field] == true
	elseif kind == "Weekly" then
		return Store.Owns(id) or Store.OwnsItem(id)
	end
	return false
end

local function buy(key: string)
	local p = ProductConfig.Get(key)
	if not p then
		return
	end
	if p.Id == 0 then
		warn(("[LobbyInteract] direct buy %s: product id = 0 (not set up in Roblox yet)"):format(key))
		Toast.show("Product not set up yet", "info")
		return
	end
	print(("[LobbyInteract] direct buy %s (id %d)"):format(key, p.Id))
	Bridge.Run.BuyProduct(key)
end

-- OBB test: point within the part's box grown by `grow` studs on every side
local function inBox(part: BasePart, p: Vector3, grow: number): boolean
	local rel = part.CFrame:PointToObjectSpace(p)
	local h = part.Size / 2
	return math.abs(rel.X) <= h.X + grow and math.abs(rel.Y) <= h.Y + grow and math.abs(rel.Z) <= h.Z + grow
end

function LobbyInteract.Start(playerGui: Instance): () -> ()
	local zones: { [BasePart]: ZoneState } = {}
	local conns: { RBXScriptConnection } = {}
	local acc = 0
	local signs = new("Folder", { Name = "LobbyInteractSigns" }, playerGui)

	local function inLobby(): boolean
		return Bridge.Run.Phase() == "Lobby"
	end

	-- next check only records inside/outside for every zone, never opens (spawn / phase change)
	local function primeAll()
		for _, st in zones do
			st.prime = true
		end
	end

	-- v9: direct-buy prompt on the item (product zones only)
	local function updatePrompt(part: BasePart, st: ZoneState)
		local key = st.promptKey
		local pr = st.prompt
		if not (key and pr) then
			return
		end
		local has = owned(key)
		pr.Enabled = inLobby() and not has
		if st.sign then
			local t = st.sign:FindFirstChildWhichIsA("TextLabel", true)
			if t then
				local label = part:GetAttribute("Label")
				t.Text = if has then "OWNED" elseif type(label) == "string" then label else "BUY"
			end
		end
	end

	local function refreshPrompt(part: BasePart, st: ZoneState)
		if st.prompt then
			st.prompt:Destroy()
			st.prompt, st.promptKey = nil, nil
		end
		local key = productOf(part)
		if not key then
			return
		end
		local p = ProductConfig.Get(key)
		local host = part.Parent and part.Parent:FindFirstChild(CONFIG.PROMPT_PART)
		local pr: ProximityPrompt = new("ProximityPrompt", {
			Name = "LobbyBuyPrompt",
			ActionText = ("BUY %s — \u{E002} %d"):format(productName(key), p.PriceR), -- v11: Robux glyph (system prompt font draws it) instead of «R$»
			ObjectText = "PREMIUM BOARD",
			KeyboardKeyCode = Enum.KeyCode.E,
			GamepadKeyCode = Enum.KeyCode.ButtonX,
			HoldDuration = 0,
			MaxActivationDistance = CONFIG.PROMPT_DIST,
			RequiresLineOfSight = false,
			ClickablePrompt = true,
			Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton,
		}, if host and host:IsA("BasePart") then host else part)
		pr.Triggered:Connect(function()
			if st.promptKey then
				buy(st.promptKey)
			end
		end)
		st.prompt, st.promptKey = pr, key
		updatePrompt(part, st)
	end

	local function refreshSign(part: BasePart, st: ZoneState)
		if st.sign then
			st.sign:Destroy()
			st.sign = nil
		end
		local opens = opensOf(part)
		if opens then
			-- lead 12.11 (Daniil: «отвлекает»): no hint signs over shop-bench / BOARDS zones (benches have their own signs);
			-- v12 (Daniil 12.11 14:54): no «TAP TO BUY» signs over product showcases either — the buy ProximityPrompt stays.
			-- Signs are off everywhere; buildSign kept for a possible return (CONFIG.SHOW_SIGNS).
			if CONFIG.SHOW_SIGNS and part:GetAttribute("Product") ~= nil then
				st.sign = buildSign(part, opens, signs)
				st.sign.Enabled = inLobby()
			end
		else
			warn("[LobbyInteract] zone " .. part:GetFullName() .. ": bad Opens = " .. tostring(part:GetAttribute("Opens")))
		end
	end

	local function setup(inst: Instance)
		if not inst:IsA("BasePart") or zones[inst] then
			return
		end
		local part = inst :: BasePart
		local st: ZoneState = { inside = false, prime = true, openedId = nil, sign = nil, conn = nil, prompt = nil, promptKey = nil }
		zones[part] = st
		refreshSign(part, st)
		refreshPrompt(part, st)
		-- builder may change Opens / Label / Product live → rebuild the sign
		st.conn = part.AttributeChanged:Connect(function(name)
			if name == "Opens" or name == "Label" or name == "Product" then
				refreshSign(part, st)
				refreshPrompt(part, st)
			end
		end)
	end

	local function teardown(inst: Instance)
		local st = zones[inst :: BasePart]
		if st then
			zones[inst :: BasePart] = nil
			if st.conn then
				st.conn:Disconnect()
			end
			if st.sign then
				st.sign:Destroy()
			end
			if st.prompt then
				st.prompt:Destroy()
			end
		end
	end

	for _, p in CollectionService:GetTagged(CONFIG.TAG) do
		setup(p)
	end
	table.insert(conns, CollectionService:GetInstanceAddedSignal(CONFIG.TAG):Connect(setup))
	table.insert(conns, CollectionService:GetInstanceRemovedSignal(CONFIG.TAG):Connect(teardown))
	table.insert(conns, Players.LocalPlayer.CharacterAdded:Connect(primeAll))

	table.insert(
		conns,
		Bridge.Run.PhaseChanged:Connect(function()
			local on = inLobby()
			primeAll()
			for _, st in zones do
				if not on then
					st.inside, st.openedId = false, nil
				end
				if st.sign then
					st.sign.Enabled = on
				end
			end
			for part, st in zones do
				updatePrompt(part, st)
			end
		end)
	)
	-- v9: purchase / data sync → OWNED state of the direct-buy prompts
	table.insert(
		conns,
		Bridge.Store.DataChanged:Connect(function()
			for part, st in zones do
				updatePrompt(part, st)
			end
		end)
	)
	table.insert(
		conns,
		WindowStore.changed:Connect(function(id)
			for _, st in zones do
				if st.openedId and st.openedId ~= id then
					st.openedId = nil -- our window was closed / replaced
				end
			end
		end)
	)

	local function check()
		if not inLobby() then
			return
		end
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (root and root:IsA("BasePart")) then
			return
		end
		local pos = root.Position
		for part, st in zones do
			if not part.Parent then
				continue
			end
			local priming = st.prime -- a new / streamed-in zone or a fresh spawn: record state only
			st.prime = false
			if not st.inside then
				if inBox(part, pos, 0) then
					st.inside = true
					local opens = opensOf(part)
					-- v9: direct-buy zones never open a window (prompt instead); v10: Case.* zones open the shop
					if not priming and opens and not st.promptKey and not WindowStore.isOpen() then -- never duplicate / replace a window
						st.openedId = opens
						WindowStore.from("LobbyZone").open(opens, { section = part:GetAttribute("Section"), product = part:GetAttribute("Product") })
					end
				end
			elseif not inBox(part, pos, CONFIG.EXIT_MARGIN) then
				st.inside = false
				if CONFIG.CLOSE_ON_EXIT and st.openedId and WindowStore.isOpen(st.openedId) then
					WindowStore.close(st.openedId)
				end
				st.openedId = nil
			end
		end
	end

	table.insert(
		conns,
		RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= CONFIG.POLL then
				acc = 0
				check()
			end
		end)
	)

	return function()
		for _, c in conns do
			c:Disconnect()
		end
		for part in zones do
			teardown(part)
		end
		signs:Destroy()
	end
end

return LobbyInteract
