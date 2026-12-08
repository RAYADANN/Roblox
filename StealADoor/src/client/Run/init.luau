--!strict
-- Run (coder-core, клиент): ЕДИНСТВЕННАЯ точка core-событий для ui/vfx/звука (двери, конвейер, забег, хранитель).
-- ui: local Run = require(Players.LocalPlayer.PlayerScripts:WaitForChild("Client"):WaitForChild("Run"))
-- Состояние: Run.State ("Lobby"|"InWorld"|"Carrying"|"Spectating"), Run.Base, Run.World, Run.RecSpeed (стат),
-- Run.Doors[base] (DoorPlaced), Run.ConveyorDoors (ConveyorSync). Сигналы (Signal, :Connect) — ниже.
-- Действия: Run.BuyDoor(id), Run.EnterDoor(base), Run.ExitDoor(), Run.GrabLootbox(), Run.SkipCutscene().
-- Вход/выход — шагом сквозь проём (Run/Portals, GDD §21); EnterDoor/ExitDoor — запасной путь (сервер переносит сам).
-- ui со своим Skip/баннером: Run.BuiltinSkip = false / Run.BuiltinBanner = false (до входа в мир).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal")) :: any
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WorldConfig"))
local FxHook = require(script:WaitForChild("FxHook"))
local Signs = require(script:WaitForChild("Signs"))
local Conveyor = require(script:WaitForChild("Conveyor"))
local Cutscene = require(script:WaitForChild("Cutscene"))
local Prompts = require(script:WaitForChild("Prompts"))
local LightingFx = require(script:WaitForChild("Lighting"))
local DoorAnim = require(script:WaitForChild("DoorAnim"))
local GuardianMarkers = require(script:WaitForChild("GuardianMarkers"))
local Portals = require(script:WaitForChild("Portals"))

local player = Players.LocalPlayer

local Run = {}

Run.State = "Lobby"
Run.Base = 0
Run.World = nil :: string?
Run.RecSpeed = 0
Run.Doors = {} :: { [number]: any } -- base → {base, ownerId, world, rarity}
Run.ConveyorDoors = {} :: { any }
Run.BuiltinSkip = true
Run.BuiltinBanner = true

-- ── сигналы для ui / vfx / звука ──
Run.StateChanged = Signal.new() -- (packet RunState) — любое изменение
Run.WorldEntered = Signal.new() -- (world, firstTime, spectating) — вход: баннер с именем мира
Run.WorldLeft = Signal.new() -- (world, done) — вышел в лобби (done = вынес лутбокс)
Run.CutsceneStarted = Signal.new() -- (world)
Run.CutsceneEnded = Signal.new() -- (world)
Run.LootboxGrabbed = Signal.new() -- () — взял лутбокс (музыка погони, камера)
Run.GuardianWoke = Signal.new() -- (base) — хранитель проснулся (рык, тряска, VFX)
Run.GuardianChanged = Signal.new() -- ({base, state, at}) — Idle/Wake/Chase/Hit/Return/Stop
-- маркеры клипов хранителя (GuardianMarkers; без клипа — по страховке): звук/тряска строго в такт анимации
Run.GuardianRoar = Signal.new() -- (base) — рёв: Wake (маркер Roar) и кат-сцена
Run.GuardianImpact = Signal.new() -- (base, kind) — "Slam" (лапы в землю: Wake, кат-сцена) | "Swipe" (удар Hit)
Run.GuardianStep = Signal.new() -- (base) — шаг галопа (маркер Step клипа Run); без клипа звук шагов — по скорости
Run.Caught = Signal.new() -- () — меня поймали (удар, рэгдолл уже идёт)
Run.Safe = Signal.new() -- () — добежал до сейф-зоны
Run.RunDone = Signal.new() -- (world) — вынес лутбокс (вау-отклик, лутбокс летит на базу)
Run.DoorPlaced = Signal.new() -- ({base, ownerId, world, rarity}) — дверь встала у базы
Run.DoorRemoved = Signal.new() -- ({base})
Run.BuyResult = Signal.new() -- ({id, ok, reason}) — "NoCash"|"HasDoor"|"BaseFull"|"Gone"|"TooFar"|"Busy"|…
Run.ConveyorChanged = Signal.new() -- (doors)

function Run.BuyDoor(id: number)
	Net.BuyDoor.Fire({ id = id })
end
function Run.EnterDoor(base: number)
	Net.EnterDoor.Fire({ base = base })
end
function Run.ExitDoor()
	Net.ExitDoor.Fire()
end
function Run.GrabLootbox()
	Net.GrabLootbox.Fire()
end
function Run.SkipCutscene()
	Cutscene.Skip()
end
function Run.WorldName(world: string?): string
	local w = world and WorldConfig.ById[world]
	return if w then w.Name else ""
end

local function copyOf(base: number): Instance?
	local copies = workspace:WaitForChild("WorldCopies", 5)
	return copies and copies:WaitForChild("Copy" .. base, 5)
end

-- ── Fx (vfx, ReplicatedStorage.Shared.Fx; нет — no-op). Список имён — docs/contracts.md «coder-core v1.2 Fx». ──
local guardianPrev: { [number]: string } = {} -- base → прошлое состояние хранителя

local function ownerOf(base: number): Player?
	local d = Run.Doors[base]
	return if d then Players:GetPlayerByUserId(d.ownerId) else nil
end

local function copyChild(base: number, name: string): Instance?
	local copies = workspace:FindFirstChild("WorldCopies")
	local copy = copies and copies:FindFirstChild("Copy" .. base)
	return copy and copy:FindFirstChild(name)
end

-- GuardianState приходит всем в копии мира (владелец + зрители) → эффекты видят все внутри.
local function guardianFx(p: any)
	local prev = guardianPrev[p.base]
	guardianPrev[p.base] = p.state
	if p.state == prev or prev == nil then -- первый пакет при входе — снимок состояния, не событие
		return
	end
	local g = copyChild(p.base, "Guardian")
	GuardianMarkers.OnState(if g and g:IsA("Model") then g else nil, p.state) -- рёв/удар — на маркерах (onMarker)
	if p.state == "Wake" and prev == "Idle" then -- из сна просыпается только от взятия лутбокса
		FxHook.Call("LootboxGrab", ownerOf(p.base), copyChild(p.base, "Lootbox"))
	end
end

-- Маркер клипа хранителя → Fx + сигналы для звука. Hit/Impact = поимка (Hit бывает только при ней).
local function onMarker(g: Model, key: string, marker: string, _param: string)
	local base = g:GetAttribute("Base")
	if type(base) ~= "number" then
		return
	end
	if marker == "Roar" then
		FxHook.Call("GuardianWake", g)
		Run.GuardianRoar:Fire(base)
	elseif marker == "Impact" and key == "Hit" then
		FxHook.Call("Caught", ownerOf(base))
		Run.GuardianImpact:Fire(base, "Swipe")
	elseif marker == "Impact" then
		FxHook.Call("GuardianStep", g) -- пыль + короткая тряска от удара лапами в землю
		Run.GuardianImpact:Fire(base, "Slam")
	elseif marker == "Step" then
		FxHook.Call("GuardianStep", g)
		Run.GuardianStep:Fire(base)
	end
end

local function onEnter(p: any, spectating: boolean)
	local world = p.world :: string
	FxHook.Call("PortalEnter", player)
	Run.WorldEntered:Fire(world, p.firstVisit, spectating)
	task.spawn(function()
		local copy = copyOf(p.base) -- свет мира включает Run/Portals в кадр перехода
		if p.firstVisit and WorldConfig.FirstEntryCutscene then
			if copy then
				Run.CutsceneStarted:Fire(world)
				Cutscene.Play(copy, world, Run.BuiltinSkip)
				Run.CutsceneEnded:Fire(world)
			end
		end
		if Run.BuiltinBanner and Run.State ~= "Lobby" then
			Cutscene.Banner(Run.WorldName(world))
		end
	end)
end

local function onRunState(p: any)
	local prev, prevWorld = Run.State, Run.World
	local s = p.state :: string
	if s == "InWorld" or s == "Spectating" or s == "Carrying" or s == "Caught" or s == "Safe" then
		Run.State = if s == "Caught" or s == "Safe" then (if s == "Safe" then "Carrying" else "InWorld") else s
		Run.Base, Run.World, Run.RecSpeed = p.base, p.world, p.recSpeed
	else
		Run.State, Run.Base, Run.World, Run.RecSpeed = "Lobby", 0, nil, 0
	end
	Portals.Confirmed(s)
	Run.StateChanged:Fire(p)
	if prev == "Lobby" and (s == "InWorld" or s == "Spectating") then
		onEnter(p, s == "Spectating")
	elseif s == "Carrying" and prev == "InWorld" then
		Run.LootboxGrabbed:Fire()
	elseif s == "Caught" then
		Run.Caught:Fire()
	elseif s == "Safe" then
		FxHook.Call("Safe", player) -- только у несущего (у зрителей Stop хранителя неотличим от прочих остановок)
		Run.Safe:Fire()
	elseif (s == "Lobby" or s == "Done") and prev ~= "Lobby" then
		FxHook.Call("PortalExit", player) -- свет лобби — Run/Portals (в кадр перехода)
		table.clear(guardianPrev)
		if s == "Done" then
			Run.RunDone:Fire(prevWorld)
		end
		Run.WorldLeft:Fire(prevWorld, s == "Done")
	end
end

function Run.Start()
	LightingFx.Start()
	DoorAnim.Start()
	GuardianMarkers.Start(onMarker)
	Signs.Start()
	Conveyor.Start(Run.BuyDoor)
	Prompts.IsOwner = function(base: number): boolean
		local d = Run.Doors[base]
		return d ~= nil and d.ownerId == player.UserId
	end
	Prompts.Start(function()
		return Run.State, Run.Base
	end)
	Portals.Start(function()
		return Run.State, Run.Base
	end)
	Net.ConveyorSync.On(function(p)
		Run.ConveyorDoors = p.doors
		Conveyor.Apply(p.doors)
		Run.ConveyorChanged:Fire(p.doors)
	end)
	Net.BuyDoorResult.On(function(p)
		Run.BuyResult:Fire(p)
	end)
	Net.DoorPlaced.On(function(p)
		Run.Doors[p.base] = p
		Run.DoorPlaced:Fire(p)
	end)
	Net.DoorRemoved.On(function(p)
		Run.Doors[p.base] = nil
		Run.DoorRemoved:Fire(p)
	end)
	Net.RunState.On(onRunState)
	Net.GuardianState.On(function(p)
		guardianFx(p)
		Run.GuardianChanged:Fire(p)
		if p.state == "Wake" then
			Run.GuardianWoke:Fire(p.base)
		end
	end)
end

return Run
