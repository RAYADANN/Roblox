--!strict
-- Guardian3D (sound v2): 3D-звуки хранителя — шаги и рык у модели. Модель: workspace.WorldCopies.Copy<base>.Guardian
-- (Model с HumanoidRootPart, атрибуты State = Idle/Wake/Chase/Hit/Return/Stop, Base, World — ставит coder-core).
-- Шаги идут, пока State = Chase/Return и корень реально движется; шаг = ~9 studs пути (крупный зверь).
-- Звуки сидят на корне модели → едут с ним, затухание по расстоянию (InverseTapered).
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Sfx)

local Guardian3D = {}

local STRIDE = 9 -- studs на шаг
local MIN_SPEED = 4 -- ниже — стоит, шагов нет
local MIN_INTERVAL, MAX_INTERVAL = 0.22, 0.7
local STEP_DIST = 160
local ROAR_DIST = 220

local function findGuardian(base: number): Model?
	local copies = workspace:FindFirstChild("WorldCopies")
	local copy = copies and copies:FindFirstChild("Copy" .. base)
	local g = copy and copy:FindFirstChild("Guardian")
	return if g and g:IsA("Model") then g else nil
end

local function rootOf(m: Model): BasePart?
	local r = m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- Рык/удар у хранителя базы base; модели нет (не застримилась) — 2D.
function Guardian3D.Roar(base: number, key: string)
	local m = findGuardian(base)
	local r = if m then rootOf(m) else nil
	if r then
		Sfx.PlayAt(key, r, nil, ROAR_DIST)
	else
		Sfx.Play(key)
	end
end

-- Шаг по маркеру Step клипа Run (Run.GuardianStep).
function Guardian3D.Step(base: number)
	local m = findGuardian(base)
	local r = if m then rootOf(m) else nil
	if r then
		Sfx.PlayAt("GuardianStep", r, nil, STEP_DIST)
	end
end

local nextStep: { [Model]: number } = {}

function Guardian3D.Start()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.05 then
			return
		end
		acc = 0
		local copies = workspace:FindFirstChild("WorldCopies")
		if not copies then
			return
		end
		local now = os.clock()
		for _, copy in copies:GetChildren() do
			local g = copy:FindFirstChild("Guardian")
			if g and g:IsA("Model") then
				local state = g:GetAttribute("State")
				local root = rootOf(g)
				-- AnimSteps (coder-core GuardianMarkers): шаги звучат по маркеру Step (Guardian3D.Step) — тут только заглушка
				if root and (state == "Chase" or state == "Return") and not g:GetAttribute("AnimSteps") then
					local speed = root.AssemblyLinearVelocity.Magnitude
					if speed >= MIN_SPEED and now >= (nextStep[g] or 0) then
						nextStep[g] = now + math.clamp(STRIDE / speed, MIN_INTERVAL, MAX_INTERVAL)
						Sfx.PlayAt("GuardianStep", root, nil, STEP_DIST)
					end
				end
			end
		end
		for g in nextStep do
			if not g.Parent then
				nextStep[g] = nil
			end
		end
	end)
end

return Guardian3D
