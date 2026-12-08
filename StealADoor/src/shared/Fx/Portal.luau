--!strict
-- Fx/Portal (vfx v1): вихрь портала на плоскости Portal двери (или любой Part). Локальный SurfaceGui на лицевой
-- грани: тёмная глубина цвета редкости → свечение → 5 колец, затягивающихся к центру (туннель) → 2 встречно
-- вращающихся блика → белое ядро. Плюс мотыльки света наружу (Loop.Portal) и PointLight на пол (как Hytale).
-- Handle: set(k 0..1, time) — раскрытие; Update(dt) крутит всё; Destroy().
local Lib = require(script.Parent:WaitForChild("Lib"))
local Templates = require(script.Parent:WaitForChild("Templates"))

local T = Templates.T
local Portal = {}

export type Handle = {
	part: BasePart,
	gui: SurfaceGui,
	scale: UIScale,
	bg: Frame,
	glow: ImageLabel,
	core: ImageLabel,
	rings: { ImageLabel },
	flares: { ImageLabel },
	light: PointLight?,
	loop: { Instance },
	color: Color3,
	k: number,
	from: number,
	to: number,
	t0: number,
	dur: number,
	spin: number,
	lightMax: number,
	on: boolean,
}

local RINGS = 5

local function img(parent: Instance, tex: string, z: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = tex
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.fromScale(0.5, 0.5)
	i.SizeConstraint = Enum.SizeConstraint.RelativeYY
	i.ZIndex = z
	i.Parent = parent
	return i
end

-- грань part, нормаль которой ближе всего к dir
local function faceToward(part: BasePart, dir: Vector3): Enum.NormalId
	local best, bestDot = Enum.NormalId.Front, -2
	for _, n in Enum.NormalId:GetEnumItems() do
		local w = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(n))
		local d = w:Dot(dir)
		if d > bestDot then
			best, bestDot = n, d
		end
	end
	return best
end

-- part — плоскость портала; forward — куда смотрит лицо (LookVector двери); center — Attachment центра (опц.)
function Portal.new(part: BasePart, forward: Vector3, color: Color3, center: Attachment?, tier: number?): Handle
	local tr = tier or 1
	local gui = Instance.new("SurfaceGui")
	gui.Name = "FxPortal"
	gui.Face = faceToward(part, forward)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.clamp(360 / math.max(part.Size.X, part.Size.Y, part.Size.Z), 8, 50)
	gui.LightInfluence = 0
	gui.Brightness = 2.2
	gui.ClipsDescendants = true
	gui.ResetOnSpawn = false
	gui.Adornee = part

	local bg = Instance.new("Frame")
	bg.Name = "Depth"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.72)
	bg.BackgroundTransparency = 1
	local grad = Instance.new("UIGradient") -- светлее к центру
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(Color3.new(0, 0, 0), 0.8)),
		ColorSequenceKeypoint.new(0.5, color:Lerp(Color3.new(0, 0, 0), 0.45)),
		ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0, 0, 0), 0.8)),
	})
	grad.Rotation = 90
	grad.Parent = bg
	bg.Parent = gui

	local holder = Instance.new("Frame")
	holder.Name = "Vortex"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.52)
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = holder

	local glow = img(holder, T.DOT, 2)
	glow.Size = UDim2.fromScale(1.25, 1.25)
	glow.ImageColor3 = color
	glow.ImageTransparency = 0.15

	local rings = {}
	for i = 1, RINGS do
		local r = img(holder, T.RING, 3)
		r.ImageColor3 = color
		table.insert(rings, r)
	end
	local flares = {}
	for i = 1, 2 do
		local f = img(holder, T.FLARE, 4)
		f.Size = UDim2.fromScale(1.15, 1.15)
		f.ImageColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35)
		f.ImageTransparency = 0.55
		table.insert(flares, f)
	end
	local core = img(holder, T.DOT, 5)
	core.Size = UDim2.fromScale(0.35, 0.35)
	core.ImageColor3 = color:Lerp(Color3.new(1, 1, 1), 0.7)
	core.ImageTransparency = 0.1

	gui.Parent = part

	-- мотыльки света + PointLight на пол чуть перед порталом
	local loop: { Instance } = {}
	local light: PointLight? = nil
	local cpos = if center then center.WorldPosition else part.Position
	local fwd = if forward.Magnitude > 0 then forward.Unit else Vector3.zAxis
	local a = Instance.new("Attachment")
	a.Name = "FxPortalLight"
	a.WorldCFrame = Lib.UpTo(cpos + fwd * 1.6 - Vector3.new(0, 1.5, 0), fwd)
	a.Parent = part
	local pl = Instance.new("PointLight")
	pl.Color = color
	pl.Range = 14 + tr * 1.5
	pl.Brightness = 0
	pl.Shadows = false
	pl.Parent = a
	light = pl
	for _, n in Lib.Loop("Portal", part, color) do
		if n:IsA("Attachment") then
			n.WorldCFrame = Lib.UpTo(cpos + fwd * 0.3, fwd)
		end
		table.insert(loop, n)
	end
	table.insert(loop, a)

	local h: Handle = {
		part = part,
		gui = gui,
		scale = scale,
		bg = bg,
		glow = glow,
		core = core,
		rings = rings,
		flares = flares,
		light = light,
		loop = loop,
		color = color,
		k = 0,
		from = 0,
		to = 0,
		t0 = 0,
		dur = 0,
		spin = 0.35 + tr * 0.05,
		lightMax = 1.6 + tr * 0.25,
		on = false,
	}
	return h
end

-- раскрыть/схлопнуть: k → to за dur (ease back-out при раскрытии)
function Portal.Set(h: Handle, to: number, dur: number, delay: number?)
	h.from, h.to, h.dur = h.k, to, dur
	h.t0 = os.clock() + (delay or 0)
end

function Portal.Update(h: Handle, now: number)
	-- раскрытие
	if h.k ~= h.to and now >= h.t0 then
		local x = if h.dur > 0 then math.clamp((now - h.t0) / h.dur, 0, 1) else 1
		local e = if h.to > h.from then Lib.BackOut(x, 1.3) else x * x
		h.k = if x >= 1 then h.to else h.from + (h.to - h.from) * e
	end
	local k = math.max(h.k, 0)
	h.scale.Scale = k
	h.bg.BackgroundTransparency = 1 - math.clamp(k, 0, 1)
	local on = k > 0.5
	if on ~= h.on then
		h.on = on
		Lib.SetRate(h.loop, if on then 1 else 0)
	end
	if h.light then
		h.light.Brightness = h.lightMax * math.clamp(k, 0, 1) * (0.9 + 0.1 * math.sin(now * 3.1))
	end
	if k <= 0.001 then
		return
	end
	-- туннель: кольца сжимаются к центру, проявляясь на краю и тая в центре
	for i, r in h.rings do
		local p = (now * h.spin + (i - 1) / #h.rings) % 1
		local s = 1.55 * (1 - p) ^ 1.35 + 0.04
		r.Size = UDim2.fromScale(s, s)
		r.Rotation = now * 35 + i * 47
		r.ImageTransparency = 1 - math.sin(p * math.pi) * 0.85
		r.ImageColor3 = h.color:Lerp(Color3.new(1, 1, 1), p * 0.6)
	end
	h.flares[1].Rotation = now * 28
	h.flares[2].Rotation = -now * 19 + 45
	local pulse = 0.5 + 0.5 * math.sin(now * 2.4)
	h.glow.ImageTransparency = 0.12 + 0.12 * pulse
	local cs = 0.3 + 0.06 * pulse
	h.core.Size = UDim2.fromScale(cs, cs)
end

function Portal.Destroy(h: Handle)
	h.gui:Destroy()
	for _, n in h.loop do
		n:Destroy()
	end
end

return Portal
