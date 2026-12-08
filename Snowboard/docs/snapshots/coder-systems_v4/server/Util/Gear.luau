--!strict
-- Gear (coder-systems v3): экипировка райдера на персонаже (сервер → видно всем). Используют CosmeticService
-- (живые персонажи) и PodiumService (статуи).
--   Слот → ReplicatedStorage.Assets.Gear.<Категория>.<Id> (Accessory; Gloves — Folder из Left/Right Accessory, надеваются обе).
--   Наши аксессуары помечены атрибутом SnowGear = слот. Чужие аксессуары аватара того же типа
--   (CosmeticConfig.SlotHides) на время снимаются и возвращаются, когда слот освобождается.
--   Ассета нет → слот тихо пропускается (один warn на Id).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CosmeticConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticConfig"))

local Gear = {}

local hidden: { [Model]: { [string]: { Accessory } } } = setmetatable({}, { __mode = "k" }) :: any
local warned: { [string]: boolean } = {}

local function asset(id: string): Instance?
	local it = CosmeticConfig.ById[id]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local root = assets and assets:FindFirstChild("Gear")
	local folder = root and it and root:FindFirstChild(CosmeticConfig.GearFolder[it.Slot] or "")
	local name = (it and it.Asset) or id
	local src = folder and folder:FindFirstChild(name) or (root and root:FindFirstChild(name, true))
	if not src and not warned[id] then
		warned[id] = true
		warn("[Gear] no asset ReplicatedStorage.Assets.Gear.*." .. name .. " — слот пропущен")
	end
	return src
end

local function accessories(src: Instance): { Accessory }
	local out = {}
	if src:IsA("Accessory") then
		table.insert(out, src)
	else
		for _, d in src:GetDescendants() do
			if d:IsA("Accessory") then
				table.insert(out, d)
			end
		end
	end
	return out
end

local function prepare(acc: Accessory)
	for _, d in acc:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CollisionGroup = "Rider"
		end
	end
end

-- Снять наши аксессуары слота и вернуть спрятанные аватарные.
local function clearSlot(char: Model, hum: Humanoid, slot: string)
	for _, d in char:GetChildren() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") == slot then
			d:Destroy()
		end
	end
	local h = hidden[char]
	if h and h[slot] then
		for _, acc in h[slot] do
			pcall(hum.AddAccessory, hum, acc)
		end
		h[slot] = nil
	end
end

local function hideAvatar(char: Model, slot: string)
	local types = CosmeticConfig.SlotHides[slot]
	if not types or #types == 0 then
		return
	end
	local h = hidden[char] or {}
	hidden[char] = h
	local list = h[slot] or {}
	h[slot] = list
	for _, d in char:GetChildren() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") == nil and table.find(types, d.AccessoryType) then
			table.insert(list, d)
			d.Parent = nil
		end
	end
end

-- equipped: слот → Id (лишние слоты, эффекты и доска игнорируются). Повторный вызов с тем же набором ничего не делает.
function Gear.Apply(char: Model, equipped: { [string]: string })
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	for _, slot in CosmeticConfig.RiderSlots do
		local want = equipped[slot] or ""
		if (char:GetAttribute("Gear_" .. slot) or "") ~= want then
			clearSlot(char, hum, slot)
			char:SetAttribute("Gear_" .. slot, want)
			local src = if want ~= "" then asset(want) else nil
			if src then
				hideAvatar(char, slot)
				for _, a in accessories(src) do
					local acc = a:Clone()
					acc:SetAttribute("SnowGear", slot)
					prepare(acc)
					local ok, err = pcall(hum.AddAccessory, hum, acc)
					if not ok then
						warn("[Gear] AddAccessory failed:", want, err)
						acc:Destroy()
					end
				end
			end
		end
	end
end

return Gear
