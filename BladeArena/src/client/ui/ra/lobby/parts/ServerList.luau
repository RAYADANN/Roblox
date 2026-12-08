--!strict
-- B1. Справа сверху: сервер-лист. Шапка: красный X (свернуть) + «Server» + «Level»; строки: имя 16 Bold + уровень
-- (3D-звезда LevelStar цвета уровня A9 с числом) + значок устройства (атрибут Player.Device: pc / phone); своя строка светлее.
-- Уровень — атрибут Player.Level, нет — ЗАГЛУШКА LobbyConfig.StubLevel (система уровней — этап 6).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.Parent.LobbyConfig)
local Txt = require(script.Parent.Txt)
local LevelStar = require(script.Parent.LevelStar)
local e = React.createElement
local T = Kit.Tokens

export type Entry = { name: string, level: number, me: boolean, device: string? }

local W, ROW = 331, 40 -- RA (кадр 1009): ширина 309, шаг строк 37,4 → 331 / 40 design px; имена с x 50 → 53

local function ServerList(props: { entries: { Entry }, position: UDim2, anchor: Vector2? })
	local open, setOpen = React.useState(true)
	local rows: { [string]: any } = {}
	for i, en in props.entries do
		rows["R" .. i] = e("Frame", {
			Size = UDim2.new(1, 0, 0, ROW),
			BackgroundColor3 = T.C.white,
			BackgroundTransparency = if en.me then 0.9 else 1,
			BorderSizePixel = 0,
			LayoutOrder = i,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			N = e(Txt.T, {
				text = en.name,
				size = 25, -- RA: прописная 13 px из 1009
				box = UDim2.new(1, -128, 1, 0),
				position = UDim2.fromOffset(47, 0),
				align = Enum.TextXAlignment.Left,
				truncate = true,
			}),
			Dev = e(LevelStar.DeviceIcon, { device = en.device, size = 26, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -58, 0.5, 0) }),
			Lv = e(LevelStar.Star, { level = en.level, size = 40, anchor = Vector2.new(1, 0.5), position = UDim2.new(1, -10, 0.5, 0) }),
		})
	end
	local h = 48 + (if open then #props.entries * ROW + 8 else 0)
	return e("Frame", {
		Name = "ServerList",
		Position = props.position,
		AnchorPoint = props.anchor,
		Size = UDim2.fromOffset(W, h),
		BackgroundColor3 = T.C.panelSoft,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }),
		X = e("ImageButton", {
			Position = UDim2.fromOffset(12, 11),
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 1,
			Image = T.Icon.close_x,
			Rotation = if open then 0 else 45,
			[React.Event.Activated] = function()
				setOpen(not open)
			end,
		}),
		Title = e(Txt.T, {
			text = LobbyConfig.Text.server,
			size = 19, -- RA: прописная 10
			box = UDim2.fromOffset(150, 28),
			position = UDim2.fromOffset(48, 11),
			align = Enum.TextXAlignment.Left,
		}),
		Level = e(Txt.T, {
			text = LobbyConfig.Text.level,
			size = 14,
			font = T.Font.Bold,
			color = T.C.textSecondary,
			box = UDim2.fromOffset(60, 28),
			position = UDim2.new(1, -72, 0, 11),
			align = Enum.TextXAlignment.Right,
		}),
		List = if open
			then e("Frame", { Position = UDim2.fromOffset(6, 48), Size = UDim2.new(1, -12, 1, -54), BackgroundTransparency = 1 }, {
				L = e("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
				Rows = e(React.Fragment, nil, rows),
			})
			else nil,
	})
end

return ServerList
