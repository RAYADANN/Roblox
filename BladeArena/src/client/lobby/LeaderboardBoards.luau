--!strict
-- Лидерборды лобби на клиенте (coder-lb 30.11; отчёт docs/reports/lobby_lb_v1.md).
--   Таблицы: Workspace.Lobby…Leaderboards.LB_<Id> → SurfaceGui "Board". Если builder нарисовал строки
--     (Frame "Rows" > Row1..Row10 с детьми Place/Avatar/Name/Value) — заполняем их; иначе строим свои строки
--     в стиле RA-кита (frame "BA_Rows") поверх фона Board. Данные — Zap LeaderboardSync (кеш сервера).
--   Игрок №1: локальный клон ReplicatedStorage.BA_LeaderModels.<Id> на верху части Spot1 (лицом по LookVector),
--     эмоция LeaderboardConfig.Emotes[metric.emote] в цикле, над головой корона + ник. Анимации и статуи —
--     только пока игрок в лобби; дальше LeaderboardConfig.Leader.Range от камеры — эмоция на паузе.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LeaderboardConfig = require(ReplicatedStorage.shared.config.LeaderboardConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local LeaderboardFormat = require(ReplicatedStorage.shared.lobbyhub.LeaderboardFormat)
local Tokens = require(ReplicatedStorage:WaitForChild("UI").ra.kit.Tokens)

local CFG = LeaderboardConfig
local T = Tokens
local SCAN_EVERY = 1

type Entry = { u: number, n: string, v: number }
type Board = { source: string, entries: { Entry } }
type Statue = { model: Model, userId: number, track: AnimationTrack?, spot: BasePart }

local LeaderboardBoards = {}

local Zap: any = nil
local boards: { [string]: Board } = {}
local metrics: { [string]: LeaderboardConfig.Metric } = {}
for _, m in CFG.Metrics do
	metrics[m.id] = m
end
local inLobby = false
local folder: Instance? = nil
local statues: { [string]: Statue } = {}
local statueRoot: Folder? = nil
local dirty = true
local started = false

local PLACE_COLOR = { T.hex("#FFC93A"), T.hex("#D9E1EA"), T.hex("#E39A5B") }

local function headshot(userId: number): string
	if userId <= 0 then
		return ""
	end
	return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
end

local function findFolder(): Instance?
	local f = folder
	if f and f:IsDescendantOf(Workspace) then
		return f
	end
	local lobby = Workspace:FindFirstChild(MatchConfig.LobbyFolder)
	folder = if lobby then lobby:FindFirstChild("Leaderboards", true) else nil
	return folder
end

-- ===== Таблица =====

local function label(parent: Instance, name: string, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = T.Font.ExtraBold
	l.TextScaled = true
	l.TextColor3 = T.C.textMain
	l.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do
		(l :: any)[k] = v
	end
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = T.C.outline
	st.Parent = l
	l.Parent = parent
	return l
end

-- Свои строки: заголовок 12 %, 10 строк ниже. Всё в Scale — подходит под любой CanvasSize/PixelsPerStud.
local function buildRows(board: SurfaceGui, metric: LeaderboardConfig.Metric): Frame
	local root = Instance.new("Frame")
	root.Name = "BA_Rows"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.04, 0), UDim.new(0.04, 0)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.03, 0), UDim.new(0.03, 0)
	pad.Parent = root
	local hasTitle = board:FindFirstChild("Title", true) ~= nil
	local top = 0
	if not hasTitle then
		label(root, "Title", {
			Text = T.spaced(metric.title),
			Size = UDim2.fromScale(1, 0.1),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = T.Font.Heavy,
		})
		top = 0.12
	end
	local list = Instance.new("Frame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromScale(0, top)
	list.Size = UDim2.fromScale(1, 1 - top)
	list.Parent = root
	local h = 1 / CFG.Top
	for i = 1, CFG.Top do
		local row = Instance.new("Frame")
		row.Name = "Row" .. i
		row.BackgroundColor3 = T.C.row
		row.BackgroundTransparency = 0.15
		row.Position = UDim2.fromScale(0, (i - 1) * h)
		row.Size = UDim2.new(1, 0, h, -6)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.18, 0)
		c.Parent = row
		local s = Instance.new("UIStroke")
		s.Name = "Stroke"
		s.Color = T.C.rowStroke
		s.Thickness = 2
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = row
		label(row, "Place", {
			Size = UDim2.fromScale(0.1, 0.7),
			Position = UDim2.fromScale(0.015, 0.15),
			TextXAlignment = Enum.TextXAlignment.Center,
			FontFace = T.Font.Heavy,
		})
		local av = Instance.new("ImageLabel")
		av.Name = "Avatar"
		av.BackgroundColor3 = T.C.iconSquare
		av.Size = UDim2.fromScale(0.8, 0.8)
		av.SizeConstraint = Enum.SizeConstraint.RelativeYY
		av.Position = UDim2.fromScale(0.13, 0.1)
		local ac = Instance.new("UICorner")
		ac.CornerRadius = UDim.new(0.25, 0)
		ac.Parent = av
		av.Parent = row
		label(row, "Name", {
			Size = UDim2.fromScale(0.5, 0.6),
			Position = UDim2.fromScale(0.25, 0.2),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		label(row, "Value", {
			Size = UDim2.fromScale(0.24, 0.6),
			Position = UDim2.fromScale(0.74, 0.2),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = T.C.coinText,
		})
		row.Parent = list
	end
	root.Parent = board
	return root
end

local function rowsOf(board: SurfaceGui, metric: LeaderboardConfig.Metric): Instance
	local own = board:FindFirstChild("Rows", true)
	if own and own:FindFirstChild("Row1") then
		return own -- строки builder'а
	end
	local mine = board:FindFirstChild("BA_Rows")
	if mine then
		return (mine :: any).List
	end
	return (buildRows(board, metric) :: any).List
end

local function setText(row: Instance, names: { string }, text: string, color: Color3?)
	local l: Instance? = nil
	for _, n in names do
		l = row:FindFirstChild(n)
		if l then
			break
		end
	end
	if l and l:IsA("TextLabel") then
		l.Text = text
		if color then
			l.TextColor3 = color
		end
	end
end

local function fillBoard(lb: Instance, metric: LeaderboardConfig.Metric)
	local gui = lb:FindFirstChild("Board", true)
	if not gui or not gui:IsA("SurfaceGui") then
		return
	end
	local rows = rowsOf(gui, metric)
	local mine = rows.Name == "List" -- свои строки: красим сами; строки builder'а — его цвета (кроме своей строки)
	local data = boards[metric.id]
	local entries = if data then data.entries else {}
	local me = Players.LocalPlayer.UserId
	for i = 1, CFG.Top do
		local row = rows:FindFirstChild("Row" .. i)
		if not row then
			continue
		end
		local e = entries[i]
		if row:IsA("GuiObject") then
			row.Visible = true
		end
		setText(row, { "Rank", "Place" }, if e then tostring(i) else "", if mine then PLACE_COLOR[i] or T.C.textSecondary else nil)
		setText(row, { "PlayerName", "Name" }, if e then e.n else CFG.Text.empty, if mine then (if e then T.C.textMain else T.C.textCaps) else nil)
		setText(row, { "Value" }, if e then LeaderboardFormat.value(metric.format, e.v) else "")
		local av = row:FindFirstChild("Avatar", true)
		if av and av:IsA("ImageLabel") then
			av.Image = if e then headshot(e.u) else ""
			av.Visible = e ~= nil
		end
		local stroke = row:FindFirstChild("Stroke") or row:FindFirstChildOfClass("UIStroke")
		if stroke and stroke:IsA("UIStroke") then
			local base = stroke:GetAttribute("BA_Base")
			if typeof(base) ~= "Color3" then
				base = if mine then T.C.rowStroke else stroke.Color
				stroke:SetAttribute("BA_Base", base)
			end
			local top = if mine and e and i <= 3 then PLACE_COLOR[i] else base
			stroke.Color = if e and e.u == me then T.C.equipped else top
		end
	end
end

-- ===== Игрок №1 =====

local function getStatueRoot(): Folder
	local r = statueRoot
	if r and r.Parent then
		return r
	end
	local f = Instance.new("Folder")
	f.Name = "BA_LeaderStatues"
	f.Parent = Workspace
	statueRoot = f
	return f
end

local function dropStatue(id: string)
	local s = statues[id]
	if s then
		if s.track then
			s.track:Stop(0)
		end
		s.model:Destroy()
		statues[id] = nil
	end
end

local function crown(model: Model, name: string)
	local head = model:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local L = CFG.Leader
	local bb = Instance.new("BillboardGui")
	bb.Name = "BA_Crown"
	bb.Size = UDim2.fromScale(L.BillboardSize.X, L.BillboardSize.Y)
	bb.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + L.CrownOffset, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = L.Range
	bb.ResetOnSpawn = false
	local icon = Instance.new("ImageLabel")
	icon.Name = "Crown"
	icon.BackgroundTransparency = 1
	icon.Image = T.Icon.crown
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Size = UDim2.fromScale(1, 0.55)
	icon.Parent = bb
	label(bb, "Name", {
		Text = name,
		Size = UDim2.fromScale(1, 0.4),
		Position = UDim2.fromScale(0, 0.58),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = T.C.coinText,
	})
	bb.Parent = head
end

local function placeStatue(model: Model, spot: BasePart)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	local up = (if hum then hum.HipHeight else 2) + (if root then root.Size.Y / 2 else 1)
	local top = spot.CFrame * CFrame.new(0, spot.Size.Y / 2, 0)
	local look = spot.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	local pos = top.Position + Vector3.new(0, up, 0)
	model:PivotTo(CFrame.lookAt(pos, pos + flat.Unit))
end

local function playEmote(s: Statue, metric: LeaderboardConfig.Metric)
	local hum = s.model:FindFirstChildOfClass("Humanoid")
	local animId = CFG.Emotes[metric.emote]
	if not hum or not animId then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local anim = Instance.new("Animation")
	anim.AnimationId = animId
	local ok, track = pcall(animator.LoadAnimation, animator, anim)
	if ok and track then
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action
		track:Play(0.2)
		s.track = track
	end
end

local function updateStatue(lb: Instance, metric: LeaderboardConfig.Metric)
	local spot = lb:FindFirstChild("Spot1", true)
	local tplFolder = ReplicatedStorage:FindFirstChild(CFG.Leader.ModelsFolder)
	local tpl = tplFolder and tplFolder:FindFirstChild(metric.id)
	local userId = if tpl then tpl:GetAttribute("UserId") else nil
	local cur = statues[metric.id]
	if not inLobby or not spot or not spot:IsA("BasePart") or not tpl or not tpl:IsA("Model") or type(userId) ~= "number" then
		if cur then
			dropStatue(metric.id)
		end
		return
	end
	if cur and cur.userId == userId and cur.spot == spot and cur.model.Parent then
		return
	end
	dropStatue(metric.id)
	local m = tpl:Clone()
	m.Name = "Leader_" .. metric.id
	placeStatue(m, spot)
	crown(m, tostring(tpl:GetAttribute("DisplayName") or ""))
	m.Parent = getStatueRoot()
	local s: Statue = { model = m, userId = userId, spot = spot }
	statues[metric.id] = s
	playEmote(s, metric)
end

-- Эмоции дальше Range — пауза (дёшево: AdjustSpeed).
local function rangeCheck()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	for _, s in statues do
		local t = s.track
		if t then
			local far = (s.spot.Position - cam.CFrame.Position).Magnitude > CFG.Leader.Range
			t:AdjustSpeed(if far then 0 else 1)
		end
	end
end

-- ===== Цикл =====

local function scan()
	local f = findFolder()
	if not f then
		return
	end
	for _, m in CFG.Metrics do
		local lb = f:FindFirstChild("LB_" .. m.id)
		if lb then
			if dirty then
				fillBoard(lb, m)
			end
			updateStatue(lb, m)
		elseif statues[m.id] then
			dropStatue(m.id)
		end
	end
	dirty = false
	rangeCheck()
end

function LeaderboardBoards.setInLobby(on: boolean)
	if inLobby == on then
		return
	end
	inLobby = on
	if on then
		dirty = true
		folder = nil
		if Zap then
			Zap.LeaderboardRequest.Fire({ v = 1 })
		end
		scan()
	else
		for id in statues do
			dropStatue(id)
		end
	end
end

function LeaderboardBoards.getBoards(): { [string]: Board }
	return boards
end

function LeaderboardBoards.start(lobbyClient: any)
	if started then
		return
	end
	started = true
	local ok, z = pcall(function()
		return require(script.Parent.Parent.net.NetClient)
	end)
	if ok then
		Zap = z
		Zap.LeaderboardSync.On(function(msg)
			local okJ, data = pcall(HttpService.JSONDecode, HttpService, msg.json)
			if okJ and type(data) == "table" and type(data.boards) == "table" then
				boards = data.boards
				dirty = true
			end
		end)
	else
		warn("[Leaderboard] NetClient: " .. tostring(z))
	end
	if lobbyClient then
		lobbyClient.subscribe(function(st)
			LeaderboardBoards.setInLobby(st.inLobby == true)
		end)
		LeaderboardBoards.setInLobby(lobbyClient.getState().inLobby == true)
	end
	task.spawn(function()
		while true do
			task.wait(SCAN_EVERY)
			if inLobby then
				local okS, err = pcall(scan)
				if not okS then
					warn("[Leaderboard] scan: " .. tostring(err))
				end
			end
		end
	end)
end

LeaderboardBoards.scan = scan

return LeaderboardBoards
