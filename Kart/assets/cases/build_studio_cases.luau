-- Studio placeholder cases (Parts only), mirrors assets/cases/*.blend (style A). Blender (x,y,z Z-up, front -Y) -> Roblox (-x, z, y), front -Z.
local SS = game:GetService("ServerStorage")
local root = SS:FindFirstChild("CaseModels")
if not root then root = Instance.new("Folder"); root.Name = "CaseModels"; root.Parent = SS end

local C = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1,0,0), Vector3.new(0,0,1), Vector3.new(0,1,0))
local SP, NE, MT, FO = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.SmoothPlastic
local W, D, HB = 4.0, 2.8, 2.1
local rad = math.rad

local function V(t) return C:PointToWorldSpace(Vector3.new(t[1], t[2], t[3])) end
local function blCF(pos, rot)
	rot = rot or {0,0,0}
	local R = CFrame.Angles(0,0,rad(rot[3])) * CFrame.Angles(0,rad(rot[2]),0) * CFrame.Angles(rad(rot[1]),0,0)
	return C * CFrame.new(pos[1], pos[2], pos[3]) * R
end
local function mk(cls, parent, color, mat)
	local p = Instance.new(cls)
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = (mat ~= NE)
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = mat or SP; p.Color = Color3.fromHex(color); p.Parent = parent
	return p
end
local function box(par, s, pos, col, mat, rot)
	local p = mk("Part", par, col, mat); p.Size = Vector3.new(s[1], s[2], s[3]); p.CFrame = blCF(pos, rot); return p
end
local function cyl(par, r, depth, pos, col, mat, rot)
	local p = mk("Part", par, col, mat); p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(depth, 2*r, 2*r); p.CFrame = blCF(pos, rot) * CFrame.Angles(0, rad(-90), 0); return p
end
local function spike(par, base, h, r, col, mat, rot)
	local F = blCF({base[1], base[2], base[3]}, rot) * CFrame.new(0,0,0)
		F = F * CFrame.Angles(rad(90),0,0) -- part local Y = blender local Z
	F = F * CFrame.new(0, h/2, 0)
	local a = mk("WedgePart", par, col, mat); a.Size = Vector3.new(2*r, h, r); a.CFrame = F * CFrame.new(0,0,-r/2)
	local b = mk("WedgePart", par, col, mat); b.Size = Vector3.new(2*r, h, r); b.CFrame = F * CFrame.new(0,0,r/2) * CFrame.Angles(0, math.pi, 0)
end
-- stroke between two blender points (for horns / generic beams)
local function beam(par, p0, p1, w, col, mat)
	local a, b = V(p0), V(p1)
	local p = mk("Part", par, col, mat); p.Size = Vector3.new(w, w, (b-a).Magnitude + w*0.4)
	p.CFrame = CFrame.lookAt((a+b)/2, b); return p
end
-- icon strokes in local (u,v) plane of an icon frame (blender: u=x, v=z, depth=-y)
local function stroke(par, F, s, u0, v0, u1, v1, th, depth, col, mat)
	local du, dv = u1-u0, v1-v0
	local len = math.sqrt(du*du + dv*dv)
	local ang = math.atan2(dv, du)
	local p = mk("Part", par, col, mat); p.Size = Vector3.new((len+th)*s, depth, th*s)
	p.CFrame = F * CFrame.new((u0+u1)/2*s, -depth/2, (v0+v1)/2*s) * CFrame.Angles(0, -ang, 0); return p
end
local ICONS = {}
ICONS.bolt = function(par, F, s, col, d)
	stroke(par,F,s, 0.18,0.5, -0.12,0.02, 0.16, d, col, NE)
	stroke(par,F,s, -0.2,0.02, 0.2,0.02, 0.14, d, col, NE)
	stroke(par,F,s, 0.12,0.02, -0.16,-0.5, 0.14, d, col, NE)
end
ICONS.star = function(par, F, s, col, d)
	stroke(par,F,s, -0.36,-0.36, 0.36,0.36, 0.12, d, col, NE)
	stroke(par,F,s, -0.36,0.36, 0.36,-0.36, 0.12, d, col, NE)
	local p = mk("Part", par, col, NE); p.Size = Vector3.new(0.3*s, d, 0.3*s); p.CFrame = F * CFrame.new(0,-d/2,0) * CFrame.Angles(0, rad(45), 0)
end
ICONS.gear = function(par, F, s, col, d, dark)
	local c = mk("Part", par, col, NE); c.Shape = Enum.PartType.Cylinder; c.Size = Vector3.new(d, 0.8*s, 0.8*s)
	c.CFrame = F * CFrame.new(0,-d/2,0) * CFrame.Angles(0,0,rad(90))
	for i = 0, 7 do
		local a = i * math.pi/4
		stroke(par,F,s, 0.3*math.cos(a),0.3*math.sin(a), 0.48*math.cos(a),0.48*math.sin(a), 0.16, d, col, NE)
	end
	local h = mk("Part", par, dark, SP); h.Shape = Enum.PartType.Cylinder; h.Size = Vector3.new(d+0.04, 0.3*s, 0.3*s)
	h.CFrame = F * CFrame.new(0,-d/2-0.02,0) * CFrame.Angles(0,0,rad(90))
end
ICONS.demon = function(par, F, s, col, d)
	stroke(par,F,s, 0,0.55, 0,-0.55, 0.14, d, col, NE)
	stroke(par,F,s, -0.3,-0.1, 0.3,-0.1, 0.12, d, col, NE)
	stroke(par,F,s, 0.08,0.15, 0.42,0.36, 0.11, d, col, NE)
	stroke(par,F,s, -0.08,0.15, -0.42,0.36, 0.11, d, col, NE)
	local p = mk("Part", par, col, NE); p.Size = Vector3.new(0.3*s, d, 0.3*s); p.CFrame = F * CFrame.new(0,-d/2,0.02*s) * CFrame.Angles(0, rad(45), 0)
end
local function icon(par, kind, pos, s, col, rot, dark)
	local F = blCF(pos, rot)
	ICONS[kind](par, F, s, col, 0.08, dark)
end
local function arc(r, zs, n)
	local t = {}
	for i = 0, n do local a = math.pi * i / n; table.insert(t, {r*math.cos(a), zs*r*math.sin(a)}) end
	return t
end
-- barrel shell of plates spanning x0..x1
local function shell(par, x0, x1, r, zs, zb, th, col, mat)
	local pts = arc(r, zs, 10)
	local cx = (x0+x1)/2
	for i = 1, #pts-1 do
		local a, b = pts[i], pts[i+1]
		local A, Bp = V({cx, a[1], zb + a[2]}), V({cx, b[1], zb + b[2]})
		local mid = (A+Bp)/2
		local centre = V({cx, 0, zb})
		local up = (mid - centre).Unit
		local p = mk("Part", par, col, mat)
		p.Size = Vector3.new(math.abs(x1-x0), th, (Bp-A).Magnitude + th*0.6)
		p.CFrame = CFrame.lookAt(mid - up*th/2, Bp - up*th/2, up)
	end
end

local function chest(name, P, extras)
	local old = root:FindFirstChild(name); if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = name
	local base = Instance.new("Model"); base.Name = "Base"; base.Parent = m
	local lid = Instance.new("Model"); lid.Name = "Lid"; lid.Parent = m
	local em = P.em or 4
	-- body
	box(base, {W-0.3, D-0.3, HB-0.2}, {0,0,HB/2+0.05}, P.body)
	for _, sy in {-1,1} do box(base, {W-1.3, 0.12, HB-0.85}, {0, sy*(D/2-0.12), HB/2+0.02}, P.body2) end
	for _, sx in {-1,1} do box(base, {0.12, D-1.2, HB-0.85}, {sx*(W/2-0.12), 0, HB/2+0.02}, P.body2) end
	for _, sx in {-1,1} do for _, sy in {-1,1} do
		box(base, {0.62,0.62,HB+0.02}, {sx*(W/2-0.27), sy*(D/2-0.27), HB/2}, P.trim)
		box(base, {0.7,0.7,0.3}, {sx*(W/2-0.27), sy*(D/2-0.27), 0.15}, P.metal, FO)
	end end
	local rootPart = box(base, {W-0.2, D-0.2, 0.32}, {0,0,0.2}, P.trim); rootPart.Name = "Root"
	box(base, {W+0.02, D+0.02, 0.24}, {0,0,HB-0.1}, P.metal, FO)
	for _, sx in {-1,1} do box(base, {0.32, D-0.06, HB-0.3}, {sx*0.95, 0, HB/2+0.05}, P.trim) end
	if P.handles ~= false then
		for _, sx in {-1,1} do
			box(base, {0.16,0.95,0.18}, {sx*(W/2+0.02), 0, HB*0.62}, P.metal, FO)
			for _, sy in {-1,1} do box(base, {0.3,0.16,0.18}, {sx*(W/2-0.05), sy*0.4, HB*0.62}, P.metal, FO) end
		end
	end
	box(base, {1.3,0.24,1.15}, {0,-D/2-0.02,HB*0.55}, P.metal, FO)
	box(base, {1.08,0.1,0.93}, {0,-D/2-0.12,HB*0.55}, P.trim)
	icon(base, P.icon, {0,-D/2-0.15,HB*0.55}, 0.95, P.iconc, nil, P.trim)
	local seam = box(base, {W+0.12, D+0.12, 0.08}, {0,0,HB+0.02}, P.glow, NE); seam.Name = "GlowSeam"
	local light = Instance.new("PointLight"); light.Color = Color3.fromHex(P.glow); light.Brightness = 2; light.Range = 10; light.Parent = seam
	for _, sx in {-1,1} do box(base, {0.08,0.06,HB-0.75}, {sx*0.95, -D/2, HB/2+0.05}, P.glow, NE) end
	-- lid (hinge at back top)
	local LZ = HB + 0.02
	local R, zs = D/2, 0.62
	local hinge = box(lid, {0.2,0.2,0.2}, {0, D/2-0.05, LZ}, P.trim); hinge.Name = "Hinge"; hinge.Transparency = 1
	hinge.CFrame = CFrame.new(V({0, D/2-0.05, LZ})) -- axis-aligned: rotate around local X to open (+angle = open)
	lid.PrimaryPart = hinge
	box(lid, {W+0.02, D+0.02, 0.28}, {0,0,LZ+0.14}, P.metal, FO)
	-- inner fill slabs + shell
	local zb = LZ + 0.27
	for k = 0, 3 do
		local zt = (k+1)/4 * R*zs*0.92
		local y = (R-0.1) * math.sqrt(math.max(0, 1 - (zt/(R*zs))^2))
		box(lid, {W-0.26, 2*y, R*zs/4}, {0,0, zb + (k+0.5)/4*R*zs*0.92}, P.body)
	end
	shell(lid, -(W/2-0.12), W/2-0.12, R-0.05, zs, zb, 0.2, P.body, SP)
	for _, b in {{0.95,0.34},{-0.95,0.34},{W/2-0.2,0.42},{-(W/2-0.2),0.42}} do
		shell(lid, b[1]-b[2]/2, b[1]+b[2]/2, R+0.04, zs, zb, 0.16, P.trim, SP)
	end
	for _, sx in {-1,1} do for _, sy in {-1,1} do
		box(lid, {0.5,0.5,0.34}, {sx*(W/2-0.2), sy*(D/2-0.2), LZ+0.2}, P.metal, FO)
	end end
	box(lid, {W-2.3, 0.14, 0.08}, {0,0, zb + R*zs + 0.02}, P.glow, NE)
	for _, x in {-1.6, 1.6} do box(lid, {0.6, 0.14, 0.08}, {x, 0, zb + R*zs - 0.02}, P.glow, NE) end
	box(lid, {0.7,0.22,0.75}, {0,-D/2-0.06,LZ+0.25}, P.metal, FO)
	box(lid, {0.3,0.1,0.3}, {0,-D/2-0.18,LZ+0.22}, P.iconc, NE, {0,45,0})
	if extras then extras(base, lid, LZ, R, zs, zb, P) end
	rootPart.Size = Vector3.new(W-0.2, 0.32, D-0.2); rootPart.CFrame = CFrame.new(0, 0.2, 0); rootPart.PivotOffset = CFrame.new(0, -0.2, 0)
	m.PrimaryPart = rootPart
	m:SetAttribute("LidOpenAngleDeg", 100)
	m:SetAttribute("Note", "Placeholder from Parts. Open: Lid:PivotTo(Lid.Hinge.CFrame * CFrame.Angles(math.rad(100),0,0)) from closed pose")
	m.Parent = root
	return m
end

local function sideIcons(base, kind, col, z, s)
	for _, sx in {-1,1} do icon(base, kind, {sx*(W/2-0.06), 0, z or 0.9}, s or 0.55, col, {0,0,90*sx}) end
end
local function lidSideIcons(lid, kind, col, LZ, s)
	for _, sx in {-1,1} do icon(lid, kind, {sx*(W/2+0.02), 0, LZ+0.5}, s, col, {0,0,90*sx}) end
end
local function horn(par, base, sx, scale, r0, fwd, tip, bone)
	local path = {{0,0},{0.22,0.2},{0.38,0.45},{0.43,0.75},{0.36,1.02}}
	for i = 1, #path-1 do
		local a, b = path[i], path[i+1]
		local p0 = {base[1]+sx*a[1]*scale, base[2]+fwd*(i-1)/4, base[3]+a[2]*scale}
		local p1 = {base[1]+sx*b[1]*scale, base[2]+fwd*i/4, base[3]+b[2]*scale}
		local w = 2*r0*scale*(1-(i-1)/4.6)*0.85
		beam(par, p0, p1, w, i >= 3 and tip or bone, SP)
	end
end

local CASES = {
	{"SkillCase", {body="#2F7BFF", body2="#5AA2FF", trim="#1A2C66", metal="#DDE6F2", glow="#3FF3FF", iconc="#9CFBFF", icon="bolt"},
		function(base, lid, LZ, R, zs, zb, P) sideIcons(base,"bolt",P.iconc); lidSideIcons(lid,"bolt",P.iconc,LZ,0.6) end},
	{"EffectCase", {body="#8A3BFF", body2="#B27BFF", trim="#2C1263", metal="#F1E8FF", glow="#FF5CF0", iconc="#FFB8FA", icon="star"},
		function(base, lid, LZ, R, zs, zb, P)
			sideIcons(base,"star",P.iconc,0.9,0.75); lidSideIcons(lid,"star",P.iconc,LZ,0.75)
			for _, c in {{-1.35,0.32},{1.35,0.32},{0,0.42}} do
				local p = box(lid, {c[2]*1.1, c[2]*1.1, c[2]*1.6}, {c[1], 0, zb + R*zs + 0.15 + c[2]*0.9}, "#D86BFF", NE, {0,45,45})
				p.Transparency = 0.1
			end
			local sp = Instance.new("Sparkles"); sp.SparkleColor = Color3.fromHex(P.glow); sp.Parent = lid:FindFirstChildWhichIsA("BasePart", true)
		end},
	{"CarCase", {body="#FF7A1A", body2="#FFA347", trim="#3A2A24", metal="#E8EDF2", glow="#FFD43B", iconc="#FFE680", icon="gear", handles=false},
		function(base, lid, LZ, R, zs, zb, P)
			for _, sx in {-1,1} do
				cyl(base, 0.62, 0.3, {sx*(W/2+0.02), 0, 1.0}, "#22232A", SP, {0,90,0})
				for k = 0, 9 do
					local a = 2*math.pi*k/10
					box(base, {0.36,0.22,0.22}, {sx*(W/2+0.02), 0.62*math.cos(a), 1.0+0.62*math.sin(a)}, "#22232A", SP, {math.deg(a),0,0})
				end
				cyl(base, 0.36, 0.36, {sx*(W/2+0.04), 0, 1.0}, P.metal, FO, {0,90,0})
				icon(base, "gear", {sx*(W/2+0.22), 0, 1.0}, 0.55, P.iconc, {0,0,90*sx}, "#22232A")
			end
			local n = 12; local w = (W-1.6)/n
			for i = 0, n-1 do for j = 0, 1 do
				local x = -(W-1.6)/2 + w*(i+0.5)
				if math.abs(x) >= 0.42 then
					box(lid, {w, 0.06, 0.12}, {x, -D/2-0.03, LZ+0.08+0.12*j}, ((i+j)%2==0) and "#F4F6FA" or "#1B1C22", SP)
				end
			end end
		end},
	{"DemonicCase", {body="#2B2327", body2="#3B2F34", trim="#151113", metal="#6A1A1E", glow="#FF2A14", iconc="#FF7A3A", icon="demon", em=6},
		function(base, lid, LZ, R, zs, zb, P)
			for _, sx in {-1,1} do
				horn(lid, {sx*(W/2-0.35), -0.25, zb + R*zs*0.75}, sx, 1.7, 0.3, -0.2, "#B3201A", "#2A1416")
				horn(base, {sx*(W/2-0.05), -D/2+0.27, 0.55}, sx, 0.55, 0.2, -0.2, "#B3201A", "#2A1416")
			end
			for _, x in {0.95, -0.95} do
				for _, ang in {40, 90, 140} do
					local a = math.rad(ang)
					local yy, zz = (R+0.04)*math.cos(a), (R+0.04)*zs*math.sin(a)
					spike(lid, {x, yy, zb+zz-0.05}, 0.38, 0.13, "#B3201A", SP, {-(90-ang),0,0})
				end
			end
			for _, f in {{0,1.25},{-0.95,0.8},{0.95,0.8}} do
				local z = zb + R*zs + 0.18*f[2]
				local p = box(lid, {0.36*f[2], 0.12, 0.5*f[2]}, {f[1], 0, z}, "#FF5A14", NE, {0,45,0})
				box(lid, {0.18*f[2], 0.14, 0.26*f[2]}, {f[1], -0.02, z-0.04}, "#FFD23A", NE, {0,45,0})
				local fire = Instance.new("Fire"); fire.Size = 3*f[2]; fire.Heat = 6; fire.Color = Color3.fromHex("#FF5A14"); fire.SecondaryColor = Color3.fromHex("#FFD23A"); fire.Parent = p
			end
			for _, sx in {-1,1} do
				local F = blCF({sx*(W/2-0.06), 0, 1.0}, {0,0,90*sx})
				stroke(base, F, 1.2, -0.05,0.45, 0.08,0.15, 0.07, 0.06, P.glow, NE)
				stroke(base, F, 1.2, 0.08,0.15, -0.02,0.0, 0.07, 0.06, P.glow, NE)
				stroke(base, F, 1.2, -0.02,0.0, 0.12,-0.3, 0.07, 0.06, P.glow, NE)
				stroke(base, F, 1.2, 0.12,-0.3, 0.02,-0.45, 0.07, 0.06, P.glow, NE)
			end
		end},
}
local out = {}
for _, c in CASES do
	local m = chest(c[1], c[2], c[3])
	local n = 0; for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	table.insert(out, c[1] .. ":" .. n)
	task.wait()
end
return table.concat(out, ", ")
