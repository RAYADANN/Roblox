--!strict
-- Тосты сверху по центру стопкой (как «Purchase Complete» у RIVALS): цветная плашка,
-- белый текст с обводкой, выезд pop. Хранилище и таймер — в хуке useToasts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local theme = require(script.Parent.Parent.theme)
local Ui = require(script.Parent.Ui)
local usePop = require(script.Parent.usePop)

local e = React.createElement

export type Toast = { id: number, text: string, kind: "ok" | "error" | "info" }

local KIND_COLOR = {
	ok = "green",
	error = "red",
	info = "grey",
}

local function ToastRow(p: { toast: Toast, order: number }): React.Node
	local pop = usePop(p.toast.id, 0.6)
	local style = theme.Button[KIND_COLOR[p.toast.kind]]
	return e("Frame", {
		BackgroundColor3 = style.fill,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		LayoutOrder = p.order,
	}, {
		Pop = e("UIScale", { ref = pop }),
		Corner = Ui.corner(theme.Radius.btn),
		Sheen = Ui.sheen(0.2),
		Edge = Ui.stroke(style.dark, 3),
		Pad = Ui.pad(0, theme.Space.md),
		List = Ui.list("x", 0),
		T = Ui.text({ text = p.toast.text, size = theme.TextSize.body, stroke = theme.Stroke.text, autoX = true }),
	})
end

local function Toasts(p: { toasts: { Toast }, top: number? }): React.Node
	local kids: { [string]: React.Node } = {
		List = Ui.list("y", theme.Space.sm, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top),
	}
	for i, t in p.toasts do
		kids["T" .. t.id] = e(ToastRow, { toast = t, order = i })
	end
	return e("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, p.top or 120),
		Size = UDim2.fromOffset(600, 200),
		ZIndex = 80,
	}, kids)
end

local function useToasts(): ({ Toast }, (text: string, kind: ("ok" | "error" | "info")?) -> ())
	local list, setList = React.useState({} :: { Toast })
	local nextId = React.useRef(0)
	local push = React.useCallback(function(text: string, kind: ("ok" | "error" | "info")?)
		nextId.current += 1
		local id = nextId.current
		setList(function(old)
			local n = table.clone(old)
			table.insert(n, { id = id, text = text, kind = kind or "ok" })
			while #n > 4 do
				table.remove(n, 1)
			end
			return n
		end)
		task.delay(2.6, function()
			setList(function(old)
				local n = {}
				for _, t in old do
					if t.id ~= id then
						table.insert(n, t)
					end
				end
				return n
			end)
		end)
	end, {})
	return list, push
end

return {
	Component = Toasts,
	useToasts = useToasts,
}
