--!strict
-- stands_fix (30.11): все ножи витрин в одной позе — остриём вверх, центр по габариту вдоль Grip→Tip на одной высоте
-- над Pad, плоскость клинка к центру зала (по направлению таблички Logo), одинаковое вращение. У моделей ножей разные
-- локальные оси, поэтому поза строится по Attachment Grip/Tip, а не по pivot модели. Используется LobbyScene.

local ShowcasePose = {}

local function topY(p: BasePart): number
	local cf, sz = p.CFrame, p.Size
	return p.Position.Y
		+ 0.5 * (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z)
end

-- «Осевой кадр» модели в её pivot-пространстве: начало — центр габарита вдоль оси Grip→Tip, Y = Grip→Tip,
-- X = самое широкое поперечное направление (плоскость клинка). nil — нет Grip/Tip.
function ShowcasePose.axisFrame(model: Model): CFrame?
	local g: Attachment?, t: Attachment? = nil, nil
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") then
			if d.Name == "Grip" then
				g = d
			elseif d.Name == "Tip" then
				t = d
			end
		end
	end
	if not g or not t then
		return nil
	end
	local gp, tp = g.WorldPosition, t.WorldPosition
	if (tp - gp).Magnitude < 1e-3 then
		return nil
	end
	local ax = (tp - gp).Unit
	local corners: { Vector3 } = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local h = p.Size / 2
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						table.insert(corners, p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)))
					end
				end
			end
		end
	end
	if #corners == 0 then
		return nil
	end
	local lo, hi = math.huge, -math.huge
	for _, c in corners do
		local v = (c - gp):Dot(ax)
		lo, hi = math.min(lo, v), math.max(hi, v)
	end
	local ref = if math.abs(ax.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local e1 = ax:Cross(ref).Unit
	local e2 = ax:Cross(e1).Unit
	local best, bestW = e1, -1
	for i = 0, 17 do
		local a = i * math.pi / 18
		local u = e1 * math.cos(a) + e2 * math.sin(a)
		local a0, a1 = math.huge, -math.huge
		for _, c in corners do
			local v = (c - gp):Dot(u)
			a0, a1 = math.min(a0, v), math.max(a1, v)
		end
		if a1 - a0 > bestW then
			bestW, best = a1 - a0, u
		end
	end
	local frameW = CFrame.fromMatrix(gp + ax * ((lo + hi) / 2), best, ax)
	return model:GetPivot():ToObjectSpace(frameW)
end

-- Кадр витрины: над Pad на midHeight, Y вверх (с наклоном leanDeg верхом к центру), -Z к центру зала.
function ShowcasePose.standFrame(root: Model, midHeight: number, leanDeg: number): CFrame?
	local pad = root:FindFirstChild("Pad") or root:FindFirstChild("Pedestal")
	if not pad or not pad:IsA("BasePart") then
		return nil
	end
	local logo = root:FindFirstChild("Logo")
	local look = if logo and logo:IsA("BasePart") then logo.CFrame.LookVector else root:GetPivot().LookVector
	local face = Vector3.new(look.X, 0, look.Z)
	face = if face.Magnitude > 1e-3 then face.Unit else -Vector3.zAxis
	local pos = Vector3.new(pad.Position.X, topY(pad) + midHeight, pad.Position.Z)
	return CFrame.lookAt(pos, pos + face) * CFrame.Angles(-math.rad(leanDeg), 0, 0)
end

return ShowcasePose
