--!strict
-- Текст лобби: Builder Sans кита, обводка по желанию (поверх 3D — всегда), выравнивание, авто-ширина.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Tokens = require(script.Parent.Parent.Parent.kit.Tokens)
local e = React.createElement

local Txt = {}

export type Props = {
	text: any,
	size: number,
	font: Font?,
	color: any?,
	stroke: number?, -- толщина обводки #14161C (nil — без)
	strokeColor: Color3?,
	align: Enum.TextXAlignment?,
	yAlign: Enum.TextYAlignment?,
	box: UDim2?, -- nil — авто по ширине, высота = size + 4
	position: UDim2?,
	anchor: Vector2?,
	order: number?,
	z: number?,
	transparency: any?,
	truncate: boolean?,
}

function Txt.T(p: Props)
	return e("TextLabel", {
		Size = p.box or UDim2.fromOffset(0, p.size + 4),
		AutomaticSize = if p.box then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		Position = p.position,
		AnchorPoint = p.anchor,
		BackgroundTransparency = 1,
		FontFace = p.font or Tokens.Font.ExtraBold,
		Text = p.text,
		TextSize = p.size,
		TextColor3 = p.color or Tokens.C.white,
		TextTransparency = p.transparency or 0,
		TextXAlignment = p.align or Enum.TextXAlignment.Center,
		TextYAlignment = p.yAlign or Enum.TextYAlignment.Center,
		TextTruncate = if p.truncate then Enum.TextTruncate.AtEnd else nil,
		LayoutOrder = p.order,
		ZIndex = p.z,
	}, {
		S = if p.stroke
			then e("UIStroke", { Color = p.strokeColor or Tokens.C.outline, Thickness = p.stroke, LineJoinMode = Enum.LineJoinMode.Round })
			else nil,
	})
end

-- Серверное время для таймеров. perf_ui_v1 24.11: раньше setState 4 раза в секунду перерисовывал ВСЁ дерево окна
-- (LobbyRoot → Cases/Shop/Pass: ~1 с работы React на секунду). Теперь состояние меняется только на границе шага
-- (по умолчанию 1 с): все таймеры показывают целые секунды, текст тот же. step = 0,5 — для «точек» поиска Ranked.
function Txt.useNow(step: number?): number
	local q = step or 1
	if RunService:IsStudio() and workspace:GetAttribute("BA_PerfLegacy") == true then
		q = 0.25 -- Studio-замер «до/после»: как раньше, 4 раза в секунду
	end
	local now, setNow = React.useState(workspace:GetServerTimeNow())
	React.useEffect(function()
		local last = math.floor(workspace:GetServerTimeNow() / q)
		local conn = RunService.Heartbeat:Connect(function()
			local t = workspace:GetServerTimeNow()
			local k = math.floor(t / q)
			if k ~= last then
				last = k
				setNow(t)
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, { q })
	return now
end

function Txt.mmss(sec: number): string
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

function Txt.hhmmss(sec: number): string
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", sec // 3600, (sec // 60) % 60, sec % 60)
end

return Txt
