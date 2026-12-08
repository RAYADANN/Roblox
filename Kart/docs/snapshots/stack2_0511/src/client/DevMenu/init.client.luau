--!nonstrict
-- DevMenu (client, ui, Studio only): key M — pick one of 8 cars (3D preview, 5 stat bars + perk) and a deck of
-- 4 cards out of 7 (rarity frames, 3D icons). Tab VFX: a button per card/common effect (played locally, vfx agent). «APPLY»: deck → Remotes.SetDeck:FireServer("A,B,C,D") (coder-combat),
-- car → Remotes.SetCar:FireServer(carName) — TODO(coder-kart): server sets Player SelectedCar and respawns the kart.
-- A missing remote is reported in the menu and the output; nothing else breaks.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = script.Parent:WaitForChild("Hud")
local Theme = require(Hud:WaitForChild("Theme"))
local Ui = require(Hud:WaitForChild("Ui"))
local Icons = require(Hud:WaitForChild("Icons"))
local KartConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("KartConfig"))

local player = Players.LocalPlayer
local CARS = KartConfig.CarOrder
local W, H = 1160, 760

local selectedCar = player:GetAttribute("SelectedCar") or KartConfig.DefaultCar
local selectedDeck = {}
do
	local d = player:GetAttribute("Deck")
	local list = type(d) == "string" and d ~= "" and string.split(d, ",") or { "MachineGun", "FrostCannon", "HomingRockets", "BlackHole" }
	for _, id in list do
		selectedDeck[id] = true
	end
end

-- [stat] = { label, getter, lo, hi, fmt, colour }; hi = "best" end of the bar
local STATS = {
	{ "SPEED", "MaxSpeed", 55, 82, "%d", Theme.Cyan },
	{ "ACCEL", "Accel0to95", 2.2, 0.9, "%.1f s", Theme.Green },
	{ "HANDLING", "Handling", 0.5, 5, "%d", Theme.Yellow },
	{ "ARMOR", "MaxHP", 60, 210, "%d HP", Theme.Red },
	{ "MASS", "Mass", 0.5, 5, "%d", Theme.Bronze },
}
STATS = {} -- v4 (coder-kart, Daniil 04.11 «убери все статы»): every car drives the same → no stat bars

local gui = Instance.new("ScreenGui")
gui.Name = "DevMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local dim = Ui.Frame(gui, "Dim", UDim2.fromScale(1, 1), UDim2.new(), Theme.Ink, 0.45)
dim.Active = true
local panel = Ui.Panel(gui, "Panel", UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.5), Theme.Panel, 24)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
local scale = Instance.new("UIScale")
scale.Parent = panel
local function fit()
	local s = gui.AbsoluteSize
	scale.Scale = math.min(1.25, (s.X - 24) / W, (s.Y - 24) / H)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

Ui.Text(panel, "Title", "DEV MENU", UDim2.fromOffset(500, 50), UDim2.fromOffset(28, 14), Theme.White, Theme.Size.Big).TextXAlignment = Enum.TextXAlignment.Left

-- close button (also Esc / M)
local close = Instance.new("TextButton")
close.Name = "Close"
close.Text = "X"
close.FontFace = Theme.Font
close.TextSize = Theme.Size.Mid
close.TextColor3 = Theme.White
close.AutoButtonColor = false
close.BackgroundColor3 = Theme.Red
close.Size = UDim2.fromOffset(52, 52)
close.Position = UDim2.new(1, -66, 0, 14)
close.Parent = panel
Ui.Round(close, 14)
Ui.Stroke(close, 4, Theme.Ink)
Ui.Shade(close)

-- Cars ------------------------------------------------------------------------------------------------------
Ui.Text(panel, "CarsH", "CAR", UDim2.fromOffset(300, 30), UDim2.fromOffset(28, 74), Theme.Muted, Theme.Size.Small).TextXAlignment = Enum.TextXAlignment.Left
local carGrid = Ui.Frame(panel, "Cars", UDim2.fromOffset(560, 260), UDim2.fromOffset(28, 108), nil, 1)
local gl = Instance.new("UIGridLayout")
gl.CellSize = UDim2.fromOffset(132, 124)
gl.CellPadding = UDim2.fromOffset(10, 10)
gl.SortOrder = Enum.SortOrder.LayoutOrder
gl.Parent = carGrid

local statCard = Ui.Panel(panel, "Stats", UDim2.fromOffset(528, 260), UDim2.fromOffset(604, 108), Theme.PanelHi, 18)
local carName = Ui.Text(statCard, "Name", "", UDim2.fromOffset(340, 44), UDim2.fromOffset(20, 10), Theme.White, Theme.Size.Big, true)
carName.TextXAlignment = Enum.TextXAlignment.Left
local classPill = Ui.Panel(statCard, "Class", UDim2.fromOffset(130, 32), UDim2.new(1, -150, 0, 18), Theme.Cyan, 16)
local classText = Ui.Text(classPill, "T", "", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Tiny, true)
local bars = {}
for i, st in STATS do
	local y = 62 + (i - 1) * 32
	local l = Ui.Text(statCard, "L" .. i, st[1], UDim2.fromOffset(150, 26), UDim2.fromOffset(20, y), Theme.Muted, Theme.Size.Tiny)
	l.TextXAlignment = Enum.TextXAlignment.Left
	local track = Ui.Frame(statCard, "Track" .. i, UDim2.fromOffset(250, 18), UDim2.fromOffset(172, y + 4), Theme.Ink, 0.2)
	Ui.Round(track, 9)
	local fill = Ui.Frame(track, "Fill", UDim2.fromScale(0.5, 1), UDim2.new(), st[6], 0)
	Ui.Round(fill, 9)
	Ui.Shade(fill, 0, 0.3)
	local v = Ui.Text(statCard, "V" .. i, "", UDim2.fromOffset(90, 26), UDim2.fromOffset(430, y), Theme.White, Theme.Size.Tiny)
	v.TextXAlignment = Enum.TextXAlignment.Left
	bars[i] = { Fill = fill, Value = v }
end
local perkBox = Ui.Frame(statCard, "Perk", UDim2.new(1, -40, 0, 34), UDim2.new(0, 20, 1, -44), Theme.Ink, 0.35)
Ui.Round(perkBox, 10)
local perkText = Ui.Text(perkBox, "T", "", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), Theme.Gold, Theme.Size.Tiny, true)
perkText.TextXAlignment = Enum.TextXAlignment.Left
perkBox.Visible = false -- v4: perks off (KartConfig.PerksEnabled = false)

local carTiles = {}
local function carPreview(tile: Frame, car: string)
	local info = KartConfig.Cars[car]
	local roster = ReplicatedStorage:FindFirstChild("KartRoster") or workspace:FindFirstChild("_VehicleRoster")
	local src = roster and info and info.Path
	local inst = roster
	if src then
		for _, part in string.split(src, "/") do
			inst = inst and inst:FindFirstChild(part)
		end
	end
	if not inst or inst == roster or #inst:GetDescendants() == 0 then
		return -- not replicated (workspace roster streams out on the client): name only
	end
	local vf = Instance.new("ViewportFrame")
	vf.Name = "View"
	vf.BackgroundTransparency = 1
	vf.Size = UDim2.new(1, -8, 0, 84)
	vf.Position = UDim2.fromOffset(4, 4)
	vf.Ambient = Color3.fromRGB(170, 170, 190)
	vf.LightDirection = Vector3.new(-1, -1.4, -0.6)
	vf.Parent = tile
	local m = inst:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m.Parent = vf
	local cf, size
	if m:IsA("Model") then
		cf, size = m:GetBoundingBox()
	else
		cf, size = m.CFrame, m.Size
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local dist = size.Magnitude * 0.5 / math.tan(math.rad(15)) * 0.95
	cam.CFrame = CFrame.lookAt(cf.Position + (cf.LookVector * 0.8 + cf.RightVector * 0.7 + Vector3.new(0, 0.55, 0)).Unit * dist, cf.Position)
	cam.Parent = vf
	vf.CurrentCamera = cam
end

local function refreshCar()
	local c = KartConfig.Cars[selectedCar]
	if not c then
		return
	end
	carName.Text = selectedCar
	classText.Text = string.upper(Theme.ClassName[c.Class] or c.Class)
	classPill.BackgroundColor3 = Theme.ClassColor[c.Class] or Theme.Cyan
	for i, st in STATS do
		local v = c[st[2]] or 0
		local f = math.clamp((v - st[3]) / (st[4] - st[3]), 0.06, 1)
		Ui.Tween(bars[i].Fill, 0.25, { Size = UDim2.fromScale(f, 1) }, Enum.EasingStyle.Back)
		bars[i].Value.Text = st[5]:format(v)
	end
	perkText.Text = "PERK: " .. (Theme.PerkText[c.Perk] or tostring(c.Perk))
	for car, t in carTiles do
		local on = car == selectedCar
		t:FindFirstChildOfClass("UIStroke").Color = on and Theme.Gold or Theme.Ink
		t:FindFirstChildOfClass("UIStroke").Thickness = on and 5 or 3
		t.BackgroundColor3 = on and Theme.PanelHi:Lerp(Theme.Gold, 0.25) or Theme.PanelHi
	end
end

for i, car in CARS do
	local c = KartConfig.Cars[car]
	local tile = Instance.new("TextButton")
	tile.Name = car
	tile.Text = ""
	tile.AutoButtonColor = false
	tile.BackgroundColor3 = Theme.PanelHi
	tile.LayoutOrder = i
	tile.Parent = carGrid
	Ui.Round(tile, 14)
	Ui.Stroke(tile, 3, Theme.Ink)
	Ui.Shade(tile)
	local strip = Ui.Frame(tile, "Class", UDim2.new(1, -16, 0, 5), UDim2.new(0, 8, 1, -9), Theme.ClassColor[c.Class] or Theme.Cyan, 0)
	Ui.Round(strip)
	Ui.Text(tile, "N", car, UDim2.new(1, -10, 0, 24), UDim2.new(0, 5, 1, -36), Theme.White, Theme.Size.Tiny, true)
	carPreview(tile, car)
	carTiles[car] = tile
	tile.Activated:Connect(function()
		selectedCar = car
		Ui.Squash(tile)
		refreshCar()
	end)
	tile.MouseEnter:Connect(function()
		Ui.Tween(Ui.Scale(tile), 0.12, { Scale = 1.04 })
	end)
	tile.MouseLeave:Connect(function()
		Ui.Tween(Ui.Scale(tile), 0.12, { Scale = 1 })
	end)
end

-- Deck ------------------------------------------------------------------------------------------------------
local deckH = Ui.Text(panel, "DeckH", "", UDim2.fromOffset(400, 30), UDim2.fromOffset(28, 384), Theme.Muted, Theme.Size.Small)
deckH.TextXAlignment = Enum.TextXAlignment.Left
-- v8: 12 cards — the row scrolls sideways (tiles keep a readable width instead of shrinking)
local cardRow = Instance.new("ScrollingFrame")
cardRow.Name = "Cards"
cardRow.Size = UDim2.fromOffset(W - 56, 212)
cardRow.Position = UDim2.fromOffset(28, 412)
cardRow.BackgroundTransparency = 1
cardRow.BorderSizePixel = 0
cardRow.ScrollingDirection = Enum.ScrollingDirection.X
cardRow.AutomaticCanvasSize = Enum.AutomaticSize.X
cardRow.CanvasSize = UDim2.new()
cardRow.ScrollBarThickness = 6
cardRow.ScrollBarImageColor3 = Theme.Muted
cardRow.ElasticBehavior = Enum.ElasticBehavior.Never
cardRow.Parent = panel
local rowPad = Instance.new("UIPadding")
rowPad.PaddingTop = UDim.new(0, 8)
rowPad.PaddingRight = UDim.new(0, 16)
rowPad.Parent = cardRow
local cl = Instance.new("UIListLayout")
cl.FillDirection = Enum.FillDirection.Horizontal
cl.Padding = UDim.new(0, 10)
cl.SortOrder = Enum.SortOrder.LayoutOrder
cl.Parent = cardRow

local cardTiles = {}
local apply, applyText, toast
local function count(): number
	local n = 0
	for _, on in selectedDeck do
		if on then
			n += 1
		end
	end
	return n
end

local function refreshDeck()
	local n = count()
	deckH.Text = ("DECK  %d / 4"):format(n)
	deckH.TextColor3 = n == 4 and Theme.Green or Theme.Muted
	for id, t in cardTiles do
		local on = selectedDeck[id] == true
		local info = Theme.Card(id)
		local s = t:FindFirstChildOfClass("UIStroke")
		s.Color = on and Theme.White or Theme.Ink
		s.Thickness = on and 5 or 3
		t.Check.Visible = on
		t.BackgroundColor3 = on and info.Color:Lerp(Theme.Ink, 0.15) or info.Color:Lerp(Theme.Ink, 0.55)
		t.Face.BackgroundTransparency = on and 0 or 0.3
	end
	local ok = n == 4
	apply.BackgroundColor3 = ok and Theme.Green or Color3.fromRGB(110, 116, 140)
	applyText.Text = ok and "APPLY" or "PICK 4"
end

-- v5: 8 cards — tiles shrink to fit the row (was 146 for 7)
local TILE_W = 128 -- v8: fixed width, the row scrolls (12 cards)
for i, id in Theme.CardOrder do
	local info = Theme.Card(id)
	local t = Instance.new("TextButton")
	t.Name = id
	t.Text = ""
	t.AutoButtonColor = false
	t.Size = UDim2.fromOffset(TILE_W, 196)
	t.BackgroundColor3 = info.Color
	t.LayoutOrder = i
	t.Parent = cardRow
	Ui.Round(t, 16)
	Ui.Stroke(t, 3, Theme.Ink)
	Ui.Shade(t)
	local face = Ui.Frame(t, "Face", UDim2.new(1, -16, 0, 92), UDim2.fromOffset(8, 8), Color3.fromRGB(40, 46, 92), 0)
	Ui.Round(face, 12)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.fromRGB(110, 120, 200), Color3.fromRGB(30, 30, 70))
	g.Rotation = 90
	g.Parent = face
	Icons.Card(face, "Icon", UDim2.fromScale(1, 1), UDim2.new(), id)
	Ui.Text(t, "N", info.Name, UDim2.new(1, -12, 0, 26), UDim2.fromOffset(6, 104), Theme.White, Theme.Size.Tiny, true)
	Ui.Text(t, "R", string.upper(Theme.Rarity[info.Rarity].Name), UDim2.new(1, -12, 0, 16), UDim2.fromOffset(6, 130), info.Color:Lerp(Theme.White, 0.55), 14, true)
	local d = Ui.Text(t, "D", info.Description, UDim2.new(1, -14, 0, 40), UDim2.fromOffset(7, 148), Theme.White, 13, true)
	d.TextWrapped = true
	d.FontFace = Theme.FontBody
	local check = Ui.Circle(t, "Check", 32, UDim2.new(1, -24, 0, -8), Theme.Green, 3)
	Ui.Text(check, "T", "✓", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Small)
	cardTiles[id] = t
	t.Activated:Connect(function()
		if selectedDeck[id] then
			selectedDeck[id] = nil
		elseif count() < 4 then
			selectedDeck[id] = true
		else
			Ui.Shake(deckH, 8, 0.3)
			return
		end
		Ui.Squash(t)
		refreshDeck()
	end)
end

-- Apply -----------------------------------------------------------------------------------------------------
apply = Instance.new("TextButton")
apply.Name = "Apply"
apply.Text = ""
apply.AutoButtonColor = false
apply.Size = UDim2.fromOffset(260, 60)
apply.AnchorPoint = Vector2.new(1, 1)
apply.Position = UDim2.new(1, -28, 1, -20)
apply.BackgroundColor3 = Theme.Green
apply.Parent = panel
Ui.Round(apply, 18)
Ui.Stroke(apply, 4, Theme.Ink)
Ui.Shade(apply)
applyText = Ui.Text(apply, "T", "APPLY", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Mid)
toast = Ui.Text(panel, "Toast", "", UDim2.fromOffset(760, 30), UDim2.new(0, 28, 1, -56), Theme.Muted, Theme.Size.Tiny, true)
toast.TextXAlignment = Enum.TextXAlignment.Left

local function deckList(): { string }
	local list = {}
	for _, id in Theme.CardOrder do
		if selectedDeck[id] then
			table.insert(list, id)
		end
	end
	return list
end

apply.Activated:Connect(function()
	if count() ~= 4 then
		Ui.Shake(apply, 8, 0.3)
		return
	end
	Ui.Squash(apply)
	local list = deckList()
	player:SetAttribute("DevCar", selectedCar)
	player:SetAttribute("DevDeck", table.concat(list, ","))
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local setDeck = remotes and remotes:FindFirstChild("SetDeck")
	local setCar = remotes and remotes:FindFirstChild("SetCar")
	local done, missing = {}, {}
	if setDeck and setDeck:IsA("RemoteEvent") then
		setDeck:FireServer(table.concat(list, ","))
		table.insert(done, "deck")
	else
		table.insert(missing, "SetDeck")
	end
	if setCar and setCar:IsA("RemoteEvent") then
		setCar:FireServer(selectedCar)
		table.insert(done, "car")
	else
		table.insert(missing, "SetCar")
	end
	if #missing == 0 then
		toast.Text = "Applied: " .. selectedCar .. " + " .. table.concat(list, ", ")
		toast.TextColor3 = Theme.Green
	else
		toast.Text = (#done > 0 and ("Applied: " .. table.concat(done, ", ") .. ". ") or "") .. "Missing Remotes." .. table.concat(missing, ", ") .. " (TODO)"
		toast.TextColor3 = Theme.Yellow
		warn("[DevMenu] TODO: missing Remotes." .. table.concat(missing, ", "), selectedCar, table.concat(list, ","))
	end
	Ui.Pop(toast, 1.2, 0.2)
end)

-- VFX tab (vfx agent, Daniil 04.11): one button per effect, played LOCALLY via Shared.Fx -------------------------
-- Point = 25 studs ahead of the own kart on the floor; victim = nearest bot kart (else the own kart).
local vfxPage, tabs = nil, {}
do
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local okFx, Fx = pcall(require, Shared:WaitForChild("Fx"))
	local okCC, CardConfig = pcall(require, Shared:WaitForChild("CardConfig"))
	local Debris = game:GetService("Debris")
	local RunServiceL = game:GetService("RunService")

	local function own(): Model?
		local f = workspace:FindFirstChild("Karts")
		return f and f:FindFirstChild(tostring(player.UserId))
	end
	local function chassis(k: Model?): BasePart?
		local c = k and k:FindFirstChild("Chassis")
		return c and c:IsA("BasePart") and c or nil
	end
	local function frame(): (Vector3, Vector3)
		local c = chassis(own())
		if c then
			local look = c.CFrame.LookVector
			look = Vector3.new(look.X, 0, look.Z).Unit
			return c.Position, look
		end
		local cam = workspace.CurrentCamera.CFrame
		local look = Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z).Unit
		return cam.Position + look * 10, look
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local function floor(p: Vector3): Vector3
		local ex = {}
		for _, n in { "Karts", "Projectiles", "FxRuntime" } do
			local f = workspace:FindFirstChild(n)
			if f then table.insert(ex, f) end
		end
		rp.FilterDescendantsInstances = ex
		local hit = workspace:Raycast(p + Vector3.new(0, 15, 0), Vector3.new(0, -80, 0), rp)
		return hit and hit.Position or p
	end
	local function ahead(d: number?): Vector3
		local p, look = frame()
		return floor(p + look * (d or 25))
	end
	local function victim(): Model?
		local f = workspace:FindFirstChild("Karts")
		local p = frame()
		local best, bd = nil, math.huge
		if f then
			for _, k in f:GetChildren() do
				local c = chassis(k)
				if c and k ~= own() and k:GetAttribute("Dead") ~= true then
					local d = (c.Position - p).Magnitude
					if d < bd then best, bd = k, d end
				end
			end
		end
		return best or own()
	end
	local function victimPos(): Vector3
		local c = chassis(victim())
		return c and c.Position or ahead() + Vector3.new(0, 2, 0)
	end
	local function call(name: string, ...)
		local fn = okFx and type(Fx) == "table" and Fx[name]
		if type(fn) ~= "function" then
			warn("[DevMenu] Fx." .. name .. " missing")
			return false
		end
		fn(...)
		return true
	end
	-- local stand-in projectile that slides forward (the Fx follower clones the card model onto it)
	local function slide(dist: number, speed: number, height: number, onDone: ((Vector3) -> ())?): Part
		local p0, look = frame()
		local start = floor(p0 + look * 5) + Vector3.new(0, height, 0)
		local part = Instance.new("Part")
		part.Name = "DevFxProjectile"
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = CFrame.lookAt(start, start + look)
		part.Parent = workspace
		local t0 = os.clock()
		local conn
		conn = RunServiceL.Heartbeat:Connect(function()
			local d = math.min((os.clock() - t0) * speed, dist)
			local p = start + look * d
			part.CFrame = CFrame.lookAt(p, p + look)
			if d >= dist then
				conn:Disconnect()
				if onDone then onDone(p) end
				part:Destroy()
			end
		end)
		return part
	end

	-- vfx batch 3: local anchored copy of a card body (Assets.Cards.<id>) as a stand-in for the server part
	local function cardBody(id: string, cf: CFrame): (Model, BasePart)
		local tpl = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Cards"):FindFirstChild(id)
		local m: Model
		if tpl and tpl:IsA("Model") then
			m = tpl:Clone()
		else
			m = Instance.new("Model")
			local p = Instance.new("Part")
			p.Size = Vector3.one
			p.Transparency = 1
			p.Parent = m
			m.PrimaryPart = p
		end
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			end
		end
		m.Name = "DevFx" .. id
		m:PivotTo(cf)
		m.Parent = workspace
		return m, m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	end

	local growth = 0
	local ENTRIES = {
		{ "Machine Gun", function()
			local p, look = frame()
			for i = 0, 5 do
				task.delay(i * 0.09, function() call("MachineGunShot", own(), p + look * 4 + Vector3.new(0, 1, 0), look) end)
			end
		end },
		{ "Frost Cannon", function()
			-- vfx batch 3: FrostCharge 0.25 s → FrostShot riding a local stand-in ball (50 st/s, homes like the server's)
			-- → FrostHit + FrozenAura (in a match the aura comes from FrozenUntil)
			local me = own()
			call("FrostCharge", me, 0.25)
			task.delay(0.25, function()
				local c = chassis(me)
				local p, look = frame()
				local from = (c and okCC and CardConfig.Muzzle) and CardConfig.Muzzle(c) or (p + look * 4 + Vector3.new(0, 1, 0))
				local v = victim()
				local ball = Instance.new("Part")
				ball.Name = "DevFxFrostBall"
				ball.Shape = Enum.PartType.Ball
				ball.Size = Vector3.one * 1.6
				ball.Transparency = 1
				ball.Anchored = true
				ball.CanCollide, ball.CanQuery, ball.CanTouch = false, false, false
				ball.Position = from
				ball.Parent = workspace
				local dir = look
				if not call("FrostShot", me, from, dir, ball) then ball:Destroy() return end
				local pos, t0 = from, os.clock()
				local conn
				conn = RunServiceL.Heartbeat:Connect(function(dt)
					local vc = v and v ~= me and chassis(v)
					if vc then
						local want = Vector3.new(vc.Position.X - pos.X, 0, vc.Position.Z - pos.Z)
						if want.Magnitude > 0.1 then dir = dir:Lerp(want.Unit, math.min(1, dt * 2)).Unit end
					end
					pos += dir * 50 * dt
					ball.Position = pos
					local hit = vc and (vc.Position - pos).Magnitude < 4
					if hit or os.clock() - t0 > 2.5 then
						conn:Disconnect()
						ball:Destroy()
						call("FrostHit", hit and vc.Position or pos, hit and v or nil)
						if hit then call("FrozenAura", v, 1.5) end
					end
				end)
			end)
		end },
		{ "Fire Mine", function()
			local m = Instance.new("Part")
			m.Name = "DevFxMine"
			m.Anchored = true
			m.CanCollide, m.CanQuery, m.CanTouch = false, false, false
			m.Transparency = 1
			m.Size = Vector3.new(4, 1, 4)
			m.Position = ahead(15) + Vector3.new(0, 0.5, 0)
			m.Parent = workspace
			call("TrampolineMine", m)
			task.delay(1.5, function()
				-- vfx batch 1: explosion = CardHit "TrampolineMine"; burn aura (in a match it comes from Burning)
				local v = victim()
				call("CardHit", "TrampolineMine", m.Position, v)
				if v then call("BurnAura", v, 3) end
				m:Destroy()
			end)
		end },
		{ "Bowling Roll + STRIKE", function()
			local ball = slide(30, 45, 2, function(p) call("BowlingStrike", p) end)
			call("BowlingRoll", ball)
		end },
		{ "Sky Hammer", function()
			-- homing (04.11): the shadow chases the nearest kart for 0.6 s, freezes 0.15 s, slam
			local v = victim()
			if v and v ~= own() and chassis(v) then
				call("SkyHammerWarn", floor(victimPos()), 9, 0.75, v, 0.6)
				task.delay(0.6, function()
					local lp = floor(victimPos())
					call("SkyHammerLock", v, lp)
					task.delay(0.15, function() call("SkyHammerSlam", lp, 9) end)
				end)
				return
			end
			local p = ahead(25)
			call("SkyHammerWarn", p, 9, 0.75)
			task.delay(0.75, function() call("SkyHammerSlam", p, 9) end)
		end },
		{ "Rocket Salvo", function()
			-- v5 / vfx batch 3: 6 local stand-in rockets (clones of Assets.Cards.HomingRockets) in a ±25° fan; after
			-- 0.2 s they turn (240°/s) onto the nearest bot like the server's, then RocketExplode
			local p0, look = frame()
			local v = victim()
			local rockets = {}
			for i = 1, 6 do
				local ang = math.rad(-25 + (i - 1) * 10)
				local dir = CFrame.Angles(0, ang, 0):VectorToWorldSpace(look)
				local start = floor(p0 + look * 5) + Vector3.new(0, 2.2, 0) + look:Cross(Vector3.yAxis) * ((i - 3.5) / 2.5) * 1.2
				local m, part = cardBody("HomingRockets", CFrame.lookAt(start, start + dir))
				table.insert(rockets, part)
				local t0, pos = os.clock(), start
				local conn
				conn = RunServiceL.Heartbeat:Connect(function(dt)
					local age = os.clock() - t0
					local vc = v and v ~= own() and chassis(v)
					if vc and age > 0.2 then
						local want = (vc.Position - pos).Unit
						local a = math.acos(math.clamp(dir:Dot(want), -1, 1))
						if a > 1e-3 then dir = dir:Lerp(want, math.min(1, math.rad(240) * dt / a)).Unit end
					end
					pos += dir * 75 * dt
					m:PivotTo(CFrame.lookAt(pos, pos + dir))
					if age > 2.5 or (vc and (vc.Position - pos).Magnitude < 3) or (not vc and age > (45 + i * 3) / 75) then
						conn:Disconnect()
						call("RocketExplode", pos)
						m:Destroy()
					end
				end)
			end
			call("RocketLaunch", own(), rockets)
		end },
		{ "Hollow Void", function()
			-- vfx batch 4 (= BlackHole card): stand-in = clone of Assets.Cards.BlackHole at 55 st/s, explodes after 70 studs (R 10)
			local p0, look = frame()
			local start = floor(p0 + look * 5) + Vector3.new(0, 3, 0)
			local m, core = cardBody("BlackHole", CFrame.new(start))
			call("BlackHoleSpawn", own(), core)
			local t0 = os.clock()
			local conn
			conn = RunServiceL.Heartbeat:Connect(function()
				local d = math.min((os.clock() - t0) * 55, 70)
				local p = start + look * d
				m:PivotTo(CFrame.new(p))
				if d >= 70 then
					conn:Disconnect()
					call("BlackHoleExplode", p, 10)
					m:Destroy()
				end
			end)
		end },
		{ "Turret", function()
			-- vfx batch 3: local turret (Assets.Cards.Turret) right of the kart: spawn → 4 shots/s at the nearest bot for
			-- 3 s (MachineGunShot kart = nil, Head turns like the server's) → TurretDestroyed
			local c = chassis(own())
			local p, look = frame()
			local right = look:Cross(Vector3.yAxis)
			local at = floor(p + right * ((c and c.Size.X * 0.5 or 3) + 3.8) - look * 1)
			local m, root = cardBody("Turret", CFrame.lookAt(at, at + look))
			call("TurretSpawn", root)
			local head = m:FindFirstChild("Head", true)
			local hoff = head and root.CFrame:ToObjectSpace(head.CFrame)
			local hp = {}
			if head then
				for _, d in head:GetDescendants() do
					if d:IsA("BasePart") then table.insert(hp, { d, head.CFrame:ToObjectSpace(d.CFrame) }) end
				end
			end
			local mh = okCC and CardConfig.Cards and CardConfig.Cards.Turret and CardConfig.Cards.Turret.MuzzleHeight or 2.4
			for i = 0, 11 do
				task.delay(0.35 + i * 0.25, function()
					if not m.Parent then return end
					local v = victim()
					local vc = v and v ~= own() and chassis(v)
					local muzzle = at + Vector3.new(0, mh, 0)
					local aim = vc and (vc.Position - muzzle).Unit or look
					local flat = Vector3.new(aim.X, 0, aim.Z)
					flat = flat.Magnitude > 1e-3 and flat.Unit or look
					if head then
						local hpos = root.CFrame:ToWorldSpace(hoff).Position
						local hcf = CFrame.lookAt(hpos, hpos + flat)
						head.CFrame = hcf
						for _, e in hp do e[1].CFrame = hcf * e[2] end
					end
					local from = muzzle + flat * 2.8
					call("MachineGunShot", nil, from, aim, 130)
					if vc then
						task.delay((vc.Position - from).Magnitude / 130, function() call("CardHit", "MachineGun", vc.Position, v) end)
					end
				end)
			end
			task.delay(3.4, function()
				call("TurretDestroyed", root.Position)
				m:Destroy()
			end)
		end },
		-- vfx batch 4: anime skills (visual only; mechanics = coder-combat)
		{ "Spirit Wave", function()
			local me = own()
			call("SpiritWaveCharge", me)
			task.delay(0.6, function() call("SpiritWaveBeam", me, 80, 6) end)
		end },
		{ "Rubber Fist", function()
			local me = own()
			call("RubberFistLaunch", me, 40)
			task.delay(0.36, function()
				local p, look = frame()
				local c = chassis(me)
				call("RubberFistHit", p + look * ((c and c.Size.Z * 0.5 or 4) + 42) + Vector3.new(0, 1, 0))
			end)
		end },
		{ "Sword Rain", function()
			call("SwordRainStart", own())
			-- up to 4 bots (else points ahead): portal over each, then the strike
			local spots = {}
			local f = workspace:FindFirstChild("Karts")
			local p0 = frame()
			if f then
				local list = {}
				for _, k in f:GetChildren() do
					local c = chassis(k)
					if c and k ~= own() and k:GetAttribute("Dead") ~= true then table.insert(list, { c, (c.Position - p0).Magnitude }) end
				end
				table.sort(list, function(a, b) return a[2] < b[2] end)
				for i = 1, math.min(4, #list) do table.insert(spots, function() return list[i][1].Position end) end
			end
			if #spots == 0 then
				for i = 1, 4 do
					local _, look = frame()
					local q = ahead(18 + i * 6) + look:Cross(Vector3.yAxis) * ((i % 2 == 0) and 5 or -5)
					table.insert(spots, function() return q end)
				end
			end
			for i, at in spots do
				task.delay(0.5 + i * 0.18, function()
					call("SwordPortal", at(), 0.7)
					task.delay(0.6, function() call("SwordStrike", at()) end) -- the bot moved: the sword flies at an angle
				end)
			end
		end },
		-- vfx batch 5 (visual only; mechanics = coder-combat). Local stand-in carriers, nearest bots (else points ahead)
		{ "Shadow Clones", function()
			local me = own()
			local c = chassis(me)
			if not c then return end
			local p0, look = frame()
			local right = look:Cross(Vector3.yAxis)
			local list = {}
			local f = workspace:FindFirstChild("Karts")
			for _, k in (f and f:GetChildren() or {}) do
				local kc = chassis(k)
				if kc and k ~= me and k:GetAttribute("Dead") ~= true then table.insert(list, { kc, (kc.Position - p0).Magnitude }) end
			end
			table.sort(list, function(a, b) return a[2] < b[2] end)
			local carriers = {}
			for i = 1, 3 do
				local part = Instance.new("Part")
				part.Name = "DevShadowClone"
				part.Size = c.Size
				part.Transparency = 1
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
				part.CFrame = c.CFrame
				part.Parent = workspace
				table.insert(carriers, part)
				local tgt = list[i] and list[i][1]
				local fan = (i - 2) * 0.55
				local t0 = os.clock()
				local conn
				conn = RunServiceL.Heartbeat:Connect(function(dt)
					local t = os.clock() - t0
					if not part.Parent then conn:Disconnect() return end
					local goal = tgt and tgt.Parent and tgt.Position or (p0 + look * 45 + right * (i - 2) * 14)
					local pos = part.Position
					local want = (Vector3.new(goal.X, pos.Y, goal.Z) - pos)
					local dir = (t < 0.35 and (look + right * fan).Unit) or (want.Magnitude > 0.1 and want.Unit or look)
					part.CFrame = CFrame.lookAt(pos + dir * 55 * dt, pos + dir * 55 * dt + dir)
					if want.Magnitude < 4 or t > 2.5 then
						conn:Disconnect()
						if tgt then call("ShadowCloneHit", part.Position) end
						part:Destroy()
					end
				end)
			end
			call("ShadowClonesSpawn", me, carriers)
		end },
		{ "Chain Lightning", function()
			local me = own()
			local p0, look = frame()
			local f = workspace:FindFirstChild("Karts")
			local list = {}
			for _, k in (f and f:GetChildren() or {}) do
				local kc = chassis(k)
				if kc and k ~= me and k:GetAttribute("Dead") ~= true then table.insert(list, { k, kc }) end
			end
			-- greedy chain: nearest to the caster, then nearest to the last target
			local targets, at = {}, p0
			for _ = 1, 3 do
				local bi, bd = nil, math.huge
				for i, e in list do
					local d = (e[2].Position - at).Magnitude
					if d < bd and d < 70 then bi, bd = i, d end
				end
				if not bi then break end
				table.insert(targets, list[bi][1])
				at = list[bi][2].Position
				table.remove(list, bi)
			end
			if #targets == 0 then
				local right = look:Cross(Vector3.yAxis)
				targets = { ahead(16) + Vector3.new(0, 1.5, 0), ahead(26) + right * 8 + Vector3.new(0, 1.5, 0), ahead(36) - right * 5 + Vector3.new(0, 1.5, 0) }
			end
			call("ChainLightning", me, targets)
		end },
		{ "Laser Rifle", function()
			local me = own()
			call("LaserCharge", me)
			task.delay(0.3, function()
				local p, look = frame()
				local from = p + Vector3.new(0, 0.8, 0)
				local hits = {}
				local f = workspace:FindFirstChild("Karts")
				for _, k in (f and f:GetChildren() or {}) do
					local kc = chassis(k)
					if kc and k ~= me then
						local rel = kc.Position - from
						local along = rel:Dot(look)
						if along > 0 and along < 120 and (rel - look * along).Magnitude < 4 then table.insert(hits, k) end
					end
				end
				local ex = {}
				for _, n in { "Karts", "Projectiles", "FxRuntime" } do
					local fo = workspace:FindFirstChild(n)
					if fo then table.insert(ex, fo) end
				end
				local rpl = RaycastParams.new()
				rpl.FilterType = Enum.RaycastFilterType.Exclude
				rpl.FilterDescendantsInstances = ex
				local hit = workspace:Raycast(from, look * 120, rpl)
				call("LaserFire", me, hit and hit.Position or (from + look * 120), hits)
			end)
		end },
		{ "Saw Boomerang", function()
			-- stand-in: 60 st/s forward, bounces off the first wall (raycast) or turns at 45 studs, returns to the kart
			local me = own()
			local p0, look = frame()
			local part = Instance.new("Part")
			part.Name = "DevSaw"
			part.Size = Vector3.new(5, 0.4, 5)
			part.Transparency = 1
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Position = p0 + look * 5 + Vector3.new(0, 1, 0)
			part.Parent = workspace
			call("SawThrow", me, part)
			local ex = {}
			for _, n in { "Karts", "Projectiles", "FxRuntime" } do
				local fo = workspace:FindFirstChild(n)
				if fo then table.insert(ex, fo) end
			end
			table.insert(ex, part)
			local rpl = RaycastParams.new()
			rpl.FilterType = Enum.RaycastFilterType.Exclude
			rpl.FilterDescendantsInstances = ex
			local dir, back, travelled, t0, hitDone = look, false, 0, os.clock(), {}
			local conn
			conn = RunServiceL.Heartbeat:Connect(function(dt)
				local pos = part.Position
				if back then
					local c = chassis(me)
					local home = c and c.Position + Vector3.new(0, 0.2, 0) or p0
					local to = home - pos
					if to.Magnitude < 4 or os.clock() - t0 > 4 then conn:Disconnect(); part:Destroy() return end
					dir = to.Unit
				else
					local r = workspace:Raycast(pos, dir * (60 * dt + 3), rpl)
					if r then
						call("SawBounce", r.Position, r.Normal)
						dir = dir - 2 * dir:Dot(r.Normal) * r.Normal
						dir = Vector3.new(dir.X, 0, dir.Z).Unit
					end
					travelled += 60 * dt
					if travelled > 45 then back = true end
				end
				part.Position = pos + dir * 60 * dt
				local f = workspace:FindFirstChild("Karts")
				for _, k in (f and f:GetChildren() or {}) do
					local kc = chassis(k)
					if kc and k ~= me and not hitDone[k] and (kc.Position - part.Position).Magnitude < 5 then
						hitDone[k] = true
						call("SawHit", kc.Position + Vector3.new(0, 1, 0))
					end
				end
			end)
		end },
		-- vfx batch 6 (visual only; mechanics = coder-combat). Local stand-in carriers, nearest bots (else points ahead)
		{ "Shotgun", function()
			local me = own()
			local p0, look = frame()
			local dirs = {}
			for i = 1, 9 do
				local yaw = math.rad((i - 5) * 3 + (math.random() - 0.5) * 2)
				table.insert(dirs, (CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(math.rad((math.random() - 0.5) * 3), yaw, 0)).LookVector)
			end
			call("ShotgunFire", me, dirs, 30)
			local f = workspace:FindFirstChild("Karts")
			for _, k in (f and f:GetChildren() or {}) do
				local kc = chassis(k)
				if kc and k ~= me then
					local rel = kc.Position - p0
					if rel.Magnitude < 30 and rel.Unit:Dot(look) > math.cos(math.rad(16)) then
						for j = 1, 4 do
							local off = Vector3.new((math.random() - 0.5) * 3, 0.6 + math.random(), (math.random() - 0.5) * 3)
							task.delay(rel.Magnitude / 300 + j * 0.006, function() call("ShotgunHit", kc.Position + off) end)
						end
					end
				end
			end
		end },
		{ "Rocket", function()
			-- stand-in: 90 st/s straight ahead, blows up on the first wall / bot (raycast) or after 90 studs
			local me = own()
			local p0, look = frame()
			local part = Instance.new("Part")
			part.Name = "DevRocket"
			part.Size = Vector3.new(1.4, 1.4, 5)
			part.Transparency = 1
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			local start = p0 + look * 6 + Vector3.new(0, 1.4, 0)
			part.CFrame = CFrame.lookAt(start, start + look)
			part.Parent = workspace
			call("RocketFire", me, part)
			local ex = {}
			for _, n in { "Projectiles", "FxRuntime" } do
				local fo = workspace:FindFirstChild(n)
				if fo then table.insert(ex, fo) end
			end
			if me then table.insert(ex, me) end
			table.insert(ex, part)
			local rpl = RaycastParams.new()
			rpl.FilterType = Enum.RaycastFilterType.Exclude
			rpl.FilterDescendantsInstances = ex
			local travelled = 0
			local conn
			conn = RunServiceL.Heartbeat:Connect(function(dt)
				local pos = part.Position
				local r = workspace:Raycast(pos, look * (90 * dt + 2), rpl)
				travelled += 90 * dt
				if r or travelled > 90 then
					conn:Disconnect()
					local at = r and r.Position or pos
					part:Destroy()
					call("RocketBoom", at, 6)
					return
				end
				part.CFrame = CFrame.lookAt(pos + look * 90 * dt, pos + look * 90 * dt + look)
			end)
		end },
		{ "Seeker Missile", function()
			-- stand-in: up and forward, then homes on the nearest bot (turn 2.6 rad/s, 55 st/s), boom within 4 studs / 4 s
			local me = own()
			local p0, look = frame()
			local tgt = victim()
			if tgt == me then tgt = nil end
			local tc = tgt and chassis(tgt)
			local goalPt = ahead(45) + Vector3.new(0, 1.5, 0)
			local part = Instance.new("Part")
			part.Name = "DevSeeker"
			part.Size = Vector3.new(1.4, 1.4, 6)
			part.Transparency = 1
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			local start = p0 + look * 5 + Vector3.new(0, 2.5, 0)
			part.CFrame = CFrame.lookAt(start, start + look)
			part.Parent = workspace
			call("SeekerLaunch", me, part, tgt or goalPt)
			local right = look:Cross(Vector3.yAxis)
			local dir = (look + Vector3.new(0, 0.35, 0) + right * (math.random() < 0.5 and 0.6 or -0.6)).Unit
			local t0 = os.clock()
			local conn
			conn = RunServiceL.Heartbeat:Connect(function(dt)
				local t = os.clock() - t0
				local pos = part.Position
				local goal = (tc and tc.Parent) and (tc.Position + Vector3.new(0, 0.6, 0)) or goalPt
				local to = goal - pos
				if to.Magnitude < 4 or t > 4 then
					conn:Disconnect()
					part:Destroy()
					call("SeekerBoom", pos)
					return
				end
				if t > 0.3 then
					local want = to.Unit
					local ang = math.acos(math.clamp(dir:Dot(want), -1, 1))
					local k = ang > 1e-3 and math.min(1, 2.6 * dt / ang) or 1
					dir = dir:Lerp(want, k).Unit
				end
				local np = pos + dir * 55 * dt
				part.CFrame = CFrame.lookAt(np, np + dir)
			end)
		end },
		{ "Tesla Coil", function()
			-- stand-in: coil 9 studs ahead, zaps the nearest bot within 30 studs (else a point around) every 0.7 s, ends after 4.5 s
			local me = own()
			local p0, look = frame()
			local at = floor(p0 + look * 9)
			local part = Instance.new("Part")
			part.Name = "DevTesla"
			part.Size = Vector3.new(4, 10, 4)
			part.Transparency = 1
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.CFrame = CFrame.lookAt(at + Vector3.new(0, 5, 0), at + Vector3.new(0, 5, 0) + look)
			part.Parent = workspace
			call("TeslaSpawn", part)
			for i = 1, 5 do
				task.delay(0.7 + i * 0.7, function()
					if not part.Parent then return end
					local best, bd = nil, 30
					local f = workspace:FindFirstChild("Karts")
					for _, k in (f and f:GetChildren() or {}) do
						local kc = chassis(k)
						if kc and k ~= me and k:GetAttribute("Dead") ~= true then
							local d = (kc.Position - at).Magnitude
							if d < bd then best, bd = k, d end
						end
					end
					if best then
						call("TeslaZap", part, best)
					else
						local a = math.random() * math.pi * 2
						call("TeslaZap", part, floor(at + Vector3.new(math.cos(a), 0, math.sin(a)) * 11) + Vector3.new(0, 1, 0))
					end
				end)
			end
			task.delay(4.6, function()
				call("TeslaEnd", part)
				task.delay(1, function() part:Destroy() end)
			end)
		end },
		-- vfx batch 7 (04.11): traps behind the kart + arena cards; local stand-ins, played locally
		{ "Barrel Bomb", function()
			-- barrel dropped 7 studs behind; blows up (radius 10) when a bot comes within 6 studs, else after 2.2 s
			local me = own()
			local p0, look = frame()
			local at = floor(p0 - look * 7)
			local part = Instance.new("Part")
			part.Name = "DevBarrel"
			part.Size = Vector3.new(3, 4, 3)
			part.Transparency = 1
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.CFrame = CFrame.new(at + Vector3.new(0, 2, 0))
			part.Parent = workspace
			call("BarrelSpawn", part)
			local t0 = os.clock()
			local conn
			conn = RunServiceL.Heartbeat:Connect(function()
				local t = os.clock() - t0
				local hit = false
				local f = workspace:FindFirstChild("Karts")
				for _, k in (f and f:GetChildren() or {}) do
					local kc = chassis(k)
					if kc and k ~= me and t > 0.6 and (kc.Position - at).Magnitude < 6 then hit = true end
				end
				if hit or t > 2.2 then
					conn:Disconnect()
					call("BarrelBoom", at + Vector3.new(0, 2, 0), 10)
					part:Destroy()
				end
			end)
		end },
		{ "Spike Trap", function()
			-- trap 7 studs behind; strikes the nearest bot that comes within 4.5 studs (else a strike at 1.6 s), removed 1 s later
			local me = own()
			local p0, look = frame()
			local at = floor(p0 - look * 7)
			local part = Instance.new("Part")
			part.Name = "DevSpikes"
			part.Size = Vector3.new(7, 1, 7)
			part.Transparency = 1
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.CFrame = CFrame.lookAt(at + Vector3.new(0, 0.5, 0), at + Vector3.new(0, 0.5, 0) + look)
			part.Parent = workspace
			call("SpikeSpawn", part)
			local t0 = os.clock()
			local conn
			conn = RunServiceL.Heartbeat:Connect(function()
				local t = os.clock() - t0
				local who
				local f = workspace:FindFirstChild("Karts")
				for _, k in (f and f:GetChildren() or {}) do
					local kc = chassis(k)
					if kc and k ~= me and t > 0.6 and (kc.Position - at).Magnitude < 4.5 then who = kc end
				end
				if who or t > 1.6 then
					conn:Disconnect()
					call("SpikeHit", part, who and who.Position or at + Vector3.new(0, 1.5, 0))
					task.delay(1, function() part:Destroy() end)
				end
			end)
		end },
		{ "Firework Show", function()
			-- 8 rockets into the sky, then a mini rocket onto every bot within 120 studs (max 8; else 6 points around)
			local me = own()
			call("FireworkStart", me)
			local p0 = frame()
			local pts = {}
			local f = workspace:FindFirstChild("Karts")
			for _, k in (f and f:GetChildren() or {}) do
				local kc = chassis(k)
				if kc and k ~= me and k:GetAttribute("Dead") ~= true and (kc.Position - p0).Magnitude < 120 and #pts < 8 then table.insert(pts, k) end
			end
			if #pts == 0 then
				for i = 1, 6 do
					local a = i / 6 * math.pi * 2
					table.insert(pts, floor(p0 + Vector3.new(math.cos(a), 0, math.sin(a)) * (14 + i * 3)))
				end
			end
			for i, t in pts do
				task.delay(1.1 + (i - 1) * 0.14, function()
					local pos = typeof(t) == "Vector3" and t or (chassis(t) and chassis(t).Position)
					if pos then call("FireworkStrike", pos, 0.6) end
				end)
			end
		end },
		{ "Lightning Storm", function()
			-- 6 s storm; every 0.55 s a warning (0.6 s) + strike on a random bot within 120 studs (else a point ahead)
			local me = own()
			call("StormStart", me, 6)
			for i = 1, 9 do
				task.delay(0.6 + (i - 1) * 0.55, function()
					local p0 = frame()
					local list = {}
					local f = workspace:FindFirstChild("Karts")
					for _, k in (f and f:GetChildren() or {}) do
						local kc = chassis(k)
						if kc and k ~= me and k:GetAttribute("Dead") ~= true and (kc.Position - p0).Magnitude < 120 then table.insert(list, kc) end
					end
					local pos
					if #list > 0 then pos = list[math.random(1, #list)].Position
					else pos = ahead(18 + math.random() * 20) + Vector3.new((math.random() - 0.5) * 16, 0, (math.random() - 0.5) * 16) end
					call("StormWarn", pos, 0.6)
					task.delay(0.6, function() call("StormStrike", pos) end)
				end)
			end
		end },
		{ "Meteor Rain", function()
			call("MeteorRainStart", own(), 3)
			for i = 1, 8 do
				task.delay(0.2 + i * 0.33, function()
					local p = ahead(18 + math.random() * 16)
					local _, look = frame()
					p = floor(p + look:Cross(Vector3.yAxis) * (math.random() * 16 - 8))
					call("MeteorWarn", p, 0.7)
					task.delay(0.7, function() call("MeteorImpact", p) end)
				end)
			end
		end },
		{ "Damage (victim)", function() call("Damage", victim(), 30) end },
		{ "Kart Explode", function()
			local v = victim()
			call("KartExplode", v)
			task.delay(2.5, function() call("Respawn", v) end) -- the explode hides the kart locally until respawn
		end },
		{ "Respawn (me)", function() call("Respawn", own() or victim()) end },
		{ "Growth Up (me)", function()
			growth = growth % 3 + 1
			call("GrowthUp", own() or victim(), growth)
		end },
		{ "King Down", function() call("BossKilled", ahead(20) + Vector3.new(0, 2, 0)) end },
	}

	-- Daniil 04.11: the VFX tab is a compact SIDE PANEL on the right edge (no dim, the game stays drivable / visible)
	local SIDE_W = 280
	vfxPage = Ui.Panel(gui, "VfxSide", UDim2.new(0, SIDE_W, 1, -140), UDim2.new(1, -12, 0.5, 0), Theme.Panel, 18)
	vfxPage.AnchorPoint = Vector2.new(1, 0.5)
	vfxPage.Visible = false
	Ui.Text(vfxPage, "Head", "VFX", UDim2.new(1, -150, 0, 40), UDim2.fromOffset(14, 8), Theme.White, Theme.Size.Small, true).TextXAlignment = Enum.TextXAlignment.Left
	local back = Instance.new("TextButton")
	back.Name = "Back"
	back.Text = ""
	back.AutoButtonColor = false
	back.Size = UDim2.fromOffset(84, 34)
	back.Position = UDim2.new(1, -136, 0, 10)
	back.BackgroundColor3 = Theme.PanelHi
	back.Parent = vfxPage
	Ui.Round(back, 10)
	Ui.Stroke(back, 2, Theme.Ink)
	Ui.Text(back, "T", "DECK", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Tiny, true)
	local x = Instance.new("TextButton")
	x.Name = "X"
	x.Text = ""
	x.AutoButtonColor = false
	x.Size = UDim2.fromOffset(34, 34)
	x.Position = UDim2.new(1, -46, 0, 10)
	x.BackgroundColor3 = Theme.Red
	x.Parent = vfxPage
	Ui.Round(x, 10)
	Ui.Stroke(x, 2, Theme.Ink)
	Ui.Text(x, "T", "X", UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Tiny, true)
	x.Activated:Connect(function() gui.Enabled = false end)
	Ui.Text(vfxPage, "Hint", "25 studs ahead · target = nearest bot", UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 50), Theme.Muted, Theme.Size.Tiny, true).TextXAlignment = Enum.TextXAlignment.Left
	local grid = Instance.new("ScrollingFrame")
	grid.Name = "List"
	grid.Size = UDim2.new(1, -20, 1, -84)
	grid.Position = UDim2.fromOffset(10, 76)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 6
	grid.ScrollingDirection = Enum.ScrollingDirection.Y
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new()
	grid.Parent = vfxPage
	local gg = Instance.new("UIListLayout")
	gg.Padding = UDim.new(0, 8)
	gg.SortOrder = Enum.SortOrder.LayoutOrder
	gg.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gg.Parent = grid
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	pad.Parent = grid
	for i, e in ENTRIES do
		local b = Instance.new("TextButton")
		b.Name = "Fx" .. i
		b.Text = ""
		b.AutoButtonColor = false
		b.LayoutOrder = i
		b.Size = UDim2.new(1, -14, 0, 46)
		b.BackgroundColor3 = i <= 7 and Theme.PanelHi:Lerp(Theme.Cyan, 0.18) or Theme.PanelHi
		b.Parent = grid
		Ui.Round(b, 12)
		Ui.Stroke(b, 2, Theme.Ink)
		Ui.Shade(b)
		Ui.Text(b, "T", e[1], UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), Theme.White, Theme.Size.Tiny, true)
		b.Activated:Connect(function()
			Ui.Squash(b)
			local ok, err = pcall(e[2])
			if not ok then warn("[DevMenu] VFX " .. e[1] .. ": " .. tostring(err)) end
		end)
	end

	-- tabs: CAR & DECK | VFX
	local function showTab(which: string)
		for _, c in panel:GetChildren() do
			if c:IsA("GuiObject") and c ~= vfxPage and c.Name ~= "Title" and c.Name ~= "Close" and not c:GetAttribute("Tab") then
				c.Visible = which == "deck"
			end
		end
		vfxPage.Visible = which == "vfx"
		panel.Visible = which ~= "vfx"
		dim.Visible = which ~= "vfx"
		for id, t in tabs do
			t.BackgroundColor3 = id == which and Theme.Gold or Theme.PanelHi
		end
	end
	back.Activated:Connect(function()
		Ui.Squash(back)
		showTab("deck")
	end)
	for i, spec in { { "deck", "CAR & DECK" }, { "vfx", "VFX" } } do
		local t = Instance.new("TextButton")
		t.Name = "Tab_" .. spec[1]
		t:SetAttribute("Tab", true)
		t.Text = ""
		t.AutoButtonColor = false
		t.Size = UDim2.fromOffset(i == 1 and 170 or 110, 44)
		t.Position = UDim2.new(1, i == 1 and -370 or -186, 0, 18)
		t.BackgroundColor3 = i == 1 and Theme.Gold or Theme.PanelHi
		t.Parent = panel
		Ui.Round(t, 12)
		Ui.Stroke(t, 3, Theme.Ink)
		Ui.Text(t, "T", spec[2], UDim2.fromScale(1, 1), UDim2.new(), Theme.White, Theme.Size.Small, true)
		tabs[spec[1]] = t
		t.Activated:Connect(function()
			Ui.Squash(t)
			showTab(spec[1])
		end)
	end
	-- dev/test hook: workspace attribute DevMenuTab = "vfx" | "deck"
	workspace:GetAttributeChangedSignal("DevMenuTab"):Connect(function()
		showTab(workspace:GetAttribute("DevMenuTab") == "vfx" and "vfx" or "deck")
	end)
	-- dev/test hook: workspace attribute DevFx = <button index> plays that effect (MCP checks)
	workspace:GetAttributeChangedSignal("DevFx"):Connect(function()
		local i = workspace:GetAttribute("DevFx")
		local e = type(i) == "number" and ENTRIES[i]
		if e then
			local ok, err = pcall(e[2])
			if not ok then warn("[DevMenu] VFX " .. e[1] .. ": " .. tostring(err)) end
		end
	end)
end

-- Open / close ----------------------------------------------------------------------------------------------
local function setOpen(on: boolean)
	gui.Enabled = on
	if on then
		fit()
		Ui.Pop(panel, 0.85, 0.25)
		refreshCar()
		refreshDeck()
		toast.Text = "M — close"
		toast.TextColor3 = Theme.Muted
	end
end
close.Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(i, processed)
	if processed then
		return
	end
	if i.KeyCode == Enum.KeyCode.M then
		setOpen(not gui.Enabled)
	elseif i.KeyCode == Enum.KeyCode.Escape and gui.Enabled then
		setOpen(false)
	end
end)
-- dev/test hook: workspace attribute DevMenuOpen = true opens it (screenshots via MCP)
workspace:GetAttributeChangedSignal("DevMenuOpen"):Connect(function()
	setOpen(workspace:GetAttribute("DevMenuOpen") == true)
end)
