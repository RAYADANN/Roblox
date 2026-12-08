--!strict
-- Vfx/Main (vfx v1, клиент): раннер эффектов. Чужой код не трогает — только слушает сигналы Client.Run / Client.Systems
-- и атрибуты моделей (workspace.Doors / ClientConveyor / WorldCopies / BaseItems / DroppedItems, игроки) и зовёт Fx.
-- Хуки coder-core (DoorOpen/Close, PortalEnter/Exit, GuardianWake, LootboxGrab, Caught, Safe) сюда НЕ дублируются.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Fx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fx")) :: any
local Client = script.Parent.Parent
local player = Players.LocalPlayer

local Conveyor = require(script.Parent:WaitForChild("Conveyor"))
local Ambient = require(script.Parent:WaitForChild("Ambient"))
local Showcase = require(script.Parent:WaitForChild("Showcase"))

local function safe(fn: (...any) -> ...any, ...: any)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[Vfx] " .. tostring(err))
	end
end

-- следить за детьми папки workspace.<name> (появится позже — дождёмся)
local function watchFolder(name: string, onAdd: (Instance) -> (), onRemove: ((Instance) -> ())?, deep: boolean?)
	task.spawn(function()
		local f = workspace:WaitForChild(name, math.huge)
		if not f then
			return
		end
		local add = if deep then f.DescendantAdded else f.ChildAdded
		add:Connect(function(c)
			task.defer(safe, onAdd, c)
		end)
		if onRemove then
			local rem = if deep then f.DescendantRemoving else f.ChildRemoved
			rem:Connect(function(c)
				safe(onRemove, c)
			end)
		end
		for _, c in (if deep then f:GetDescendants() else f:GetChildren()) do
			safe(onAdd, c)
		end
	end)
end

Fx.Prewarm()

-- ═══ двери ═══
watchFolder("Doors", function(m)
	if m:IsA("Model") then
		Fx.TrackDoor(m) -- DoorOpen/Close зовёт coder-core (DoorAnim)
	end
end)
Conveyor.Start(Fx)
-- порталы на концах конвейера (builder: Lobby.Ends.<PortalEntry|PortalExit>.PortalCurtain) — постоянный вихрь
task.spawn(function()
	local lobby = workspace:WaitForChild("Lobby", math.huge)
	local ends = lobby and lobby:WaitForChild("Ends", 30)
	if not ends then
		return
	end
	for _, e in ends:GetChildren() do
		local c = e:WaitForChild("PortalCurtain", 10)
		if c and c:IsA("BasePart") then
			-- лицом к центру лобби
			local fwd = Vector3.new(0, 0, -math.sign(c.Position.Z))
			if fwd.Magnitude < 0.5 then
				fwd = Vector3.zAxis
			end
			Fx.StaticPortal(c, fwd, Color3.fromRGB(150, 215, 255))
		end
	end
end)

-- ═══ хранитель: пыль из-под лап при беге + тяжёлые шаги ═══
type G = { model: Model, dust: { Instance }, running: boolean, nextStep: number }
local guardians: { [Model]: G } = {}
local function feetAttach(m: Model): Attachment?
	local root = m:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return nil
	end
	local cf, size = m:GetBoundingBox()
	local a = Instance.new("Attachment")
	a.Name = "FxFeet"
	a.WorldPosition = Vector3.new(root.Position.X, cf.Position.Y - size.Y / 2 + 0.4, root.Position.Z)
	a.Parent = root
	return a
end
local function onGuardianState(g: G)
	local running = g.model:GetAttribute("State") == "Chase" or g.model:GetAttribute("State") == "Return"
	if running == g.running then
		return
	end
	g.running = running
	if running and #g.dust == 0 then
		local a = feetAttach(g.model)
		if a then
			local nodes = Fx.Lib.Loop("GuardianDust", a, nil)
			for _, n in nodes do
				if n:IsA("Attachment") then
					n.Parent = a.Parent
					n.WorldPosition = a.WorldPosition
				end
			end
			table.insert(nodes, a)
			g.dust = nodes
		end
	end
	Fx.Lib.SetRate(g.dust, if running then 1 else 0)
end
watchFolder("WorldCopies", function(d)
	if d:IsA("Model") and d.Name == "Guardian" and not guardians[d] then
		local g: G = { model = d, dust = {}, running = false, nextStep = 0 }
		guardians[d] = g
		d:GetAttributeChangedSignal("State"):Connect(function()
			safe(onGuardianState, g)
		end)
		onGuardianState(g)
	elseif d:IsA("Model") and d.Name == "Lootbox" then
		Fx.TrackLootbox(d, "pedestal")
	end
end, nil, true)

-- ═══ база: лутбоксы, раскрытие, защита, доход, продажа ═══
local lastKind: { [string]: { kind: string, t: number } } = {}
local removed: { pos: Vector3, t: number }? = nil
local function myBase(): number
	return tonumber(player:GetAttribute("Base")) or 0
end
local function onBaseItem(m: Instance)
	if not m:IsA("Model") then
		return
	end
	local kind = m:GetAttribute("Kind")
	if kind == nil then
		return
	end
	local base, slot = m:GetAttribute("Base"), m:GetAttribute("Slot")
	local key = tostring(base) .. ":" .. tostring(slot)
	local prev = lastKind[key]
	lastKind[key] = { kind = tostring(kind), t = os.clock() }
	if kind == "Lootbox" then
		Fx.TrackLootbox(m, "base")
	elseif kind == "Pet" and prev and prev.kind == "Lootbox" and os.clock() - prev.t < 3 then
		Fx.Unpack(m, m:GetAttribute("Rarity"), m:GetAttribute("Mutation"), base == myBase())
	end
	local function prot()
		Fx.Protect(m, m:GetAttribute("Protected") == true)
	end
	m:GetAttributeChangedSignal("Protected"):Connect(prot)
	prot()
end
watchFolder("BaseItems", onBaseItem, function(m)
	if m:IsA("Model") and m:GetAttribute("Kind") ~= nil then
		local key = tostring(m:GetAttribute("Base")) .. ":" .. tostring(m:GetAttribute("Slot"))
		local lk = lastKind[key]
		if lk then
			lk.t = os.clock()
		end
		if m:GetAttribute("Kind") == "Pet" and m:GetAttribute("Base") == myBase() then
			removed = { pos = m:GetPivot().Position, t = os.clock() }
		end
	end
end, true)

-- выпавшие предметы
watchFolder("DroppedItems", function(m)
	if m:IsA("Model") then
		Fx.ItemDrop(m)
	end
end)

-- доход: «+$» над моими питомцами раз в INCOME_EVERY с (вразнобой), только рядом
local INCOME_EVERY = 2.5
task.spawn(function()
	while true do
		task.wait(0.25)
		local items = workspace:FindFirstChild("BaseItems")
		local mine = items and items:FindFirstChild("Base" .. myBase())
		if not mine then
			continue
		end
		local lobby = workspace:FindFirstChild("Lobby")
		local bases = lobby and lobby:FindFirstChild("Bases")
		local bm = bases and bases:FindFirstChild("Base" .. myBase())
		local mult = tonumber(bm and bm:GetAttribute("CashMult")) or 1
		local t = workspace:GetServerTimeNow()
		for _, m in mine:GetChildren() do
			local inc = tonumber(m:GetAttribute("Income")) or 0
			if inc > 0 and m:IsA("Model") then
				local slot = tonumber(m:GetAttribute("Slot")) or 0
				local phase = (slot * 0.37) % 1
				local cycle = (t / INCOME_EVERY + phase) % 1
				-- срабатывает один раз за цикл (окно 0.25 с)
				if cycle < 0.25 / INCOME_EVERY then
					safe(Fx.Income, m, inc * mult * INCOME_EVERY)
				end
			end
		end
	end
end)

-- ═══ игроки: вор подсвечен ═══
local function watchPlayer(p: Player)
	local function upd()
		local char = p.Character
		if char then
			Fx.Thief(char, p:GetAttribute("HeldStolen") == true and p ~= player)
		end
	end
	p:GetAttributeChangedSignal("HeldStolen"):Connect(upd)
	p.CharacterAdded:Connect(function(char)
		task.wait(0.2)
		upd()
		-- лутбокс над головой (своя дверь) — модель HeldItem в персонаже
		char.ChildAdded:Connect(function(c)
			if c:IsA("Model") and c.Name == "HeldItem" and c:GetAttribute("Kind") == "Lootbox" then
				Fx.TrackLootbox(c, "held")
			end
		end)
	end)
	upd()
end
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)

-- ═══ сигналы систем ═══
task.spawn(function()
	local Systems = require(Client:WaitForChild("Systems")) :: any
	Systems.BatHit:Connect(function(v)
		local victim = if v.victim and v.victim ~= 0 then Players:GetPlayerByUserId(v.victim) else nil
		Fx.BatHit(v.position, victim, v.dropped)
	end)
	Systems.RebirthDone:Connect(function()
		Fx.Rebirth(player)
	end)
	Systems.Announcement:Connect(function(v)
		if v.kind == "Rebirth" then
			for _, p in Players:GetPlayers() do
				if p ~= player and p.DisplayName == v.player then
					Fx.Rebirth(p)
				end
			end
		end
	end)
	local lastCash: number? = nil
	Systems.DataChanged:Connect(function(d)
		local cash = d.cash :: number
		-- продажа: мой питомец исчез из слота и тут же выросли деньги → монетки из слота ко мне
		if lastCash and cash > lastCash and removed and os.clock() - removed.t < 0.8 then
			Fx.Coins(removed.pos, 9, player)
			removed = nil
		end
		lastCash = cash
	end)
end)

-- ═══ амбиент + витрина ═══
task.spawn(function()
	local Run = require(Client:WaitForChild("Run")) :: any
	Ambient.Start(Fx, Run)
end)
Showcase.Start(Fx)

-- ═══ кадр ═══
local stepT = 0
RunService.RenderStepped:Connect(function(dt)
	safe(Fx.Step)
	safe(Conveyor.Step)
	stepT += dt
	if stepT >= 0.1 then
		local now = os.clock()
		for m, g in guardians do
			if not m.Parent then
				for _, n in g.dust do
					n:Destroy()
				end
				guardians[m] = nil
			elseif g.running and m:GetAttribute("State") == "Chase" and not m:GetAttribute("AnimSteps") and now >= g.nextStep then
				-- AnimSteps (coder-core GuardianMarkers): шаги идут маркером Step клипа Run — таймер только для заглушки
				g.nextStep = now + 0.36
				safe(Fx.GuardianStep, m)
			end
		end
		stepT = 0
		safe(Ambient.Step)
	end
end)
