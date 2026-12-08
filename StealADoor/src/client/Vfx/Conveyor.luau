--!strict
-- Vfx/Conveyor (vfx v1): двери конвейера (workspace.ClientConveyor, модели coder-core).
--   Idle-анимация частей — Fx.TrackDoor. Появление: в первые SPAWN доли пути дверь вырастает из точки (масштаб
--   0.05 → 1, back-out) со вспышкой-кольцом цвета редкости; в последние VANISH — сжимается и исчезает с хлопком.
--   Время жизни двери t = progress + (ServerTime − at) / travelTime — те же данные, что у coder-core (Run.ConveyorDoors).
local Players = game:GetService("Players")

local Conveyor = {}

local SPAWN = 0.035 -- доля пути на «вырастание»
local VANISH = 0.03 -- доля пути на «исчезание»

type Rec = { model: Model, id: number, spawned: boolean, scale: number, lastCf: CFrame, rarity: string }
local recs: { [Model]: Rec } = {}
local doorsById: { [number]: any } = {}
local Fx: any = nil

local function lifeT(d: any): number?
	if not d or type(d.travelTime) ~= "number" or d.travelTime <= 0 then
		return nil
	end
	return d.progress + (workspace:GetServerTimeNow() - d.at) / d.travelTime
end

local function onAdded(m: Instance)
	if not m:IsA("Model") then
		return
	end
	local id = tonumber(m:GetAttribute("DoorId")) or tonumber(m.Name:match("%d+$")) or 0
	local r = m:GetAttribute("Rarity")
	recs[m] = { model = m, id = id, spawned = false, scale = 1, lastCf = m:GetPivot(), rarity = if type(r) == "string" then r else "Common" }
	Fx.TrackDoor(m)
end

local function onRemoved(m: Instance)
	local rec = recs[m :: Model]
	if not rec then
		return
	end
	recs[m :: Model] = nil
	-- дошла до конца ленты → хлопок; пропала посреди ленты (купили) — без эффекта (DoorOpen у базы)
	local t = lifeT(doorsById[rec.id])
	if rec.spawned and (t == nil or t >= 1 - VANISH * 2) and rec.lastCf.Position.Y > -500 then
		Fx.DoorVanish(rec.lastCf, rec.rarity)
	end
end

function Conveyor.Step()
	if not Fx then
		return
	end
	for m, rec in recs do
		if not m.Parent then
			continue
		end
		local cf = m:GetPivot()
		if cf.Position.Y < -500 then
			continue -- ещё не поставлена на путь
		end
		rec.lastCf = cf
		local t = lifeT(doorsById[rec.id])
		if not t then
			continue
		end
		local want = 1
		if t < SPAWN then
			want = math.max(0.05, Fx.Lib.BackOut(math.clamp(t / SPAWN, 0, 1), 1.6))
			if not rec.spawned then
				rec.spawned = true
				Fx.DoorSpawn(m)
			end
		elseif t > 1 - VANISH then
			local x = math.clamp((t - (1 - VANISH)) / VANISH, 0, 1)
			want = math.max(0.05, 1 - x * x)
		end
		rec.spawned = true
		if math.abs(want - rec.scale) > 1e-3 then
			rec.scale = want
			Fx.PauseDoor(m, want < 0.999)
			m:ScaleTo(want)
		end
	end
end

function Conveyor.Start(fx: any)
	Fx = fx
	task.spawn(function()
		local Run = require(Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Run")) :: any
		local function apply(list: { any })
			table.clear(doorsById)
			for _, d in list do
				doorsById[d.id] = d
			end
		end
		apply(Run.ConveyorDoors or {})
		Run.ConveyorChanged:Connect(apply)
	end)
	task.spawn(function()
		local f = workspace:WaitForChild("ClientConveyor", math.huge)
		if not f then
			return
		end
		f.ChildAdded:Connect(function(c)
			task.defer(onAdded, c)
		end)
		f.ChildRemoved:Connect(onRemoved)
		for _, c in f:GetChildren() do
			onAdded(c)
		end
	end)
end

return Conveyor
