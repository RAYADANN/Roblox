--!strict
-- Systems/WorldPrompts (coder-systems): клиентские промпты лобби (builder v2). Создаются локально (открытие окна —
-- только клиент; покупки всё равно проверяет сервер). Раз в 2 с досоздаются (StreamingEnabled может выгрузить части).
--   Lobby.Shops.<SpeedShop|TrailsShop|RobuxShop>.PromptAnchor → "Open" → Systems.ShopRequested(shopName)
--   Lobby.Showcase.Pedestal<i> → "Buy" → Systems.Buy(i-й эксклюзив MonetizationConfig) (нет товара — промпта нет);
--     модель питомца Assets.Pets.<Id> ставится на Pedestal<i>.PetPoint (нет модели/точки — ничего). VIP-двери нет (GDD §18).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local PetConfig = require(Shared:WaitForChild("PetConfig"))

local WorldPrompts = {}

local NAME = "SystemsPrompt"

local function ensure(holder: Instance?, action: string, object: string, onTrigger: () -> ()): ProximityPrompt?
	if not holder or not holder:IsA("BasePart") then
		return nil
	end
	local existing = holder:FindFirstChild(NAME)
	if existing and existing:IsA("ProximityPrompt") then
		return existing
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = NAME
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.Triggered:Connect(onTrigger)
	p.Parent = holder
	return p
end

-- Эксклюзивы витрины по порядку списка MonetizationConfig (Pedestal1 = первый).
local function exclusives(): { MonetizationConfig.Item }
	local out = {}
	for _, it in MonetizationConfig.List do
		if it.Pet then
			table.insert(out, it)
		end
	end
	return out
end

-- Локальная модель питомца на витрине (заякорена, без коллизий), одна на пьедестал.
local function showPet(pedestal: Instance?, petId: string)
	local point = pedestal and pedestal:FindFirstChild("PetPoint")
	if not point or not (point:IsA("BasePart") or point:IsA("Attachment")) or point:FindFirstChild("ShowcasePet") then
		return
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local pets = assets and assets:FindFirstChild("Pets")
	local src = pets and pets:FindFirstChild(petId)
	if not src or not src:IsA("Model") then
		return
	end
	local m = src:Clone()
	m.Name = "ShowcasePet"
	-- Риг (3d-B): якорим только HumanoidRootPart, части на Motor6D свободны — idle играет.
	local hrp = m:FindFirstChild("HumanoidRootPart")
	local rig = hrp ~= nil and hrp:IsA("BasePart")
	if rig then
		m.PrimaryPart = hrp :: BasePart
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = not rig or d == hrp
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	local _, size = m:GetBoundingBox()
	local cf = if point:IsA("Attachment") then point.WorldCFrame else (point :: BasePart).CFrame
	m:PivotTo(cf * CFrame.new(0, size.Y / 2, 0))
	m.Parent = point
	-- Idle в цикле: Assets.Anims.Pet<Id>Idle или PetIdle (локально — модель клиентская).
	local anims = assets and assets:FindFirstChild("Anims")
	local anim = anims and (anims:FindFirstChild("Pet" .. petId .. "Idle") or anims:FindFirstChild("PetIdle"))
	local animator = m:FindFirstChildWhichIsA("Animator", true)
	if anim and anim:IsA("Animation") and animator then
		local ok, track = pcall(animator.LoadAnimation, animator, anim)
		if ok and track then
			track.Looped = true
			track:Play(0.2)
		end
	end
end

local function refresh(systems: any)
	local lobby = workspace:FindFirstChild("Lobby")
	if not lobby then
		return
	end
	local shops = lobby:FindFirstChild("Shops")
	if shops then
		for _, shop in shops:GetChildren() do
			local name = shop.Name
			ensure(shop:FindFirstChild("PromptAnchor"), "Open", tostring(shop:GetAttribute("Shop") or name), function()
				systems.ShopRequested:Fire(name)
			end)
		end
	end
	local showcase = lobby:FindFirstChild("Showcase")
	if showcase then
		for i, it in exclusives() do
			local pet = PetConfig.ById[it.Pet :: string]
			local pedestal = showcase:FindFirstChild("Pedestal" .. i)
			ensure(pedestal, "Buy", if pet then pet.Name else it.Key, function()
				systems.Buy(it.Key)
			end)
			showPet(pedestal, it.Pet :: string)
		end
	end
end

function WorldPrompts.Start(systems: any)
	task.spawn(function()
		while true do
			refresh(systems)
			task.wait(2)
		end
	end)
end

return WorldPrompts
