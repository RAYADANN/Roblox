--!strict
-- Portals (coder-core, клиент): «живой портал» (GDD §21) — без промптов, кат-сцен и затемнений.
-- Пара проёмов: дверь у базы (workspace.Doors.Base<N>) ↔ Exit копии мира (WorldCopies.Copy<N>) — одна «дыра».
-- Центр персонажа пересёк плоскость проёма → в тот же кадр (до камеры) персонаж, скорость, камера переносятся
-- (shared/PortalMath), свет мира включается сразу, Fx.PortalPass, на сервер — EnterDoor/ExitDoor (он проверяет и
-- при отказе возвращает). В проёмах ближе ViewRadius — живой вид (PortalView), дальше — вихрь vfx.
-- Камера после перехода оказывается ЗА проёмом-назначением: рамку этого проёма на пару секунд скрываем локально.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local PortalMath = require(Shared:WaitForChild("PortalMath"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local PortalView = require(script.Parent:WaitForChild("PortalView"))
local LightingFx = require(script.Parent:WaitForChild("Lighting"))
local FxHook = require(script.Parent:WaitForChild("FxHook"))

type Anchor = PortalMath.Anchor
type View = PortalView.View
type Pair = {
	base: number,
	door: Model,
	doorA: Anchor,
	copy: Model?,
	exitA: Anchor?,
	toWorld: CFrame,
	inView: View?, -- в проёме двери: вид мира
	outView: View?, -- в проёме Exit: вид лобби
	doorParts: { BasePart },
	archParts: { BasePart },
	hidden: { [string]: boolean },
	liveIn: boolean, -- вид обновляется каждый кадр
	liveOut: boolean,
	liveFx: boolean, -- vfx сообщили «живой вид в проёме двери»
}

local P = WorldConfig.Portal
local player = Players.LocalPlayer

local Portals = {}
-- Локальный переход до ответа сервера (≤ 3 с): LocalWorld — база, в мир которой шагнули; LocalLobby — шагнули в лобби.
Portals.LocalWorld = nil :: number?
Portals.LocalLobby = false

local pairsByDoor: { [Model]: Pair } = {}
local getState: () -> (string, number) = function()
	return "Lobby", 0
end
local lastPos: Vector3? = nil
local lastTransit, lastBlocked = -math.huge, -math.huge
local lit = "lobby"

local function body(): (Model?, BasePart?)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if char and root and root:IsA("BasePart") and hum and hum.Health > 0 then
		return char, root
	end
	return nil, nil
end

local function inWorld(): (boolean, number)
	if Portals.LocalLobby then
		return false, 0
	elseif Portals.LocalWorld then
		return true, Portals.LocalWorld
	end
	local state, base = getState()
	return state ~= "Lobby", base
end

local function partsOf(root: Instance): { BasePart }
	local out = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(out, d)
		end
	end
	return out
end

local function fade(pair: Pair, key: string, parts: { BasePart }, on: boolean)
	if (pair.hidden[key] == true) ~= on then
		pair.hidden[key] = on
		for _, p in parts do
			p.LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

local function dropViews(pair: Pair, which: string?)
	if pair.inView and which ~= "out" then
		PortalView.Destroy(pair.inView)
		pair.inView = nil
	end
	if pair.outView and which ~= "in" then
		PortalView.Destroy(pair.outView)
		pair.outView = nil
	end
end

-- Копия мира пары (Atomic: пришла — значит целиком). Нет копии — переход только запасной (серверный).
local function refresh(pair: Pair)
	local copies = workspace:FindFirstChild("WorldCopies")
	local copy = copies and copies:FindFirstChild("Copy" .. pair.base)
	if copy == pair.copy and (pair.exitA or not copy) then
		return
	end
	dropViews(pair, "in")
	fade(pair, "arch", pair.archParts, false)
	pair.copy, pair.exitA, pair.archParts = nil, nil, {}
	local exit = copy and copy:FindFirstChild("Exit", true)
	local entry = copy and copy:FindFirstChild("Entry", true)
	if copy and copy:IsA("Model") and exit and exit:IsA("BasePart") and entry and entry:IsA("BasePart") then
		local a = PortalMath.ExitAnchor(exit, entry, copy)
		pair.copy, pair.exitA = copy, a
		pair.toWorld = PortalMath.Transform(pair.doorA, a)
		for _, p in partsOf(copy) do -- рамка арки: всё у плоскости Exit в пределах проёма+запас
			local l = PortalMath.Local(a, p.Position)
			if math.abs(l.X) <= a.HalfWidth + 5 and l.Y <= a.Height + 6 and l.Z >= -2.5 and l.Z <= 3 and p.Size.Magnitude < 40 then
				table.insert(pair.archParts, p)
			end
		end
	end
end

local function track(door: Instance)
	local base = door:GetAttribute("Base")
	if not door:IsA("Model") or type(base) ~= "number" or pairsByDoor[door] then
		return
	end
	pairsByDoor[door] = {
		base = base,
		door = door,
		doorA = PortalMath.DoorAnchor(door),
		copy = nil,
		exitA = nil,
		toWorld = CFrame.identity,
		inView = nil,
		outView = nil,
		doorParts = partsOf(door),
		archParts = {},
		hidden = {},
		liveIn = false,
		liveOut = false,
		liveFx = false,
	}
end

local function untrack(door: Instance)
	local pair = pairsByDoor[door :: Model]
	if pair then
		dropViews(pair)
		fade(pair, "arch", pair.archParts, false)
		pairsByDoor[door :: Model] = nil
	end
end

-- ── переход ──

local function transit(char: Model, root: BasePart, src: Anchor, dst: Anchor)
	local _, t = PortalMath.Map(root.CFrame, src, dst)
	local vel = root.AssemblyLinearVelocity
	char:PivotTo(t * char:GetPivot())
	root.AssemblyLinearVelocity = t:VectorToWorldSpace(vel)
	local cam = workspace.CurrentCamera
	cam.CFrame = t * cam.CFrame
	cam.Focus = t * cam.Focus
	lastPos, lastTransit = root.Position, os.clock()
end

local function setLight(world: Model?)
	if world then
		LightingFx.EnterWorld(world, true)
		lit = "world"
	else
		LightingFx.EnterLobby(true)
		lit = "lobby"
	end
end

local function tryEnter(pair: Pair, char: Model, root: BasePart)
	if pair.door:GetAttribute("Closing") == true then
		return
	end
	local held = player:GetAttribute("HeldItem")
	if type(held) == "string" and held ~= "" then -- с предметом нельзя: подсказку даст сервер
		if os.clock() - lastBlocked > 2 then
			lastBlocked = os.clock()
			Net.EnterDoor.Fire({ base = pair.base })
		end
		return
	end
	refresh(pair)
	local copy, exitA = pair.copy, pair.exitA
	if copy and exitA then
		transit(char, root, pair.doorA, exitA)
		Portals.LocalWorld, Portals.LocalLobby = pair.base, false
		pair.liveIn, pair.liveOut = false, true
		if pair.inView then
			PortalView.Hide(pair.inView)
		end
		setLight(copy)
		FxHook.Call("PortalPass", player, "Enter", pair.door)
	else
		lastTransit = os.clock() -- мир не пришёл: сервер сам застримит и перенесёт
	end
	Net.EnterDoor.Fire({ base = pair.base })
end

local function tryExit(pair: Pair, char: Model, root: BasePart)
	transit(char, root, pair.exitA :: Anchor, pair.doorA)
	Portals.LocalWorld, Portals.LocalLobby = nil, true
	pair.liveIn, pair.liveOut = true, false
	if pair.outView then
		PortalView.Hide(pair.outView)
	end
	setLight(nil)
	FxHook.Call("PortalPass", player, "Exit", pair.door)
	Net.ExitDoor.Fire()
end

-- До камеры (Camera − 1): пересечение проёма за этот кадр.
local function stepTransit()
	local char, root = body()
	if not char or not root then
		lastPos = nil
		return
	end
	local pos, prev = root.Position, lastPos
	lastPos = pos
	if not prev or os.clock() - lastTransit < P.Cooldown or char:GetAttribute("Ragdolled") == true then
		return
	end
	local world, base = inWorld()
	for _, pair in pairsByDoor do
		if not world and PortalMath.Crossed(pair.doorA, prev, pos) then
			return tryEnter(pair, char, root)
		elseif world and pair.base == base and pair.exitA and PortalMath.Crossed(pair.exitA, prev, pos) then
			return tryExit(pair, char, root)
		end
	end
end

-- Камера за проёмом (сразу после перехода камера оказывается за проёмом-назначением).
local function behind(a: Anchor?, cam: Vector3, recent: boolean): boolean
	if not a or not recent then
		return false
	end
	local l = PortalMath.Local(a, cam)
	return l.Z > 0 and math.abs(l.X) <= a.HalfWidth + 3 and l.Magnitude <= P.FadeRange
end

-- После камеры (Camera + 1): живые виды и скрытие рамки за спиной камеры после перехода.
local function stepViews()
	local cam = workspace.CurrentCamera.CFrame
	local recent = os.clock() - lastTransit < 3
	for _, pair in pairsByDoor do
		if pair.liveIn and pair.inView then
			PortalView.Update(pair.inView, cam)
		end
		if pair.liveOut and pair.outView then
			PortalView.Update(pair.outView, cam)
		end
		fade(pair, "door", pair.doorParts, behind(pair.doorA, cam.Position, recent))
		fade(pair, "arch", pair.archParts, behind(pair.exitA, cam.Position, recent))
	end
end

-- ── сборка/жизнь видов (4 раза в секунду) ──

local function manageViews(pair: Pair, pos: Vector3, world: boolean, base: number)
	local a = pair.exitA
	local mine = world and pair.base == base and a ~= nil
	local near = PortalMath.Distance(pair.doorA, pos)
	local wantIn = not world and a ~= nil and pair.door:GetAttribute("Closing") ~= true and near <= P.ViewRadius
	-- вид лобби строим ещё в лобби у самой двери (лобби там точно застримлено), живёт, пока мы в мире
	local wantOut = mine or (wantIn and near <= P.ViewRadius / 3)
	if wantIn and not pair.inView and pair.copy and a then
		pair.inView = PortalView.ForWorld(pair.doorA, a, pair.toWorld, pair.copy, LightingFx.PresetAttrs(pair.copy))
	end
	if wantOut and not pair.outView and a then
		pair.outView = PortalView.ForLobby(a, pair.doorA, pair.toWorld:Inverse(), pair.door, LightingFx.PresetAttrs(nil))
	end
	pair.liveIn, pair.liveOut = wantIn, mine
	local now = os.clock()
	local vin, vout = pair.inView, pair.outView
	if vin then
		if wantIn then
			vin.idleSince = now
		else
			PortalView.Hide(vin)
			if now - vin.idleSince > P.KeepSeconds then
				dropViews(pair, "in")
			end
		end
	end
	if vout then
		if mine or wantOut then
			vout.idleSince = now
		end
		if not mine then
			PortalView.Hide(vout)
			if now - vout.idleSince > P.KeepSeconds then
				dropViews(pair, "out")
			end
		end
	end
	local liveFx = wantIn and pair.inView ~= nil
	if liveFx ~= pair.liveFx then
		pair.liveFx = liveFx
		FxHook.Call("PortalLive", pair.door, liveFx) -- vfx: в проёме живой вид (вихрь можно приглушить)
	end
end

local function manage()
	local _, root = body()
	local pos = if root then root.Position else workspace.CurrentCamera.CFrame.Position
	if os.clock() - lastTransit > 3 then -- сервер не подтвердил (отказ/отскок) — верим его состоянию
		Portals.LocalWorld, Portals.LocalLobby = nil, false
	end
	local world, base = inWorld()
	for door, pair in pairsByDoor do
		if not door.Parent then
			untrack(door)
		else
			refresh(pair)
			manageViews(pair, pos, world, base)
		end
	end
	-- свет по факту (запасной серверный телепорт, отскок после отказа)
	if world and lit == "lobby" then
		for _, p in pairsByDoor do
			if p.base == base and p.copy then
				setLight(p.copy)
				break
			end
		end
	elseif not world and lit == "world" then
		setLight(nil)
	end
end

-- Тест (Studio: в скрытом окне RenderStepped не идёт): один кадр перехода и видов вручную.
function Portals.DebugStep()
	stepTransit()
	stepViews()
end

-- Сервер подтвердил состояние (Run/init, пакет RunState): локальное ожидание снято.
function Portals.Confirmed(state: string)
	if state == "InWorld" or state == "Spectating" then
		Portals.LocalWorld = nil
	elseif state == "Lobby" or state == "Done" then
		Portals.LocalLobby = false
	end
end

function Portals.Start(state: () -> (string, number))
	getState = state
	task.spawn(function()
		local folder = workspace:WaitForChild("Doors")
		for _, d in folder:GetChildren() do
			track(d)
		end
		folder.ChildAdded:Connect(function(d)
			task.defer(track, d) -- атрибуты приходят вместе с моделью; defer — на всякий случай
		end)
		folder.ChildRemoved:Connect(untrack)
	end)
	RunService:BindToRenderStep("SAD_PortalTransit", Enum.RenderPriority.Camera.Value - 1, stepTransit)
	RunService:BindToRenderStep("SAD_PortalViews", Enum.RenderPriority.Camera.Value + 1, stepViews)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(manage :: any)
			if not ok then
				warn("[Portals] manage error:", err)
			end
		end
	end)
end

return Portals
