--!nonstrict
-- RacePads (ui play-race 14.11): the sign over each race pad in the lobby, in the game's UI style (the server's plain
-- `PadSign` BillboardGui, docs/contracts.md «Race» → «Мир», is hidden on this client and replaced by this one).
--   title  — the pad label («QUICK RACE» / «BIG RACE»)
--   big    — «RACE · 2/6 · 0:03» (riders / max · seconds to the start; «RACE · 0/6» + «STAND HERE» when empty)
--   dots   — one per seat, filled = a rider in the pad
--   colour — blue: waiting · green: the start timer runs · gold: full
-- Data: pad Part tag `RacePad`, attributes `Pad`, `Size`, `Label`; live state from RunClient.Race.QueueChanged(state:
-- pad, label, count, max, endsAt). Without RunClient.Race the sign shows the attributes only.
--   RacePads.Sign(props)  — the sign itself (props: label, count, max, secs (number?), mine (bool)) — for stories /
--                           anyone who wants to mount it into a BillboardGui
--   RacePads.Start(playerGui) → stop()  — mounts a sign per tagged pad (UiRoot, game only)
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Plate = require(ui.components.Plate)
local StrokeText = require(ui.components.StrokeText)
local R = require(ui.hud.Race.RaceStyle)

local e = React.createElement

local RacePads = {}

local DW, DH = 440, 200 -- design size of the sign

local function look(count: number, max: number, secs: number?)
	if count >= max and max > 0 then
		return Theme.Hud.Gold.fill, Theme.Hud.Gold.edge
	elseif secs and secs > 0 then
		return Theme.Section.Green.Card, Theme.Section.Green.Outline
	end
	return Theme.Section.Blue.Card, Theme.Windows.Play.Edge
end

-- «RACE · 2/6 · 0:03»
function RacePads.Text(count: number, max: number, secs: number?): string
	local s = ("RACE · %d/%d"):format(count, max)
	if secs and secs > 0 then
		s ..= " · " .. R.Clock(secs)
	end
	return s
end

function RacePads.Sign(props)
	local count, max = props.count or 0, props.max or 6
	local secs = props.secs
	local fill, edge = look(count, max, secs)
	local dots = {
		List = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	local ds = if max > 8 then 18 else 22
	for i = 1, max do
		dots["D" .. i] = e("Frame", {
			Size = UDim2.fromOffset(ds, ds),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = if i <= count then 0 else 0.65,
			LayoutOrder = i,
			ZIndex = 5,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
			S = e("UIStroke", { Color = edge, Thickness = 2 }),
		})
	end
	return e("Frame", { Size = UDim2.fromOffset(DW, DH), Position = props.position, AnchorPoint = props.anchor, BackgroundTransparency = 1 }, {
		Box = e(Plate, {
			size = UDim2.fromOffset(DW, 170),
			fill = fill,
			edge = edge,
			thickness = 4,
			corner = 30,
			dots = 120,
			shine = secs ~= nil and secs > 0,
			zIndex = 2,
		}, {
			Title = e(StrokeText, { text = props.label or "RACE", textSize = 34, thickness = 3, stroke = edge, size = UDim2.fromOffset(DW, 40), position = UDim2.fromOffset(0, 10), zIndex = 5 }),
			Big = e(StrokeText, {
				text = RacePads.Text(count, max, secs),
				textSize = 46,
				scaled = true,
				thickness = 3.5,
				stroke = edge,
				size = UDim2.fromOffset(DW - 30, 54),
				position = UDim2.fromOffset(15, 52),
				zIndex = 5,
			}),
			Dots = e("Frame", { Size = UDim2.fromOffset(DW - 30, 26), Position = UDim2.fromOffset(15, 116), BackgroundTransparency = 1, ZIndex = 5 }, dots),
		}),
		Hint = e(StrokeText, {
			text = if props.mine then "YOU'RE IN!" elseif count == 0 then "STAND HERE TO RACE" else "STEP IN TO JOIN",
			textSize = 24,
			thickness = 2.5,
			color = if props.mine then Theme.Hud.Green.fill[1] else Color3.new(1, 1, 1),
			size = UDim2.fromOffset(DW, 28),
			position = UDim2.fromOffset(0, 172),
			zIndex = 5,
		}),
	})
end

-- scales the design canvas to the BillboardGui's pixel size
local function Fit(props)
	local k, setK = React.useState(1)
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		[React.Change.AbsoluteSize] = function(rbx)
			if rbx.AbsoluteSize.X > 0 then
				setK(rbx.AbsoluteSize.X / DW)
			end
		end,
	}, {
		Canvas = e("Frame", { Size = UDim2.fromOffset(DW, DH), BackgroundTransparency = 1 }, {
			Scale = e("UIScale", { Scale = k }),
			Sign = e(RacePads.Sign, props),
		}),
	})
end

local function Pads(props)
	local pads, setPads = React.useState({})
	local queue, setQueue = React.useState({})
	local now, setNow = React.useState(workspace:GetServerTimeNow())
	React.useEffect(function()
		local function refresh()
			local list = {}
			for _, p in CollectionService:GetTagged("RacePad") do
				if p:IsA("BasePart") and p:IsDescendantOf(workspace) then
					table.insert(list, p)
					local sign = p:FindFirstChild("PadSign")
					if sign and sign:IsA("BillboardGui") then
						sign.Enabled = false -- local only: our sign replaces the server's plain one
					end
				end
			end
			setPads(list)
		end
		refresh()
		local c1 = CollectionService:GetInstanceAddedSignal("RacePad"):Connect(function()
			task.defer(refresh)
		end)
		local c2 = CollectionService:GetInstanceRemovedSignal("RacePad"):Connect(refresh)
		local sig = R.Signal("QueueChanged")
		local c3 = sig and sig:Connect(function(st)
			if st and st.pad then
				setQueue(function(q)
					local t = table.clone(q)
					t[st.pad] = st
					return t
				end)
			end
		end)
		local alive = true
		task.spawn(function()
			while alive do
				task.wait(0.25)
				if alive then
					setNow(workspace:GetServerTimeNow())
				end
			end
		end)
		return function()
			alive = false
			c1:Disconnect()
			c2:Disconnect()
			if c3 then
				c3:Disconnect()
			end
		end
	end, {})
	local lp = Players.LocalPlayer
	local myPad = lp and lp:GetAttribute("RacePad")
	local kids = {}
	for i, p in pads do
		local id = p:GetAttribute("Pad") or p.Name
		local q = queue[id]
		local max = (q and q.max) or p:GetAttribute("Size") or 6
		local secs = if q and (q.endsAt or 0) > 0 then math.max(0, q.endsAt - now) else nil
		kids["Pad" .. i .. "_" .. tostring(id)] = e("BillboardGui", {
			Adornee = p,
			Size = UDim2.fromScale(16, 7.3), -- studs: readable across the lobby, shrinks with distance
			StudsOffsetWorldSpace = Vector3.new(0, 10, 0),
			MaxDistance = 160,
			LightInfluence = 0,
			AlwaysOnTop = false,
			ResetOnSpawn = false,
		}, {
			Fit = e(Fit, {
				label = (q and q.label) or p:GetAttribute("Label") or (string.upper(tostring(id)) .. " RACE"),
				count = (q and q.count) or 0,
				max = max,
				secs = secs,
				mine = myPad ~= nil and myPad == id,
			}),
		})
	end
	return e(React.Fragment, nil, kids)
end

function RacePads.Start(playerGui: Instance): () -> ()
	local folder = Instance.new("Folder")
	folder.Name = "RacePadSigns"
	folder.Parent = playerGui
	local root = ReactRoblox.createRoot(folder)
	root:render(e(Pads))
	return function()
		root:unmount()
		folder:Destroy()
	end
end

return RacePads
