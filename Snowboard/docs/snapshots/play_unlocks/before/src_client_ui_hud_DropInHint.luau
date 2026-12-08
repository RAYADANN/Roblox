--!nonstrict
-- DropInHint (Snowboard ui v2, 10.11 — GDD §3-bis «Поток»: no PLAY button, the run starts when you step over the edge).
--   HUD   — bottom-centre plate «Walk to the edge to drop in» with a bobbing chevron (no button, nothing to press).
--   world — if the client sees parts tagged `DropIn` (level-designer; may stream in later), a BillboardGui «DROP IN» with a
--           bobbing arrow over the one of the best open zone (else the first), portal into PlayerGui. No new images.
-- Shown only for the first runs (PlayerData.totalRuns < FIRST_RUNS). Props: show (bool).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)
local ui = script.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)
local FxClock = require(ui.util.FxClock)
local useAppear = require(ui.hooks.useAppear)
local StrokeText = require(ui.components.StrokeText)
local Plate = require(ui.components.Plate)

local e = React.createElement
local H = Theme.Hud

local DropInHint = {}
DropInHint.FIRST_RUNS = 5

local function useBob(speed: number, amp: number)
	local y, setY = React.useBinding(0)
	React.useEffect(function()
		return FxClock.add(function(now)
			setY(math.sin(now * speed) * amp)
		end)
	end, {})
	return y
end

local function Chevron(props)
	return e("Frame", {
		Size = UDim2.fromOffset(props.size, props.size),
		Position = props.position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, {
		Box = e("Frame", { -- an L of two bars rotated 45° = a down chevron
			Size = UDim2.fromScale(0.7, 0.7),
			Position = UDim2.fromScale(0.5, 0.35),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 45,
			BackgroundTransparency = 1,
		}, {
			R = e("Frame", { Size = UDim2.new(0, props.t, 1, 0), Position = UDim2.new(1, -props.t, 0, 0), BackgroundColor3 = props.color, BorderSizePixel = 0 }, {
				S = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 2.5 }),
			}),
			B = e("Frame", { Size = UDim2.new(1, 0, 0, props.t), Position = UDim2.new(0, 0, 1, -props.t), BackgroundColor3 = props.color, BorderSizePixel = 0 }, {
				S = e("UIStroke", { Color = Theme.Color.Ink, Thickness = 2.5 }),
			}),
		}),
	})
end

-- HUD plate (lobby «tall» canvas, 1920×1010)
function DropInHint.Hud(props)
	local a = useAppear(8, { stagger = 0.05, base = 0.3 })
	local bob = useBob(3.2, 6)
	return e("Frame", {
		Name = "DropInHint",
		Size = UDim2.fromOffset(560, 120),
		Position = UDim2.new(0.5, 0, 1, -40),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", {
			Scale = a:map(function(v)
				return math.max(0.01, v)
			end),
		}),
		Chev = e(Chevron, {
			size = 44,
			t = 9,
			color = Color3.new(1, 1, 1),
			position = bob:map(function(y)
				return UDim2.new(0.5, 0, 0, 18 + y)
			end),
		}),
		Plate = e(Plate, {
			size = UDim2.fromOffset(560, 68),
			position = UDim2.new(0.5, 0, 1, 0),
			anchor = Vector2.new(0.5, 1),
			fill = H.Dark.fill,
			edge = H.Dark.edge,
			edgeT = H.Dark.edgeT,
			thickness = 3,
			corner = 34,
			dots = 90,
			bgT = 0.12,
		}, {
			T = e(StrokeText, { text = "Walk to the edge to drop in", textSize = 36, thickness = 3, zIndex = 3 }),
		}),
	})
end

-- world marker over the DropIn edge (BillboardGui portal into PlayerGui)
local function pickPart(): BasePart?
	local best = Bridge.BestZone and Bridge.BestZone() or 1
	local first
	for _, p in CollectionService:GetTagged("DropIn") do
		if p:IsA("BasePart") and p:IsDescendantOf(workspace) then
			first = first or p
			if p:GetAttribute("Zone") == best then
				return p
			end
		end
	end
	return first
end

function DropInHint.World()
	local part, setPart = React.useState(pickPart)
	React.useEffect(function()
		local function refresh()
			setPart(pickPart())
		end
		local c1 = CollectionService:GetInstanceAddedSignal("DropIn"):Connect(refresh)
		local c2 = CollectionService:GetInstanceRemovedSignal("DropIn"):Connect(refresh)
		return function()
			c1:Disconnect()
			c2:Disconnect()
		end
	end, {})
	local bob = useBob(2.6, 0.6)
	local pl = Bridge.Player
	local pg = typeof(pl) == "Instance" and pl:FindFirstChildOfClass("PlayerGui")
	if not (part and pg) then
		return nil
	end
	return ReactRoblox.createPortal({
		SnowDropIn = e("BillboardGui", {
			Adornee = part,
			Size = UDim2.fromOffset(260, 130),
			StudsOffsetWorldSpace = bob:map(function(y)
				return Vector3.new(0, part.Size.Y / 2 + 7 + y, 0)
			end),
			AlwaysOnTop = true,
			MaxDistance = 300,
			LightInfluence = 0,
			ResetOnSpawn = false,
		}, {
			Plate = e(Plate, {
				size = UDim2.fromOffset(220, 64),
				position = UDim2.fromOffset(130, 34),
				anchor = Vector2.new(0.5, 0.5),
				fill = H.Green.fill,
				edge = H.Green.edge,
				thickness = 3,
				corner = 32,
				dots = false,
			}, {
				T = e(StrokeText, { text = "DROP IN", textSize = 40, thickness = 3, stroke = H.Green.text, zIndex = 3 }),
			}),
			Chev = e(Chevron, { size = 48, t = 10, color = H.Green.fill[2], position = UDim2.fromOffset(130, 100) }),
		}),
	}, pg)
end

return DropInHint
