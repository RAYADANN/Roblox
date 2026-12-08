--!strict
-- A2/D. Размытие фона страниц меню: BlurEffect 0 → 20 (0,25 Quad Out), ColorCorrection −0,1;
-- закрытие — 0,15 Quad In. Эффекты живут в Lighting только пока компонент смонтирован и active.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Motion = require(script.Parent.Motion)

export type Props = { active: boolean, size: number? }

local function Backdrop(props: Props)
	local refs = React.useRef(nil :: { blur: BlurEffect, cc: ColorCorrectionEffect }?)
	React.useEffect(function()
		local blur = Instance.new("BlurEffect")
		blur.Name = "RAKit_Blur"
		blur.Size = 0
		blur.Parent = Lighting
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "RAKit_Dim"
		cc.Brightness = 0
		cc.Parent = Lighting
		refs.current = { blur = blur, cc = cc }
		return function()
			blur:Destroy()
			cc:Destroy()
			refs.current = nil
		end
	end, {})
	React.useEffect(function()
		local r = refs.current
		if not r then
			return
		end
		-- blur нарастает чуть дольше, чем появляется окно (мягкий «уход» мира на задний план)
		local inInfo = TweenInfo.new(Motion.D.pageIn * 1.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local outInfo = TweenInfo.new(Motion.D.pageOut, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		local info = if props.active then inInfo else outInfo
		TweenService:Create(r.blur, info, { Size = if props.active then (props.size or 20) else 0 }):Play()
		TweenService:Create(r.cc, info, { Brightness = if props.active then -0.1 else 0 }):Play()
	end, { props.active })
	return nil
end

return Backdrop
