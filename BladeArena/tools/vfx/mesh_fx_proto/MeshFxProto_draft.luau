--!strict
-- MeshFxProto (vfx-mesh, 24.11.2026): прототип MESH-слоёв поверх частиц KnifeFxV5 (Grave). В игре НЕ включён.
-- Слои: Shell — меш-оболочка по силуэту клинка, ForceField + своя маска (R-канал = порядок «пробегания»);
--       Vortex — 3 серпа-дуги (частичный тор, Blender) вокруг оси клинка, SpecialMesh + альфа-текстура, VertexColor > 1 (пересвет);
--       Helix — (вариант B) двойная спираль-лента вдоль клинка.
-- Анимация: только CFrame/Transparency/Scale раз в кадр (без пересоздания), 1 Heartbeat на нож.
local RunService = game:GetService("RunService")
local M = {}

M.MESH = {
	Shell = "rbxassetid://108048843136171",   -- native 76 x 200 x 32 (Y = вдоль)
	Crescent = "rbxassetid://94231980506688", -- native 213 x 21 x 176 (дуга в XZ, подъём по Y)
	Helix = "rbxassetid://81274165999469",    -- native 100 x 200 x 48
}
M.NATIVE = { Shell = Vector3.new(75.98, 200, 31.91), Crescent = Vector3.new(213.14, 21.46, 176.08), Helix = Vector3.new(100, 200.5, 48.08) }
M.TEX = {
	ShellFF = "rbxassetid://128469756292030", -- R-градиент вдоль клинка + шум (ForceField-маска)
	WispGrave = "rbxassetid://94578461835498", -- аниме-штрих: белое ядро / лайм / фиолетовая кромка, альфа
}
local LIME, VIOLET = Color3.fromRGB(110, 240, 80), Color3.fromRGB(150, 95, 240)
local AX = CFrame.Angles(math.pi / 2, 0, 0) -- меш Y -> ось клинка (Body Z)

local function part(name: string, f: Instance): Part
	local p = Instance.new("Part")
	p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.CastShadow = false; p.Massless = true; p.Size = Vector3.new(0.05, 0.05, 0.05)
	p.Parent = f
	return p
end
local function special(p: Part, mesh: string, tex: string, scale: Vector3, vc: Vector3)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.FileMesh; sm.MeshId = mesh; sm.TextureId = tex; sm.Scale = scale; sm.VertexColor = vc
	sm.Parent = p
	return sm
end

-- opts.variant = "A" (Shell + Vortex) | "B" (Shell + Helix)
function M.build(body: BasePart, opts: { variant: string? }?)
	local variant = (opts and opts.variant) or "A"
	local old = body:FindFirstChild("MeshFx"); if old then old:Destroy() end
	local tip, grip = body:FindFirstChild("Tip") :: Attachment, body:FindFirstChild("Grip") :: Attachment
	local zt = tip.Position.Z
	local k = (zt - grip.Position.Z) / 0.8968
	local z0 = zt - 0.56 * k
	local f = Instance.new("Folder"); f.Name = "MeshFx"
	f:SetAttribute("Variant", variant); f:SetAttribute("Zt", zt); f:SetAttribute("Z0", z0); f:SetAttribute("K", k)

	-- 1) SHELL: две оболочки. Внутренняя — лайм, своя маска (энергия бежит к острию); внешняя — фиолетовый ореол (дефолтный FF-френель)
	local L = (zt - z0) + 0.16 * k
	-- MeshId у MeshPart в рантайме не задать: клонируем шаблон ShellTemplate (дочерний MeshPart этого модуля)
	local tpl = script:FindFirstChild("ShellTemplate") :: MeshPart
	f:SetAttribute("ShellLen", L)
	local function shell(name, w, th, len, col, tex, tr)
		local mp = tpl:Clone()
		mp.Name = name; mp.Material = Enum.Material.ForceField; mp.Color = col; mp.TextureID = tex or ""
		mp.Size = Vector3.new(w, len, th); mp.Transparency = tr
		mp.Anchored = true; mp.CanCollide = false; mp.CanQuery = false; mp.CanTouch = false; mp.CastShadow = false
		mp:SetAttribute("Zc", z0 + len * 0.5 - 0.06 * k); mp:SetAttribute("BaseSize", mp.Size); mp:SetAttribute("BaseTr", tr)
		mp.Parent = f
	end
	shell("ShellIn", 0.58 * k, 0.24 * k, L, LIME, M.TEX.ShellFF, -0.6)
	shell("ShellOut", 0.78 * k, 0.34 * k, L * 1.12, VIOLET, nil, 0.15)

	if variant == "A" then
		-- 2) VORTEX: 3 серпа вокруг оси клинка, к острию меньше и быстрее (как дуги Mythic Tempest в RA)
		local rings = { { z = 0.22, r = 0.34, spd = 1.15, ph = 0.0, vc = 1.7 }, { z = 0.42, r = 0.28, spd = -1.45, ph = 2.1, vc = 1.9 }, { z = 0.60, r = 0.2, spd = 1.9, ph = 4.0, vc = 2.1 } }
		for i, r in rings do
			local p = part("Crescent" .. i, f)
			local d = 2 * r.r * k
			local sc = Vector3.new(d / M.NATIVE.Crescent.X, (0.06 * k) / M.NATIVE.Crescent.Y, d / M.NATIVE.Crescent.X)
			special(p, M.MESH.Crescent, M.TEX.WispGrave, sc, Vector3.new(r.vc, r.vc, r.vc))
			p.Transparency = 0.05
			p:SetAttribute("Zc", z0 + (zt - z0) * r.z / 0.62); p:SetAttribute("Spd", r.spd * 2 * math.pi); p:SetAttribute("Ph", r.ph)
			p:SetAttribute("BaseScale", sc)
		end
	else
		local p = part("Helix", f)
		local len = (zt - z0) * 1.05
		local sc = Vector3.new(0.46 * k / M.NATIVE.Helix.X, len / M.NATIVE.Helix.Y, 0.46 * k / M.NATIVE.Helix.X)
		special(p, M.MESH.Helix, M.TEX.WispGrave, sc, Vector3.new(1.8, 1.8, 1.8))
		p.Transparency = 0.05
		p:SetAttribute("Zc", z0 + len * 0.5); p:SetAttribute("Spd", -2.6 * math.pi); p:SetAttribute("Ph", 0); p:SetAttribute("BaseScale", sc)
	end
	f.Parent = body
	M.step(body, f, 0)
	return f
end

-- раз в кадр: CFrame от Body (работает и на летящем/анимированном ноже), «дыхание» 2.2 с
function M.step(body: BasePart, f: Instance, t: number)
	local bcf = body.CFrame
	local br = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 2.2)
	for _, p in f:GetChildren() do
		local zc = p:GetAttribute("Zc") :: number
		if p:IsA("MeshPart") then
			local bs = p:GetAttribute("BaseSize") :: Vector3
			local s = 1 + 0.05 * br
			p.Size = Vector3.new(bs.X * s, bs.Y, bs.Z * s)
			p.CFrame = bcf * CFrame.new(0, 0, zc) * AX
			if p.Name == "ShellOut" then p.Transparency = 0.1 + 0.25 * (1 - br) end
		elseif p:IsA("Part") then
			local spd, ph = p:GetAttribute("Spd") :: number, p:GetAttribute("Ph") :: number
			local wob = math.sin(t * 3 + ph) * 0.18
			p.CFrame = bcf * CFrame.new(0, 0, zc) * CFrame.Angles(wob, 0, ph + t * spd) * AX
			local sm = p:FindFirstChildOfClass("SpecialMesh")
			if sm then
				local bs = p:GetAttribute("BaseScale") :: Vector3
				sm.Scale = bs * (0.92 + 0.12 * br)
			end
			p.Transparency = 0.05 + 0.3 * (1 - br)
		end
	end
end

function M.run(body: BasePart, f: Instance)
	local t0 = os.clock()
	return RunService.Heartbeat:Connect(function()
		if not f.Parent then return end
		M.step(body, f, os.clock() - t0)
	end)
end

return M
