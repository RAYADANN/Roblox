--!nonstrict
-- PodiumPlates (Snowboard ui v4, 10.11): name plates over the HALL OF FAME statues — client BillboardGuis (in PlayerGui,
-- Adornee = the statue) for every model tagged `PodiumStatue` (coder-systems PodiumService: attributes Rank, PlayerName,
-- Style, UserId). Look = Kart plate: rank gradient (gold / silver / bronze), dots-free, dark rim, FredokaOne white with
-- outline: «#1  Name» big, «STYLE 12,450» under it. Updates live on attribute changes, follows StreamingEnabled
-- (tag added / removed), max distance 220 studs. Your own statue gets an ice rim.
-- PodiumPlates.Start(playerGui) → stop()
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Style = require(ui.util.Style)

local PodiumPlates = {}
local rgb = Color3.fromRGB
local RANK = {
	[1] = { fill = { rgb(255, 242, 150), rgb(255, 205, 60), rgb(238, 140, 28) }, edge = rgb(110, 55, 10) },
	[2] = { fill = { rgb(245, 248, 255), rgb(196, 208, 226), rgb(140, 156, 186) }, edge = rgb(50, 60, 90) },
	[3] = { fill = { rgb(255, 210, 170), rgb(222, 140, 80), rgb(160, 85, 40) }, edge = rgb(80, 35, 10) },
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function label(parent, text, size, pos, ts, stroke, thick)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		Size = size,
		Position = pos,
		Text = text,
		TextScaled = true,
		FontFace = Style.Font,
		TextColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
	}, parent)
	new("UITextSizeConstraint", { MaxTextSize = ts }, l)
	new("UIStroke", { Color = stroke, Thickness = thick, LineJoinMode = Enum.LineJoinMode.Round }, l)
	return l
end

local function build(model: Instance, pg: Instance)
	local rank = tonumber(model:GetAttribute("Rank")) or 1
	local look = RANK[rank] or RANK[3]
	local _, size = (model :: any):GetBoundingBox()
	local gui = new("BillboardGui", {
		Name = "PodiumPlate_" .. rank,
		Adornee = model,
		Size = UDim2.fromOffset(300, 92),
		StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 2.4, 0),
		MaxDistance = 220,
		LightInfluence = 0,
		AlwaysOnTop = false,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, pg)
	local plate = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 18) }, plate)
	Theme.ApplyGradient(plate, look.fill, 90)
	local rim = new("UIStroke", { Color = look.edge, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plate)
	local name = label(plate, "", UDim2.new(1, -20, 0.56, 0), UDim2.new(0, 10, 0.04, 0), 40, look.edge, 3)
	local score = label(plate, "", UDim2.new(1, -20, 0.36, 0), UDim2.new(0, 10, 0.6, 0), 28, look.edge, 2.5)
	local function refresh()
		local r = tonumber(model:GetAttribute("Rank")) or rank
		local n = tostring(model:GetAttribute("PlayerName") or "Rider")
		name.Text = ("#%d  %s"):format(r, n)
		score.Text = "STYLE " .. Style.Commas(tonumber(model:GetAttribute("Style")) or 0)
		local me = Players.LocalPlayer and model:GetAttribute("UserId") == Players.LocalPlayer.UserId
		rim.Color = if me then Theme.Ride.Accent else look.edge
		rim.Thickness = if me then 5 else 3
	end
	refresh()
	local conns = {
		model:GetAttributeChangedSignal("PlayerName"):Connect(refresh),
		model:GetAttributeChangedSignal("Style"):Connect(refresh),
		model:GetAttributeChangedSignal("Rank"):Connect(refresh),
	}
	return function()
		for _, c in conns do
			c:Disconnect()
		end
		gui:Destroy()
	end
end

function PodiumPlates.Start(playerGui: Instance): () -> ()
	local live = {}
	local function add(m)
		if live[m] or not m:IsA("Model") then
			return
		end
		live[m] = build(m, playerGui)
	end
	local function remove(m)
		local stop = live[m]
		if stop then
			live[m] = nil
			stop()
		end
	end
	for _, m in CollectionService:GetTagged("PodiumStatue") do
		task.spawn(add, m)
	end
	local a = CollectionService:GetInstanceAddedSignal("PodiumStatue"):Connect(function(m)
		task.defer(add, m) -- attributes are set before the tag, size after the parts stream in
	end)
	local r = CollectionService:GetInstanceRemovedSignal("PodiumStatue"):Connect(remove)
	return function()
		a:Disconnect()
		r:Disconnect()
		for m in live do
			remove(m)
		end
	end
end

return PodiumPlates
