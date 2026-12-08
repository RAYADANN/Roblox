
local Workspace = game:GetService("Workspace")
local old = Workspace:FindFirstChild("Sound_Showcase")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "Sound_Showcase"
local dataMod = Instance.new("ModuleScript")
dataMod.Name = "Data"
dataMod.Source = [====[return {
	{key="throw", name="Бросок", variants={
		{label="ТЕКУЩИЙ", layers={{id=9114374049, start=0.45, len=0.5, vol=0.75, speed=1.15, delay=0}}},
		{label="A сабля+плотный низ", layers={{id=9126013382, start=0.06, len=0.3, vol=0.993, speed=1.05, delay=0}, {id=9125620110, start=0.36, len=0.35, vol=0.497, speed=1, delay=0}}},
		{label="B быстрый хлёст", layers={{id=9126229255, start=0.06, len=0.4, vol=0.488, speed=1.08, delay=0}}},
		{label="C металлический свист", layers={{id=9119749145, start=0.015, len=0.35, vol=0.935, speed=1, delay=0}}}
	}},
	{key="hit", name="Попадание", variants={
		{label="ТЕКУЩИЙ", layers={{id=9113571074, start=0.05, len=0.3, vol=0.9, speed=1.02, delay=0}, {id=96690073387037, start=0, len=0.5, vol=0.5, speed=1.3, delay=0}}},
		{label="A шлепок+пинг 4 кГц (как RA)", layers={{id=9113570289, start=0, len=0.25, vol=0.97, speed=1, delay=0}, {id=9125397351, start=0, len=0.2, vol=0.582, speed=0.945, delay=0}}},
		{label="B удар+искристый динг", layers={{id=9113565281, start=0, len=0.28, vol=1.02, speed=1, delay=0}, {id=9126073001, start=0.095, len=0.35, vol=0.714, speed=1, delay=0}}},
		{label="C сухой удар+тик", layers={{id=9113483649, start=0, len=0.22, vol=2.782, speed=1, delay=0}, {id=17208408337, start=0, len=0.18, vol=1.669, speed=1.1, delay=0}}}
	}},
	{key="headshot", name="Хедшот", variants={
		{label="ТЕКУЩИЙ", layers={{id=102207687355605, start=0, len=0.7, vol=0.75, speed=1.12, delay=0}}},
		{label="A металл-звон 4 кГц+искры", layers={{id=9116653976, start=0, len=0.6, vol=0.896, speed=0.95, delay=0}, {id=9126076030, start=0, len=0.5, vol=0.537, speed=1, delay=0}}},
		{label="B наковальня+динг", layers={{id=9125361323, start=0, len=0.4, vol=1.818, speed=1, delay=0}, {id=9126073001, start=0.095, len=0.45, vol=1.273, speed=1, delay=0}}},
		{label="C щит-клэнг ниже", layers={{id=9119072660, start=0, len=0.45, vol=0.408, speed=0.88, delay=0}}}
	}},
	{key="kill", name="Убийство", variants={
		{label="ТЕКУЩИЙ", layers={{id=84745874435786, start=0, len=0.9, vol=0.7, speed=1.22, delay=0}, {id=4612374209, start=0, len=1.2, vol=0.63, speed=1.27, delay=0}}},
		{label="A глухой удар+искристый динг", layers={{id=9113484620, start=0.015, len=0.35, vol=1.67, speed=1, delay=0}, {id=9126073001, start=0.095, len=0.7, vol=1.336, speed=1, delay=0}}},
		{label="B электро-удар+искры", layers={{id=70986533633983, start=0.05, len=0.6, vol=0.554, speed=1, delay=0}, {id=9126076030, start=0, len=0.6, vol=0.388, speed=1, delay=0}}},
		{label="C бокс-удар+Roblox Purchase", layers={{id=9113565281, start=0, len=0.3, vol=1.43, speed=1, delay=0}, {id=17208380755, start=0, len=0.45, vol=1.144, speed=1, delay=0}}}
	}},
	{key="death", name="Смерть", variants={
		{label="ТЕКУЩИЙ", layers={{id=9113535297, start=0, len=0.9, vol=0.7, speed=0.85, delay=0}}},
		{label="A удар с низким гулом (одиночный)", layers={{id=70986533633983, start=0.04, len=1.6, vol=0.622, speed=1, delay=0}}},
		{label="B засос-свист → бас-дроп (как RA)", layers={{id=9119707271, start=0.06, len=0.22, vol=0.641, speed=1, delay=0}, {id=9043184557, start=0.235, len=1.5, vol=0.916, speed=1, delay=0.17}}},
		{label="C тело-удар + бас-изгиб вниз", layers={{id=9113565281, start=0, len=0.3, vol=0.665, speed=0.9, delay=0}, {id=9043356961, start=0.25, len=1.4, vol=0.831, speed=1, delay=0}}},
		{label="D засос-свист → изгиб вниз ~200 Гц (слышно на телефоне)", layers={{id=9119707271, start=0.06, len=0.22, vol=0.634, speed=1, delay=0}, {id=9043356961, start=0.3, len=1.4, vol=0.906, speed=1.5, delay=0.15}}}
	}},
	{key="match_end", name="Конец матча", variants={
		{label="ТЕКУЩИЙ", layers={{id=84745874435786, start=0, len=1.4, vol=0.7, speed=0.8, delay=0}}},
		{label="A Glamour Fanfare 2", layers={{id=1844584780, start=0.27, len=2.8, vol=1.05, speed=1, delay=0}}},
		{label="B Jupiter Ascends sting", layers={{id=102796161615963, start=0.12, len=3.5, vol=0.686, speed=1, delay=0}}},
		{label="C Big and Bang sting", layers={{id=1841488866, start=0, len=3, vol=1.172, speed=1, delay=0}}}
	}},
	{key="ui_click", name="Клик UI", variants={
		{label="ТЕКУЩИЙ", layers={{id=113397864512278, start=0, len=0.2, vol=0.45, speed=1, delay=0}}},
		{label="A Roblox GUI Select", layers={{id=17208396156, start=0, len=0.15, vol=0.793, speed=1, delay=0}}},
		{label="B Roblox GUI Tab", layers={{id=17208408337, start=0, len=0.2, vol=1.395, speed=1, delay=0}}},
		{label="C тумблер-щелчок", layers={{id=9119717523, start=0, len=0.15, vol=1.127, speed=1, delay=0}}}
	}},
	{key="case_open", name="Открытие кейса", variants={
		{label="ТЕКУЩИЙ", layers={{id=84745874435786, start=0, len=1, vol=0.6, speed=1, delay=0}}},
		{label="A электро-удар+мягкие куранты", layers={{id=70986533633983, start=0.04, len=1.2, vol=0.697, speed=1, delay=0}, {id=9116394876, start=0, len=1.5, vol=0.558, speed=1, delay=0}}},
		{label="B глубокий удар+искры", layers={{id=9113552058, start=0.3, len=1.4, vol=1.653, speed=1, delay=0}, {id=9126072453, start=0.26, len=0.6, vol=1.157, speed=1, delay=0}}},
		{label="C низкий удар+мерцание", layers={{id=9116329927, start=0.1, len=1, vol=0.994, speed=1, delay=0}, {id=9113397040, start=0, len=0.5, vol=0.696, speed=1, delay=0}}}
	}},
	{key="tick", name="Отсчёт", variants={
		{label="ТЕКУЩИЙ", layers={{id=9125397351, start=0, len=0.15, vol=0.9, speed=0.8, delay=0}}},
		{label="A финальный блип 3..1 (4,3 кГц)", layers={{id=9125397351, start=0, len=0.2, vol=0.962, speed=1, delay=0}}},
		{label="B Roblox GUI Tab", layers={{id=17208408337, start=0, len=0.18, vol=1.576, speed=1, delay=0}}},
		{label="C металлический бип", layers={{id=9116731116, start=0, len=0.25, vol=0.697, speed=1, delay=0}}}
	}},
	{key="respawn", name="Респаун", variants={
		{label="ТЕКУЩИЙ", layers={{id=9116416120, start=1.5, len=0.8, vol=0.5, speed=1, delay=0}}},
		{label="A трубчатый «зум» вверх", layers={{id=9125648149, start=0.06, len=0.5, vol=1.001, speed=1, delay=0}}}
	}}
}
]====]
dataMod.Parent = folder
local player = Instance.new("Script")
player.Name = "ShowcasePlayer"
player.RunContext = Enum.RunContext.Client
player.Source = [====[-- Sound_Showcase: стенд прослушивания (sound-v2). Только Studio: в живой игре стенд удаляется.
-- Подойди к кнопке и нажми E. Серая = текущий звук игры, A/B/C = варианты. Варианты из нескольких слоёв играют слои одновременно (delay — сдвиг слоя).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local folder = script.Parent
if not RunService:IsStudio() then
	folder:Destroy()
	return
end
local DATA = require(folder:WaitForChild("Data"))

local preload = {}
for _, ev in DATA do
	for _, v in ev.variants do
		for _, l in v.layers do
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. tostring(l.id)
			table.insert(preload, s)
		end
	end
end
task.spawn(function()
	ContentProvider:PreloadAsync(preload)
end)

local function playLayer(l)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(l.id)
	s.Volume = l.vol
	s.PlaybackSpeed = l.speed
	s.Parent = SoundService
	if not s.IsLoaded then
		s.Loaded:Wait()
	end
	s.TimePosition = l.start
	s:Play()
	local realLen = l.len -- секунды реального времени (как CombatAudio: length в реальном времени)
	local fade = if realLen > 0.8 then 0.3 else 0.08
	task.delay(math.max(0, realLen - fade), function()
		TweenService:Create(s, TweenInfo.new(fade), { Volume = 0 }):Play()
	end)
	task.delay(realLen + 0.05, function()
		s:Destroy()
	end)
end

local function play(evKey: string, idx: number)
	for _, ev in DATA do
		if ev.key == evKey then
			local v = ev.variants[idx]
			if not v then
				return
			end
			print(`[Sound_Showcase] {ev.name} — {v.label}`)
			for _, l in v.layers do
				if (l.delay or 0) > 0 then
					task.delay(l.delay, playLayer, l)
				else
					task.spawn(playLayer, l)
				end
			end
		end
	end
end

game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pp: ProximityPrompt)
	if pp:IsDescendantOf(folder) then
		play(pp:GetAttribute("Event"), pp:GetAttribute("Variant"))
	end
end)
-- F10 (только Studio): телепорт к стенду и обратно
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local back: CFrame? = nil
UserInputService.InputBegan:Connect(function(input, gp)
	if input.KeyCode ~= Enum.KeyCode.F10 then
		return
	end
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	if back then
		root.CFrame = back
		back = nil
	else
		back = root.CFrame
		local base = folder:FindFirstChild("Base")
		local floor = base and base:FindFirstChild("Floor")
		if floor and floor:IsA("BasePart") then
			root.Anchored = true
			root.CFrame = CFrame.new(floor.Position + Vector3.new(-14, 4, -floor.Size.Z / 2 + 2)) * CFrame.Angles(0, math.rad(-90), 0)
			task.delay(1, function()
				root.Anchored = false
			end)
		end
	end
end)
print("[Sound_Showcase] готов: F10 — телепорт к стенду, E у кнопки — прослушать")
]====]
player.Parent = folder
local spawnPart = nil
folder.Parent = Workspace
local data = require(dataMod)
local COLORS = { Color3.fromRGB(110,110,120), Color3.fromRGB(60,180,90), Color3.fromRGB(60,120,220), Color3.fromRGB(230,140,40), Color3.fromRGB(190,70,200) }
local LETTER = { "ТЕК", "A", "B", "C", "D" }
local origin = Vector3.new(600, 480.5, 300)
local function label(part, text, size)
	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.fromOffset(size or 160, 60)
	bg.StudsOffset = Vector3.new(0, 2.6, 0)
	bg.AlwaysOnTop = false
	bg.MaxDistance = 60
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Text = text
	t.Parent = bg
	bg.Parent = part
end
local baseModel = Instance.new("Model")
baseModel.Name = "Base"
baseModel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
baseModel.Parent = folder
local floor = Instance.new("Part")
floor.Name = "Floor"
floor.Anchored = true
floor.Size = Vector3.new(34, 1, #data * 7 + 8)
floor.Color = Color3.fromRGB(35, 35, 45)
floor.Material = Enum.Material.SmoothPlastic
floor.Position = origin + Vector3.new(12, -0.5, (#data * 7) / 2)
floor.Parent = baseModel
local y0 = floor.Position.Y + 0.5
for r, ev in data do
	local z = origin.Z + (r - 1) * 7 + 4
	local row = Instance.new("Model")
	row.Name = string.format("%02d_%s", r, ev.key)
	row.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local title = Instance.new("Part")
	title.Name = "Title"
	title.Anchored = true
	title.CanCollide = true
	title.Size = Vector3.new(5, 0.4, 3)
	title.Color = Color3.fromRGB(20, 20, 25)
	title.Position = Vector3.new(origin.X - 1, y0 + 0.2, z)
	title.Parent = row
	label(title, ev.name, 240)
	for i, v in ev.variants do
		local b = Instance.new("Part")
		b.Name = LETTER[i] .. "_" .. v.label
		b.Anchored = true
		b.Size = Vector3.new(3, 1.2, 3)
		b.Color = COLORS[i]
		b.Material = Enum.Material.Neon
		b.Position = Vector3.new(origin.X + 2 + i * 5, y0 + 0.6, z)
		b.Parent = row
		label(b, LETTER[i] .. ": " .. v.label, 200)
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Слушать " .. LETTER[i]
		pp.ObjectText = ev.name
		pp.KeyboardKeyCode = Enum.KeyCode.E
		pp.HoldDuration = 0
		pp.MaxActivationDistance = 5
		pp.RequiresLineOfSight = false
		pp:SetAttribute("Event", ev.key)
		pp:SetAttribute("Variant", i)
		pp.Parent = b
	end
	row.Parent = folder
end
local sign = Instance.new("Part")
sign.Name = "Sign"
sign.Anchored = true
sign.Transparency = 1
sign.CanCollide = false
sign.Size = Vector3.new(1, 1, 1)
sign.Position = Vector3.new(origin.X + 12, y0 + 6, origin.Z)
sign.Parent = baseModel
label(sign, "SOUND SHOWCASE (sound-v2): подойди к кнопке и нажми E. Серая = текущий звук, A/B/C/D = варианты. F10 — телепорт сюда/обратно", 520)
folder:SetAttribute("Note", "Studio-only стенд прослушивания звуков. В живой игре ничего не делает. Можно удалить после выбора.")
return string.format("built %d rows at %s", #data, tostring(origin))
