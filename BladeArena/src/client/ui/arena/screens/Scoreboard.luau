--!strict
-- Таблица счёта (Tab на ПК — пока зажат; кнопка на телефоне). В видео RA не показана — сделана в языке RA:
-- тёмная плашка, режим и таймер в шапке, строки по месту, своя строка золотая.
-- Окно — design space + один UIScale (UI_ADAPTIVITY «Модалки»). На телефоне — CLOSE и EDIT CONTROLS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaButton = require(script.Parent.Parent.components.ArenaButton)
local ArenaTypes = require(script.Parent.Parent.ArenaTypes)
local Atoms = require(script.Parent.Parent.components.Atoms)
local Motion = require(script.Parent.Parent.Motion)
local Strings = require(script.Parent.Parent.Strings)
local tokens = require(script.Parent.Parent.tokens)
local useLayout = require(script.Parent.Parent.Parent.hooks.useLayout)

local e = React.createElement

local W = 640
local ROW_H = 40
local HEADER_H = 56
local COLS = { place = 48, kills = 128, deaths = 96, streak = 96 }

-- Внутри окна сырые design px (масштаб даёт UIScale окна), поэтому тексты — без layout.
local function cell(text: string, width: number, x: number, color: Color3?, size: number?, align: Enum.TextXAlignment?): React.Node
	return e("TextLabel", {
		Text = text,
		TextSize = size or tokens.Text.body,
		Font = tokens.Font.display,
		TextColor3 = color or tokens.Colors.white,
		TextXAlignment = align or Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, width, 1, 0),
		Position = UDim2.fromOffset(x, 0),
	})
end

local function Row(props: { row: ArenaTypes.ScoreRow, index: number }): React.Node
	local r = props.row
	local ink = if r.isYou then tokens.Colors.ink else tokens.Colors.white
	local nameW = W - 32 - COLS.place - COLS.kills - COLS.deaths - COLS.streak
	local x = 0
	local children: { [string]: any } = {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
	}
	children.Place = cell(`#{r.place}`, COLS.place, x, if r.isYou then ink elseif r.place == 1 then tokens.Colors.goldHi else tokens.Colors.textDim)
	x += COLS.place
	children.Avatar = e("ImageLabel", {
		Image = Atoms.avatarImage(r.userId),
		BackgroundColor3 = tokens.Colors.plateDeep,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(0, x, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
	})
	children.Name = cell(r.name, nameW - 36, x + 36, ink, nil, Enum.TextXAlignment.Left)
	x += nameW
	children.Kills = cell(tostring(r.kills), COLS.kills, x, ink)
	x += COLS.kills
	children.Deaths = cell(tostring(r.deaths), COLS.deaths, x, ink)
	x += COLS.deaths
	children.Streak = cell(tostring(r.streak), COLS.streak, x, ink)

	return e("Frame", {
		BackgroundColor3 = if r.isYou then tokens.Colors.gold else tokens.Colors.plateDeep,
		BackgroundTransparency = if r.isYou then 0.05 else (if props.index % 2 == 0 then 0.6 else 0.35),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, ROW_H),
		LayoutOrder = props.index,
	}, children)
end

export type Props = {
	rows: { ArenaTypes.ScoreRow },
	mode: string,
	endsAt: number,
	clock: any,
	isTouch: boolean,
	onClose: () -> (),
	onEditControls: () -> (),
	onLoadout: (() -> ())?, -- телефон: кнопка LOADOUT под таблицей (на ПК — клавиша B)
}

local function Scoreboard(props: Props): React.Node
	local layout = useLayout()
	local rows = props.rows
	local h = HEADER_H + 28 + #rows * (ROW_H + 4) + 24 + (if props.isTouch then 0 else 28)
	local fit = layout.modalFitScale(W, h + (if props.isTouch then 110 else 0)) -- место под кнопки телефона
	local lift = if props.isTouch then layout.px(36) else 0
	local offset = Motion.serverNow() - os.clock()
	local timer = props.clock:map(function(t: number)
		return Strings.clock(props.endsAt - (t + offset))
	end)

	local list: { [string]: any } = {
		List = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		}),
	}
	for i, row in rows do
		list["r" .. row.key] = e(Row, { row = row, index = i })
	end

	local nameW = W - 32 - COLS.place - COLS.kills - COLS.deaths - COLS.streak
	local x0 = COLS.place
	local headerCells = {
		Player = cell(Strings.t("arena.player"), nameW, x0 + 36, tokens.Colors.textDim, tokens.Text.small, Enum.TextXAlignment.Left),
		Kills = cell(Strings.t("arena.eliminations"), COLS.kills, x0 + nameW, tokens.Colors.textDim, tokens.Text.small),
		Deaths = cell(Strings.t("arena.deaths"), COLS.deaths, x0 + nameW + COLS.kills, tokens.Colors.textDim, tokens.Text.small),
		Streak = cell(Strings.t("arena.streak"), COLS.streak, x0 + nameW + COLS.kills + COLS.deaths, tokens.Colors.textDim, tokens.Text.small),
	}

	return e("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 25,
	}, {
		Window = e("Frame", {
			BackgroundColor3 = tokens.Colors.plate,
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(W, h),
			Position = UDim2.new(0.5, 0, 0.5, -lift),
			AnchorPoint = Vector2.new(0.5, 0.5),
		}, {
			Scale = e("UIScale", { Scale = fit }),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
			Pad = e("UIPadding", {
				PaddingLeft = UDim.new(0, 16),
				PaddingRight = UDim.new(0, 16),
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 16),
			}),
			Header = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, HEADER_H),
			}, {
				Mode = e("TextLabel", {
					Text = props.mode,
					TextSize = tokens.Text.h2,
					Font = tokens.Font.display,
					TextColor3 = tokens.Colors.white,
					TextXAlignment = Enum.TextXAlignment.Left,
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(0.6, 1),
				}),
				Timer = e("TextLabel", {
					Text = timer,
					TextSize = tokens.Text.h2,
					Font = tokens.Font.display,
					TextColor3 = tokens.Colors.white,
					TextXAlignment = Enum.TextXAlignment.Right,
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(0.4, 1),
					Position = UDim2.fromScale(0.6, 0),
				}),
			}),
			Columns = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 24),
				Position = UDim2.fromOffset(0, HEADER_H),
			}, headerCells),
			Rows = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, #rows * (ROW_H + 4)),
				Position = UDim2.fromOffset(0, HEADER_H + 28),
			}, list),
			Footer = if props.isTouch
				then nil
				else e("TextLabel", {
					Text = Strings.t("arena.holdTab"),
					TextSize = tokens.Text.small,
					Font = tokens.Font.body,
					TextColor3 = tokens.Colors.textDim,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 20),
					Position = UDim2.new(0, 0, 1, 0),
					AnchorPoint = Vector2.new(0, 1),
				}),
		}),
		-- Кнопки телефона — под окном, в экранных px (вне UIScale окна)
		Touch = if props.isTouch
			then e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				Position = UDim2.new(0.5, 0, 0.5, math.floor(h * fit / 2) - lift + layout.px(12)),
				AnchorPoint = Vector2.new(0.5, 0),
			}, {
				List = Atoms.row(layout, 16),
				Edit = e(ArenaButton, {
					label = Strings.t("arena.editControls"),
					variant = "grey",
					order = 1,
					onPress = props.onEditControls,
				}),
				Loadout = if props.onLoadout
					then e(ArenaButton, {
						label = Strings.t("arena.loadout"),
						variant = "grey",
						order = 2,
						onPress = props.onLoadout,
					})
					else nil,
				Close = e(ArenaButton, {
					label = Strings.t("arena.close"),
					variant = "green",
					order = 3,
					onPress = props.onClose,
				}),
			})
			else nil,
	})
end

return Scoreboard
