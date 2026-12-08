--!strict
-- RA C11: таблица счёта (Tab, держать; на телефоне — кнопка), без блюра. Шапка: белый чип «FREE FOR ALL»
-- со стрелкой-носом справа + тёмная коробка таймера. Колонки DEATHS · STREAK · ELIMS (капс 11, серые).
-- Строки h46, шаг 8, #1A1D26 (0,15), UICorner 6: место (1 золото, 3 бронза), аватар 36, имя 16, DEATHS, STREAK,
-- ELIMS — белая плашка 86×46 с выемкой-шевроном слева (у лидера золотая); своя строка — золотая рамка 2.
-- Открытие: шапка fade 0,05; строки лесенкой сверху вниз шаг 0,025, fade 0,1 + выезд слева 10 px (итого ≈0,22).
-- Закрытие: вся панель гаснет за 0,08 с (Quad In). На телефоне снизу — EDIT CONTROLS и LOADOUT.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Motion = require(script.Parent.Parent.Parent.arena.Motion)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

-- ui-sizes 27.11: крупнее (читаемо на телефоне: тач ×1,4 → текст 28–30 px ≈ 14–15 pt), высота ужимается под экран
local W = 1000
local ROW_H, ROW_GAP = 54, 6
local ELIMS_W = 104
local COL_D, COL_S = -190, -84 -- центры колонок DEATHS / STREAK от правого края строки (без ELIMS)
local HEAD_H, COLS_H = 54, 30
local LIST_Y = HEAD_H + 8 + COLS_H + 4

local function fmt(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local function Row(props: { row: ArenaTypes.ScoreRow, index: number, vis: any })
	local r = props.row
	local placeColor = if r.place == 1 then C.gold elseif r.place == 3 then C.bronze else Color3.fromHex("#9AA0AA")
	local leader = r.place == 1 and r.kills > 0
	local vis = props.vis
	local rowColor = Color3.fromHex("#1A1D26")
	return e("Frame", {
		Name = "Row" .. props.index,
		Position = vis:map(function(v: number)
			return UDim2.fromOffset(-10 * (1 - v), (props.index - 1) * (ROW_H + ROW_GAP))
		end),
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundTransparency = 1,
	}, {
		Body = e("Frame", {
			Size = UDim2.new(1, -ELIMS_W - 4, 1, 0),
			BackgroundColor3 = rowColor,
			BackgroundTransparency = vis:map(function(v: number)
				return HudKit.tr(0.15, v)
			end),
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
			You = if r.isYou
				then e("UIStroke", {
					Color = C.gold,
					Thickness = 2,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Transparency = vis:map(function(v: number)
						return 1 - v
					end),
				})
				else nil,
			Place = e(HudKit.Text, {
				text = tostring(r.place),
				size = 30,
				font = Tokens.Font.Heavy,
				color = placeColor,
				vis = vis,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.new(0, 30, 0.5, 0),
			}),
			Av = e("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 56, 0.5, 0),
				Size = UDim2.fromOffset(46, 46),
				BackgroundColor3 = Color3.fromHex("#2A2D38"),
				BackgroundTransparency = vis:map(function(v: number)
					return 1 - v
				end),
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
				A = e(HudKit.Avatar, { userId = r.userId, name = r.name, size = 46, vis = vis, botKey = r.key }),
			}),
			Name = e(HudKit.Text, {
				text = r.name,
				size = 30,
				vis = vis,
				anchor = Vector2.new(0, 0.5),
				position = UDim2.new(0, 116, 0.5, 0),
			}),
			Deaths = e(HudKit.Text, {
				text = tostring(r.deaths),
				size = 30,
				font = Tokens.Font.Bold,
				color = Tokens.C.textSecondary,
				vis = vis,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.new(1, COL_D, 0.5, 0),
			}),
			Streak = e(HudKit.Text, {
				text = tostring(r.streak),
				size = 30,
				font = Tokens.Font.Bold,
				color = Tokens.C.textSecondary,
				vis = vis,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.new(1, COL_S, 0.5, 0),
			}),
		}),
		Elims = e("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(ELIMS_W, ROW_H),
			BackgroundColor3 = if leader then C.goldFrame else Color3.fromHex("#F2F3F6"),
			BackgroundTransparency = vis:map(function(v: number)
				return 1 - v
			end),
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
			-- шеврон-нос слева (RA: плашка ELIMS «<»)
			Nose = e("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 3, 0.5, 0),
				Size = UDim2.fromOffset(36, 36),
				Rotation = 45,
				BackgroundColor3 = if leader then C.goldFrame else Color3.fromHex("#F2F3F6"),
				BackgroundTransparency = vis:map(function(v: number)
					return 1 - v
				end),
				BorderSizePixel = 0,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0, 4) }) }),
			N = e(HudKit.Text, {
				text = tostring(r.kills),
				size = 36,
				font = Tokens.Font.Heavy,
				color = Tokens.C.textDark,
				vis = vis,
				anchor = Vector2.new(0.5, 0.5),
				position = UDim2.new(0.5, 0, 0.5, 0),
				z = 2,
			}),
		}),
	})
end

export type Props = {
	rows: { ArenaTypes.ScoreRow },
	mode: string,
	endsAt: number,
	clock: any,
	closingAt: number?,
	touch: boolean,
	onEditControls: (() -> ())?,
	onLoadout: (() -> ())?,
	onClose: (() -> ())?,
	y: number,
	canvasH: number?, -- высота холста: таблица ужимается/поднимается, чтобы влезть (телефон)
}

local function Scoreboard(props: Props)
	local openRef = React.useRef(os.clock())
	local openAt = openRef.current
	local closingAt = props.closingAt
	local function outMul(now: number): number
		if not closingAt then
			return 1
		end
		return 1 - HudKit.ease((now - closingAt) / 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	local headVis = props.clock:map(function(now: number)
		return HudKit.ease((now - openAt) / 0.05) * outMul(now)
	end)
	local rows: { [string]: any } = {}
	for i, r in props.rows do
		local t0 = 0.03 + (i - 1) * 0.025
		rows[r.key] = e(Row, {
			row = r,
			index = i,
			vis = props.clock:map(function(now: number)
				return HudKit.seg(now - openAt, t0, 0.1) * outMul(now)
			end),
		})
	end
	local n = #props.rows
	local listH = n * (ROW_H + ROW_GAP)
	local totalH = LIST_Y + 6 + listH + (if props.touch then 80 else 0)
	local y, fit = props.y, 1
	local ch = props.canvasH
	if ch then
		-- не вылезать за низ: сначала поднять (не выше 24 px), затем ужать
		y = math.max(24, math.min(y, ch - 16 - totalH))
		fit = math.min(1, (ch - 16 - y) / totalH)
	end

	return e("Frame", {
		Name = "Scoreboard",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.fromOffset(W, totalH),
		BackgroundTransparency = 1,
	}, {
		Fit = if fit < 1 then e("UIScale", { Scale = fit }) else nil,
		Mode = e("Frame", {
			Size = UDim2.fromOffset(0, HEAD_H),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Color3.fromHex("#F2F3F6"),
			BackgroundTransparency = headVis:map(function(v: number)
				return 1 - v
			end),
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 14) }),
			T = e(HudKit.Text, {
				text = string.upper(props.mode),
				size = 30,
				color = Color3.fromHex("#1A2340"),
				vis = headVis,
				box = UDim2.new(0, 0, 1, 0),
				z = 2,
			}),
			Nose = e("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(38, 38),
				Rotation = 45,
				BackgroundColor3 = Color3.fromHex("#F2F3F6"),
				BackgroundTransparency = headVis:map(function(v: number)
					return 1 - v
				end),
				BorderSizePixel = 0,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0, 4) }) }),
		}),
		Time = e("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(120, HEAD_H),
			BackgroundColor3 = Color3.fromHex("#14161C"),
			BackgroundTransparency = headVis:map(function(v: number)
				return HudKit.tr(0.1, v)
			end),
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			T = e(HudKit.Text, {
				text = props.clock:map(function()
					return fmt(props.endsAt - Motion.serverNow())
				end),
				size = 30,
				vis = headVis,
				box = UDim2.fromScale(1, 1),
			}),
		}),
		Cols = e("Frame", {
			Position = UDim2.fromOffset(0, HEAD_H + 8),
			Size = UDim2.new(1, 0, 0, COLS_H),
			BackgroundTransparency = 1,
		}, {
			D = e(HudKit.Text, { text = "DEATHS", size = 22, color = Tokens.C.textCaps, vis = headVis, anchor = Vector2.new(0.5, 0.5), position = UDim2.new(1, COL_D - ELIMS_W - 4, 0.5, 0) }),
			S = e(HudKit.Text, { text = "STREAK", size = 22, color = Tokens.C.textCaps, vis = headVis, anchor = Vector2.new(0.5, 0.5), position = UDim2.new(1, COL_S - ELIMS_W - 4, 0.5, 0) }),
			E = e(HudKit.Text, { text = "ELIMS", size = 22, color = Tokens.C.textCaps, vis = headVis, anchor = Vector2.new(0.5, 0.5), position = UDim2.new(1, -ELIMS_W / 2 + 6, 0.5, 0) }),
		}),
		List = e("Frame", {
			Position = UDim2.fromOffset(0, LIST_Y),
			Size = UDim2.new(1, 0, 0, listH),
			BackgroundTransparency = 1,
		}, rows),
		Touch = if props.touch
			then e("Frame", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.fromOffset(W, 64),
				BackgroundTransparency = 1,
			}, {
				L = e("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 16),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				Edit = if props.onEditControls
					then e(Kit.Button, { variant = "grey", size = Vector2.new(280, 64), text = "EDIT CONTROLS", textSize = 26, onClick = props.onEditControls, layoutOrder = 1 })
					else nil,
				Loadout = if props.onLoadout
					then e(Kit.Button, { variant = "blue", size = Vector2.new(240, 64), text = "LOADOUT", textSize = 26, onClick = props.onLoadout, layoutOrder = 2 })
					else nil,
				Close = if props.onClose
					then e(Kit.Button, { variant = "red", size = Vector2.new(170, 64), text = "CLOSE", textSize = 26, onClick = props.onClose, layoutOrder = 3 })
					else nil,
			})
			else nil,
	})
end

return Scoreboard
