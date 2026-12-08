--!nonstrict
-- LeaderBoard (Snowboard ui 09.11 → lb 19.11): табло TOP RIDERS в лобби — клиентский SurfaceGui на
-- workspace.Lobby.LeaderBoard…ScreenPlane (3d-проп builder LeaderBoardFrame, грань Front, холст 585 × 335).
-- Плейсхолдер builder «Screen» скрывается локально, наш — «SnowTopRiders».
-- lb 19.11 (Daniil): рейтинг = лучший Style Score одного заезда за всё время (Data.BestStyle), и табло, и пьедестал
-- берут ОДИН список — Zap PodiumSync kind AllTime (PodiumService, топ-10; пьедестал = его ранги 1–3). Вкладок участков
-- больше нет. Вёрстка по центру — world/BoardRows (общая с TOP SPENDERS / MOST PLAYED).
-- Data: RunClient.Podium("AllTime") + PodiumChanged.
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local BoardRows = require(script.Parent.BoardRows)
local PodiumPlates = require(script.Parent.PodiumPlates)

local LeaderBoard = {}

local rgb = Color3.fromRGB
local KIND = "AllTime"
local STYLE_COLOR = rgb(127, 243, 255) -- = HUD Style / таблички пьедестала

local function new(class: string, parent: Instance?, props: { [string]: any }): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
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

local function valueOf(en): string
	return PodiumPlates.Compact(tonumber(en.style) or 0) .. " STYLE"
end

-- previewHost (stories, Hoarcekat): draw the board into this Frame instead of a SurfaceGui on the lobby plane.
-- Returns a stop() function (connection dropped, preview/SurfaceGui destroyed); the game ignores it.
function LeaderBoard.Start(playerGui: Instance, previewHost: Instance?): () -> ()
	local alive = true
	local gui, board

	local function render()
		if not board then
			return
		end
		local me = Bridge.Player and Bridge.Player.UserId or 0
		board.render(Bridge.Run.Podium(KIND), me, valueOf, STYLE_COLOR, "No rides yet - be the first!")
	end

	local function buildInto(host: Instance)
		gui = host
		board = BoardRows.Frame(host, "TOP RIDERS", Theme.Img.Crown)
		render()
	end

	if previewHost then
		buildInto(previewHost)
	else
		task.spawn(function()
			local plane
			for _ = 1, 60 do -- StreamingEnabled: wait for the lobby to stream in (max 60 s)
				plane = findPlane()
				if plane or not alive then
					break
				end
				task.wait(1)
			end
			if not plane then
				if alive then
					warn("[UI] LeaderBoard ScreenPlane not found — board not drawn")
				end
				return
			end
			if not alive then
				return
			end
			local old = plane:FindFirstChild("Screen")
			if old and old:IsA("SurfaceGui") then
				old.Enabled = false -- builder's placeholder; ours replaces it locally
			end
			buildInto(new("SurfaceGui", playerGui, {
				Name = "SnowTopRiders",
				Adornee = plane,
				Face = Enum.NormalId.Front,
				SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
				CanvasSize = Vector2.new(BoardRows.W, BoardRows.H),
				LightInfluence = 0,
				Brightness = 1.4,
				ResetOnSpawn = false,
				MaxDistance = 220,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			}))
		end)
	end
	local changed = Bridge.Run.PodiumChanged:Connect(function(kind)
		if kind == KIND then
			render()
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
		gui, board = nil, nil
	end
end

return LeaderBoard
