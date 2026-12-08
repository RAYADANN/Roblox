--!strict
-- D. Открытие окна/панели: fade + scale 0,96→1 (от центра) + сдвиг Motion.Px.pageIn снизу, Quint Out за Motion.D.pageIn,
-- панели лесенкой (Motion.D.stagger). Закрытие: fade + scale →0,97 + уход вниз, Quint In за Motion.D.pageOut.
-- Тайминги — только из Motion (ui-polish 22.11).
-- CanvasGroup обрезает всё за своими границами, поэтому группа шире заданного size на pad со всех сторон
-- (по умолчанию 32): hover-увеличение кнопок, выступающие 3D-иконки и подъём карточек не обрезаются.
-- Дети лежат во внутреннем фрейме ровно size — их раскладка не меняется.
-- bugfix_v1 24.11 (Daniil: «весь UI размытый с самого входа»): CanvasGroup рисует содержимое в текстуру, и при
-- UIScale холста < 1 / автокачестве графики текстура мягкая — тексты и иконки мылятся. Поэтому CanvasGroup нужна
-- только на время анимации: когда окно встало (a = 1), Inner переезжает в обычный Frame Static (чёткий рендер),
-- перед закрытием — обратно в группу (fade). React про переезд не знает: Inner — его же инстанс, дети ставятся в него.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Motion = require(script.Parent.Motion)
local e = React.createElement

export type Props = {
	visible: boolean,
	index: number?,
	size: UDim2,
	position: UDim2?,
	anchorPoint: Vector2?,
	zIndex: number?,
	pad: number?,
	children: any?,
}

local function Appear(props: Props)
	local a, aM = Motion.useMotor(0)
	local fadeRef = React.useRef(nil :: CanvasGroup?)
	local staticRef = React.useRef(nil :: Frame?)
	local innerRef = React.useRef(nil :: Frame?)
	React.useEffect(function()
		local thread: thread? = nil
		local settle: thread? = nil
		local function moveTo(holder: Instance?)
			local inner = innerRef.current
			local fade = fadeRef.current
			if inner and holder and inner.Parent ~= holder and holder.Parent ~= nil then
				pcall(function()
					if fade and holder == fade then
						fade.Visible = true
					end
					inner.Parent = holder
					if fade and holder ~= fade then
						fade.Visible = false -- пустая группа не держит текстуру
					end
				end)
			end
		end
		if props.visible then
			moveTo(fadeRef.current)
			Motion.set(aM, 0)
			thread = task.delay((props.index or 0) * Motion.D.stagger, function()
				Motion.to(aM, 1, Motion.D.pageIn, Motion.Curve.out[1], Motion.Curve.out[2])
			end)
			-- окно встало — чёткий рендер без CanvasGroup
			settle = task.spawn(function()
				local t0 = os.clock()
				while a:getValue() < 0.999 and os.clock() - t0 < 5 do
					task.wait()
				end
				moveTo(staticRef.current)
			end)
		else
			moveTo(fadeRef.current)
			Motion.to(aM, 0, Motion.D.pageOut, Motion.Curve.exit[1], Motion.Curve.exit[2])
		end
		return function()
			if thread then
				pcall(task.cancel, thread)
			end
			if settle then
				pcall(task.cancel, settle)
			end
		end
	end, { props.visible })
	local pad = props.pad or 32
	local ap = props.anchorPoint or Vector2.zero
	-- сдвиг, чтобы исходный прямоугольник остался на месте при увеличенной группе
	local base = (props.position or UDim2.new()) + UDim2.fromOffset(pad * (2 * ap.X - 1), pad * (2 * ap.Y - 1))
	-- UIScale масштабирует от AnchorPoint — сдвигаем так, чтобы центр группы стоял на месте (scale «от центра»)
	local fullW = props.size.X.Offset + 2 * pad
	local fullH = props.size.Y.Offset + 2 * pad
	local function k(v: number): number
		return 0.96 + 0.04 * v
	end
	return e("Frame", {
		Size = props.size + UDim2.fromOffset(2 * pad, 2 * pad),
		AnchorPoint = props.anchorPoint,
		Position = a:map(function(v: number)
			local d = 1 - k(v)
			return base
				+ UDim2.fromOffset(fullW * d * (0.5 - ap.X), fullH * d * (0.5 - ap.Y) + Motion.Px.pageIn * (1 - v))
		end),
		Visible = a:map(function(v: number)
			return v > 0.001 or props.visible
		end),
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
	}, {
		Scale = e("UIScale", { Scale = a:map(k) }),
		-- на время анимации: fade всей панели (и обрезка по границам группы, как раньше)
		Fade = e("CanvasGroup", {
			ref = fadeRef,
			Size = UDim2.fromScale(1, 1),
			GroupTransparency = a:map(function(v: number)
				return 1 - v
			end),
			BackgroundTransparency = 1,
		}, {
			Inner = e("Frame", {
				ref = innerRef,
				Position = UDim2.fromOffset(pad, pad),
				Size = UDim2.new(1, -2 * pad, 1, -2 * pad),
				BackgroundTransparency = 1,
			}, props.children),
		}),
		-- в покое: Inner живёт здесь (обычный Frame с обрезкой как у группы)
		Static = e("Frame", {
			ref = staticRef,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
		}),
	})
end

return Appear
