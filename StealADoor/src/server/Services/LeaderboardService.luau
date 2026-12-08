--!strict
-- LeaderboardService (coder-systems): мировые топ-10 по Cash и стату Speed на досках лобби (builder v2):
--   workspace.Lobby.Leaderboards.<CashBoard|SpeedBoard>.Screen.Gui (SurfaceGui). Раз в Interval с: запись значений
--   игроков сервера в OrderedDataStore → GetSortedAsync топ-10 → рендер. DataStore недоступен (Studio без API) →
--   заглушка: топ по игрокам этого сервера.
-- Разметка (ui стилизует, структуру не ломать): Gui.Rows (Frame, UIListLayout) → Row1..Row10 (Frame, атрибуты Rank,
--   UserId) → Rank / Name / Value (TextLabel). Заголовок builder (Gui.Frame.Label) не трогаем.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local DataService = require(script.Parent:WaitForChild("DataService"))
local Notifier = require(script.Parent:WaitForChild("Notifier"))

local LeaderboardService = {}

LeaderboardService.Interval = 60
LeaderboardService.Top = 10

type Board = { Name: string, Store: string, Get: (DataService.Data) -> number, Format: (number) -> string }

local BOARDS: { Board } = {
	{ Name = "CashBoard", Store = "TopCash_v1", Get = function(d)
		return d.Cash
	end, Format = Notifier.Money },
	{ Name = "SpeedBoard", Store = "TopSpeed_v1", Get = function(d)
		return d.Speed
	end, Format = function(n)
		return Notifier.Money(n):sub(2)
	end },
}

local names: { [number]: string } = {}

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	local ok, n = pcall(function()
		return if p then p.DisplayName else Players:GetNameFromUserIdAsync(userId)
	end)
	local name = if ok and type(n) == "string" then n else "Player"
	names[userId] = name
	return name
end

local function label(parent: Instance, name: string, x: number, w: number, align: Enum.TextXAlignment): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(x, 0)
	l.Size = UDim2.fromScale(w, 1)
	l.TextScaled = true
	l.TextXAlignment = align
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = ""
	l.Parent = parent
	return l
end

local function rowsOf(gui: Instance): Frame
	local rows = gui:FindFirstChild("Rows")
	if rows and rows:IsA("Frame") then
		return rows
	end
	local f = Instance.new("Frame")
	f.Name = "Rows"
	f.BackgroundTransparency = 1
	f.Position = UDim2.fromScale(0.05, 0.22)
	f.Size = UDim2.fromScale(0.9, 0.74)
	f.ZIndex = 2
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = f
	for i = 1, LeaderboardService.Top do
		local r = Instance.new("Frame")
		r.Name = "Row" .. i
		r.LayoutOrder = i
		r.BackgroundTransparency = 1
		r.Size = UDim2.fromScale(1, 1 / LeaderboardService.Top)
		r:SetAttribute("Rank", i)
		label(r, "Rank", 0, 0.12, Enum.TextXAlignment.Left)
		label(r, "Name", 0.14, 0.56, Enum.TextXAlignment.Left)
		label(r, "Value", 0.72, 0.28, Enum.TextXAlignment.Right)
		r.Parent = f
	end
	f.Parent = gui
	return f
end

local function render(board: Board, entries: { { id: number, value: number } })
	local lobby = workspace:FindFirstChild("Lobby")
	local boards = lobby and lobby:FindFirstChild("Leaderboards")
	local model = boards and boards:FindFirstChild(board.Name)
	local screen = model and model:FindFirstChild("Screen")
	local gui = screen and screen:FindFirstChild("Gui")
	if not gui then
		return
	end
	local rows = rowsOf(gui)
	for i = 1, LeaderboardService.Top do
		local r = rows:FindFirstChild("Row" .. i)
		local e = entries[i]
		if r then
			r:SetAttribute("UserId", if e then e.id else 0);
			(r:FindFirstChild("Rank") :: TextLabel).Text = if e then "#" .. i else "";
			(r:FindFirstChild("Name") :: TextLabel).Text = if e then nameOf(e.id) else "";
			(r:FindFirstChild("Value") :: TextLabel).Text = if e then board.Format(e.value) else ""
		end
	end
end

-- Заглушка (Studio без DataStore): топ по игрокам сервера.
local function localTop(board: Board): { { id: number, value: number } }
	local out = {}
	for _, p in Players:GetPlayers() do
		local d = DataService.Get(p)
		if d then
			table.insert(out, { id = p.UserId, value = math.floor(board.Get(d)) })
		end
	end
	table.sort(out, function(a, b)
		return a.value > b.value
	end)
	return out
end

local function update(board: Board)
	local okStore, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, board.Store)
	if not okStore then
		render(board, localTop(board))
		return
	end
	for _, p in Players:GetPlayers() do
		local d = DataService.Get(p)
		if d then
			pcall(store.SetAsync, store, tostring(p.UserId), math.floor(board.Get(d)))
		end
	end
	local ok, pages = pcall(store.GetSortedAsync, store, false, LeaderboardService.Top)
	if not ok then
		render(board, localTop(board))
		return
	end
	local entries = {}
	for _, e in (pages :: any):GetCurrentPage() do
		table.insert(entries, { id = tonumber(e.key) or 0, value = tonumber(e.value) or 0 })
	end
	render(board, entries)
end

function LeaderboardService.Start()
	task.spawn(function()
		task.wait(5) -- дать профилям загрузиться
		while true do
			for _, b in BOARDS do
				local ok, err = pcall(function()
					update(b)
					return true
				end)
				if not ok then
					warn("[Leaderboard]", b.Name, err)
				end
			end
			task.wait(LeaderboardService.Interval)
		end
	end)
end

return LeaderboardService
