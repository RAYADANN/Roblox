--!strict
-- Signs (coder-core): табличка над дверью (GDD §3): имя, редкость цветом, цена, рекомендуемая скорость
-- (красная, если стат Speed игрока меньше). Простая функциональная вёрстка — финальный стиль делает ui
-- (он может заменить Make; данные — атрибуты/DoorConfig). Цвет скорости обновляется по атрибуту игрока Speed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DoorConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DoorConfig"))

local player = Players.LocalPlayer

local Signs = {}

local OK_COLOR = Color3.fromRGB(120, 255, 140)
local LOW_COLOR = Color3.fromRGB(255, 70, 70)

local speedLabels: { [TextLabel]: number } = {} -- метка → рекомендуемый стат

local function stat(): number
	return tonumber(player:GetAttribute("Speed")) or 0
end

local function recolor(label: TextLabel, rec: number)
	label.TextColor3 = if stat() < rec then LOW_COLOR else OK_COLOR
end

local function line(parent: Instance, order: number, text: string, color: Color3, scale: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "Line" .. order
	l.LayoutOrder = order
	l.Size = UDim2.fromScale(1, scale)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.2
	l.Parent = parent
	return l
end

-- subtitle: цена ("$1.5K") или имя владельца — что показать третьей строкой.
function Signs.Make(adornee: BasePart, rarity: string, subtitle: string): BillboardGui
	local info = DoorConfig.ById[rarity] or DoorConfig.List[1]
	local gui = Instance.new("BillboardGui")
	gui.Name = "DoorSign"
	gui.Size = UDim2.fromOffset(200, 110)
	gui.StudsOffsetWorldSpace = Vector3.new(0, adornee.Size.Y / 2 + DoorConfig.Door.SignHeight, 0)
	gui.MaxDistance = DoorConfig.Door.SignMaxDistance
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Adornee = adornee
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	line(gui, 1, info.Name, Color3.new(1, 1, 1), 0.28)
	line(gui, 2, info.Id, info.Color, 0.22)
	line(gui, 3, subtitle, Color3.fromRGB(255, 225, 90), 0.24)
	local speed = line(gui, 4, ("Speed %s"):format(DoorConfig.Short(info.RecSpeed)), OK_COLOR, 0.22)
	speedLabels[speed] = info.RecSpeed
	recolor(speed, info.RecSpeed)
	speed.Destroying:Connect(function()
		speedLabels[speed] = nil
	end)
	gui.Parent = adornee
	return gui
end

function Signs.Start()
	player:GetAttributeChangedSignal("Speed"):Connect(function()
		for label, rec in speedLabels do
			recolor(label, rec)
		end
	end)
end

return Signs
