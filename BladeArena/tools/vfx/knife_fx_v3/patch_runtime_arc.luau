local F = game.ReplicatedStorage.Assets.KnifeFx
local s = F.Runtime.Source
local function rep(a, b) local i, j = s:find(a, 1, true); assert(i, "not found: " .. a:sub(1, 40)); s = s:sub(1, i - 1) .. b .. s:sub(j + 1) end
if not s:find("arcs", 1, true) then
	rep('local lights: { { l: Light, b: number, f: number } } = {}', 'local lights: { { l: Light, b: number, f: number } } = {}\n\ttype Ar = { beam: Beam, a0: Attachment, a1: Attachment, period: number, nextT: number }\n\tlocal arcs: { Ar } = {}')
	rep('elseif c:GetAttribute("Sweep") then', 'elseif c:GetAttribute("Arc") then\n\t\t\t\ttable.insert(arcs, { beam = c, a0 = c.Attachment0, a1 = c.Attachment1, period = c:GetAttribute("Arc") :: number, nextT = 0 })\n\t\t\telseif c:GetAttribute("Sweep") then')
	rep('for _, L in lights do', [[-- электрические дуги: короткие разряды между точками кромки / наружу
		for _, a in arcs do
			if t >= a.nextT then
				a.nextT = t + a.period * rng:NextNumber(0.6, 1.6)
				if rng:NextNumber() < (if far then 0 else 0.55) then
					local p0 = surf("edge")
					local out = Vector3.new(math.sign(p0.X) * rng:NextNumber(0.06, 0.16), rng:NextNumber(-0.06, 0.06), rng:NextNumber(-0.12, 0.12))
					local p1 = if rng:NextNumber() < 0.5 then p0 + out else surf("edge")
					a.a0.Position = p0 * s; a.a1.Position = p1 * s
					a.beam.CurveSize0 = rng:NextNumber(-0.06, 0.06) * s; a.beam.CurveSize1 = rng:NextNumber(-0.06, 0.06) * s
					a.beam.Enabled = true
				else
					a.beam.Enabled = false
				end
			end
		end
		for _, L in lights do]])
	F.Runtime.Source = s
	return "patched"
end
return "already"
