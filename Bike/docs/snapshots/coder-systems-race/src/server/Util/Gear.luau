--!strict
-- Gear (coder-systems v3): экипировка райдера на персонаже (сервер → видно всем). Используют CosmeticService
-- (живые персонажи) и PodiumService (статуи).
--   Слот → ReplicatedStorage.Assets.Gear.<Категория>.<Id> (Accessory; Gloves — Folder из Left/Right Accessory, надеваются обе).
--   Наши аксессуары помечены атрибутом SnowGear = слот. Аксессуары аватара (шапки/волосы/лицо) НЕ трогаем: наши вещи
--   надеваются поверх (v4 hats). Скрытие аватарных шапок — опция игрока «Hide Hats», клиент: client/HatHide.client.luau.
--   Слот Head садится поверх шляпы/волос аватара: Shared/HeadFit поднимает (и при широкой шляпе чуть расширяет) наш
--   предмет по bounding box аватарных аксессуаров головы; догрузились аксессуары аватара позже — предмет пересаживается.
--   Ассета нет → слот тихо пропускается (один warn на Id).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CosmeticConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CosmeticConfig"))
local HeadFit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HeadFit"))

local Gear = {}

local warned: { [string]: boolean } = {}
local hooked: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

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

-- Снять наши аксессуары слота.
local function clearSlot(char: Model, hum: Humanoid, slot: string)
	for _, d in char:GetChildren() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") == slot then
			d:Destroy()
		end
	end
end

local function mount(char: Model, hum: Humanoid, slot: string, id: string)
	local src = if id ~= "" then asset(id) else nil
	if not src then
		return
	end
	for _, a in accessories(src) do
		local acc = a:Clone()
		acc:SetAttribute("SnowGear", slot)
		prepare(acc)
		if slot == "Head" then
			HeadFit.Prepare(char, acc)
		end
		local ok, err = pcall(hum.AddAccessory, hum, acc)
		if not ok then
			warn("[Gear] AddAccessory failed:", id, err)
			acc:Destroy()
		end
	end
end

-- Пересадить головной предмет (аксессуары аватара догрузились / сварка встала на место).
local function refit(char: Model, hum: Humanoid)
	local id = char:GetAttribute("Gear_Head")
	if char.Parent and type(id) == "string" and id ~= "" then
		clearSlot(char, hum, "Head")
		mount(char, hum, "Head", id)
	end
end

-- Аксессуары аватара догружаются после спавна (и после нашего Apply) → пересадить головной предмет поверх них.
local function hook(char: Model, hum: Humanoid)
	if hooked[char] then
		return
	end
	hooked[char] = true
	local pending = false
	char.ChildAdded:Connect(function(d)
		if not (d:IsA("Accessory") and d:GetAttribute("SnowGear") == nil) or pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			refit(char, hum)
		end)
	end)
end

-- equipped: слот → Id (лишние слоты, эффекты и доска игнорируются). Повторный вызов с тем же набором ничего не делает.
function Gear.Apply(char: Model, equipped: { [string]: string })
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	hook(char, hum)
	for _, slot in CosmeticConfig.RiderSlots do
		local want = equipped[slot] or ""
		if (char:GetAttribute("Gear_" .. slot) or "") ~= want then
			clearSlot(char, hum, slot)
			char:SetAttribute("Gear_" .. slot, want)
			mount(char, hum, slot, want)
			if slot == "Head" and want ~= "" then
				-- HeadFit мерит шляпу лучами по текущим позициям; через шаг сварки аватара точно на месте
				task.delay(HeadFit.REFIT_DELAY, function()
					if char:GetAttribute("Gear_Head") == want then
						refit(char, hum)
					end
				end)
			end
		end
	end
end

return Gear
