--!strict
-- DoorAnim (coder-core, клиент): створки двери у базы (workspace.Doors.Base<N>). Появилась дверь → Fx.DoorOpen(model)
-- и через LeafOpenDelay створки Leaf_L/Leaf_R плавно распахиваются НАРУЖУ (к LookVector) вокруг Attachments
-- Leaf_*.Hinge_* (ось — вертикаль модели). Closing=true → Fx.DoorClose(model) и створки закрываются.
-- Локально: сервер створки не двигает, поэтому клиентские CFrame не перетираются. Glow_Leaf_* приварены
-- (WeldConstraint) к створке — едут следом за .CFrame. Нет створок/петель (заглушка) — только Fx.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DoorConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DoorConfig"))
local FxHook = require(script.Parent:WaitForChild("FxHook"))

local D = DoorConfig.Door
local LEAVES = { { "Leaf_L", "Hinge_L" }, { "Leaf_R", "Hinge_R" } }

type Leaf = { part: BasePart, closed: CFrame, hinge: CFrame, sign: number }
type Rec = { leaves: { Leaf }, angle: number, from: number, to: number, t0: number, dur: number, back: boolean }

local DoorAnim = {}

local recs: { [Model]: Rec } = {}
local conn: RBXScriptConnection? = nil

-- Back Out: 0→1 с лёгким перехлётом (створка «бьётся» об упор).
local function backOut(x: number): number
	local c1 = 1.4
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

local function leavesOf(model: Model): { Leaf }
	local out: { Leaf } = {}
	local pivot = model:GetPivot()
	-- петля на оси вращения вертикали МОДЕЛИ (а не Attachment): наклон петли в FBX створку не перекосит
	local rot = pivot.Rotation
	for _, pair in LEAVES do
		local part = model:FindFirstChild(pair[1], true)
		local att = part and part:FindFirstChild(pair[2])
		if part and part:IsA("BasePart") and att and att:IsA("Attachment") then
			local hinge = CFrame.new(att.WorldPosition) * rot
			-- наружу = к LookVector (−Z модели): знак угла — по стороне створки от петли (x в пространстве петли)
			local x = hinge:PointToObjectSpace(part.Position).X
			table.insert(out, { part = part, closed = part.CFrame, hinge = hinge, sign = if x >= 0 then 1 else -1 })
		end
	end
	return out
end

local function apply(rec: Rec)
	for _, l in rec.leaves do
		if l.part.Parent then
			local r = CFrame.Angles(0, math.rad(rec.angle * l.sign), 0)
			l.part.CFrame = l.hinge * r * l.hinge:ToObjectSpace(l.closed)
		end
	end
end

local function step()
	local t = os.clock()
	local busy = false
	for model, rec in recs do
		if not model.Parent then
			recs[model] = nil
			continue
		end
		if rec.t0 > t then
			busy = true
			continue
		end
		if rec.dur > 0 and rec.angle ~= rec.to then
			local x = math.clamp((t - rec.t0) / rec.dur, 0, 1)
			local e = if rec.back then backOut(x) else smooth(x)
			rec.angle = if x >= 1 then rec.to else rec.from + (rec.to - rec.from) * e
			apply(rec)
			busy = busy or x < 1
		end
	end
	if not busy and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function run()
	if not conn then
		conn = RunService.Heartbeat:Connect(step)
	end
end

local function animate(rec: Rec, to: number, dur: number, delay: number, back: boolean)
	rec.from, rec.to, rec.dur, rec.back = rec.angle, to, dur, back
	rec.t0 = os.clock() + delay
	run()
end

local function onClosing(model: Model, rec: Rec)
	if model:GetAttribute("Closing") == true then
		FxHook.Call("DoorClose", model)
		animate(rec, 0, D.LeafCloseTime, 0, false)
	end
end

local function track(model: Instance)
	if not model:IsA("Model") or recs[model] or model:GetAttribute("Closing") == true then
		return
	end
	local rec: Rec = { leaves = leavesOf(model), angle = 0, from = 0, to = 0, t0 = 0, dur = 0, back = false }
	recs[model] = rec
	FxHook.Call("DoorOpen", model)
	animate(rec, D.LeafOpenDeg, D.LeafOpenTime, D.LeafOpenDelay, true)
	model:GetAttributeChangedSignal("Closing"):Connect(function()
		onClosing(model, rec)
	end)
end

function DoorAnim.Start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Doors")
		folder.ChildAdded:Connect(function(m)
			-- Atomic-модель приходит целиком; кадр на PivotTo/атрибуты
			task.defer(track, m)
		end)
		for _, m in folder:GetChildren() do
			track(m)
		end
	end)
end

return DoorAnim
