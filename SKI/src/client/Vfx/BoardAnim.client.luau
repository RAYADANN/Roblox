--!strict
-- BoardAnim (coder, boards v4): клиентская анимация деталей досок по атрибутам (docs/reports/3d_boards_v4.md).
--   Spin=true + SpinSpeed (°/с) + SpinAxis (Vector3, ось в системе доски; по умолчанию вверх) [+ BobAmp (studs), BobPeriod (с)]
--   HueCycle=true + HuePeriod (с) + HueOffset (0..1) — перелив цвета по кругу HSV (S ≥ 0.6, V — из исходного цвета).
-- Работает для любой модели доски в Workspace (персонажи, витрина, статуи, Replay) и в ViewportFrame (PlayerGui:
-- превью магазина/LOCKER). Один Heartbeat, реестр через DescendantAdded. Дальше MAX_DIST studs от камеры не анимируем.
-- Сервер ничего не крутит. Приваренные детали: WeldConstraint → Weld с анимируемым C0 (только на этом клиенте);
-- Anchored (витрина/ViewportFrame): CFrame = primary.CFrame * смещение.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MAX_DIST = 200 -- studs
local MAX_DIST_SQ = MAX_DIST * MAX_DIST
local DEFAULT_SPIN_SPEED = 90 -- °/с, если SpinSpeed не задан
local DEFAULT_BOB_PERIOD = 2 -- с
local DEFAULT_HUE_PERIOD = 6 -- с
local MIN_SATURATION = 0.6
local WELD_RECHECK = 1 -- с: заново снимать WeldConstraint, если игра приварила деталь после регистрации

type SpinEntry = {
	part: BasePart,
	primary: BasePart,
	model: Model,
	base: CFrame,
	speed: number,
	axis: Vector3,
	bobAmp: number,
	bobPeriod: number,
	weld: Weld?,
	recheck: number,
}
type HueEntry = { part: BasePart, period: number, offset: number, s: number, v: number }

local player = Players.LocalPlayer
local spins: { [BasePart]: SpinEntry } = {}
local hues: { [BasePart]: HueEntry } = {}

local function findPrimary(part: BasePart): (Model?, BasePart?)
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		local p = m.PrimaryPart
		if p and p ~= part then
			return m, p
		end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model") or nil
	end
	return nil, nil
end

local function inScope(inst: Instance): boolean
	if inst:IsDescendantOf(workspace) then
		return true
	end
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	return pg ~= nil and inst:IsDescendantOf(pg)
end

local function register(part: BasePart)
	if part:GetAttribute("Spin") == true and not spins[part] then
		local model, primary = findPrimary(part)
		if model and primary then
			local axis = part:GetAttribute("SpinAxis")
			local ax = if typeof(axis) == "Vector3" and axis.Magnitude > 1e-3 then axis.Unit else Vector3.yAxis
			spins[part] = {
				part = part,
				primary = primary,
				model = model,
				base = primary.CFrame:ToObjectSpace(part.CFrame),
				speed = tonumber(part:GetAttribute("SpinSpeed")) or DEFAULT_SPIN_SPEED,
				axis = ax,
				bobAmp = tonumber(part:GetAttribute("BobAmp")) or 0,
				bobPeriod = math.max(tonumber(part:GetAttribute("BobPeriod")) or DEFAULT_BOB_PERIOD, 0.05),
				weld = nil,
				recheck = 0,
			}
		end
	end
	if part:GetAttribute("HueCycle") == true and not hues[part] then
		local _, s, v = part.Color:ToHSV()
		hues[part] = {
			part = part,
			period = math.max(tonumber(part:GetAttribute("HuePeriod")) or DEFAULT_HUE_PERIOD, 0.1),
			offset = tonumber(part:GetAttribute("HueOffset")) or 0,
			s = math.max(s, MIN_SATURATION),
			v = v,
		}
	end
end

local function onAdded(inst: Instance)
	if inst:IsA("BasePart") and (inst:GetAttribute("Spin") ~= nil or inst:GetAttribute("HueCycle") ~= nil) then
		register(inst)
	end
end

-- Снять WeldConstraint с анимируемой детали и поставить Weld (Part0 = primary) — C0 крутим сами.
local function takeOverWeld(e: SpinEntry)
	for _, d in e.model:GetDescendants() do
		if d:IsA("WeldConstraint") and (d.Part1 == e.part or d.Part0 == e.part) then
			d:Destroy()
		end
	end
	local w = e.weld
	if not w or w.Parent == nil then
		w = Instance.new("Weld")
		w.Name = "BoardAnimWeld"
		w.Part0 = e.primary
		w.Part1 = e.part
		w.C0 = e.base
		w.Parent = e.part
		e.weld = w
	end
end

local function spinCFrame(e: SpinEntry, t: number): CFrame
	local bob = 0
	if e.bobAmp ~= 0 then
		bob = math.sin(t * math.pi * 2 / e.bobPeriod) * e.bobAmp * e.model:GetScale()
	end
	return CFrame.new(e.base.Position + Vector3.new(0, bob, 0)) * CFrame.fromAxisAngle(e.axis, math.rad(e.speed) * t) * e.base.Rotation
end

local function viewportVisible(part: BasePart): boolean
	local vf = part:FindFirstAncestorOfClass("ViewportFrame")
	return vf == nil or vf.Visible
end

local function step()
	local t = os.clock()
	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.zero

	for part, e in spins do
		if part.Parent == nil or not inScope(part) or e.primary.Parent == nil then
			spins[part] = nil
			continue
		end
		local inViewport = part:FindFirstAncestorOfClass("ViewportFrame") ~= nil
		if inViewport then
			if not viewportVisible(part) then
				continue
			end
		elseif (e.primary.Position - camPos):Dot(e.primary.Position - camPos) > MAX_DIST_SQ then
			continue
		end
		if part.Anchored then
			part.CFrame = e.primary.CFrame * spinCFrame(e, t)
		else
			if e.weld == nil or e.weld.Parent == nil or t >= e.recheck then
				takeOverWeld(e)
				e.recheck = t + WELD_RECHECK
			end
			local w = e.weld
			if w then
				w.C0 = spinCFrame(e, t)
			end
		end
	end

	for part, e in hues do
		if part.Parent == nil or not inScope(part) then
			hues[part] = nil
			continue
		end
		if not part:FindFirstAncestorOfClass("ViewportFrame") and (part.Position - camPos):Dot(part.Position - camPos) > MAX_DIST_SQ then
			continue
		end
		part.Color = Color3.fromHSV((t / e.period + e.offset) % 1, e.s, e.v)
	end
end

local function watch(root: Instance)
	for _, d in root:GetDescendants() do
		onAdded(d)
	end
	root.DescendantAdded:Connect(onAdded)
end

watch(workspace)
if player then
	local pg = player:WaitForChild("PlayerGui")
	watch(pg)
end
RunService.Heartbeat:Connect(step)
