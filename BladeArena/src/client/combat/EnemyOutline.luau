--!strict
-- Обводка бойцов (gameplay_v2). Красный Highlight на врагах (боты тоже), синий — на союзниках (командные режимы,
-- shared/combat/Relation). DepthMode = Occluded: видно только то, что в прямой видимости, сквозь стены — нет.
-- Исключение — убийца: после твоего возрождения он виден сквозь стены (AlwaysOnTop) Outline.KillerRevealTime с
-- или пока не умрёт. Числа и цвета — CombatConfig.Outline.
-- Бюджет: движок рисует ≤ 31 Highlight одновременно на всё (VFX тоже их берёт) — свои ≤ Outline.MaxOutlines,
-- ближайшие; пул без пересоздания; список пересчитывается Outline.UpdateHz раз в секунду, не каждый кадр.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local Relation = require(ReplicatedStorage.shared.combat.Relation)

type Style = { Fill: Color3, FillTransparency: number, Outline: Color3, OutlineTransparency: number }

local EnemyOutline = {}

local player = Players.LocalPlayer
local folder: Folder? = nil
local pool: { Highlight } = {}
local active: { [Model]: Highlight } = {}
local pendingKiller: Model? = nil -- убил нас; ждём возрождения
local revealModel: Model? = nil
local revealUntil = 0
local accum = math.huge

local function getFolder(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local nf = Instance.new("Folder")
	nf.Name = "BA_Outlines"
	nf.Parent = workspace
	folder = nf
	return nf
end

local function take(): Highlight
	local h = table.remove(pool)
	if h then
		return h
	end
	local nh = Instance.new("Highlight")
	nh.Name = "BA_Outline"
	nh.Enabled = false
	nh.Parent = getFolder()
	return nh
end

local function release(model: Model)
	local h = active[model]
	if h then
		h.Enabled = false
		h.Adornee = nil
		active[model] = nil
		table.insert(pool, h)
	end
end

local function apply(h: Highlight, style: Style, onTop: boolean)
	h.FillColor = style.Fill
	h.FillTransparency = style.FillTransparency
	h.OutlineColor = style.Outline
	h.OutlineTransparency = style.OutlineTransparency
	h.DepthMode = if onTop then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
end

local function revealing(model: Model, now: number): boolean
	return model == revealModel and now < revealUntil and Participants.isAlive(model)
end

local function clearAll()
	for model in active do
		release(model)
	end
end

local function refresh()
	local cfg = CombatConfig.Outline
	local now = os.clock()
	if revealModel and not revealing(revealModel, now) then
		revealModel = nil
	end
	local camera = workspace.CurrentCamera
	if not cfg.Enabled or not camera or player:GetAttribute(MatchConfig.InLobbyAttribute) == true then
		clearAll()
		return
	end
	local eye = camera.CFrame.Position
	local list: { { model: Model, dist: number, kind: Relation.Kind } } = {}
	for _, model in Participants.listAlive() do
		local kind = Relation.of(model)
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if kind ~= "Self" and root then
			local dist = (root.Position - eye).Magnitude
			if dist <= cfg.MaxDistance or model == revealModel then
				table.insert(list, { model = model, dist = if model == revealModel then -1 else dist, kind = kind })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.dist < b.dist
	end)
	local keep: { [Model]: boolean } = {}
	for i = 1, math.min(#list, cfg.MaxOutlines) do
		local item = list[i]
		local model = item.model
		keep[model] = true
		local h = active[model] or take()
		active[model] = h
		local onTop = revealing(model, now)
		local style: Style = if onTop then cfg.Killer elseif item.kind == "Ally" then cfg.Ally else cfg.Enemy
		apply(h, style, onTop)
		if h.Adornee ~= model then
			h.Adornee = model
		end
		h.Enabled = true
	end
	for model in active do
		if not keep[model] then
			release(model)
		end
	end
end

-- Убийца после возрождения — сквозь стены (вызывается на CharacterAdded).
local function startReveal()
	local killer = pendingKiller
	pendingKiller = nil
	if killer and killer.Parent and Participants.isAlive(killer) then
		revealModel = killer
		revealUntil = os.clock() + CombatConfig.Outline.KillerRevealTime
	end
	accum = math.huge -- пересчитать в следующий кадр
end

function EnemyOutline.start(combat: any)
	if combat and combat.Kill then
		combat.Kill:Connect(function(killer: Model?, victim: Model?)
			if victim and victim == player.Character and killer and killer ~= victim then
				pendingKiller = killer
			end
			if victim then
				if victim == revealModel then
					revealModel = nil -- убийца умер — подсветка сквозь стены гаснет
				end
				release(victim)
			end
		end)
	end
	player.CharacterAdded:Connect(startReveal)
	player:GetAttributeChangedSignal(MatchConfig.InLobbyAttribute):Connect(function()
		if player:GetAttribute(MatchConfig.InLobbyAttribute) == true then
			pendingKiller, revealModel = nil, nil
		end
		accum = math.huge
	end)
	RunService.Heartbeat:Connect(function(dt)
		accum += dt
		if accum >= 1 / CombatConfig.Outline.UpdateHz then
			accum = 0
			refresh()
		end
	end)
end

-- Studio/отладка: состояние обводки.
function EnemyOutline.debugState(): { active: number, reveal: string? }
	local n = 0
	for _ in active do
		n += 1
	end
	return { active = n, reveal = if revealModel then revealModel.Name else nil }
end

return EnemyOutline
