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
-- LobbyInteract.Start(playerGui) → stop()
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ui = script.Parent.Parent
local Bridge = require(ui.Bridge) :: any
local Style = require(ui.util.Style) :: any
local WindowStore = require(ui.WindowStore)
local Registry = require(ui.windows.Registry) :: any

local LobbyInteract = {}

local CONFIG = {
	TAG = "LobbyInteract",
	POLL = 0.1, -- s between zone checks (~10 Hz)
	EXIT_MARGIN = 1.5, -- studs: the box is grown by this for the exit test (no flicker on the border)
	CLOSE_ON_EXIT = false, -- true → leaving the zone closes the window it opened
	HINT_DIST = 48, -- studs: hint sign visible
	SIGN_H = 7.5, -- studs above the zone centre (non-product zones)
}
LobbyInteract.CONFIG = CONFIG

local COLOR: { [string]: Color3 } = {
	Locker = Color3.fromRGB(110, 190, 255),
	CashShop = Color3.fromRGB(255, 205, 80),
	Shop = Color3.fromRGB(120, 235, 110), -- ROBUX SHOP
	Daily = Color3.fromRGB(255, 120, 190),
	Boards = Color3.fromRGB(255, 120, 190),
}

type ZoneState = { inside: boolean, prime: boolean, openedId: string?, sign: BillboardGui?, conn: RBXScriptConnection? }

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

	local function refreshSign(part: BasePart, st: ZoneState)
		if st.sign then
			st.sign:Destroy()
			st.sign = nil
		end
		local opens = opensOf(part)
		if opens then
			st.sign = buildSign(part, opens, signs)
			st.sign.Enabled = inLobby()
		else
			warn("[LobbyInteract] zone " .. part:GetFullName() .. ": bad Opens = " .. tostring(part:GetAttribute("Opens")))
		end
	end

	local function setup(inst: Instance)
		if not inst:IsA("BasePart") or zones[inst] then
			return
		end
		local part = inst :: BasePart
		local st: ZoneState = { inside = false, prime = true, openedId = nil, sign = nil, conn = nil }
		zones[part] = st
		refreshSign(part, st)
		-- builder may change Opens / Label / Product live → rebuild the sign
		st.conn = part.AttributeChanged:Connect(function(name)
			if name == "Opens" or name == "Label" or name == "Product" then
				refreshSign(part, st)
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
					if not priming and opens and not WindowStore.isOpen() then -- never duplicate / replace a window
						st.openedId = opens
						WindowStore.open(opens, { section = part:GetAttribute("Section"), product = part:GetAttribute("Product") })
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
