--!strict
-- DevPanel (sound v2): прослушка кандидатов ТОЛЬКО в Studio. Клавиша [ — открыть/закрыть (F9 занята консолью Roblox).
-- Каждая строка: ▶ (Play/Stop) и PICK — PICK печатает в Output готовую строку для конфига. Вверху — кнопки проверки
-- динамики SSX без заезда: RIDE, LOBBY, AIR, CLEAN, SLOPPY, BOOST, UBER, CRASH, RECORD.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SfxCfg = require(Shared:WaitForChild("SfxConfig"))
local MusicCfg = require(Shared:WaitForChild("MusicConfig"))
local Music = require(script.Parent.Music)
local Sfx = require(script.Parent.Sfx)

local DevPanel = {}

type Row = { Cat: string, Key: string, Id: number, Name: string, Len: number?, Line: string }

local function idOf(asset: string): number
	return tonumber(string.match(asset, "%d+") or "0") or 0
end

local function rows(): { Row }
	local list: { Row } = {}
	local function music(cat: string, tracks: { any })
		for i, t in tracks do
			table.insert(list, { Cat = cat, Key = cat .. i, Id = t.Id, Name = t.Name, Len = t.Len,
				Line = string.format('{ Id = %d, Name = "%s", Len = %.1f, Volume = %.2f }, -- MusicConfig.%s', t.Id, t.Name, t.Len, t.Volume, cat) })
		end
	end
	music("Ride", MusicCfg.Ride)
	music("RideAlt", MusicCfg.RideAlt)
	music("Lobby", MusicCfg.Lobby)
	music("LobbyAlt", MusicCfg.LobbyAlt)
	local sk = {}
	for k in MusicCfg.Stingers do
		table.insert(sk, k)
	end
	table.sort(sk)
	for _, k in sk do
		local t = MusicCfg.Stingers[k]
		table.insert(list, { Cat = "Sting", Key = k, Id = t.Id, Name = t.Name, Len = t.Len,
			Line = string.format('Record = { Id = %d, Name = "%s", Len = %.1f, Volume = %.2f }, -- MusicConfig.Stingers', t.Id, t.Name, t.Len, t.Volume) })
	end
	local keys = {}
	for k in SfxCfg do
		table.insert(keys, k)
	end
	table.sort(keys)
	for _, k in keys do
		local d = SfxCfg[k]
		local seen: { [number]: boolean } = {}
		local function add(id: number, name: string, len: number?)
			if id == 0 or seen[id] then
				return
			end
			seen[id] = true
			table.insert(list, { Cat = "Sfx", Key = k, Id = id, Name = name, Len = len,
				Line = string.format('SfxConfig.%s.Asset = "rbxassetid://%d" -- %s', k, id, name) })
		end
		add(idOf(d.Asset), d.Name or "", nil)
		for i, v in d.Variants or {} do
			add(idOf(v), "вариант " .. i, nil)
		end
		for _, a in d.Alt or {} do
			add(a.Id, "запас: " .. a.Name, a.Len)
		end
	end
	return list
end

local function button(parent: Instance, text: string, w: number, color: Color3, fn: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(w, 26)
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Text = text
	b.AutoButtonColor = true
	b:SetAttribute("NoClickSfx", true)
	b.Parent = parent
	b.Activated:Connect(fn)
	return b
end

function DevPanel.Start()
	if not RunService:IsStudio() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "SoundDevPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1000
	gui.Enabled = false
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 640, 0.86, 0)
	frame.Position = UDim2.new(1, -656, 0.07, 0)
	frame.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
	frame.BackgroundTransparency = 0.08
	frame.Parent = gui
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -12, 0, 24)
	title.Position = UDim2.fromOffset(8, 4)
	title.BackgroundTransparency = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Text = "SOUND — кандидаты ( [ закрыть ).  PICK → строка в Output"
	title.Parent = frame

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -12, 0, 26)
	bar.Position = UDim2.fromOffset(8, 30)
	bar.BackgroundTransparency = 1
	bar.Parent = frame
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.Padding = UDim.new(0, 4)
	bl.Parent = bar
	local dyn = Color3.fromRGB(70, 60, 140)
	local airOn = false
	button(bar, "RIDE", 54, dyn, Music.Ride)
	button(bar, "LOBBY", 58, dyn, Music.Lobby)
	button(bar, "AIR", 44, dyn, function()
		airOn = not airOn
		Music.SetAir(airOn)
		Music.SetHeight(if airOn then 50 else 0)
	end)
	button(bar, "CLEAN", 58, dyn, function()
		airOn = false
		Music.Landed("Clean")
		Sfx.Play("LandClean")
		Sfx.Play("MusicHit")
	end)
	button(bar, "SLOPPY", 62, dyn, function()
		airOn = false
		Music.Landed("Sloppy")
		Sfx.Play("LandSloppy")
	end)
	local boostOn = false
	button(bar, "BOOST", 58, dyn, function()
		boostOn = not boostOn
		Music.SetBoost(boostOn)
		if boostOn then
			Sfx.Play("Boost")
			Sfx.Play("BoostRiser")
		end
	end)
	button(bar, "UBER", 52, dyn, function()
		Music.Uber()
		Sfx.Play("Uber")
		Sfx.Play("MusicHit", { volume = 0.8, pitch = 0.9 })
	end)
	button(bar, "CRASH", 58, Color3.fromRGB(150, 50, 50), function()
		Music.Crash()
		Sfx.Play("Scratch")
		Sfx.Play("CrashBurst")
		task.delay(0.5, function()
			Sfx.Play("Bone3")
		end)
		task.delay(0.8, function()
			Sfx.Play("Bone1")
		end)
	end)
	button(bar, "RECORD", 64, dyn, function()
		Music.Stinger("Record")
	end)

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -12, 1, -66)
	list.Position = UDim2.fromOffset(6, 60)
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 8
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = frame
	local ll = Instance.new("UIListLayout")
	ll.Padding = UDim.new(0, 2)
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Parent = list

	local preview = Instance.new("Sound")
	preview.Name = "DevPreview"
	preview.Volume = 0.8
	preview.Parent = SoundService
	local playingBtn: TextButton? = nil
	local function stopPreview()
		preview:Stop()
		if playingBtn then
			playingBtn.Text = "▶"
			playingBtn = nil
		end
	end
	preview.Ended:Connect(stopPreview)

	for i, r in rows() do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, 28)
		row.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(30, 36, 48) else Color3.fromRGB(24, 29, 40)
		row.LayoutOrder = i
		row.Parent = list
		local play: TextButton
		play = button(row, "▶", 30, Color3.fromRGB(40, 120, 70), function()
			if playingBtn == play then
				stopPreview()
				return
			end
			stopPreview()
			preview.SoundId = "rbxassetid://" .. r.Id
			preview.TimePosition = 0
			preview:Play()
			play.Text = "■"
			playingBtn = play
		end)
		play.Position = UDim2.fromOffset(2, 1)
		local pick = button(row, "PICK", 44, Color3.fromRGB(150, 110, 30), function()
			print("[Sound PICK] " .. r.Line)
		end)
		pick.Position = UDim2.fromOffset(36, 1)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -90, 1, 0)
		lbl.Position = UDim2.fromOffset(86, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 13
		lbl.TextColor3 = Color3.fromRGB(225, 230, 240)
		lbl.Text = string.format("[%s] %s — %s%s", r.Cat, r.Key, r.Name, if r.Len then string.format(" (%.1f c)", r.Len) else "")
		lbl.Parent = row
	end

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.LeftBracket and not processed then
			gui.Enabled = not gui.Enabled
			if not gui.Enabled then
				stopPreview()
			end
		end
	end)
end

return DevPanel
