--!strict
-- BaseConfig (coder-systems): базы, места, этажи, защита, кража и бита (GDD §7).
-- Все числа без пометки [Утверждено] — [Решение coder, тюнит Daniil].
local BaseConfig = {}

BaseConfig.Count = 8 -- [Утверждено] 8 баз = 8 игроков
BaseConfig.StartSlots = 10 -- [Утверждено]
BaseConfig.SlotsPerFloor = 10 -- 11-е место открывает 2-й этаж [Утверждено]
BaseConfig.MaxSlots = 20 -- 2 этажа по 10

-- Цена места N (N = 11..MaxSlots): SlotBasePrice × SlotGrowth^(N - 11).
BaseConfig.SlotBasePrice = 2500
BaseConfig.SlotGrowth = 1.6

function BaseConfig.SlotPrice(slotNumber: number): number?
	if slotNumber <= BaseConfig.StartSlots or slotNumber > BaseConfig.MaxSlots then
		return nil
	end
	return math.floor(BaseConfig.SlotBasePrice * BaseConfig.SlotGrowth ^ (slotNumber - BaseConfig.StartSlots - 1))
end

function BaseConfig.FloorOf(slotNumber: number): number
	return math.floor((slotNumber - 1) / BaseConfig.SlotsPerFloor) + 1
end

-- Защита [Утверждено]: 30 с при входе; кнопка 60 с, +10 с за перерождение, +10 с VIP.
BaseConfig.Protection = {
	JoinSeconds = 30,
	ButtonSeconds = 60,
	PerRebirth = 10,
	Vip = 10,
	ButtonRange = 14, -- studs: LockBase с UI работает только рядом с LockButton (если кнопка построена)
}

-- Кража и бита.
BaseConfig.Steal = {
	ThiefSpeedMult = 0.88, -- вор медленнее на 12 % [Утверждено 10–15 %]
	PromptHold = 0.6, -- с, удержание «Steal» (ProximityPrompt)
	PromptDistance = 9, -- studs
	DeliverTick = 0.2, -- с, проверка «донёс до своей базы»
	DropReturnSeconds = 25, -- выпавший предмет сам возвращается владельцу, если его никто не подобрал
	CarryHeight = 3.2, -- studs над головой
	BatCooldown = 1.1, -- с
	BatRange = 8, -- studs до цели
	BatMinDot = 0.2, -- цель перед игроком (cos угла)
	RagdollSeconds = 1.1, -- [Утверждено ~1 с]
	BatImpulse = 55, -- сила отброса (studs/с)
	DropScatter = 4, -- studs, куда отлетает выпавший предмет
}

-- Модель-заглушка предмета (пока 3d не сделал Assets.Pets/Lootboxes): размер куба, studs.
BaseConfig.PlaceholderSize = Vector3.new(2.6, 2.6, 2.6)

return BaseConfig
