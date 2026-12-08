-- lobby_v4 (30.11): палитра и свет BladeHub. Вызов: apply(hubModel, PALETTES.A). Применялось через execute_luau (Edit).
-- Убирает лишний Neon: свечение остаётся только у портала (FrameNeon + Screen), логотипа PLAY (SpotLight) и подарка.
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local PALETTES = {
	A = { -- «Полночь и золото» (по умолчанию): глубокий тёмно-синий + графит, тёплые золото/красный акценты
		back = C(18, 24, 46), panel = C(30, 42, 82), inset = C(40, 56, 106), pillar = C(48, 52, 68),
		pillarStrip = C(214, 150, 52), dado = C(13, 17, 32), dadoStrip = C(36, 86, 160), trimBeam = C(58, 64, 86),
		upper = C(24, 32, 60), window = C(54, 84, 140), trimStrip = C(206, 42, 58),
		floor = C(30, 38, 64), floorTex = C(78, 92, 132), floorInner = C(38, 50, 88), floorInnerTex = C(96, 112, 160),
		floorRing = C(214, 150, 52), ceiling = C(16, 20, 36), ceilRing = C(255, 214, 150), ceilBeam = C(40, 46, 66),
		podBase = C(44, 50, 70), podMid = C(58, 66, 92), podTop = C(31, 62, 140), podRim = C(214, 150, 52), podOuter = C(206, 42, 58),
		runEdge = C(236, 178, 66), runCenter = C(24, 30, 54), alcove = C(20, 26, 50), step = C(58, 66, 92),
		portalFrame = C(66, 72, 96), screenFrame = C(58, 64, 86), post = C(40, 46, 66), light = C(255, 232, 200),
	},
	B = { -- «Фиолет и бирюза»: насыщенный фиолетовый зал, графит, бирюзовые и коралловые акценты
		back = C(26, 18, 44), panel = C(56, 34, 92), inset = C(72, 46, 118), pillar = C(34, 30, 46),
		pillarStrip = C(34, 196, 176), dado = C(18, 14, 30), dadoStrip = C(34, 196, 176), trimBeam = C(50, 44, 66),
		upper = C(36, 24, 60), window = C(96, 70, 150), trimStrip = C(255, 112, 92),
		floor = C(32, 28, 48), floorTex = C(96, 86, 128), floorInner = C(44, 36, 72), floorInnerTex = C(116, 102, 156),
		floorRing = C(34, 196, 176), ceiling = C(20, 16, 34), ceilRing = C(255, 210, 180), ceilBeam = C(46, 40, 62),
		podBase = C(40, 36, 56), podMid = C(54, 48, 74), podTop = C(80, 44, 140), podRim = C(34, 196, 176), podOuter = C(255, 112, 92),
		runEdge = C(255, 200, 90), runCenter = C(30, 24, 50), alcove = C(24, 18, 42), step = C(54, 48, 74),
		portalFrame = C(60, 52, 84), screenFrame = C(54, 48, 74), post = C(40, 36, 56), light = C(255, 226, 210),
	},
}

local function paint(p: Instance?, col: Color3, plastic: boolean?)
	if p and p:IsA("BasePart") then
		p.Color = col
		if plastic or p.Material == Enum.Material.Neon then
			p.Material = Enum.Material.SmoothPlastic
		end
	end
end

local function apply(hub: Model, P)
	local hall = hub:FindFirstChild("Hall")
	for _, w in hall:GetChildren() do
		if w:IsA("Model") and w.Name:match("^Wall_") then
			paint(w:FindFirstChild("Back"), P.back)
			paint(w:FindFirstChild("WallPanel"), P.panel)
			paint(w:FindFirstChild("Inset"), P.inset)
			paint(w:FindFirstChild("Pillar"), P.pillar)
			paint(w:FindFirstChild("PillarNeon"), P.pillarStrip, true)
			paint(w:FindFirstChild("Dado"), P.dado)
			paint(w:FindFirstChild("DadoNeon"), P.dadoStrip, true)
			paint(w:FindFirstChild("TrimBeam"), P.trimBeam)
			paint(w:FindFirstChild("Upper"), P.upper)
			paint(w:FindFirstChild("Window"), P.window, true)
			paint(w:FindFirstChild("Mullion"), P.trimBeam)
			paint(w:FindFirstChild("TrimNeon"), P.trimStrip, true)
		elseif w.Name:match("^CeilBeam") then
			paint(w, P.ceilBeam)
		end
	end
	paint(hall.Floor, P.floor)
	hall.Floor.Texture.Color3 = P.floorTex
	hall.Floor.Texture.Transparency = 0.55
	paint(hall.FloorInner, P.floorInner)
	hall.FloorInner.Texture.Color3 = P.floorInnerTex
	hall.FloorInner.Texture.Transparency = 0.5
	paint(hall.FloorRingNeon, P.floorRing, true)
	paint(hall.Ceiling, P.ceiling)
	local sl = hall.Ceiling:FindFirstChildOfClass("SurfaceLight")
	if sl then sl.Color = P.light; sl.Brightness = 1.5; sl.Range = 60 end
	-- главная причина «всё засвечено»: потолок и стены не отбрасывали тень (CastShadow=false) — дневное солнце
	-- Lighting заливало зал изнутри; SmoothPlastic пола ещё и отражал небо. Пол — Plastic, потолок/стены — с тенью.
	hall.Ceiling.CastShadow = true
	for _, w in hall:GetChildren() do
		if w:IsA("Model") then
			for _, n in { "Back", "Upper" } do
				local q = w:FindFirstChild(n)
				if q then q.CastShadow = true end
			end
		end
	end
	hall.Floor.Material = Enum.Material.Plastic
	hall.FloorInner.Material = Enum.Material.Plastic
	paint(hall.CeilRing, P.ceilRing, true)
	paint(hall.CeilRing2, P.ceilRing, true)

	local pod = hub.Podium
	paint(pod.PodiumBase, P.podBase)
	paint(pod.PodiumMid, P.podMid)
	paint(pod.Top, P.podTop)
	paint(pod.RimNeon, P.podRim, true)
	paint(pod.OuterNeon, P.podOuter, true)
	local pl = pod.Glow:FindFirstChildOfClass("PointLight")
	if pl then pl.Brightness = 0.7 end

	for _, r in hub.Runway:GetChildren() do
		if r.Name == "Edge" then paint(r, P.runEdge) elseif r.Name == "Center" then paint(r, P.runCenter) end
	end

	local por = hub.Portal
	paint(por.Alcove, P.alcove)
	paint(por.Step, P.step)
	paint(por.PortalFrame, P.portalFrame)
	local psl = por.Screen:FindFirstChildOfClass("SurfaceLight")
	if psl then psl.Brightness = 1.5 end
	local spot = por.PlaySign.SignLight:FindFirstChildOfClass("SpotLight")
	if spot then spot.Brightness = 1.6 end

	for _, sc in hub.Showcases:GetChildren() do
		paint(sc:FindFirstChild("Ring"), (sc:FindFirstChild("Ring") :: BasePart).Color, true)
		local l = sc:FindFirstChild("Light")
		local lp = l and l:FindFirstChildOfClass("PointLight")
		if lp then lp.Brightness = 1.2 end
		for _, b in sc:GetChildren() do
			if b.Name == "Beam" or b.Name == "FloorGlow" then
				for _, d in b:GetChildren() do
					if d:IsA("Decal") then d.Transparency = math.max(d.Transparency, 0.55) end
				end
			end
		end
		local logo = sc:FindFirstChild("Logo")
		local sg = logo and logo:FindFirstChildOfClass("SurfaceGui")
		if sg then sg.Brightness = 1.1 end
	end
	for _, s in hub.Screens:GetChildren() do
		paint(s:FindFirstChild("ScreenFrame"), P.screenFrame)
		paint(s:FindFirstChild("Post"), P.post)
		local scr = s:FindFirstChild("Screen")
		local sg = scr and scr:FindFirstChildOfClass("SurfaceGui")
		if sg then sg.Brightness = 1.1 end
	end
	for _, d in hub.Decor:GetDescendants() do
		if d:IsA("SurfaceGui") then d.Brightness = 1.1 end
	end
	local g = hub.Gift
	for _, d in g:GetDescendants() do
		if d:IsA("PointLight") then d.Brightness = 1.0 end
	end
	local sg = g.Sign:FindFirstChildOfClass("SurfaceGui")
	if sg then sg.Brightness = 1.1 end

	local fx = hub:FindFirstChild("PostFX")
	if fx then
		local bl = fx:FindFirstChildOfClass("BloomEffect")
		if bl then bl.Intensity = 0.3; bl.Size = 20; bl.Threshold = 1.8 end
		local cc = fx:FindFirstChildOfClass("ColorCorrectionEffect")
		if cc then cc.Brightness = -0.02; cc.Contrast = 0.12; cc.Saturation = 0.12; cc.TintColor = Color3.new(1, 1, 1) end
	end
	hub:SetAttribute("Palette", P == PALETTES.A and "A" or "B")
end

-- После apply вручную (обе палитры): Gift.Glow → SmoothPlastic (230,170,40), декаль T0.35; Gift.Pad (214,146,28);
-- свет подарка 0.6; Box (226,104,30), GiftLid (236,120,40), Ribbon/Bow (240,186,56); CeilRing/CeilRing2 (196,156,104).
return { PALETTES = PALETTES, apply = apply }
