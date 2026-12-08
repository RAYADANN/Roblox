--!strict
-- Assets.Vfx.SkinReveal — сцена показа скина «как у Hypershot» (экран получения / осмотра / открытия кейса).
-- docs/reports/vfx_skins_v3.md
-- API (клиент):
--   local h = SkinReveal.show({ skin = "NebulaNight", cframe = CFrame?, camera = true?, bloom = true?, parent = Instance? })
--     skin    — имя шаблона KnifeFx (DisplayName/Rarity берутся из него)
--     cframe  — где поставить сцену (по умолчанию: перед текущей камерой, сцена смотрит на камеру)
--     camera  — true: камера фиксируется на сцене (Scriptable), при Destroy возвращается
--     bloom   — true: временный BloomEffect + ColorCorrection на камере (только пока сцена открыта)
--   h:SetSkin(name)  — сменить нож без пересборки (с повторной вспышкой)
--   h:Destroy()
-- Сила сцены зависит от редкости (RARITY ниже): Rare — тёмный фон без лучей, Epic — фиолетовые лучи, и т.д.
-- Сцена — обычные 3D-объекты (Beam/ParticleEmitter не рисуются во ViewportFrame), ставится далеко от карты или перед камерой.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local SkinReveal = {}

local RGB = Color3.fromRGB
SkinReveal.RARITY = {
	Common    = { rays = 0,  ray = RGB(150, 160, 190), core = RGB(120, 130, 170), stars = { RGB(220, 225, 255) }, label = RGB(190, 195, 210), glow = 0.65 },
	Rare      = { rays = 0,  ray = RGB(70, 140, 255),  core = RGB(60, 110, 255),  stars = { RGB(120, 220, 255), RGB(190, 120, 255) }, label = RGB(80, 160, 255), glow = 0.55 },
	Epic      = { rays = 12, ray = RGB(140, 60, 255),  core = RGB(230, 40, 255),  stars = { RGB(255, 230, 90), RGB(255, 90, 220), RGB(255, 255, 255) }, label = RGB(200, 90, 255), glow = 0.25 },
	Legendary = { rays = 14, ray = RGB(255, 170, 40),  core = RGB(255, 120, 30),  stars = { RGB(255, 230, 90), RGB(255, 160, 60), RGB(255, 255, 255) }, label = RGB(255, 190, 50), glow = 0.25 },
	Mythic    = { rays = 16, ray = RGB(255, 50, 120),  core = RGB(170, 40, 255),  stars = { RGB(255, 90, 160), RGB(190, 120, 255), RGB(255, 255, 255) }, label = RGB(255, 70, 130), glow = 0.2 },
}

local function knifeTemplate(): Model?
	local k = RS.Assets:FindFirstChild("Knives") and RS.Assets.Knives:FindFirstChild("Kunai")
	return k :: Model?
end

function SkinReveal.show(opts: { [string]: any })
	local scene = (script:WaitForChild("Scene") :: Model):Clone()
	local cam = workspace.CurrentCamera
	local cf: CFrame = opts.cframe or (cam.CFrame * CFrame.new(0, 0, -14) * CFrame.Angles(0, math.pi, 0))
	scene:PivotTo(cf)
	scene.Parent = opts.parent or workspace
	local root = scene.PrimaryPart :: BasePart
	local raysA = scene:FindFirstChild("RaysA") :: BasePart
	local raysB = scene:FindFirstChild("RaysB") :: BasePart
	local turn = scene:FindFirstChild("Turntable") :: BasePart
	local backGlow = scene:FindFirstChild("BackGlow") :: Beam?
	local gui = scene:FindFirstChild("LabelAnchor") and scene.LabelAnchor:FindFirstChildOfClass("BillboardGui")
	local h = { scene = scene, knife = nil :: Model?, conns = {} :: { RBXScriptConnection }, fx = {} :: { Instance } }

	local savedCam
	if opts.camera then
		savedCam = { type = cam.CameraType, cf = cam.CFrame, fov = cam.FieldOfView }
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 40
		cam.CFrame = (scene:FindFirstChild("CameraPoint") :: BasePart).CFrame
	end
	if opts.bloom then
		local b = Instance.new("BloomEffect"); b.Intensity = 1.1; b.Size = 36; b.Threshold = 0.82; b.Parent = cam
		local c = Instance.new("ColorCorrectionEffect"); c.Contrast = 0.08; c.Saturation = 0.12; c.Parent = cam
		table.insert(h.fx, b); table.insert(h.fx, c)
	end

	local t = 0
	local flash = 0
	function h:SetSkin(name: string)
		local KF = RS.Assets:FindFirstChild("KnifeFx")
		local tplF = KF and KF:FindFirstChild(name)
		local rar = (tplF and tplF:GetAttribute("Rarity")) or "Rare"
		local R = SkinReveal.RARITY[rar] or SkinReveal.RARITY.Rare
		if h.knife then h.knife:Destroy() end
		local src = knifeTemplate()
		if src then
			local k = src:Clone()
			if k.PrimaryPart then k.PrimaryPart = nil end
			k.WorldPivot = (k:FindFirstChild("Body") :: BasePart).CFrame
			k:ScaleTo(turn:GetAttribute("KnifeScale") or 0.16)
			k:PivotTo(turn.CFrame)
			for _, p in k:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false end end
			k.Parent = scene
			if KF then require(KF.Apply :: ModuleScript).apply(k, name, {}) end
			h.knife = k
		end
		-- лучи по редкости
		local i = 0
		for _, part in { raysA, raysB } do
			for _, b in part:GetChildren() do
				if b:IsA("Beam") then
					i += 1
					b.Enabled = i <= R.rays
					b.Color = ColorSequence.new(R.ray:Lerp(Color3.new(1, 1, 1), (i % 3 == 0) and 0.35 or 0))
				end
			end
		end
		if backGlow then backGlow.Color = ColorSequence.new(R.core); backGlow.Transparency = NumberSequence.new(R.glow) end
		local core = scene:FindFirstChild("CoreGlow", true) :: ParticleEmitter?
		if core then core.Color = ColorSequence.new(R.core); core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, R.glow + 0.25), NumberSequenceKeypoint.new(0.7, R.glow + 0.25), NumberSequenceKeypoint.new(1, 1) }) end
		local stars = scene:FindFirstChild("Stars") :: BasePart
		local si = 0
		for _, e in stars:GetChildren() do
			if e:IsA("ParticleEmitter") and e.Name:sub(1, 4) == "Star" then
				si += 1
				local c = R.stars[((si - 1) % #R.stars) + 1]
				e.Color = ColorSequence.new(c)
			end
		end
		local dust = stars:FindFirstChild("Dust") :: ParticleEmitter?
		if dust then dust.Color = ColorSequence.new(R.ray:Lerp(Color3.new(1, 1, 1), 0.3)) end
		local streaks = (scene:FindFirstChild("Center") :: BasePart):FindFirstChild("Streaks", true) :: ParticleEmitter?
		if streaks then streaks.Color = ColorSequence.new(Color3.new(1, 1, 1), R.ray); streaks.Enabled = R.rays > 0 end
		if gui then
			(gui:FindFirstChild("Name", true) :: TextLabel).Text = string.upper((tplF and tplF:GetAttribute("DisplayName")) or name)
			local rl = gui:FindFirstChild("Rarity", true) :: TextLabel
			rl.Text = rar; rl.TextColor3 = R.label
		end
		flash = 1
		local burst = stars:FindFirstChild("Burst") :: ParticleEmitter?
		if burst then burst.Color = ColorSequence.new(R.stars[1]); burst:Emit(18) end
	end
	h:SetSkin(opts.skin or "QuartzWhite")

	local baseTurn = turn.CFrame
	table.insert(h.conns, RunService.RenderStepped:Connect(function(dt)
		t += dt
		raysA.CFrame = raysA.CFrame * CFrame.Angles(0, 0, dt * 0.22)
		raysB.CFrame = raysB.CFrame * CFrame.Angles(0, 0, -dt * 0.13)
		-- медленное вращение + лёгкое покачивание; после смены — короткий «впрыг» масштаба
		flash = math.max(0, flash - dt * 1.6)
		if h.knife and h.knife.Parent then
			local yaw = math.sin(t * 0.45) * 0.95 + math.sin(t * 1.1) * 0.08
			local pivot = baseTurn * CFrame.new(0, math.sin(t * 1.3) * 0.1, 0) * CFrame.Angles(0, 0, math.rad(28)) * CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(math.pi / 2 + math.sin(t * 0.7) * 0.15, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0)
			h.knife:PivotTo(pivot)
		end
		if backGlow then
			local k = 1 + 0.06 * math.sin(t * 2.1) + flash * 0.5
			local w = (backGlow:GetAttribute("W") :: number) * k
			backGlow.Width0 = w; backGlow.Width1 = w
		end
	end))

	function h:Destroy()
		for _, c in h.conns do c:Disconnect() end
		for _, f in h.fx do f:Destroy() end
		if savedCam then cam.CameraType = savedCam.type; cam.CFrame = savedCam.cf; cam.FieldOfView = savedCam.fov end
		scene:Destroy()
	end
	return h
end

return SkinReveal
