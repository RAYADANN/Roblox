--!nonstrict
-- LobbyInteract (Snowboard ui, 11.11): walk up to a lobby building → its window opens (LOCKER / SHOP / DAILY / BOARDS).
-- Zones = Parts tagged `LobbyInteract` with attribute `Opens` = window id (ui/windows/Registry) and optional `Label`.
-- Missing zones are built from workspace.Lobby (Huts.Hut_X.Doormat, Showcase.Deck) and tagged, so it works without Studio edits.
--   * enter a zone (Lobby phase, no other window open) → WindowStore.open(Opens), ONCE per entry;
--   * leave the zone → closes the window if THIS zone opened it;
--   * ProximityPrompt «Open» on every zone (E on PC, button on phone) for opening by hand;
--   * BillboardGui sign over the counter, visible within HINT_DIST;
--   * nothing works outside the Lobby phase (run / countdown / results): inside flags reset, prompts off.
-- v8 (11.11): two shops — Opens = "CashShop" (the SHOP hut: Cash goods) and Opens = "Shop" (ROBUX SHOP: the Robux
-- showcase zones with Section / Product). Any Registry window id works; the fallback hut zone uses "CashShop".
-- LobbyInteract.Start(playerGui) → stop()
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Style = require(ui.util.Style)
local WindowStore = require(ui.WindowStore)
local Registry = require(ui.windows.Registry)

local LobbyInteract = {}

local TAG = "LobbyInteract"
local POLL = 0.12 -- s between zone checks
local HINT_DIST = 48 -- studs: counter sign visible
local PROMPT_DIST = 16
local ZONE_SIZE = Vector3.new(24, 14, 24) -- ~12 studs from the counter centre
local SIGN_H = 7.5

-- fallback layout: id → how to find the counter (used only when the zone Part does not exist)
local HUTS = {
	{ opens = "Locker", label = "LOCKER", hut = "Hut_LOCKER", color = Color3.fromRGB(110, 190, 255) },
	{ opens = "CashShop", label = "SHOP", hut = "Hut_SHOP", color = Color3.fromRGB(255, 205, 80) }, -- v8: the hut sells for Cash
	{ opens = "Daily", label = "DAILY", hut = "Hut_DAILY", color = Color3.fromRGB(255, 120, 190) },
}
local COLOR = {
	Locker = HUTS[1].color,
	CashShop = HUTS[2].color,
	Shop = Color3.fromRGB(120, 235, 110), -- v8: Robux showcase zones (green = ROBUX SHOP)
	Daily = HUTS[3].color,
	Boards = Color3.fromRGB(255, 120, 190),
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function makeZone(parent: Instance, name: string, cf: CFrame, opens: string, label: string)
	local z = new("Part", {
		Name = name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = ZONE_SIZE,
		CFrame = cf,
	}, parent)
	z:SetAttribute("Opens", opens)
	z:SetAttribute("Label", label)
	CollectionService:AddTag(z, TAG)
	return z
end

-- builds the zones that are not in the place yet (client-side, local)
local function buildMissing(have: { [string]: boolean })
	local lobby = workspace:FindFirstChild("Lobby")
	if not lobby then
		return
	end
	local huts = lobby:FindFirstChild("Huts")
	for _, h in HUTS do
		local model = huts and huts:FindFirstChild(h.hut)
		local mat = model and model:FindFirstChild("Doormat")
		if not have[h.opens] and mat and mat:IsA("BasePart") then
			makeZone(lobby, "Zone_" .. h.opens, CFrame.new(mat.Position + Vector3.new(0, ZONE_SIZE.Y / 2 - 0.5, 0)), h.opens, h.label)
		end
	end
	local show = lobby:FindFirstChild("Showcase")
	local deck = show and show:FindFirstChild("Deck")
	if not have.Boards and deck and deck:IsA("BasePart") then
		-- Deck faces the cliff wall; the visitor stands on its front side (+LookVector)
		local pos = deck.Position + deck.CFrame.LookVector * 5 + Vector3.new(0, ZONE_SIZE.Y / 2, 0)
		makeZone(lobby, "Zone_Boards", CFrame.new(pos) * (deck.CFrame - deck.Position), "Boards", "BOARDS")
	end
end

local function buildSign(zone: BasePart, opens: string, label: string)
	local color = COLOR[opens] or Color3.fromRGB(120, 200, 255)
	-- v7 shop: product showcase zones (attribute Product, e.g. the PREMIUM BOARDS pedestals) — a smaller sign higher up,
	-- not drawn over the board model (no AlwaysOnTop), so the spinning board stays visible up close
	local product = zone:GetAttribute("Product") ~= nil
	local gui = new("BillboardGui", {
		Name = "LobbyHint",
		Adornee = zone,
		Size = if product then UDim2.fromOffset(140, 46) else UDim2.fromOffset(190, 70),
		StudsOffsetWorldSpace = Vector3.new(0, if product then zone.Size.Y / 2 + 3 else SIGN_H - zone.Size.Y / 2, 0), -- product: 3 studs above the zone top
		MaxDistance = HINT_DIST,
		LightInfluence = 0,
		AlwaysOnTop = not product,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, zone)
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
		Text = label,
		TextScaled = true,
		FontFace = Style.Font,
		TextColor3 = Color3.new(1, 1, 1),
	}, plate)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, t)
	new("UIStroke", { Color = Color3.fromRGB(15, 18, 36), Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, t)
	return gui
end

function LobbyInteract.Start(playerGui)
	local zones = {} -- zone Part → state
	local conns = {}
	local alive = true
	local acc = 0

	local function inLobby()
		return Bridge.Run.Phase() == "Lobby"
	end

	local function setup(part: Instance)
		if zones[part] or not part:IsA("BasePart") then
			return
		end
		local opens = part:GetAttribute("Opens")
		if type(opens) ~= "string" or not Registry[opens] then
			warn("[LobbyInteract] zone " .. part:GetFullName() .. ": bad Opens = " .. tostring(opens))
			return
		end
		local label = part:GetAttribute("Label") or string.upper(opens)
		local prompt = new("ProximityPrompt", {
			Name = "OpenPrompt",
			ActionText = "Open",
			ObjectText = label,
			KeyboardKeyCode = Enum.KeyCode.E,
			HoldDuration = 0,
			MaxActivationDistance = PROMPT_DIST,
			RequiresLineOfSight = false,
			Style = Enum.ProximityPromptStyle.Default,
			Enabled = inLobby(),
		}, part)
		-- v7: Section / Product attributes → the window opens on that tab with the product highlighted
		local args = { section = part:GetAttribute("Section"), product = part:GetAttribute("Product") }
		local st = { opens = opens, args = args, inside = false, openedByMe = false, prompt = prompt, sign = buildSign(part, opens, label) }
		zones[part] = st
		table.insert(
			conns,
			prompt.Triggered:Connect(function()
				if inLobby() then
					st.openedByMe = true
					WindowStore.open(opens, args)
				end
			end)
		)
	end

	local function teardown(part: Instance)
		local st = zones[part]
		if st then
			zones[part] = nil
			if st.prompt then
				st.prompt:Destroy()
			end
			if st.sign then
				st.sign:Destroy()
			end
		end
	end

	for _, p in CollectionService:GetTagged(TAG) do
		setup(p)
	end
	table.insert(conns, CollectionService:GetInstanceAddedSignal(TAG):Connect(setup))
	table.insert(conns, CollectionService:GetInstanceRemovedSignal(TAG):Connect(teardown))

	-- fill the gaps from the Lobby model (it may stream in a moment after the join)
	task.spawn(function()
		for _ = 1, 6 do
			if not alive then
				return
			end
			local have = {}
			for _, st in zones do
				have[st.opens] = true
			end
			buildMissing(have)
			for _, p in CollectionService:GetTagged(TAG) do
				setup(p)
			end
			local n = 0
			for _ in zones do
				n += 1
			end
			if n >= 4 then
				return
			end
			task.wait(2)
		end
	end)

	local function resetAll()
		for _, st in zones do
			st.inside, st.openedByMe = false, false
		end
	end

	local function refreshPrompts()
		local on = inLobby() and not WindowStore.isOpen()
		for _, st in zones do
			st.prompt.Enabled = on
			st.sign.Enabled = inLobby()
		end
	end

	table.insert(
		conns,
		Bridge.Run.PhaseChanged:Connect(function()
			if not inLobby() then
				resetAll()
			end
			refreshPrompts()
		end)
	)
	table.insert(
		conns,
		WindowStore.changed:Connect(function(id)
			if id == nil then
				for _, st in zones do
					st.openedByMe = false
				end
			end
			refreshPrompts()
		end)
	)

	table.insert(
		conns,
		RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < POLL then
				return
			end
			acc = 0
			if not inLobby() then
				return
			end
			local char = Players.LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then
				return
			end
			for part, st in zones do
				local rel = part.CFrame:PointToObjectSpace(root.Position)
				local half = part.Size / 2
				local inside = math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
				if inside and not st.inside then
					st.inside = true
					if not WindowStore.isOpen() then -- one window at a time; never steal focus from another one
						st.openedByMe = true
						WindowStore.open(st.opens, st.args)
					end
				elseif not inside and st.inside then
					st.inside = false
					if st.openedByMe and WindowStore.isOpen(st.opens) then
						WindowStore.close(st.opens)
					end
					st.openedByMe = false
				end
			end
		end)
	)

	return function()
		alive = false
		for _, c in conns do
			c:Disconnect()
		end
		for part in zones do
			teardown(part)
		end
	end
end

return LobbyInteract
