--!nonstrict
-- LeaderBoard (Snowboard ui 09.11): the TOP RIDERS board in the lobby — a client SurfaceGui on
-- workspace.Lobby.LeaderBoard…ScreenPlane (builder's 3d prop LeaderBoardFrame, face Front, 30 px/stud ≈ 585 × 335 px).
-- The builder's placeholder SurfaceGui «Screen» is hidden locally (not deleted) and ours («SnowTopRiders») is drawn in
-- the Kart look: navy panel with dots, zone tabs 1–3 (tap / click on the board switches; also cycles every 8 s),
-- top-10 rows (place medal gold / silver / bronze, name, best time for finishers or distance), my row highlighted.
-- Data: RunClient.Leaderboard(zone) + LeaderboardChanged (coder-systems, server-sorted).
-- Plain instances (no React): a world screen updates rarely and must survive the lobby HUD unmounting.
local Players = game:GetService("Players")
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)
local Bridge = require(ui.Bridge)

local LeaderBoard = {}

local rgb = Color3.fromRGB
local FONT = Style.Font
local W, H = 585, 335
local PLACE = { Theme.Hud.Gold, { fill = { rgb(240, 248, 255), rgb(196, 206, 226), rgb(130, 145, 175) }, edge = rgb(50, 60, 90) },
	{ fill = { rgb(255, 200, 150), rgb(226, 136, 70), rgb(160, 80, 30) }, edge = rgb(80, 35, 10) } }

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
local function grad(o, colors, rot)
	new("UIGradient", o, { Color = Theme.Seq(colors), Rotation = rot or 90 })
end
local function label(parent, text, size, x, y, w, h, align, color, stroke, thick)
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
	new("UIStroke", l, { Color = stroke or Theme.Color.Ink, Thickness = thick or 2, LineJoinMode = Enum.LineJoinMode.Round })
	return l
end

local function findPlane(): BasePart?
	local lobby = workspace:FindFirstChild("Lobby")
	local lb = lobby and lobby:FindFirstChild("LeaderBoard")
	if not lb then
		return nil
	end
	local p = lb:FindFirstChild("ScreenPlane", true)
	return if p and p:IsA("BasePart") then p else nil
end

-- previewHost (stories, Hoarcekat): draw the board into this Frame instead of a SurfaceGui on the lobby plane.
-- Returns a stop() function (loops end, connection dropped, preview/SurfaceGui destroyed); the game ignores it.
function LeaderBoard.Start(playerGui: Instance, previewHost: Instance?): () -> ()
	local zone = 1
	local gui, rowsFrame, tabs, title
	local lastTap = 0
	local alive = true

	local function render()
		if not rowsFrame then
			return
		end
		for _, c in rowsFrame:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for z, t in tabs do
			local on = z == zone
			t.BackgroundTransparency = if on then 0 else 0.6
			t.Label.TextSize = if on then 22 else 18
		end
		local zc = Bridge.Cfg.Economy.Zones[zone]
		title.Text = "TOP RIDERS - " .. string.upper(zc and zc.Name or ("Zone " .. zone))
		local list = Bridge.Run.Leaderboard(zone)
		local me = Bridge.Player and Bridge.Player.UserId or 0
		local rowH = 25
		if #list == 0 then
			label(rowsFrame, "No rides yet - be the first!", 22, 0, 90, W - 40, 30, nil, Theme.Text.Muted)
			return
		end
		for i, en in list do
			if i > 10 then
				break
			end
			local col, row = (i - 1) // 5, (i - 1) % 5
			local x, y = col * ((W - 40) / 2 + 4), row * (rowH + 22) + 2
			local rw = (W - 40) / 2 - 4
			local r = new("Frame", rowsFrame, {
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
			local v = if en.finished then Style.Time(en.time) else Style.Commas(en.distance) .. " m"
			label(r, v, 20, rw - 104, 0, 98, rowH + 16, Enum.TextXAlignment.Right, if en.finished then rgb(255, 222, 90) else Color3.new(1, 1, 1))
		end
	end

	local buildInto
	local function build(plane: BasePart)
		local old = plane:FindFirstChild("Screen")
		if old and old:IsA("SurfaceGui") then
			old.Enabled = false -- builder's placeholder; ours replaces it locally
		end
		local host = new("SurfaceGui", playerGui, {
			Name = "SnowTopRiders",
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
		buildInto(host)
	end

	function buildInto(host: Instance)
		gui = host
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
		local crown = new("ImageLabel", bg, { Image = Theme.Img.Crown, BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(42, 42), ZIndex = 3 })
		local _ = crown
		title = label(bg, "TOP RIDERS", 30, 62, 8, 340, 42, Enum.TextXAlignment.Left, rgb(140, 225, 255))
		tabs = {}
		for z = 1, #Bridge.Cfg.Economy.Zones do
			local t = new("TextButton", bg, {
				Text = "",
				AutoButtonColor = false,
				Position = UDim2.fromOffset(W - 20 - (4 - z) * 50 + 0, 10),
				Size = UDim2.fromOffset(44, 38),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 3,
			})
			corner(t, 10)
			grad(t, Theme.Windows.Boards.Pill)
			new("UIStroke", t, { Color = Theme.Windows.Boards.Edge, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			local l = label(t, tostring(z), 22, 0, 0, 44, 38)
			l.Name = "Label"
			t.Activated:Connect(function()
				zone = z
				lastTap = os.clock()
				render()
			end)
			tabs[z] = t
		end
		rowsFrame = new("Frame", bg, { Position = UDim2.fromOffset(20, 60), Size = UDim2.fromOffset(W - 40, H - 72), BackgroundTransparency = 1, ZIndex = 2 })
		render()
	end

	if previewHost then
		buildInto(previewHost)
	else
	task.spawn(function()
		if not alive then
			return
		end
		local plane
		for _ = 1, 60 do -- StreamingEnabled: wait for the lobby to stream in (max 60 s)
			plane = findPlane()
			if plane then
				break
			end
			task.wait(1)
		end
		if not plane then
			warn("[UI] LeaderBoard ScreenPlane not found — board not drawn")
			return
		end
		if alive then
			build(plane)
		end
	end)
	end
	local changed = Bridge.Run.LeaderboardChanged:Connect(function(z)
		if z == zone then
			render()
		end
	end)
	-- cycle zones that have entries every 8 s unless the player tapped recently
	task.spawn(function()
		while alive do
			task.wait(8)
			if alive and gui and os.clock() - lastTap > 20 then
				for _ = 1, 3 do
					zone = zone % #Bridge.Cfg.Economy.Zones + 1
					if #Bridge.Run.Leaderboard(zone) > 0 or zone == 1 then
						break
					end
				end
				render()
			end
		end
	end)
	return function()
		alive = false
		changed:Disconnect()
		if previewHost then
			for _, c in previewHost:GetChildren() do
				c:Destroy()
			end
		elseif gui then
			gui:Destroy()
		end
		gui, rowsFrame = nil, nil
	end
end

return LeaderBoard
