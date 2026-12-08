--!nonstrict
-- StatBoards (progression 11.11, GDD «Решения Daniil 11.11 12:06» п.4): табло лобби TOP SPENDERS (Robux) и MOST PLAYED
-- (время в игре) — тот же вид, что TOP RIDERS (world/LeaderBoard): тёмно-синяя панель с точками, топ-10; lb 19.11:
-- вёрстка по центру — общая world/BoardRows (заголовок по центру, 10 строк одной колонкой), моя строка подсвечена. SurfaceGui на клиенте на ScreenPlane моделей workspace.Lobby.TopSpenders /
-- workspace.Lobby.MostPlayed (builder / progression: клоны Assets.Props.LeaderBoardFrame). Данные — Client.Progression
-- (Zap StatBoardSync, сервер раз в 60 с). Обычные инстансы (без React), как TOP RIDERS.
-- StatBoards.Start(playerGui, previewHosts?) → stop(); previewHosts = { Spenders = Frame, Played = Frame } (сторис).
local Players = game:GetService("Players")
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local BoardRows = require(script.Parent.BoardRows)

local StatBoards = {}

local rgb = Color3.fromRGB

StatBoards.Boards = {
	Spenders = { model = "TopSpenders", title = "TOP SPENDERS", icon = Theme.Img.Robux, color = rgb(120, 255, 140), empty = "Be the first supporter!" },
	Played = { model = "MostPlayed", title = "MOST PLAYED", icon = Theme.Img.Star, color = rgb(255, 222, 90), empty = "Ride to get on the board!" },
}

function StatBoards.Value(kind: string, v: number): string
	if kind == "Spenders" then
		return Style.Commas(v)
	end
	local h, m = v // 60, v % 60
	return if h > 0 then ("%dh %02dm"):format(h, m) else ("%dm"):format(m)
end

local function new(class: string, parent: Instance?, props: { [string]: any }): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

-- одна доска: рамка и заголовок по центру (world/BoardRows), render(entries) — строки
local function board(kind: string, host: Instance)
	local cfg = StatBoards.Boards[kind]
	local rows = BoardRows.Frame(host, cfg.title, cfg.icon)
	local me = Players.LocalPlayer and Players.LocalPlayer.UserId or 0
	local function valueOf(en)
		return StatBoards.Value(kind, en.value)
	end
	local iconOf = if kind == "Spenders" then function()
		return Theme.Img.Robux
	end else nil
	return function(list)
		rows.render(list, me, valueOf, cfg.color, cfg.empty, iconOf)
	end
end

local function findPlane(model: string): BasePart?
	local lobby = workspace:FindFirstChild("Lobby")
	local m = lobby and lobby:FindFirstChild(model)
	local p = m and m:FindFirstChild("ScreenPlane", true)
	return if p and p:IsA("BasePart") then p else nil
end

-- source: { Board(kind) → entries, BoardChanged: Signal(kind) }
function StatBoards.Start(playerGui: Instance, source: any, previewHosts: { [string]: Instance }?): () -> ()
	local alive = true
	local renders: { [string]: (any) -> () } = {}
	local guis: { Instance } = {}
	local function draw(kind: string)
		local r = renders[kind]
		if r and source then
			r(source.Board(kind))
		end
	end
	for kind, cfg in StatBoards.Boards do
		local host = previewHosts and previewHosts[kind]
		if host then
			renders[kind] = board(kind, host)
			draw(kind)
		elseif not previewHosts then
			task.spawn(function()
				local plane
				for _ = 1, 60 do
					plane = findPlane(cfg.model)
					if plane or not alive then
						break
					end
					task.wait(1)
				end
				if not plane then
					warn(("[UI] StatBoard %s not found in workspace.Lobby — board not drawn"):format(cfg.model))
					return
				end
				if not alive then
					return
				end
				local old = plane:FindFirstChild("Screen")
				if old and old:IsA("SurfaceGui") then
					old.Enabled = false
				end
				local sg = new("SurfaceGui", playerGui, {
					Name = "Snow" .. cfg.model,
					Adornee = plane,
					Face = Enum.NormalId.Front,
					SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
					CanvasSize = Vector2.new(BoardRows.W, BoardRows.H),
					LightInfluence = 0,
					Brightness = 1.4,
					ResetOnSpawn = false,
					MaxDistance = 220,
					ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				})
				table.insert(guis, sg)
				renders[kind] = board(kind, sg)
				draw(kind)
			end)
		end
	end
	local conn = source and source.BoardChanged and source.BoardChanged:Connect(draw)
	return function()
		alive = false
		if conn then
			conn:Disconnect()
		end
		for _, g in guis do
			g:Destroy()
		end
		for _, h in previewHosts or {} do
			for _, c in h:GetChildren() do
				c:Destroy()
			end
		end
	end
end

return StatBoards
