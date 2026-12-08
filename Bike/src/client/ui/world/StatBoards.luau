--!nonstrict
-- StatBoards (progression 11.11, GDD «Решения Daniil 11.11 12:06» п.4): табло лобби TOP SPENDERS (Robux) и MOST PLAYED
-- (время в игре) — тот же вид, что TOP RIDERS (world/LeaderBoard): тёмно-синяя панель с точками, топ-10 в 2 колонки,
-- медали 1–3, моя строка подсвечена. SurfaceGui на клиенте на ScreenPlane моделей workspace.Lobby.TopSpenders /
-- workspace.Lobby.MostPlayed (builder / progression: клоны Assets.Props.LeaderBoardFrame). Данные — Client.Progression
-- (Zap StatBoardSync, сервер раз в 60 с). Обычные инстансы (без React), как TOP RIDERS.
-- StatBoards.Start(playerGui, previewHosts?) → stop(); previewHosts = { Spenders = Frame, Played = Frame } (сторис).
local Players = game:GetService("Players")
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)

local StatBoards = {}

local rgb = Color3.fromRGB
local FONT = Style.Font
local W, H = 585, 335
local PLACE = { Theme.Hud.Gold, { fill = { rgb(240, 248, 255), rgb(196, 206, 226), rgb(130, 145, 175) }, edge = rgb(50, 60, 90) },
	{ fill = { rgb(255, 200, 150), rgb(226, 136, 70), rgb(160, 80, 30) }, edge = rgb(80, 35, 10) } }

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
local function corner(o, r)
	new("UICorner", o, { CornerRadius = UDim.new(0, r) })
end
local function grad(o, colors)
	new("UIGradient", o, { Color = Theme.Seq(colors), Rotation = 90 })
end
local function label(parent, text, size, x, y, w, h, align, color, stroke)
	local l = new("TextLabel", parent, {
		BackgroundTransparency = 1,
		FontFace = FONT,
		Text = text,
		TextSize = size,
		TextColor3 = color or Color3.new(1, 1, 1),
		TextXAlignment = align or Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 3,
	})
	new("UIStroke", l, { Color = stroke or Theme.Color.Ink, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round })
	return l
end

-- одна доска: build(host) рисует фон и заголовок, render(entries) — строки
local function board(kind: string, host: Instance)
	local cfg = StatBoards.Boards[kind]
	local bg = new("Frame", host, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 })
	grad(bg, { rgb(64, 84, 160), Theme.Color.Panel, rgb(14, 22, 56) })
	new("ImageLabel", bg, {
		Image = Theme.Assets.Dots,
		ImageTransparency = 0.86,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(70, 70),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 1,
	})
	new("ImageLabel", bg, { Image = cfg.icon, BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(42, 42), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
	label(bg, cfg.title, 30, 62, 8, 400, 42, Enum.TextXAlignment.Left, rgb(140, 225, 255))
	local rows = new("Frame", bg, { Position = UDim2.fromOffset(20, 60), Size = UDim2.fromOffset(W - 40, H - 72), BackgroundTransparency = 1, ZIndex = 2 })
	local me = Players.LocalPlayer and Players.LocalPlayer.UserId or 0
	return function(list)
		for _, c in rows:GetChildren() do
			c:Destroy()
		end
		if #list == 0 then
			label(rows, cfg.empty, 22, 0, 90, W - 40, 30, nil, Theme.Text.Muted)
			return
		end
		local rowH = 25
		for i, en in list do
			if i > 10 then
				break
			end
			local col, row = (i - 1) // 5, (i - 1) % 5
			local x, y = col * ((W - 40) / 2 + 4), row * (rowH + 22) + 2
			local rw = (W - 40) / 2 - 4
			local r = new("Frame", rows, {
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(rw, rowH + 16),
				BackgroundColor3 = if en.userId == me then rgb(70, 140, 255) else Theme.Color.InkDeep,
				BackgroundTransparency = if en.userId == me then 0.2 else 0.45,
				ZIndex = 2,
			})
			corner(r, 10)
			local medal = new("Frame", r, {
				Position = UDim2.fromOffset(5, 4),
				Size = UDim2.fromOffset(33, 33),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = if i <= 3 then 0 else 1,
				ZIndex = 3,
			})
			corner(medal, 17)
			if i <= 3 then
				grad(medal, PLACE[i].fill)
				new("UIStroke", medal, { Color = PLACE[i].edge, Thickness = 2 })
			end
			label(medal, tostring(i), 20, 0, 0, 33, 33, nil, Color3.new(1, 1, 1), if i <= 3 then PLACE[i].edge else Theme.Color.Ink)
			label(r, en.name, 19, 44, 0, rw - 150, rowH + 16, Enum.TextXAlignment.Left)
			if kind == "Spenders" then
				new("ImageLabel", r, { Image = Theme.Img.Robux, BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -100, 0.5, -10), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
			end
			label(r, StatBoards.Value(kind, en.value), 20, rw - 104, 0, 98, rowH + 16, Enum.TextXAlignment.Right, cfg.color)
		end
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
					CanvasSize = Vector2.new(W, H),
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
