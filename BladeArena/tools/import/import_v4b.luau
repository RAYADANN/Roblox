--!nocheck
-- import_v4b: сборка 8 скинов v4 final B (Fang ×6, Dragon ×2) в ReplicatedStorage.Assets.KnifeSkins.
-- Как import_v4a, но Tip ставится на реальное острие клинка скина (tipX/tipY из _stats.json), масштаб s = |Grip→Tip базы| / |Tip скина|.
-- Edit, командная строка/execute_luau. Существующие модели с тем же именем НЕ трогает (пропускает).
local RS = game:GetService("ReplicatedStorage")
local OUTLINE = Color3.fromRGB(18, 14, 38)
local H = Color3.fromHex
local AX, AY, AZ = Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0) -- оси Blender X/Y/Z → Body

local SKINS = {
	{ tag = "Fang_CandyCane", base = "Fang", name = "CandyCane", model = 108506015770724, decal = 119330951976127, tipX = 0.003, tipY = 0.252,
		glow = "#22FFC0", gem = "#FF1E3C", neonOnly = { Flakes = "glow" },
		anim = {
			Bell = { Anim = "Sway", axis = AZ, speed = 1.2, amp = 16, pivot = { 0.01, 0.058, 0 } },
			Flakes = { Anim = "Orbit", axis = AY, speed = 90, pivot = { 0, 0.118, 0 }, center = true },
		} },
	{ tag = "Fang_Medusa", base = "Fang", name = "Medusa", model = 118017858558142, decal = 83563003573469, tipX = -0.0049, tipY = 0.25,
		glow = "#2EFF8A", gem = "#FFE01E", neonOnly = { Eyes = "gem" },
		anim = {
			Eyes = { Anim = "Pulse", speed = 0.7, amp = 0.15, pivot = { 0, 0.063, 0 } },
			SnakesUp = { Anim = "Sway", axis = AZ, speed = 0.9, amp = 8, pivot = { 0, 0.063, 0 } },
			SnakesDown = { Anim = "Sway", axis = AZ, speed = 1.1, amp = 8, phase = 0.5, pivot = { 0, 0.063, 0 } },
		} },
	{ tag = "Fang_Sunset", base = "Fang", name = "Sunset", model = 86865982494890, decal = 101144295855248, tipX = 0, tipY = 0.264,
		glow = "#FFB02E", gem = "#FFE45A", neonOnly = { Moon = "gem" },
		anim = {
			Rays = { Anim = "Spin", axis = AZ, speed = 35, pivot = { 0, 0.082, 0 } },
			Moon = { Anim = "Float", axis = AX, speed = 0.6, ampCm = 0.18, pivot = { -0.015, -0.073, 0 } },
		} },
	{ tag = "Fang_SpiderQueen", base = "Fang", name = "SpiderQueen", model = 108756574483506, decal = 134578679761024, tipX = 0.016, tipY = 0.248,
		glow = "#B4FF1E", gem = "#FF1E3C",
		anim = {
			LegsUp = { Anim = "Sway", axis = AZ, speed = 1.6, amp = 6, pivot = { 0, 0.064, 0 } },
			LegsDown = { Anim = "Sway", axis = AZ, speed = 1.9, amp = 6, phase = 0.5, pivot = { 0, 0.064, 0 } },
			Web = { Anim = "Spin", axis = AZ, speed = 30, pivot = { 0, -0.07, 0 } },
		} },
	{ tag = "Fang_SweetTeddy", base = "Fang", name = "SweetTeddy", model = 137645052804481, decal = 89639043978715, tipX = 0.001, tipY = 0.252,
		glow = "#FF4ACB", gem = "#FF2E7A", neonOnly = { Heart = "gem" },
		anim = {
			Head = { Anim = "Sway", axis = AZ, speed = 0.8, amp = 7, pivot = { 0.007, 0.071, 0 } },
			Heart = { Anim = "Pulse", speed = 1.2, amp = 0.12, pivot = { 0, -0.071, 0 } },
		} },
	{ tag = "Fang_PumpkinKing", base = "Fang", name = "PumpkinKing", model = 137054235730062, decal = 125936661937852, tipX = -0.03, tipY = 0.239,
		glow = "#FFB41E", gem = "#C040FF", neonOnly = { Face = "glow" },
		anim = {
			Face = { Anim = "Pulse", speed = 3.0, amp = 0.08, pivot = { 0.001, 0.068, 0 } },
			Crown = { Anim = "Float", axis = AX, speed = 1.0, ampCm = 0.12, pivot = { -0.0205, 0.068, 0 } },
		} },
	{ tag = "Dragon_NeonJellyfish", base = "Dragon", name = "NeonJellyfish", model = 126307932187617, decal = 134239160814226, tipX = 0, tipY = 0.244,
		glow = "#2EF0FF", gem = "#FF4AE0", neonOnly = { Baby = "gem", Tentacles = "glow" },
		anim = {
			Bell = { Anim = "Pulse", speed = 0.8, amp = 0.06, pivot = { 0, 0.036, 0 } },
			Tentacles = { Anim = "Sway", axis = AY, speed = 0.6, amp = 7, pivot = { 0, 0.066, 0 } },
			Baby = { Anim = "Pulse", speed = 1.1, amp = 0.08, pivot = { 0, -0.075, 0 } },
		} },
	{ tag = "Dragon_JingleBells", base = "Dragon", name = "JingleBells", model = 85708603013315, decal = 112980784531172, tipX = 0, tipY = 0.244,
		glow = "#FF2448", gem = "#FFD21E",
		anim = {
			BellUp = { Anim = "Sway", axis = AZ, speed = 1.4, amp = 12, pivot = { -0.016, 0.06, 0 } },
			BellDown = { Anim = "Sway", axis = AZ, speed = 1.6, amp = 12, phase = 0.5, pivot = { 0.016, 0.06, 0 } },
			Pommel = { Anim = "Sway", axis = AZ, speed = 1.8, amp = 10, pivot = { 0, -0.069, 0 } },
		} },
}

local function build(S, only)
	local folder = RS.Assets.KnifeSkins:FindFirstChild(S.base)
	if folder:FindFirstChild(S.name) then
		return S.name .. ": уже есть, пропуск"
	end
	local baseM = RS.Assets.Knives[S.base]
	local bBody = baseM.Body
	local gripW = bBody.Grip.WorldCFrame
	local tipW = bBody.Tip.WorldPosition
	local tipCm = math.sqrt(S.tipX ^ 2 + S.tipY ^ 2) * 100
	local s = (tipW - gripW.Position).Magnitude / tipCm -- studs / см
	local F = CFrame.new(gripW.Position) * bBody.CFrame.Rotation
	local decal = game:GetObjects("rbxassetid://" .. S.decal)[1]
	local image = decal.Texture
	local raw = game:GetObjects("rbxassetid://" .. S.model)[1]
	local pre = S.tag .. "_"
	local list = {}
	for _, p in raw:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(list, p)
		end
	end
	local body
	for _, p in list do
		if p.Name == pre .. "Body" then
			body = p
		end
	end
	local function blenderToWorld(v) -- метры Blender → мир
		return F * (Vector3.new(-v[1], v[3], v[2]) * 100 * s)
	end
	local m = Instance.new("Model")
	m.Name = S.name
	local report = {}
	for _, p in list do
		local short = p.Name:sub(#pre + 1):gsub("^Anim_", "")
		local isAnimPart = p.Name:find("_Anim_") ~= nil
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa then
			sa.Parent = nil
		end
		local cf = F * CFrame.new(p.Position * s) * p.CFrame.Rotation
		p.Size = p.Size * s
		p.CFrame = cf
		p.Name = short == "Body" and "Body" or short
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		-- материал/цвет
		local animKey = short:match("^([^_]+)")
		local suffixKey = short:match("_Glow_(%w+)$") or short:match("^Glow_(%w+)$")
		if short:match("Outline$") then
			p.Material = Enum.Material.SmoothPlastic
			p.Color = OUTLINE
			p.TextureID = ""
		elseif suffixKey then
			p.Material = Enum.Material.Neon
			p.Color = H(S.keys[suffixKey])
			p.TextureID = ""
		elseif short:match("Glow$") then
			p.Material = Enum.Material.Neon
			p.Color = H(S.glow)
			p.TextureID = ""
		elseif short:match("Gem$") then
			p.Material = Enum.Material.Neon
			p.Color = H(S.gem)
			p.TextureID = ""
		elseif sa then
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.new(1, 1, 1)
			p.TextureID = image
		else
			local k = S.neonOnly and S.neonOnly[short]
			assert(k, S.name .. "." .. short .. ": нет текстуры и нет цвета")
			p.Material = Enum.Material.Neon
			p.Color = if k == "glow" then H(S.glow) elseif k == "gem" then H(S.gem) else H(S.keys[k])
			p.TextureID = ""
		end
		if p ~= body then
			p.Parent = nil
		end
		-- Anim (деталь и её дети — одинаковые атрибуты)
		local A = isAnimPart and S.anim[animKey]
		if A then
			p:SetAttribute("Anim", A.Anim)
			p:SetAttribute("AnimSpeed", A.speed)
			if A.amp then
				p:SetAttribute("AnimAmp", A.amp)
			elseif A.ampCm then
				p:SetAttribute("AnimAmp", A.ampCm * s)
			end
			if A.axis then
				p:SetAttribute("AnimAxis", A.axis)
			end
			if A.phase then
				p:SetAttribute("AnimPhase", A.phase)
			end
			local pw = blenderToWorld(A.pivot)
			p.PivotOffset = p.CFrame:ToObjectSpace(CFrame.new(pw) * F.Rotation)
		end
		local C = S.chase and S.chase[short]
		if C then
			if not A then
				p:SetAttribute("Anim", "Chase")
			end
			p:SetAttribute("ChaseGroup", C[1])
			p:SetAttribute("ChaseIndex", C[2])
			p:SetAttribute("ChaseSpeed", C[3])
		end
	end
	-- Body
	body.Parent = m
	for _, p in list do
		if p ~= body then
			p.Parent = body
		end
	end
	-- Orbit: AnimCenter в осях Body
	for _, p in list do
		local A = p:GetAttribute("Anim") == "Orbit" and S.anim[(p.Name:match("^([^_]+)"))]
		if A then
			p:SetAttribute("AnimCenter", body.CFrame:PointToObjectSpace(blenderToWorld(A.pivot)))
		end
	end
	for _, a in { "Grip", "Tip", "TrailA", "TrailB" } do
		local src = bBody[a]
		local at = Instance.new("Attachment")
		at.Name = a
		at.Parent = body
		at.WorldCFrame = src.WorldCFrame
	end
	-- Tip — на реальное острие скина (поворот как у Tip базы)
	local tipNew = blenderToWorld({ S.tipX, S.tipY, 0 })
	body.Tip.WorldCFrame = CFrame.new(tipNew) * bBody.Tip.WorldCFrame.Rotation
	body.PivotOffset = body.CFrame:ToObjectSpace(bBody:GetPivot())
	m.PrimaryPart = body
	m.WorldPivot = baseM:GetPivot()
	m:SetAttribute("Source", `v4_final_b {S.tag}.fbx model {S.model} image {image}`)
	m:SetAttribute("Rarity", "Rare+")
	-- проверка острия: дальний край вдоль Grip→Tip
	local dir = (tipNew - gripW.Position).Unit
	local far = 0
	for _, p in list do
		local c, sz = p.CFrame, p.Size / 2
		for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz2 in { -1, 1 } do
			local w = c * Vector3.new(sx * sz.X, sy * sz.Y, sz2 * sz.Z)
			far = math.max(far, (w - gripW.Position):Dot(dir))
		end end end
	end
	if not only then
		m.Parent = folder
	else
		m:Destroy()
	end
	return string.format("%s: s=%.5f, деталей %d, image %s, Grip→Tip базы %.4f, Tip скина %.4f (сдвиг от Tip базы %.4f), дальний край bbox %.4f", S.name, s, #list, image, (tipW - gripW.Position).Magnitude, (tipNew - gripW.Position).Magnitude, (tipNew - tipW).Magnitude, far)
end

local out = {}
for _, S in SKINS do
	local ok, r = pcall(build, S, _G.IMPORT_V4B_DRY)
	table.insert(out, ok and r or ("ОШИБКА " .. S.name .. ": " .. tostring(r)))
end
return table.concat(out, "\n")
