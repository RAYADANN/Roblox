--!strict
-- Вкладки-списки Settings (General / HUD / Sound / Graphics / Effects и две строки Friends): строки кита SettingRow
-- (иконка 56 в тёмном квадрате, заголовок 20, описание 13, контрол справа: OFF/ON, сегменты до 3, слайдер-деления).
-- Строки появляются лесенкой (Appear, шаг 0,04 с). Ещё не сделанное в игре — серый чип SOON (значение сохраняется).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local Cfg = require(script.Parent.SettingsConfig)
local e = React.createElement

export type Props = {
	rows: { Cfg.Row },
	settings: any,
	actions: any, -- { set(section, key, value) }
	width: number,
	position: UDim2,
	visible: boolean,
	startIndex: number?,
}

local ROW_H, GAP = 91, 12 -- RA: строка 91, шаг 103 (кадр 1009)

local function control(r: Cfg.Row, settings: any, actions: any): any
	local v = settings[r.section][r.key]
	if r.kind == "onoff" then
		return e(Kit.OnOff, {
			on = v == true,
			onChange = function(on: boolean)
				actions.set(r.section, r.key, on)
			end,
		})
	elseif r.kind == "seg" then
		local opts = r.options or {}
		return e(Kit.Segmented, {
			options = r.labels or opts,
			selected = table.find(opts, v) or 1,
			onChange = function(i: number)
				actions.set(r.section, r.key, opts[i])
			end,
		})
	end
	return e(Kit.SegmentSlider, {
		steps = r.steps or 20,
		value = v,
		format = r.format,
		onChange = function(n: number)
			actions.set(r.section, r.key, n)
		end,
	})
end

local function Soon()
	return e("TextLabel", {
		Name = "Soon",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(56, 22),
		BackgroundColor3 = Color3.fromHex("#3A3D46"),
		BorderSizePixel = 0,
		FontFace = Kit.Tokens.Font.ExtraBold,
		Text = "SOON",
		TextSize = 13,
		TextColor3 = Kit.Tokens.C.textSecondary,
	}, { C = e("UICorner", { CornerRadius = UDim.new(0, 5) }) })
end

local function RowsTab(props: Props)
	local kids: { [string]: any } = {}
	local base = props.startIndex or 1
	for i, r in props.rows do
		kids["R" .. i] = e(Kit.Appear, {
			visible = props.visible,
			index = base + i,
			size = UDim2.fromOffset(props.width, ROW_H),
			position = UDim2.fromOffset(0, (i - 1) * (ROW_H + GAP)),
		}, {
			Row = e(Kit.SettingRow, {
				icon = r.icon,
				title = r.title,
				desc = r.desc,
				width = props.width,
				control = control(r, props.settings, props.actions),
			}),
			Soon = if r.future
				then e("Frame", {
					Position = UDim2.fromOffset(
						93 + 10 + math.ceil(TextService:GetTextSize(r.title, 25, Enum.Font.BuilderSansExtraBold, Vector2.new(600, 40)).X),
						20
					),
					Size = UDim2.fromOffset(52, 20),
					BackgroundTransparency = 1,
					ZIndex = 3,
				}, { S = e(Soon) })
				else nil,
		})
	end
	return e("Frame", {
		Name = "Rows",
		Position = props.position,
		Size = UDim2.fromOffset(props.width, #props.rows * (ROW_H + GAP)),
		BackgroundTransparency = 1,
	}, kids)
end

return { Component = RowsTab, ROW_H = ROW_H, GAP = GAP }
