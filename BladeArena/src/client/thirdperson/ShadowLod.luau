--!strict
-- perf-match (30.11): тени чужих бойцов по дистанции. Замер в матче (TestSite, 8 ботов): бойцы давали ~85 %
-- треугольников теневого прохода (~115k из ~135k) и половину его draw call — меши тел R15/пакетов тяжёлые.
-- Дальше FAR studs тень бойца — пара пикселей; там CastShadow выключается у его частей, ближе NEAR — возвращается
-- (гистерезис, чтобы не мигало). Свой персонаж не трогаем. Проверка 4 раза в секунду, без работы в кадре.
-- Studio A/B: workspace.BA_PerfLegacy = true / "match" — тени у всех, как раньше.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local PHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local FAR = if PHONE then 45 else 70
local NEAR = if PHONE then 38 else 60
local PERIOD = 0.25

type Track = { model: Model, far: boolean, off: { [BasePart]: boolean } }

local ShadowLod = {}
local tracks: { [Model]: Track } = {}

local function legacy(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match")
end

local function setFar(t: Track, far: boolean)
	if t.far == far then
		return
	end
	t.far = far
	if far then
		for _, d in t.model:GetDescendants() do
			if d:IsA("BasePart") and d.CastShadow then
				d.CastShadow = false
				t.off[d] = true
			end
		end
	else
		for p in t.off do
			if p.Parent then
				p.CastShadow = true
			end
		end
		table.clear(t.off)
	end
end

local function watch(model: Instance)
	if not model:IsA("Model") or tracks[model] or model == Players.LocalPlayer.Character then
		return
	end
	local t: Track = { model = model, far = false, off = {} }
	tracks[model] = t
	model.DescendantAdded:Connect(function(d)
		-- одежда/аксессуары приходят после спавна: у дальнего бойца — сразу без тени
		if t.far and d:IsA("BasePart") and d.CastShadow then
			d.CastShadow = false
			t.off[d] = true
		end
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			tracks[model] = nil
		end
	end)
end

local function step()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local off = legacy()
	for model, t in tracks do
		local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if off or not root or not root:IsA("BasePart") then
			setFar(t, false)
			continue
		end
		local d = (root.Position - camPos).Magnitude
		setFar(t, if t.far then d > NEAR else d > FAR)
	end
end

local started = false
function ShadowLod.start(participantsFolder: string)
	if started then
		return
	end
	started = true
	local function watchFolder(f: Instance)
		for _, c in f:GetChildren() do
			watch(c)
		end
		f.ChildAdded:Connect(watch)
	end
	local f = workspace:FindFirstChild(participantsFolder)
	if f then
		watchFolder(f)
	else
		task.spawn(function()
			local w = workspace:WaitForChild(participantsFolder, 60)
			if w then
				watchFolder(w)
			end
		end)
	end
	local function watchPlayer(p: Player)
		if p == Players.LocalPlayer then
			return
		end
		if p.Character then
			watch(p.Character)
		end
		p.CharacterAdded:Connect(watch)
	end
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc >= PERIOD then
			acc = 0
			step()
		end
	end)
end

-- Для замеров: сколько бойцов сейчас без тени.
function ShadowLod.count(): (number, number)
	local n, far = 0, 0
	for _, t in tracks do
		n += 1
		if t.far then
			far += 1
		end
	end
	return n, far
end

return ShadowLod
