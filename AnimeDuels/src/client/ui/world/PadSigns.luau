--!strict
-- Таблички над всеми площадками (тег DuelPad, атрибуты Mode / Waiting / Capacity — ставит сервер).
-- BillboardGui через портал в саму площадку; новые площадки (dev-площадки в Play) подхватываются.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages").ReactRoblox)

local PadSign = require(script.Parent.PadSign)

local e = React.createElement

local function Sign(p: { pad: BasePart }): React.Node
	local pad = p.pad
	local function read()
		local mode = pad:GetAttribute("Mode")
		local waiting = pad:GetAttribute("Waiting")
		local cap = pad:GetAttribute("Capacity")
		return {
			mode = if typeof(mode) == "string" then mode else "1v1",
			waiting = if typeof(waiting) == "number" then waiting else 0,
			capacity = if typeof(cap) == "number" then cap else 2,
		}
	end
	local data, setData = React.useState(read())
	React.useEffect(function()
		local conns = {}
		for _, attr in { "Mode", "Waiting", "Capacity" } do
			table.insert(conns, pad:GetAttributeChangedSignal(attr):Connect(function()
				setData(read())
			end))
		end
		return function()
			for _, c in conns do
				c:Disconnect()
			end
		end
	end, { pad })

	return ReactRoblox.createPortal(
		e("BillboardGui", {
			Name = "PadSignGui",
			Adornee = pad,
			Size = UDim2.fromOffset(170, 80),
			StudsOffset = Vector3.new(0, 6, 0),
			MaxDistance = 140,
			LightInfluence = 0,
			AlwaysOnTop = false,
			ResetOnSpawn = false,
		}, {
			Sign = e(PadSign, data),
		}),
		pad
	)
end

local function PadSigns(): React.Node
	local pads, setPads = React.useState(CollectionService:GetTagged("DuelPad"))
	React.useEffect(function()
		local function refresh()
			setPads(CollectionService:GetTagged("DuelPad"))
		end
		local a = CollectionService:GetInstanceAddedSignal("DuelPad"):Connect(refresh)
		local r = CollectionService:GetInstanceRemovedSignal("DuelPad"):Connect(refresh)
		return function()
			a:Disconnect()
			r:Disconnect()
		end
	end, {})
	local kids: { [string]: React.Node } = {}
	for i, pad in pads do
		if pad:IsA("BasePart") then
			kids["Pad" .. i .. "_" .. pad:GetFullName()] = e(Sign, { pad = pad })
		end
	end
	return e(React.Fragment, nil, kids)
end

return PadSigns
