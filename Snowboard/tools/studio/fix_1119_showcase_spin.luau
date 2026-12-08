-- fix-1119 (19.11): ShowcaseSpin — center relative to the board's own pivot (SpinOffset) instead of the world point
-- SpinCenter. Daniil moved the FREE stand by hand → the old SpinCenter stayed ~145 studs away → the board orbited the
-- whole lobby. Run in Studio Edit (execute_luau). Snapshot: ServerStorage._Snapshots.fix_1119_before.
local L = workspace.Lobby
local SS = game:GetService("ServerStorage")
local snaps = SS:FindFirstChild("_Snapshots") or Instance.new("Folder", SS)
snaps.Name = "_Snapshots"
if not snaps:FindFirstChild("fix_1119_before") then
	local f = Instance.new("Folder")
	f.Name = "fix_1119_before"
	for _, n in { "FreeKiosk", "PremiumBoards" } do
		L[n]:Clone().Parent = f
	end
	local hs = Instance.new("Folder"); hs.Name = "Huts_parts"; hs.Parent = f
	L.Huts.ShowcaseSpin:Clone().Parent = hs
	L.Huts.Hut_SHOP.Dressing.SignLetters:Clone().Parent = hs
	L.Huts.Hut_SHOP.Dressing.SignShadow:Clone().Parent = hs
	local dl = Instance.new("Folder"); dl.Name = "DropLane_parts"; dl.Parent = f
	L.DropLane.ShowcaseSpin:Clone().Parent = dl
	f.Parent = snaps
end

local MAX_OFF = 4 -- studs × model scale: a SpinCenter farther than this from the pivot is stale (model was moved)
local migrated = {}
for _, m in L:GetDescendants() do
	if m:IsA("Model") and m:GetAttribute("ShowcaseSpin") then
		local c = m:GetAttribute("SpinCenter")
		local off = Vector3.zero
		if typeof(c) == "Vector3" then
			local o = m:GetPivot():PointToObjectSpace(c)
			if Vector3.new(o.X, 0, o.Z).Magnitude <= MAX_OFF * m:GetScale() then
				off = o
			end
		end
		m:SetAttribute("SpinOffset", off)
		m:SetAttribute("SpinCenter", nil)
		table.insert(migrated, m:GetFullName() .. " off=" .. tostring(off))
	end
end

local SRC = [==[
-- builder-lobby-v2 (11.11): client-only animation of this showcase (Lobby.PremiumBoards / Lobby.Showcase).
-- * Models with attribute ShowcaseSpin: spin + bob (SpinSpeed deg/s, BobAmp) around a centre RELATIVE to the model's own
--   pivot (attribute SpinOffset, pivot space; fix-1119 19.11) — the stand can be moved by hand in Studio. An old world
--   SpinCenter is still read, but ignored when it is far from the pivot (stale after a move). Board sub-parts
--   (Spin / HueCycle) are animated by Vfx/BoardAnim; auras by BoardAura (attribute AuraMode = "Showcase").
-- * Parts with attribute Rainbow (+Sat, HueOff), Highlights with Rainbow, UIGradients named "Rainbow": hue cycle.
-- * UIStroke with attribute K: thickness = label height * K (thick outline at any distance).
-- * BillboardGui with attribute ProductKey: "ONLY <robux> price" from ReplicatedStorage.Shared.ProductConfig.
-- Runs only while the camera is within NEAR studs. Nothing replicated.
local RunService = game:GetService("RunService")
local root = script.Parent
local NEAR = 260
local MAX_OFF = 4 -- studs × model scale
local GLYPH = utf8.char(0xE002)
local boards, rainbows, grads, strokes, hls = {}, {}, {}, {}, {}
local function centerOf(m: Model): Vector3
	local pv = m:GetPivot()
	local off = m:GetAttribute("SpinOffset")
	if typeof(off) == "Vector3" then
		return pv:PointToWorldSpace(off)
	end
	local c = m:GetAttribute("SpinCenter")
	if typeof(c) == "Vector3" then
		local o = pv:PointToObjectSpace(c)
		if Vector3.new(o.X, 0, o.Z).Magnitude <= MAX_OFF * m:GetScale() then
			return c
		end
		warn("[ShowcaseSpin] stale SpinCenter ignored on " .. m:GetFullName())
	end
	return pv.Position
end
for _, m in root:GetDescendants() do
	if m:IsA("Model") and m:GetAttribute("ShowcaseSpin") then
		local c = centerOf(m)
		table.insert(boards, { m = m, center = c, rel = CFrame.new(c):ToObjectSpace(m:GetPivot()),
			speed = math.rad(m:GetAttribute("SpinSpeed") or 30), bob = m:GetAttribute("BobAmp") or 0.5, phase = math.random() * math.pi * 2 })
	elseif m:IsA("BasePart") and m:GetAttribute("Rainbow") then
		table.insert(rainbows, m)
	elseif m:IsA("UIGradient") and m.Name == "Rainbow" then
		table.insert(grads, m)
	elseif m:IsA("UIStroke") and m:GetAttribute("K") then
		table.insert(strokes, m)
	elseif m:IsA("Highlight") and m:GetAttribute("Rainbow") then
		table.insert(hls, m)
	end
end
]==]

local changed = 0
for _, s in { L.FreeKiosk.ShowcaseSpin, L.PremiumBoards.ShowcaseSpin, L.Huts.ShowcaseSpin, L.DropLane.ShowcaseSpin } do
	local src = s.Source
	local a = string.find(src, "-- builder-lobby-v2", 1, true)
	local b = string.find(src, "local mid = Vector3.zero", 1, true)
	if a == 1 and b then
		s.Source = SRC .. src:sub(b)
		changed += 1
	end
end

-- 3) CASH SHOP sign (SurfaceGui TextScaled — fits by itself)
local d = L.Huts.Hut_SHOP.Dressing
for _, n in { "SignLetters", "SignShadow" } do
	d[n].SurfaceGui.TextLabel.Text = "CASH SHOP"
end
return ("scripts %d\n%s"):format(changed, table.concat(migrated, "\n"))
