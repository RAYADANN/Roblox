--!strict
-- Vfx/Showcase (vfx v1, ВРЕМЕННО): выставка эффектов для Daniil. Работает, только если в place есть
-- workspace._VfxShowcase (собирает tools/vfx/build_showcase.luau). Плитки Pads.<Эффект> с ProximityPrompt
-- (E / тап) проигрывают эффект; плитка «AUTO» гоняет все по кругу. Удаляется вместе с папкой — код молчит.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Showcase = {}

local player = Players.LocalPlayer
local Fx: any = nil
local root: Instance? = nil
local protectOn = false
local auto = false

local function find(path: string): Instance?
	local cur: Instance? = root
	for name in path:gmatch("[^%.]+") do
		cur = cur and cur:FindFirstChild(name)
	end
	return cur
end

local function door(r: string): Model?
	local d = find("Doors." .. r)
	return if d and d:IsA("Model") then d else nil
end

local function petModel(): Model
	local pets = ReplicatedStorage:FindFirstChild("Assets")
	pets = pets and pets:FindFirstChild("Pets")
	local list = if pets then pets:GetChildren() else {}
	local src = list[math.random(1, math.max(#list, 1))]
	local m: Model
	if src and src:IsA("Model") then
		m = src:Clone()
	else
		m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Name = "Body"
		p.Size = Vector3.new(2.4, 2.4, 2.4)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(240, 200, 150)
		p.Parent = m
		m.PrimaryPart = p
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	return m
end

-- распаковка: коробка (редкость двери) на стенде → 2.4 с заряд → питомец (редкость/мутация)
local busyUnpack = false
local function unpack(doorRarity: string, rarity: string, mutation: string?)
	local stand = find("UnpackStand")
	if busyUnpack or not (stand and stand:IsA("BasePart")) then
		return
	end
	busyUnpack = true
	for _, c in stand:GetChildren() do
		if c:IsA("Model") then
			c:Destroy()
		end
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local lv = assets and assets:FindFirstChild("LootboxVariants")
	local src = lv and lv:FindFirstChild("Forest") and (lv :: any).Forest:FindFirstChild(doorRarity)
	if not (src and src:IsA("Model")) then
		busyUnpack = false
		return
	end
	local box = src:Clone()
	for _, d in box:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	box:PivotTo(stand.CFrame * CFrame.new(0, stand.Size.Y / 2, 0))
	box:SetAttribute("Door", doorRarity)
	box:SetAttribute("Kind", "Lootbox")
	box:SetAttribute("ReadyAt", workspace:GetServerTimeNow() + 2.4)
	box.Parent = stand
	Fx.TrackLootbox(box, "base")
	task.delay(2.6, function()
		local cf = box:GetPivot()
		Fx.UntrackLootbox(box)
		box:Destroy()
		local pet = petModel()
		local bcf, size = pet:GetBoundingBox()
		local target = cf.Position
		local shift = Vector3.new(target.X - bcf.Position.X, target.Y - (bcf.Position.Y - size.Y / 2) + 0.4, target.Z - bcf.Position.Z)
		pet:PivotTo(pet:GetPivot() + shift)
		pet:SetAttribute("Rarity", rarity)
		pet.Parent = stand
		Fx.Unpack(pet, rarity, mutation, true)
		task.delay(1.2, function()
			busyUnpack = false
		end)
	end)
end

local function myRoot(): BasePart?
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local ACTIONS: { [string]: () -> () } = {
	DoorOpen = function()
		for i, r in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
			local d = door(r)
			if d then
				Fx.DoorClose(d)
				task.delay(0.6 + i * 0.35, function()
					Fx.UntrackDoor(d)
					Fx.DoorOpen(d)
				end)
			end
		end
	end,
	PortalEnter = function()
		Fx.PortalEnter(player)
	end,
	PortalExit = function()
		Fx.PortalExit(player)
	end,
	GuardianWake = function()
		local g = find("Guardian")
		if g then
			Fx.GuardianWake(g)
			for i = 1, 6 do
				task.delay(1 + i * 0.36, function()
					Fx.GuardianStep(g)
				end)
			end
		end
	end,
	Caught = function()
		Fx.Caught(player)
	end,
	Safe = function()
		Fx.Safe(player)
	end,
	LootboxGrab = function()
		local b = find("Lootboxes.Legendary")
		Fx.LootboxGrab(player, b)
	end,
	UnpackCommon = function()
		unpack("Common", "Common", nil)
	end,
	UnpackRare = function()
		unpack("Rare", "Rare", nil)
	end,
	UnpackEpic = function()
		unpack("Epic", "Epic", nil)
	end,
	UnpackLegendary = function()
		unpack("Legendary", "Legendary", nil)
	end,
	UnpackMythic = function()
		unpack("Mythic", "Mythic", nil)
	end,
	UnpackGold = function()
		unpack("Epic", "Epic", "Gold")
	end,
	UnpackRainbow = function()
		unpack("Legendary", "Godly", "Rainbow")
	end,
	UnpackCrystal = function()
		unpack("Mythic", "Secret", "Crystal")
	end,
	Protect = function()
		protectOn = not protectOn
		local lb = find("Lootboxes")
		if lb then
			for _, m in lb:GetChildren() do
				Fx.Protect(m, protectOn)
			end
		end
	end,
	BatHit = function()
		local r = myRoot()
		if r then
			Fx.BatHit(r.Position, player, true)
		end
	end,
	ItemDrop = function()
		local pad = find("Pads.ItemDrop")
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		local src = assets and assets:FindFirstChild("Lootboxes") and (assets :: any).Lootboxes:FindFirstChild("Forest")
		if pad and pad:IsA("BasePart") and src then
			local m = src:Clone()
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			m:SetAttribute("Door", "Rare")
			m:PivotTo(pad.CFrame * CFrame.new(-6, 0.3, 0))
			m.Parent = root
			Fx.ItemDrop(m)
			task.delay(3, function()
				m:Destroy()
			end)
		end
	end,
	Coins = function()
		local pet = find("UnpackStand")
		local p = if pet and pet:IsA("BasePart") then pet.Position + Vector3.new(0, 2, 0) else nil
		if p then
			Fx.Coins(p, 10, player)
			local m = pet and pet:FindFirstChildWhichIsA("Model")
			if m then
				Fx.Income(m, 1250)
			end
		end
	end,
	Rebirth = function()
		Fx.Rebirth(player)
	end,
	Ambient = function()
		if root then
			root:SetAttribute("Ambient", not (root:GetAttribute("Ambient") == true))
		end
	end,
}

local ORDER = {
	"DoorOpen",
	"PortalEnter",
	"PortalExit",
	"LootboxGrab",
	"GuardianWake",
	"Caught",
	"Safe",
	"UnpackCommon",
	"UnpackRare",
	"UnpackEpic",
	"UnpackLegendary",
	"UnpackMythic",
	"UnpackGold",
	"UnpackRainbow",
	"UnpackCrystal",
	"Protect",
	"BatHit",
	"ItemDrop",
	"Coins",
	"Rebirth",
}

function Showcase.Play(name: string)
	local f = ACTIONS[name]
	if f then
		task.spawn(f)
	end
end

function Showcase.Start(fx: any)
	Fx = fx
	task.spawn(function()
		local sc = workspace:WaitForChild("_VfxShowcase", 20)
		if not sc then
			return
		end
		root = sc
		-- витрина стримится по частям (StreamingEnabled) — подхватываем, что появилось, раз в секунду
		local done: { [Instance]: boolean } = {}
		local function scan()
			for _, r in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
				local d = door(r)
				if d and not done[d] and d:FindFirstChild("Portal", true) then
					done[d] = true
					Fx.TrackDoor(d)
					Fx.DoorShowOpen(d)
				end
				local b = find("Lootboxes." .. r)
				if b and not done[b] and b:IsA("Model") and b.PrimaryPart then
					done[b] = true
					Fx.TrackLootbox(b, "showcase")
				end
			end
			local pads = sc:FindFirstChild("Pads")
			for _, pad in (if pads then pads:GetChildren() else {}) :: { Instance } do
				local prompt = pad:FindFirstChildWhichIsA("ProximityPrompt", true)
				if prompt and not done[prompt] then
					done[prompt] = true
					prompt.Triggered:Connect(function()
						if pad.Name == "AUTO" then
							auto = not auto
							return
						end
						Showcase.Play(pad.Name)
					end)
				end
			end
		end
		task.spawn(function()
			while sc.Parent do
				scan()
				task.wait(1)
			end
		end)
		while sc.Parent do
			if auto then
				for _, n in ORDER do
					if not auto then
						break
					end
					Showcase.Play(n)
					task.wait(if n:match("^Unpack") then 4.2 else 2.6)
				end
			end
			task.wait(0.5)
		end
	end)
end

return Showcase
