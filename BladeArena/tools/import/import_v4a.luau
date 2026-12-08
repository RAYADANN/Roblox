--!nocheck
-- import_v4a: сборка 8 скинов v4 final A (Kunai ×5, Dragon ×3) в ReplicatedStorage.Assets.KnifeSkins.
-- Edit, командная строка/execute_luau. Существующие модели с тем же именем НЕ трогает (пропускает).
local RS = game:GetService("ReplicatedStorage")
local OUTLINE = Color3.fromRGB(18, 14, 38)
local H = Color3.fromHex

local SKINS = {
	{ tag = "Kunai_Gingerbread", base = "Kunai", name = "Gingerbread", model = 109554183734829, decal = 106082857177152, tip = 22.7,
		glow = "#FFD27A", gem = "#FF1E3C", keys = { gumred = "#FF1E3C", gumgreen = "#2EFF5A", gumyellow = "#FFD21E" },
		anim = { Arm = { Anim = "Sway", axis = Vector3.new(0, 1, 0), speed = 1.6, amp = 14, pivot = { -0.01024, 0.0954, 0 } } },
		chase = { Glow_gumred = { "Gum", 1, 0.7 }, Glow_gumgreen = { "Gum", 2, 0.7 }, Glow_gumyellow = { "Gum", 3, 0.7 } } },
	{ tag = "Kunai_Kitsune", base = "Kunai", name = "Kitsune", model = 76096584833556, decal = 122259806975725, tip = 22.9,
		glow = "#2ED8FF", gem = "#FFC21E", neonOnly = { Wisps = "glow" },
		anim = {
			Eyes = { Anim = "Pulse", speed = 0.8, amp = 0.15, pivot = { 0, 0.077, 0 } },
			Tails = { Anim = "Sway", axis = Vector3.new(0, 1, 0), speed = 0.6, amp = 7, pivot = { 0, -0.087, 0 } },
			Wisps = { Anim = "Orbit", axis = Vector3.new(0, 0, 1), speed = 110, pivot = { 0, 0.147, 0 }, center = true },
		} },
	{ tag = "Kunai_Void", base = "Kunai", name = "Void", model = 116918939339925, decal = 112644400053884, tip = 22.7,
		glow = "#FF2EE0", gem = "#F0DCFF", neonOnly = { Core = "gem" },
		anim = {
			Core = { Anim = "Pulse", speed = 1.1, amp = 0.16, pivot = { 0, 0.073, 0 } },
			ShardMid = { Anim = "Float", axis = Vector3.new(0, 0, 1), speed = 0.7, ampCm = 0.5, pivot = { 0, 0.11827, 0 } }, -- import-v4b: было ampCm 0.1 (±1 мм, незаметно) → ±0.020 studs
			ShardTip = { Anim = "Float", axis = Vector3.new(0, 0, 1), speed = 0.7, ampCm = 0.6, pivot = { 0, 0.17222, 0 } }, -- import-v4b: было ampCm 0.2 → ±0.024 studs
			Splinters = { Anim = "Orbit", axis = Vector3.new(0, 0, 1), speed = 70, pivot = { 0, 0.107, 0 }, center = true },
		} },
	{ tag = "Kunai_CottonCandy", base = "Kunai", name = "CottonCandy", model = 138978644787865, decal = 83218088134198, tip = 22.7,
		glow = "#FF5AC8", gem = "#BEEFFF", neonOnly = { Sparkles = "gem" },
		keys = { rb1 = "#FF4A8A", rb2 = "#FFD24A", rb3 = "#3AFFB0", rb4 = "#4AB4FF" },
		anim = {
			Cloud = { Anim = "Pulse", speed = 0.8, amp = 0.05, pivot = { 0, 0.084, 0 } },
			Sparkles = { Anim = "Orbit", axis = Vector3.new(0, 0, 1), speed = 90, pivot = { 0, 0.157, 0 }, center = true },
		},
		chase = { Cloud_Glow_rb1 = { "Rainbow", 1, 0.6 }, Cloud_Glow_rb2 = { "Rainbow", 2, 0.6 }, Cloud_Glow_rb3 = { "Rainbow", 3, 0.6 }, Cloud_Glow_rb4 = { "Rainbow", 4, 0.6 } } },
	{ tag = "Kunai_HolidayLights", base = "Kunai", name = "HolidayLights", model = 98626245143831, decal = 76668788924097, tip = 22.7,
		glow = "#7AD8FF", gem = "#FFC21E",
		keys = { lred = "#FF2A3A", lyellow = "#FFC81E", lgreen = "#2EFF6A", lblue = "#2E8CFF", lpink = "#FF3CC8" },
		anim = { Star = { Anim = "Pulse", speed = 1.2, amp = 0.1, pivot = { 0, -0.082, 0 } } },
		chase = { Glow_lred = { "Lights", 1, 0.8 }, Glow_lyellow = { "Lights", 2, 0.8 }, Glow_lgreen = { "Lights", 3, 0.8 }, Glow_lblue = { "Lights", 4, 0.8 }, Glow_lpink = { "Lights", 5, 0.8 } } },
	{ tag = "Dragon_Sakura", base = "Dragon", name = "Sakura", model = 96322781801827, decal = 111435499627502, tip = 23.2,
		glow = "#FF5AB0", gem = "#FFD23A",
		anim = {
			Flower = { Anim = "Pulse", speed = 0.6, amp = 0.07, pivot = { 0, 0.08, 0 } },
			Petals = { Anim = "Orbit", axis = Vector3.new(0, 0, 1), speed = 60, pivot = { 0, 0.14, 0 }, center = true },
		} },
	{ tag = "Dragon_Firework", base = "Dragon", name = "Firework", model = 117957894944420, decal = 105029639403654, tip = 23.4,
		glow = "#FFC83A", gem = "#FFF0B0", neonOnly = { Burst = "glow", Fuse = "glow", Sparks = "fw1" },
		keys = { fw1 = "#FF2A4A", fw2 = "#FF8A1E", fw3 = "#FFE01E", fw4 = "#3AFF5A", fw5 = "#2EE0FF", fw6 = "#FF3CE0" },
		anim = {
			Burst = { Anim = "Pulse", speed = 1.4, amp = 0.1, pivot = { 0, 0.066, 0 } },
			Fuse = { Anim = "Pulse", speed = 3.0, amp = 0.3, pivot = { -0.001, -0.096, 0 } },
			Sparks = { Anim = "Orbit", axis = Vector3.new(0, 0, 1), speed = 150, pivot = { 0, 0.15, 0 }, center = true },
		},
		chase = { Burst_Glow_fw1 = { "Burst", 1, 1.4 }, Burst_Glow_fw2 = { "Burst", 2, 1.4 }, Burst_Glow_fw3 = { "Burst", 3, 1.4 },
			Burst_Glow_fw4 = { "Burst", 4, 1.4 }, Burst_Glow_fw5 = { "Burst", 5, 1.4 }, Burst_Glow_fw6 = { "Burst", 6, 1.4 },
			Sparks = { "Burst", 1, 1.4 }, Sparks_Glow_fw3 = { "Burst", 3, 1.4 }, Sparks_Glow_fw5 = { "Burst", 5, 1.4 } } },
	{ tag = "Dragon_ZombieHand", base = "Dragon", name = "ZombieHand", model = 134789907998799, decal = 133811468119906, tip = 23.4,
		glow = "#7CFF1E", gem = "#B8FF3A", neonOnly = { Drip = "gem" },
		anim = {
			Drip = { Anim = "Float", axis = Vector3.new(-1, 0, 0), speed = 0.5, ampCm = 0.3, pivot = { 0.01279, 0.11624, 0 } },
			Fingers = { Anim = "Sway", axis = Vector3.new(0, 1, 0), speed = 0.9, amp = 5, pivot = { 0, 0.068, 0 } },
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
	local s = (tipW - gripW.Position).Magnitude / S.tip -- studs / см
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
	body.PivotOffset = body.CFrame:ToObjectSpace(bBody:GetPivot())
	m.PrimaryPart = body
	m.WorldPivot = baseM:GetPivot()
	m:SetAttribute("Source", `v4_final_a {S.tag}.fbx model {S.model} image {image}`)
	m:SetAttribute("Rarity", "Rare+")
	-- проверка острия: дальний край вдоль Grip→Tip
	local dir = (tipW - gripW.Position).Unit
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
	return string.format("%s: s=%.5f, деталей %d, image %s, Grip→Tip базы %.4f, дальний край bbox %.4f", S.name, s, #list, image, (tipW - gripW.Position).Magnitude, far)
end

local out = {}
for _, S in SKINS do
	local ok, r = pcall(build, S, _G.IMPORT_V4A_DRY)
	table.insert(out, ok and r or ("ОШИБКА " .. S.name .. ": " .. tostring(r)))
end
return table.concat(out, "\n")
