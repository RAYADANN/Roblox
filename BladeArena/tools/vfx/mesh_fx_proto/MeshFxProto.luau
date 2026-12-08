--!strict
-- MeshFxProto (vfx-mesh, 24.11.2026): прототип MESH-слоёв поверх частиц KnifeFxV5 (Grave). В игре НЕ включён.
-- Копия модуля Workspace.VFX_Showcase.MeshFx_proto.MeshFxProto (дочерний MeshPart ShellTemplate = меш оболочки).
-- Слои: ShellIn/ShellOut — меш-оболочки ForceField по силуэту клинка; Crescent1..3 — серпы-дуги вокруг оси (вариант A);
--       Helix — двойная спираль-лента (вариант B). SpecialMesh + альфа-текстура + VertexColor > 1 = «пересвет».
local RunService = game:GetService("RunService")
local M = {}
M.MESH = {
	Shell = "rbxassetid://108048843136171",   -- model asset 126259560751945
	Crescent = "rbxassetid://94231980506688", -- model asset 91586085732528
	Helix = "rbxassetid://81274165999469",    -- model asset 98326709800383
}
M.NATIVE = { Shell = Vector3.new(75.98, 200, 31.91), Crescent = Vector3.new(213.14, 21.46, 176.08), Helix = Vector3.new(100, 200.5, 48.08) }
M.TEX = { ShellFF = "rbxassetid://128469756292030", WispGrave = "rbxassetid://94578461835498" } -- decals 110464200679710 / 72040211758108
M.P = { shellInTr = -0.6, shellOutTr = 0.15, vc = 1.8 }
local LIME, VIOLET = Color3.fromRGB(110, 240, 80), Color3.fromRGB(150, 95, 240)
local AX = CFrame.Angles(math.pi / 2, 0, 0) -- меш Y -> ось клинка (Body Z)
local function part(name, f)
	local p = Instance.new("Part")
	p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
	p.CastShadow = false; p.Massless = true; p.Size = Vector3.new(0.05, 0.05, 0.05)
	p.Parent = f
	return p
end
local function special(p, mesh, tex, scale, vc)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.FileMesh; sm.MeshId = mesh; sm.TextureId = tex; sm.Scale = scale; sm.VertexColor = vc
	sm.Parent = p
	return sm
end
function M.build(body, opts)
	local variant = (opts and opts.variant) or "A"
	local old = body:FindFirstChild("MeshFx"); if old then old:Destroy() end
	local tip, grip = body:FindFirstChild("Tip"), body:FindFirstChild("Grip")
	local zt = tip.Position.Z
	local k = (zt - grip.Position.Z) / 0.8968
	local z0 = zt - 0.56 * k
	local f = Instance.new("Folder"); f.Name = "MeshFx"
	f:SetAttribute("Variant", variant)
	local L = (zt - z0) + 0.16 * k
	local tpl = script:FindFirstChild("ShellTemplate")
	local function shell(name, w, th, len, col, tex, tr)
		local mp = tpl:Clone()
		mp.Name = name; mp.Material = Enum.Material.ForceField; mp.Color = col; mp.TextureID = tex or ""
		mp.Size = Vector3.new(w, len, th); mp.Transparency = tr
		mp.Anchored = true; mp.CanCollide = false; mp.CanQuery = false; mp.CanTouch = false; mp.CastShadow = false
		mp:SetAttribute("Zc", z0 + len * 0.5 - 0.06 * k); mp:SetAttribute("BaseSize", mp.Size)
		mp.Parent = f
	end
	shell("ShellIn", 0.58 * k, 0.24 * k, L, LIME, M.TEX.ShellFF, M.P.shellInTr)
	shell("ShellOut", 0.78 * k, 0.34 * k, L * 1.12, VIOLET, nil, M.P.shellOutTr)
	if variant == "A" then
		local rings = { { z = 0.22, r = 0.34, spd = 1.15, ph = 0.0 }, { z = 0.42, r = 0.28, spd = -1.45, ph = 2.1 }, { z = 0.60, r = 0.2, spd = 1.9, ph = 4.0 } }
		for i, r in rings do
			local p = part("Crescent" .. i, f)
			local d = 2 * r.r * k
			local sc = Vector3.new(d / M.NATIVE.Crescent.X, (0.06 * k) / M.NATIVE.Crescent.Y, d / M.NATIVE.Crescent.X)
			special(p, M.MESH.Crescent, M.TEX.WispGrave, sc, Vector3.one * M.P.vc)
			p.Transparency = 0.05
			p:SetAttribute("Zc", z0 + (zt - z0) * r.z / 0.62); p:SetAttribute("Spd", r.spd * 2 * math.pi); p:SetAttribute("Ph", r.ph)
			p:SetAttribute("BaseScale", sc)
		end
	else
		local p = part("Helix", f)
		local len = (zt - z0) * 1.05
		local sc = Vector3.new(0.46 * k / M.NATIVE.Helix.X, len / M.NATIVE.Helix.Y, 0.46 * k / M.NATIVE.Helix.X)
		special(p, M.MESH.Helix, M.TEX.WispGrave, sc, Vector3.one * M.P.vc)
		p.Transparency = 0.05
		p:SetAttribute("Zc", z0 + len * 0.5); p:SetAttribute("Spd", -2.6 * math.pi); p:SetAttribute("Ph", 0); p:SetAttribute("BaseScale", sc)
	end
	f.Parent = body
	M.step(body, f, 0)
	return f
end
-- раз в кадр: CFrame от Body (работает и на летящем ноже), «дыхание» 2.2 с
function M.step(body, f, t)
	local bcf = body.CFrame
	local br = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 2.2)
	for _, p in f:GetChildren() do
		local zc = p:GetAttribute("Zc")
		if p:IsA("MeshPart") then
			local bs = p:GetAttribute("BaseSize")
			local s = 1 + 0.05 * br
			p.Size = Vector3.new(bs.X * s, bs.Y, bs.Z * s)
			p.CFrame = bcf * CFrame.new(0, 0, zc) * AX
			if p.Name == "ShellOut" then p.Transparency = M.P.shellOutTr + 0.25 * (1 - br) end
		elseif p:IsA("Part") then
			local spd, ph = p:GetAttribute("Spd"), p:GetAttribute("Ph")
			local wob = math.sin(t * 3 + ph) * 0.18
			p.CFrame = bcf * CFrame.new(0, 0, zc) * CFrame.Angles(wob, 0, ph + t * spd) * AX
			local sm = p:FindFirstChildOfClass("SpecialMesh")
			if sm then sm.Scale = p:GetAttribute("BaseScale") * (0.92 + 0.12 * br) end
			p.Transparency = 0.05 + 0.3 * (1 - br)
		end
	end
end
function M.run(body, f)
	local t0 = os.clock()
	return RunService.Heartbeat:Connect(function()
		if not f.Parent then return end
		M.step(body, f, os.clock() - t0)
	end)
end
return M
