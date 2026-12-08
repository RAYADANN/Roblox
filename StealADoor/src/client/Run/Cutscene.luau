--!strict
-- Cutscene (coder-core, клиент): кат-сцена первого входа в мир (GDD §4.2): облёт камерой по CutsceneCam.Cam1..N копии
-- мира за WorldConfig.Cutscene.Seconds, хранитель играет Assets.Anims.<World>Cutscene (локально), кнопка Skip,
-- управление выключено. Нет точек камеры — облёт вокруг хранителя. Плюс запасной баннер с именем мира.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WorldConfig"))
local GuardianMarkers = require(script.Parent:WaitForChild("GuardianMarkers"))

local player = Players.LocalPlayer
local CS = WorldConfig.Cutscene

local Cutscene = {}

local skipFlag = false
local playing = false

function Cutscene.IsPlaying(): boolean
	return playing
end

function Cutscene.Skip()
	skipFlag = true
end

-- PlayerModule может отсутствовать (свои PlayerScripts / ещё не загрузился): ищем без бесконечного WaitForChild.
-- Прогрев в фоне (таймаут PM_WAIT); в кат-сцене — только мгновенный поиск, кат-сцену не задерживаем.
local PM_WAIT = 10 -- с
local controlsCache: any = nil

local function loadControls(pm: Instance?): any
	if controlsCache or not (pm and pm:IsA("ModuleScript")) then
		return controlsCache
	end
	local ok, c = pcall(function()
		return (require(pm) :: any):GetControls()
	end)
	controlsCache = if ok then c else nil
	return controlsCache
end

local function getControls(): any
	local ps = player:FindFirstChildOfClass("PlayerScripts")
	return loadControls(ps and ps:FindFirstChild("PlayerModule"))
end

task.spawn(function()
	local ps = player:WaitForChild("PlayerScripts", PM_WAIT)
	local pm = ps and ps:WaitForChild("PlayerModule", PM_WAIT)
	if not loadControls(pm) then
		warn("[Cutscene] PlayerModule not found — controls are not locked during cutscenes")
	end
end)

local function controls(on: boolean)
	pcall(function()
		local c = getControls()
		if not c then
			return -- нет PlayerModule: управление не трогаем (кат-сцена всё равно идёт)
		end
		if on then
			c:Enable()
		else
			c:Disable()
		end
	end)
end

local function camPoints(copy: Instance, guardian: Model?): { CFrame }
	local list: { BasePart } = {}
	local folder = copy:FindFirstChild("CutsceneCam", true)
	if folder then
		for _, c in folder:GetChildren() do
			if c:IsA("BasePart") and tonumber(c.Name:match("^Cam(%d+)$")) then
				table.insert(list, c)
			end
		end
		table.sort(list, function(a, b)
			return (tonumber(a.Name:match("%d+")) or 0) < (tonumber(b.Name:match("%d+")) or 0)
		end)
	end
	local out: { CFrame } = {}
	for _, p in list do
		table.insert(out, p.CFrame)
	end
	if #out < 2 and guardian then
		local g = guardian:GetPivot().Position
		local fwd = guardian:GetPivot().LookVector
		table.insert(out, CFrame.lookAt(g + fwd * 40 + Vector3.new(0, 20, 0), g))
		table.insert(out, CFrame.lookAt(g + fwd * 14 + Vector3.new(0, 5, 0), g + Vector3.new(0, 3, 0)))
	end
	return out
end

local function playGuardianAnim(guardian: Model?, world: string): AnimationTrack?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local anims = assets and assets:FindFirstChild("Anims")
	local a = anims and anims:FindFirstChild(world .. "Cutscene")
	-- Animator 3d-рига — у AnimationController, у заглушки/R15 — у Humanoid (как в server Run/Guardian)
	local owner: Instance? = guardian and (guardian:FindFirstChildOfClass("AnimationController") or guardian:FindFirstChildOfClass("Humanoid"))
	local animator = owner and owner:FindFirstChildOfClass("Animator")
	if a and a:IsA("Animation") and animator then
		local t = animator:LoadAnimation(a)
		if guardian then
			GuardianMarkers.Hook(guardian, "Cutscene", t) -- рёв/удар кат-сцены — на маркерах Roar/Impact
		end
		t:Play(0.2)
		return t
	end
	return nil
end

local function skipButton(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "CutsceneSkip"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	local b = Instance.new("TextButton")
	b.Name = "Skip"
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = UDim2.new(1, -24, 1, -24)
	b.Size = UDim2.fromOffset(140, 48)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = "Skip"
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	b.BackgroundTransparency = 0.3
	b.Visible = false
	b.Activated:Connect(Cutscene.Skip)
	b.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	task.delay(CS.SkipAfter, function()
		b.Visible = true
	end)
	return gui
end

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

-- Полный облёт; yield до конца или Skip. showSkip = false — ui рисует свою кнопку и зовёт Cutscene.Skip().
function Cutscene.Play(copy: Instance, world: string, showSkip: boolean)
	if playing then
		return
	end
	local guardian = copy:FindFirstChild("Guardian")
	local g = if guardian and guardian:IsA("Model") then guardian else nil
	local points = camPoints(copy, g)
	if #points < 2 then
		return
	end
	playing, skipFlag = true, false
	local cam = workspace.CurrentCamera
	controls(false)
	cam.CameraType = Enum.CameraType.Scriptable
	local track = playGuardianAnim(g, world)
	local gui = if showSkip then skipButton() else nil
	local segs = #points - 1
	local t0 = os.clock()
	while not skipFlag do
		local a = (os.clock() - t0) / CS.Seconds
		if a >= 1 then
			break
		end
		local x = a * segs
		local i = math.min(math.floor(x) + 1, segs)
		cam.CFrame = points[i]:Lerp(points[i + 1], smooth(x - (i - 1)))
		RunService.RenderStepped:Wait()
	end
	if track then
		track:Stop(0.3)
	end
	if gui then
		gui:Destroy()
	end
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	controls(true)
	playing = false
end

-- Запасной баннер с именем мира (если ui не подключил свой к Run.WorldEntered).
function Cutscene.Banner(text: string)
	local gui = Instance.new("ScreenGui")
	gui.Name = "WorldBanner"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.fromScale(0.5, 0.12)
	l.Size = UDim2.fromScale(0.6, 0.1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.1
	l.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	task.delay(CS.BannerSeconds, function()
		gui:Destroy()
	end)
end

return Cutscene
