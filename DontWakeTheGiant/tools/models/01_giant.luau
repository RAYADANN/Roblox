-- Stage 1 greybox: Workspace.Giant (GDD 4.1). Run via MCP execute_luau (Edit DataModel).
-- Rebuilds from scratch. All parts Anchored, SmoothPlastic. Pivots are placed in joints.
local function hex(h) return Color3.fromHex(h) end
local function part(parent, name, size, cf, color, opts)
	opts = opts or {}
	local p = Instance.new(opts.class or "Part")
	p.Name = name
	p.Anchored = true
	p.Material = opts.material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts.shape then p.Shape = opts.shape end
	p.Size = size
	p.CFrame = typeof(cf) == "Vector3" and CFrame.new(cf) or cf
	p.Color = typeof(color) == "string" and hex(color) or color
	if opts.transparency then p.Transparency = opts.transparency end
	if opts.collide == false then p.CanCollide = false end
	if opts.query == false then p.CanQuery = false end
	if opts.touch == false then p.CanTouch = false end
	if opts.shadow == false then p.CastShadow = false end
	if opts.attrs then for k, v in opts.attrs do p:SetAttribute(k, v) end end
	p.Parent = parent
	return p
end
local function v(x, y, z) return Vector3.new(x, y, z) end

-- Triangle from two wedges (used for the gaze fan)
local function tri(parent, name, a, b, c, thick, color, opts)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	opts = table.clone(opts or {})
	opts.class = "WedgePart"
	part(parent, name, v(thick, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), color, opts)
	part(parent, name, v(thick, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), color, opts)
end

local SKIN, SKIN2, LID = "F2C094", "E8A07A", "E9B487"
local OVER, OVER2, SHIRT = "3D6BA8", "4A7BBA", "F2F3F3"
local BEARD, BEARD2 = "B5532A", "D9733A"
local CAPB, CAPW = "0D69AC", "F2F3F3"
local B = 3.6 -- giant lies on the treasure bed, bottom at Y 3.6

local old = workspace:FindFirstChild("Giant")
if old then old:Destroy() end
local giant = Instance.new("Model")
giant.Name = "Giant"

local pivots = {}
local function sub(name, pivot, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or giant
	pivots[m] = pivot
	return m
end
local function spawnMarker(parent, ring, pos)
	local colors = { Inner = "3B9CFF", Hand = "FFC93C", Teddy = "FF3D7F" }
	local p = part(parent, "HoardSpawn_" .. ring, v(2, 0.4, 2), pos + v(0, 0.2, 0), colors[ring], {
		material = Enum.Material.Neon, transparency = 0.5, collide = false, query = false, touch = false, shadow = false,
		attrs = { Ring = ring },
	})
	p:AddTag("HoardSpawn")
	return p
end

-- HEAD (pivot = neck)
local head = sub("Head", CFrame.new(-30, 13.6, 0))
part(head, "Head", v(22, 20, 20), v(-41, 13.6, 0), SKIN)
part(head, "Nose", v(5, 5, 6), v(-38, 26.1, 0), SKIN2)
part(head, "CheekL", v(4, 0.4, 5), v(-37, 23.8, -7), "FF9A9A")
part(head, "CheekR", v(4, 0.4, 5), v(-37, 23.8, 7), "FF9A9A")
part(head, "BrowL", v(3, 2, 8), v(-48, 24.6, -5), BEARD)
part(head, "BrowR", v(3, 2, 8), v(-48, 24.6, 5), BEARD)
part(head, "Jaw", v(2, 0.6, 8), v(-33.5, 23.8, 0), "6B2E1E")
part(head, "EarL", v(6, 8, 2), v(-40, 11.6, -11), SKIN)
part(head, "EarR", v(6, 8, 2), v(-40, 11.6, 11), SKIN)
for _, side in { { "L", -4.5 }, { "R", 4.5 } } do
	local n, z = side[1], side[2]
	part(head, "Eye" .. n, v(3, 1, 5), v(-44, 23.5, z), "FFFFFF")
	part(head, "Eye" .. n .. "_Iris", v(2.8, 0.1, 2.8), v(-44, 24.05, z), "FFD400", {
		material = Enum.Material.Neon, transparency = 1, attrs = { VisibleTransparency = 0 },
	})
	part(head, "Eye" .. n .. "_Pupil", v(2, 0.2, 2), v(-44, 24.1, z), "1B1B1B")
end
-- Nightcap: band + 5 shrinking cubes, white pompom (animated on client)
part(head, "CapBand", v(6, 21, 21), v(-49, 13.6, 0), CAPB)
local cap = { { 18, 12.6, CAPW }, { 15, 9.9, CAPB }, { 12, 7.2, CAPW }, { 9, 4.5, CAPB }, { 6, 3, CAPW } }
for i, c in cap do
	part(head, "Cap" .. i, v(5, c[1], c[1]), v(-54.5 - (i - 1) * 5, c[2], 0), c[3])
end
part(head, "Pompom", v(6, 6, 6), v(-80, 3, 0), CAPW, { shape = Enum.PartType.Ball })

-- LIDS (pivot = top of the eyes); LidL opens in Eye Open
local lids = sub("Lids", CFrame.new(-44, 24, 0))
part(lids, "LidL", v(3.4, 0.8, 5.4), v(-44, 24.4, -4.5), LID)
part(lids, "LidR", v(3.4, 0.8, 5.4), v(-44, 24.4, 4.5), LID)

-- TORSO (pivot = hips, Wake_Rise rotates 60° around Z here)
local torso = sub("Torso", CFrame.new(10, 10.6, 0))
part(torso, "Body", v(40, 18, 34), v(-10, 12.6, 0), OVER)
part(torso, "Collar", v(4, 18.4, 30), v(-28, 12.6, 0), SHIRT)
part(torso, "StrapL", v(14, 0.4, 4), v(-17, 21.8, -9), OVER2)
part(torso, "StrapR", v(14, 0.4, 4), v(-17, 21.8, 9), OVER2)
part(torso, "ButtonL", v(1.2, 0.4, 1.2), v(-11, 22.1, -9), "F5CD30")
part(torso, "ButtonR", v(1.2, 0.4, 1.2), v(-11, 22.1, 9), "F5CD30")
part(torso, "Pocket", v(6, 0.6, 6), v(-16, 21.9, 13), OVER2)
spawnMarker(torso, "Inner", v(-16, 22.2, 13))
part(torso, "Beard", v(8, 6, 26), v(-28, 24.6, 0), BEARD)
for i, z in { 3, 9 } do
	part(torso, "BeardStrand" .. i, v(2, 5, 4), v(-23, 24.1, z), BEARD2)
end
-- Beard stairs: north flank, from the chest down to the ground (route to the belly)
for k = 1, 11 do
	local top = 27.6 - 2.4 * k
	local zc = -13 - 3.5 * k + 1.75
	part(torso, "BeardStep" .. k, v(8, top, 3.5), v(-28, top / 2, zc), k % 2 == 0 and BEARD or BEARD2)
end

-- BELLY (separate breathing platform, +2 stud / 4 s)
local belly = sub("Belly", CFrame.new(0, 21.6, 0))
part(belly, "BellyTop", v(20, 2, 30), v(0, 22.6, 0), OVER2)
part(belly, "Patch", v(8, 0.4, 8), v(2, 23.8, 6), "C4281C")
part(belly, "Stitch1", v(0.6, 0.4, 2.4), v(2, 24.0, 2), SHIRT)
part(belly, "Stitch2", v(0.6, 0.4, 2.4), v(2, 24.0, 10), SHIRT)
part(belly, "Stitch3", v(2.4, 0.4, 0.6), v(-2, 24.0, 6), SHIRT)
part(belly, "Stitch4", v(2.4, 0.4, 0.6), v(6, 24.0, 6), SHIRT)
spawnMarker(belly, "Inner", v(0, 23.6, -8))

-- LIMBS: each limb = shoulder/hip submodel + nested "Lower" submodel at the elbow/knee (for Sleepwalk).
-- Code finds named parts recursively (ArmR:FindFirstChild("Hand", true)).

-- LEFT ARM, lowered along the north flank, palm on the ground hugging the teddy
-- (GDD rev. 2026-10-24: teddy is taken from the ground). ArmL.Lower.Fingers has its own pivot (knuckles).
local S, E, W = v(-26, 9.6, -17), v(-16, 6.5, -32), v(-6, 3.5, -42)
local armL = sub("ArmL", CFrame.new(S))
part(armL, "UpperArm", v(11, 11, (E - S).Magnitude + 4), CFrame.lookAt((S + E) / 2, E), SHIRT)
local armLLow = sub("Lower", CFrame.new(E), armL)
part(armLLow, "Forearm", v(10, 10, (W - E).Magnitude + 3), CFrame.lookAt((E + W) / 2, W), SHIRT)
local hand = CFrame.lookAt(v(-1, 2.2, -47), v(-1, 2.2, -47) + v(1, 0, -1))
part(armLLow, "HandL", v(14, 2, 14), hand, SKIN)
part(armLLow, "ThumbL", v(2.4, 4, 2.4), hand * CFrame.new(-7.5, 3, 1), SKIN)
spawnMarker(armLLow, "Teddy", (hand * CFrame.new(0, 1, 0)).Position)
local fingers = sub("Fingers", hand * CFrame.new(0, 1, -6), armLLow)
for i, x in { -5.1, -1.7, 1.7, 5.1 } do
	part(fingers, "Finger" .. i, v(2.4, 4, 2.4), hand * CFrame.new(x, 3, -5.8), SKIN)
	part(fingers, "FingerTip" .. i, v(2.4, 2.4, 3), hand * CFrame.new(x, 5.2, -4.4), SKIN)
end

-- RIGHT ARM, thrown south, palm up = Hand spawn
local armR = sub("ArmR", CFrame.new(-26, 9.6, 17))
part(armR, "UpperArm", v(12, 12, 15), v(-26, 9.6, 24.5), SHIRT)
spawnMarker(armR, "Inner", v(-26, 15.6, 26))
local armRLow = sub("Lower", CFrame.new(-26, 9.6, 32), armR)
part(armRLow, "Forearm", v(12, 12, 15), v(-26, 9.6, 39.5), SHIRT)
part(armRLow, "Cuff", v(14, 8, 4), v(-26, 7.6, 47), SHIRT) -- climbing step palm -> arm
part(armRLow, "Hand", v(14, 4, 14), v(-26, 5.6, 54), SKIN)
for i, x in { -31, -27.6, -24.2, -20.8 } do
	part(armRLow, "Finger" .. i, v(2.4, 2.4, 6), v(x, 4.8, 64), SKIN)
end
part(armRLow, "Thumb", v(6, 2.4, 2.4), v(-36, 4.8, 51), SKIN)
spawnMarker(armRLow, "Hand", v(-26, 7.6, 54))

-- LEGS (hip pivot, knee pivot at X 31)
local legL = sub("LegL", CFrame.new(10, 10.6, -8))
part(legL, "Thigh", v(21, 14, 14), v(20.5, 10.6, -8), OVER)
local legLLow = sub("Lower", CFrame.new(31, 10.6, -8), legL)
part(legLLow, "Shin", v(21, 14, 14), v(41.5, 10.6, -8), OVER)
part(legLLow, "Boot", v(12, 22, 16), v(56, 14.6, -8), "7C5C46")
part(legLLow, "BootSole", v(1.2, 22, 16), v(62.6, 14.6, -8), "3A2A20")

local legR = sub("LegR", CFrame.new(10, 10.6, 8))
part(legR, "Thigh", v(21, 14, 14), v(20.5, 10.6, 8), OVER)
spawnMarker(legR, "Inner", v(22, 17.6, 8))
local legRLow = sub("Lower", CFrame.new(31, 10.6, 8), legR)
part(legRLow, "Shin", v(21, 14, 14), v(41.5, 10.6, 8), OVER)
for i = 0, 3 do
	part(legRLow, "Sock" .. (i + 1), v(10, 5, 14), v(57, B + 2.5 + 5 * i, 8), i % 2 == 0 and "F2F3F3" or "C4281C")
end
part(legRLow, "BigToe", v(4, 4, 4), v(57, 25.6, 10), SKIN)

-- GAZE: origin at the left eye + ground fan 70°/160 (hidden; show at VisibleTransparency in Eye Open)
local eye = v(-44, 24.5, -4.5)
local apex = v(-44, 1.4, -4.5)
local gaze = sub("Gaze", CFrame.lookAt(apex, apex + v(0, 0, -1)))
local origin = part(gaze, "GazeOrigin", v(0.4, 0.4, 0.4), CFrame.lookAt(eye, eye + v(0, -0.25, -1)), "FFE14D", {
	transparency = 1, collide = false, query = false, touch = false, shadow = false,
})
local spot = Instance.new("SpotLight")
spot.Angle, spot.Range, spot.Brightness, spot.Enabled = 70, 160, 3, false
spot.Color = hex("FFE14D")
spot.Face = Enum.NormalId.Front
spot.Parent = origin
local fanOpts = {
	material = Enum.Material.Neon, transparency = 1, collide = false, query = false, touch = false, shadow = false,
	attrs = { VisibleTransparency = 0.75 },
}
local R = 160
for i = 0, 6 do
	local a1, a2 = math.rad(-35 + i * 10), math.rad(-25 + i * 10)
	tri(gaze, "Fan" .. (i + 1), apex, apex + v(math.sin(a1), 0, -math.cos(a1)) * R, apex + v(math.sin(a2), 0, -math.cos(a2)) * R, 0.2, "FFE14D", fanOpts)
end

for _, d in giant:GetDescendants() do
	if d:IsA("BasePart") and not d:IsDescendantOf(gaze) and not d:HasTag("HoardSpawn") then
		d:SetAttribute("Surface", "Body")
	end
end
-- Each submodel: invisible "Joint" part at the joint pivot = PrimaryPart (scene contract)
for m, pv in pivots do
	local j = part(m, "Joint", v(1, 1, 1), pv, "FF00FF", { transparency = 1, collide = false, query = false, touch = false, shadow = false })
	m.PrimaryPart = j
	m.WorldPivot = pv
end
giant.Parent = workspace
giant.WorldPivot = CFrame.new(0, 0, 0)

local n = 0
for _, d in giant:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "Giant parts: " .. n
