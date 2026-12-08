local function guardBee(st, size)
	local h = pt(st, Vector3.zero)
	local g = inst("BillboardGui", { Size = UDim2.fromScale(size * st.k, size * st.k), LightInfluence = 0, MaxDistance = st.lite and 60 or 250, ResetOnSpawn = false }, nil)
	local function wing(z, tr)
		local w = inst("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.9), Position = UDim2.fromScale(0.5, 0.4), ZIndex = z }, g)
		inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.5), Image = M.TX.Wing, ImageTransparency = tr, ZIndex = z }, w)
		return w
	end
	local wb = wing(1, 0.35)
	local body = inst("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = M.TX.BeeR, ZIndex = 2 }, g)
	local wf = wing(3, 0.1)
	g.Parent = h.p
	st.nSprites += 1
	local B = { g = g, last = nil, right = true }
	function B.set(pos, t, flapAmp, tr)
		local wp = st.body.CFrame:PointToWorldSpace(pos)
		if B.last then
			local cam = workspace.CurrentCamera
			local d = (wp - B.last):Dot(cam and cam.CFrame.RightVector or Vector3.xAxis)
			if math.abs(d) > 0.002 * st.k then B.right = d > 0 end
		end
		B.last = wp
		movePt(st, h, pos)
		local s = B.right and 1 or -1
		body.Image = B.right and M.TX.BeeR or M.TX.BeeL
		local f = math.sin(t * 70)
		wb.Position = UDim2.fromScale(0.5 - 0.08 * s, 0.4); wf.Position = UDim2.fromScale(0.5 - 0.02 * s, 0.42)
		wb.Rotation = s * (-25 + flapAmp * f); wf.Rotation = s * (-5 + flapAmp * f)
		local bob = 1 + 0.03 * math.sin(t * 9)
		g.Size = UDim2.fromScale(size * st.k * bob, size * st.k * bob)
		body.ImageTransparency = tr; for _, w in { wb, wf } do w:FindFirstChildOfClass("ImageLabel").ImageTransparency = math.max(tr, w == wb and 0.35 or 0.1) end
		g.Enabled = tr < 0.99
	end
	return B
end
-- капля на острие: тягучая нить (Neon-цилиндр) + капля-спрайт: набухание → отрыв → падение по мировому «вниз»
local function tipDrop(st, P0, size, thick)
	local th = rod(st, rgb(255, 175, 30), thick, Enum.PartType.Cylinder, 0.1)
	local d = sprite(st, M.TX.HoneyDrop, size)
	local D = {}
	function D.set(g, f)
		local dn = down(st)
		if g <= 0 and f < 0 then th.set(P0, P0, 0, 1); setSpr(d, P0 * st.k, 0, 0, 1); return end
		if f < 0 then
			local L = 0.01 + 0.09 * g ^ 1.6
			th.set(P0 * st.k, (P0 + dn * L) * st.k, thick * (1 - 0.45 * g), 0.15)
			setSpr(d, (P0 + dn * (L + 0.012)) * st.k, 0.35 + 0.65 * sm01(g), 0.35 + 0.95 * sm01(g), 0)
		else
			local L = 0.1 + 0.5 * 2.6 * f * f
			th.set(P0 * st.k, (P0 + dn * math.max(0.01, 0.1 - f * 0.5)) * st.k, thick * 0.5, cl01(0.15 + f * 3))
			setSpr(d, (P0 + dn * (L + 0.012)) * st.k, 0.85, 1.4, sm01((f - 0.35) / 0.25))
		end
	end
	return D
end

