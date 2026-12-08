--!strict
-- Красный контур врагов в матче (как RIVALS): Highlight без заливки на персонажах противников и ботах.
-- Враг = тот же MatchId (атрибут игрока / бота), другой Team. Союзникам и вне матча — ничего.
-- Видим только не за стенами (DepthMode Occluded) — без «волхака». Скан 4 раза в секунду: бойцов ≤ 8.

local Players = game:GetService("Players")

local EnemyOutline = {}

local SCAN_INTERVAL = 0.25
local NAME = "EnemyOutline"
local OUTLINE_COLOR = Color3.fromRGB(255, 45, 45)
local ACTIVE_STATES = { Countdown = true, Round = true, Dead = true, RoundEnd = true }

local player = Players.LocalPlayer
local outlined: { [Model]: Highlight } = {}

local function myMatch(): (string?, string?)
	local state = player:GetAttribute("MatchState")
	local id = player:GetAttribute("MatchId")
	if typeof(state) ~= "string" or not ACTIVE_STATES[state] or typeof(id) ~= "string" or id == "" then
		return nil, nil
	end
	local team = player:GetAttribute("Team")
	return id, if typeof(team) == "string" then team else nil
end

local function alive(model: Model): boolean
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function collectEnemies(matchId: string, team: string?): { [Model]: boolean }
	local out: { [Model]: boolean } = {}
	for _, other in Players:GetPlayers() do
		local char = other.Character
		if other ~= player and char and other:GetAttribute("MatchId") == matchId and other:GetAttribute("Team") ~= team then
			out[char] = true
		end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, m in bots:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("MatchId") == matchId and m:GetAttribute("Team") ~= team then
				out[m] = true
			end
		end
	end
	for m in out do
		if not alive(m) then
			out[m] = nil
		end
	end
	return out
end

local function add(model: Model)
	local h = Instance.new("Highlight")
	h.Name = NAME
	h.FillTransparency = 1
	h.OutlineTransparency = 0
	h.OutlineColor = OUTLINE_COLOR
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	outlined[model] = h
end

local function scan()
	local matchId, team = myMatch()
	local enemies: { [Model]: boolean } = if matchId then collectEnemies(matchId, team) else {}
	for model, h in outlined do
		if not enemies[model] or model.Parent == nil or h.Parent ~= model then
			h:Destroy()
			outlined[model] = nil
		end
	end
	for model, _ in pairs(enemies) do
		if not outlined[model] then
			add(model)
		end
	end
end

function EnemyOutline.start()
	task.spawn(function()
		while true do
			scan()
			task.wait(SCAN_INTERVAL)
		end
	end)
end

return EnemyOutline
