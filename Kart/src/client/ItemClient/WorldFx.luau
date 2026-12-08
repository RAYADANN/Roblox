--!nonstrict
-- WorldFx (client, local only): "?" boxes spin/bob/hue-cycle and pop back in, coin piles spin, knocked-out karts
-- (and their drivers) hidden until the respawn, 2 s invulnerability blink.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local Box = require(Shared.CardConfig).Box

local WorldFx = {}
local F = Config.Feel

local boxState = {}
local updateLootBox
local kartAlpha: { [Model]: number } = {}

local function riderOf(kart: Model): Model?
	if kart:GetAttribute("IsBot") then
		return nil
	end
	local p = Players:GetPlayerByUserId(tonumber(kart.Name) or 0)
	return p and p.Character
end

local function setLocalAlpha(kart: Model, a: number)
	if kartAlpha[kart] == a then
		return
	end
	kartAlpha[kart] = a
	for _, root in { kart:FindFirstChild("Visual"), riderOf(kart) } do
		for _, d in root and root:GetDescendants() or {} do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = a
			end
		end
	end
end

-- 3d-loot 07.11: lootbox model (root ItemBox + visual child parts). Spin/bob/respawn pop like the old box,
-- one BulkMoveTo per frame for all on-screen boxes; off-screen / far boxes are skipped.
local lootParts: { BasePart } = {}
local lootCFs: { CFrame } = {}
local LOOT_FAR = 260

local function lootState(box: BasePart, i: number)
	local st = boxState[box]
	if not st then
		local parts, offs, sizes = {}, {}, {}
		for _, d in box:GetChildren() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offs, box.CFrame:ToObjectSpace(d.CFrame))
				table.insert(sizes, d.Size)
			end
		end
		-- 3d-loot2: rainbow bands (attribute Hue) and "?" SurfaceGuis
		local rain, guis = {}, {}
		for _, d in box:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Hue") then
				table.insert(rain, { d, d:GetAttribute("Hue") })
			elseif d:IsA("SurfaceGui") then
				table.insert(guis, d)
			end
		end
		st = { Scale = 1, Active = true, Phase = i * 0.7, Parts = parts, Offs = offs, Sizes = sizes, Shown = true, SizeScale = 1, Rain = rain, Guis = guis }
		boxState[box] = st
	end
	return st
end

local function setShown(st, box: BasePart, on: boolean)
	if st.Shown == on then
		return
	end
	st.Shown = on
	for _, p in st.Parts do
		p.LocalTransparencyModifier = on and 0 or 1
	end
	local l = box:FindFirstChildOfClass("PointLight")
	if l then
		l.Enabled = on
	end
	for _, g in st.Guis do
		g.Enabled = on
	end
end

updateLootBox = function(box: BasePart, base: Vector3, i: number, t: number, dt: number, cam: Camera?)
	local st = lootState(box, i)
	local active = box:GetAttribute("Active") == true
	if active and not st.Active then
		st.Scale = 0.05 -- respawn pop
	end
	st.Active = active
	setShown(st, box, active)
	if not active then
		return
	end
	if st.Scale ~= 1 then
		st.Scale = st.Scale + (1.08 - st.Scale) * (1 - math.exp(-dt * 10))
		if st.Scale > 1.0 then
			st.Scale = math.max(1, st.Scale - dt * 0.4)
		end
		if math.abs(st.Scale - 1) < 0.002 then
			st.Scale = 1
		end
	end
	if cam then
		local d = base - cam.CFrame.Position
		if d.Magnitude > LOOT_FAR then
			return
		end
		local _, onScreen = cam:WorldToViewportPoint(base)
		if not onScreen and d.Magnitude > 8 then
			return
		end
	end
	-- 3d-loot2: rainbow shimmer, visible boxes only (one pass, Color only)
	local shift = (t * 0.18 + st.Phase * 0.05) % 1
	for _, r in st.Rain do
		r[1].Color = Color3.fromHSV((r[2] + shift) % 1, 0.7, 1)
	end
	local s = st.Scale
	if st.SizeScale ~= s then
		st.SizeScale = s
		for k, p in st.Parts do
			p.Size = st.Sizes[k] * s
		end
	end
	local cf = CFrame.new(base + Vector3.new(0, math.sin(t * 2.2 + st.Phase) * 0.45, 0))
		* CFrame.Angles(0, t * 1.2 + st.Phase, math.sin(t * 1.3 + st.Phase) * math.rad(8))
	for k, p in st.Parts do
		local o = st.Offs[k]
		table.insert(lootParts, p)
		table.insert(lootCFs, cf * (s == 1 and o or (o - o.Position + o.Position * s)))
	end
end

local function updateBoxes(t: number, dt: number)
	local folder = workspace:FindFirstChild("ItemBoxes")
	if not folder then
		return
	end
	local cam = workspace.CurrentCamera
	for i, box in folder:GetChildren() do
		local base = box:GetAttribute("BasePos")
		if base and box:FindFirstChild("Panel") then
			updateLootBox(box, base, i, t, dt, cam)
			continue
		end
		local core = box:FindFirstChild("Core")
		local mark = box:FindFirstChild("Mark")
		if base and core then
			local st = boxState[box]
			if not st then
				st = { Scale = 1, Active = true, Phase = i * 0.7 }
				boxState[box] = st
			end
			local active = box:GetAttribute("Active") == true
			if active and not st.Active then
				st.Scale = 0.05 -- respawn pop
			end
			st.Active = active
			if active then
				st.Scale = st.Scale + (1.08 - st.Scale) * (1 - math.exp(-dt * 10))
				if st.Scale > 1.0 then
					st.Scale = math.max(1, st.Scale - dt * 0.4)
				end
			end
			local s = Box.Size * st.Scale
			box.Size = Vector3.one * s
			core.Size = Vector3.one * s * 0.55
			box.LocalTransparencyModifier = active and 0 or 1
			core.LocalTransparencyModifier = active and 0 or 1
			if mark then
				mark.Enabled = active
			end
			local cf = CFrame.new(base + Vector3.new(0, math.sin(t * 2.2 + st.Phase) * 0.45, 0))
			box.CFrame = cf * CFrame.Angles(math.rad(35), t * 1.4 + st.Phase, 0)
			core.CFrame = cf * CFrame.Angles(t * 2.1, -t * 1.7, t * 0.9)
			core.Color = Color3.fromHSV((t * 0.25 + st.Phase * 0.1) % 1, 0.65, 1)
		end
	end
	if #lootParts > 0 then
		workspace:BulkMoveTo(lootParts, lootCFs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(lootParts)
		table.clear(lootCFs)
	end
	for box in boxState do
		if not box.Parent then
			boxState[box] = nil
		end
	end
end

local function updateKarts(t: number)
	local f = workspace:FindFirstChild("Karts")
	if not f then
		return
	end
	for _, k in f:GetChildren() do
		if k:GetAttribute("Dead") == true then
			setLocalAlpha(k, 1)
		elseif k:GetAttribute("Invulnerable") == true then
			setLocalAlpha(k, (math.floor(t * F.BlinkRate * 2) % 2 == 0) and F.BlinkTransparency or 0)
		else
			setLocalAlpha(k, 0)
		end
	end
	for k in kartAlpha do
		if not k.Parent then
			kartAlpha[k] = nil
		end
	end
end

function WorldFx.Start()
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		updateBoxes(t, dt)
		updateKarts(t)
	end)
end

return WorldFx
