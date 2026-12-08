-- точки без Attachment (у Attachment в Edit висят зелёные гизмо, закрывают эффект): невидимая микро-деталь, идущая за ножом
local function pt(st, pos)
	local p = inst("Part", { Name = "MB2_Pt", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1,
		Size = V3(0.01, 0.01, 0.01) }, st.f)
	return follow(st, p, CFrame.new(pos))
end
local function movePt(st, h, pos) h.rel = CFrame.new(pos); h.p.CFrame = st.body.CFrame * h.rel end
local function sprite(st, img, size, col)
	local h = pt(st, Vector3.zero)
	local g = inst("BillboardGui", { Size = UDim2.fromScale(size * st.k, size * st.k), LightInfluence = 0, MaxDistance = st.lite and 60 or 250, ResetOnSpawn = false }, nil)
	local l = inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Image = img, ImageColor3 = col or WHITE }, g)
	g.Parent = h.p
	st.nSprites += 1
	return { h = h, st = st, g = g, l = l, s = size * st.k }
end
local function setSpr(sp, pos, sx, sy, tr, rot)
	movePt(sp.st, sp.h, pos)
	sp.g.Size = UDim2.fromScale(sp.s * sx, sp.s * (sy or sx))
	sp.l.ImageTransparency = tr or 0
	if rot then sp.l.Rotation = rot end
	sp.g.Enabled = (tr or 0) < 0.99
end
-- светящаяся «нить/трещина» без Attachment: тонкая Neon-деталь от A до B (body-space), shape = Block | Cylinder
local function rod(st, col, thick, shape, tr)
	local p = inst("Part", { Name = "MB2_Rod", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon,
		Color = col, Transparency = tr or 0, Shape = shape or Enum.PartType.Block, Size = V3(0.01, 0.01, 0.01) }, st.f)
	local R = { h = follow(st, p, CFrame.new()), p = p, th = thick }
	st.nBeams += 1
	function R.set(A, B, th, trn)
		local d = B - A
		local L = d.Magnitude
		if L < 1e-4 or (trn or 0) >= 0.99 then p.Transparency = 1; return end
		p.Transparency = trn or 0
		local t = (th or R.th) * st.k
		local cf = CFrame.lookAt((A + B) / 2, B, math.abs(d.Unit.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis)
		if p.Shape == Enum.PartType.Cylinder then cf *= CFrame.Angles(0, math.rad(90), 0); p.Size = V3(L, t, t) else p.Size = V3(t, t * 0.35, L) end
		R.h.rel = cf; p.CFrame = st.body.CFrame * cf
	end
	return R
end
local function light(st, pos, col, range)
	if st.lite then return nil end
	return inst("PointLight", { Color = col, Range = range * st.k, Brightness = 0, Shadows = false }, pt(st, pos).p)
end
