--!strict
-- Settings → Keybinds (RA 22): две колонки — MOVEMENT + INTERFACE | COMBAT; строка: название слева, справа 2 клавиши
-- (пустая — серая «–»). Клик по клавише → жёлтая «...» → следующая нажатая клавиша/кнопка мыши становится привязкой;
-- Backspace (или Esc) — отмена. Одна клавиша — одно действие (из других снимается). Внизу RESET ALL + подсказка.
-- Пока идёт выбор, Keybinds.setCapturing(true): игра и вкладки Q/E на ввод не реагируют.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local Cfg = require(script.Parent.SettingsConfig)
local Bridge = require(script.Parent.Bridge)
local SettingsSchema = require(ReplicatedStorage.shared.settings.SettingsSchema)
local e = React.createElement
local Tokens = Kit.Tokens

export type Props = {
	settings: any,
	actions: any,
	width: number,
	position: UDim2,
	visible: boolean,
	onCapture: (on: boolean) -> (),
}

type Capture = { action: string, slot: number }

local ROW_H, ROW_GAP = 64, 12
local PANEL_H = 800

local function label(name: string): string
	local kb = Bridge.keybinds()
	return if kb then kb.label(name) else name
end

local function KeyButton(p: { text: string?, capturing: boolean, onClick: () -> (), order: number })
	local text = if p.capturing then Cfg.Text.pressKey else (p.text or "–")
	local w = math.max(84, #text * 11 + 34)
	return e(Kit.Button, {
		variant = if p.capturing then "yellow" elseif p.text then "white" else "grey",
		size = Vector2.new(w, 48),
		text = text,
		textSize = 16,
		layoutOrder = p.order,
		onClick = p.onClick,
	})
end

local function BindRow(p: { action: string, keys: { string }, capture: Capture?, width: number, y: number, onPick: (slot: number) -> () })
	local keys = p.keys
	local slots: { { slot: number, key: string? } } = if #keys >= 2
		then { { slot = 1, key = keys[1] }, { slot = 2, key = keys[2] } }
		elseif #keys == 1 then { { slot = 2, key = nil }, { slot = 1, key = keys[1] } }
		else { { slot = 2, key = nil }, { slot = 1, key = nil } }
	local btns: { [string]: any } = {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	for i, s in slots do
		local cap = p.capture ~= nil and p.capture.action == p.action and p.capture.slot == s.slot
		btns["K" .. i] = e(KeyButton, {
			text = if s.key then label(s.key) else nil,
			capturing = cap,
			order = i,
			onClick = function()
				p.onPick(s.slot)
			end,
		})
	end
	return e(Kit.Row, {
		size = UDim2.fromOffset(p.width, ROW_H),
		position = UDim2.fromOffset(0, p.y),
		selected = p.capture ~= nil and p.capture.action == p.action,
	}, {
		T = e("TextLabel", {
			Position = UDim2.fromOffset(20, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
			BackgroundTransparency = 1,
			FontFace = Tokens.Font.ExtraBold,
			Text = SettingsSchema.BindLabels[p.action] or p.action,
			TextSize = 21, -- RA: прописная 12 px → 21 (ui-polish)
			TextColor3 = Tokens.C.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Keys = e("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, -2),
			Size = UDim2.fromOffset(300, 52),
			BackgroundTransparency = 1,
		}, btns),
	})
end

local function header(text: string, y: number)
	return e("TextLabel", {
		Position = UDim2.fromOffset(4, y),
		Size = UDim2.fromOffset(300, 20),
		BackgroundTransparency = 1,
		FontFace = Tokens.Font.ExtraBold,
		Text = Tokens.spaced(text),
		TextSize = 14, -- RA: 8 px → 14
		TextColor3 = Tokens.C.textCaps,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

local function KeybindsTab(props: Props)
	local capture, setCapture = React.useState(nil :: Capture?)
	local latest = React.useRef(props)
	latest.current = props

	-- выбор клавиши: следующий ввод (после короткой паузы — чтобы клик по кнопке сам не стал привязкой)
	React.useEffect(function()
		local kb = Bridge.keybinds()
		if not capture then
			if kb then
				kb.setCapturing(false)
			end
			latest.current.onCapture(false)
			return nil
		end
		if kb then
			kb.setCapturing(true)
		end
		latest.current.onCapture(true)
		local armedAt = os.clock() + 0.12
		local conn = UserInputService.InputBegan:Connect(function(input)
			if os.clock() < armedAt then
				return
			end
			if input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Escape then
				setCapture(nil)
				return
			end
			local name = if kb then kb.inputName(input) else nil
			if name and SettingsSchema.isBindableKey(name) then
				latest.current.actions.setBind(capture.action, capture.slot, name)
				setCapture(nil)
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, { capture })
	React.useEffect(function()
		return function()
			local kb = Bridge.keybinds()
			if kb then
				kb.setCapturing(false)
			end
		end
	end, {})
	React.useEffect(function()
		if not props.visible then
			setCapture(nil)
		end
	end, { props.visible })

	local inner = props.width - 36
	local colW = math.floor((inner - 30) / 2)
	local binds = props.settings.binds
	local kids: { [string]: any } = {}
	local function column(x: number, groups: { { title: string, actions: { string } } })
		local y = 0
		local col: { [string]: any } = {}
		for gi, g in groups do
			col["H" .. gi] = header(g.title, y)
			y += 30
			for _, a in g.actions do
				col["R" .. a] = e(BindRow, {
					action = a,
					keys = binds[a] or {},
					capture = capture,
					width = colW,
					y = y,
					onPick = function(slot: number)
						setCapture({ action = a, slot = slot })
					end,
				})
				y += ROW_H + ROW_GAP
			end
			y += 22
		end
		return e("Frame", { Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(colW, y), BackgroundTransparency = 1 }, col)
	end
	local O = SettingsSchema.BindOrder
	kids.Left = column(0, { { title = Cfg.Text.movement, actions = O.movement }, { title = Cfg.Text.interface, actions = O.interface } })
	kids.Right = column(colW + 30, { { title = Cfg.Text.combat, actions = O.combat } })
	kids.Reset = e(Kit.Button, {
		variant = "grey",
		size = Vector2.new(230, 60),
		text = Cfg.Text.resetAll,
		textSize = 21,
		anchorPoint = Vector2.new(0, 1),
		position = UDim2.new(0, 0, 1, -6),
		onClick = function()
			setCapture(nil)
			props.actions.reset("binds")
		end,
	})
	kids.Hint = e("TextLabel", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 252, 1, -16),
		Size = UDim2.new(1, -260, 0, 40),
		BackgroundTransparency = 1,
		FontFace = Tokens.Font.Bold,
		Text = Cfg.Text.bindHint,
		TextSize = 16, -- RA: 8–9 px → 16
		TextColor3 = Tokens.C.textSecondary,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	return e(Kit.Appear, {
		visible = props.visible,
		index = 1,
		size = UDim2.fromOffset(props.width, PANEL_H),
		position = props.position,
	}, {
		P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), padding = 28 }, kids),
	})
end

return { Component = KeybindsTab, HEIGHT = PANEL_H }
