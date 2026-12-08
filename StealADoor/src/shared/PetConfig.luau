--!strict
-- PetConfig (coder-systems): 42 питомца GDD §6 (6 на мир: 4 базовой редкости + 2 на ступень выше), мутации,
-- формулы дохода/улучшения/продажи. Id = имя без пробелов (contracts.md), модель — ReplicatedStorage.Assets.Pets.<Id>.
-- Как добавить питомца: строка в Worlds[<мир>].Pets — код не трогать.
-- Все числа — [Решение coder, тюнит Daniil].
export type Pet = {
	Id: string,
	Name: string, -- текст игроку (англ.)
	World: string, -- "Forest".."Space" | "Exclusive"
	Rarity: string, -- RarityConfig
	Income: number, -- $/с на 1 уровне без мутации
	Weight: number, -- вес в розыгрыше лутбокса своего мира
	High: boolean, -- «старший» питомец мира (5–6): вес × удача двери × удача сервера
	Exclusive: boolean, -- за Robux: не участвует в перерождении, не выпадает из лутбоксов
}

local PetConfig = {}

-- Базовый доход по редкости, $/с. Множители ниже дают разброс внутри мира.
PetConfig.RarityIncome = {
	Common = 1,
	Uncommon = 3,
	Rare = 9,
	Epic = 28,
	Legendary = 90,
	Mythic = 300,
	Godly = 1000,
	Secret = 3500,
} :: { [string]: number }

-- Слоты 1–4 (базовая редкость) и 5–6 (старшая): множитель дохода и вес розыгрыша.
local BASE_MULT = { 1, 1.15, 1.3, 1.5 }
local BASE_WEIGHT = { 27, 24, 21, 18 }
local HIGH_MULT = { 1, 1.4 }
local HIGH_WEIGHT = { 7, 3 }

-- Порядок миров = порядок открытия (GDD §5). Id мира = имя шаблона ServerStorage.Worlds.<Id>.
PetConfig.Worlds = {
	{ Id = "Forest", Low = "Common", High = "Uncommon", Pets = { "Hedgehog", "Fox Cub", "Owlet", "Bunny", "Flower Deer", "Wood Dragon" } },
	{ Id = "Ice", Low = "Uncommon", High = "Rare", Pets = { "Penguin", "Arctic Fox", "Seal Pup", "Snow Owl", "Ice Wolf", "Frost Dragon" } },
	{ Id = "Desert", Low = "Rare", High = "Epic", Pets = { "Fennec", "Scarab", "Camel Calf", "Sand Lizard", "Golden Cobra", "Sphinx Cat" } },
	{ Id = "Volcano", Low = "Epic", High = "Legendary", Pets = { "Fire Salamander", "Magma Turtle", "Ember Cat", "Ash Bat", "Phoenix Chick", "Lava Dragon" } },
	{ Id = "Ocean", Low = "Legendary", High = "Mythic", Pets = { "Lantern Fish", "Baby Octopus", "Seahorse", "Shark Pup", "Narwhal", "Baby Kraken" } },
	{ Id = "SkyIslands", Low = "Mythic", High = "Godly", Pets = { "Cloud Puff", "Sky Ram", "Storm Hawk", "Pegasus Foal", "Thunder Griffin", "Sky Serpent" } },
	{ Id = "Space", Low = "Godly", High = "Secret", Pets = { "Space Cat", "Moon Bunny", "Star Jelly", "Robo Pup", "Comet Wolf", "Galaxy Dragon" } },
}

-- Эксклюзивы за Robux (витрина у конвейера, 3 шт., GDD §9/§18). [Открыто] имена/модели/доход — ЗАГЛУШКИ, решает Daniil.
-- Порядок = Showcase.Pedestal1..3 (через MonetizationConfig).
PetConfig.ExclusiveList = {
	{ Name = "Crystal Unicorn", Rarity = "Legendary", Income = 150 },
	{ Name = "Neon Unicorn", Rarity = "Mythic", Income = 450 },
	{ Name = "Crown Dragon", Rarity = "Godly", Income = 1500 },
}

PetConfig.List = {} :: { Pet }
PetConfig.ById = {} :: { [string]: Pet }
PetConfig.ByWorld = {} :: { [string]: { Pet } }

local function idOf(name: string): string
	return (name:gsub("%s+", ""))
end

local function add(p: Pet)
	assert(PetConfig.ById[p.Id] == nil, "[PetConfig] duplicate id " .. p.Id)
	table.insert(PetConfig.List, p)
	PetConfig.ById[p.Id] = p
	PetConfig.ByWorld[p.World] = PetConfig.ByWorld[p.World] or {}
	table.insert(PetConfig.ByWorld[p.World], p)
end

for _, w in PetConfig.Worlds do
	for i, name in w.Pets do
		local high = i > 4
		local rarity = if high then w.High else w.Low
		local mult = if high then HIGH_MULT[i - 4] else BASE_MULT[i]
		add({
			Id = idOf(name),
			Name = name,
			World = w.Id,
			Rarity = rarity,
			Income = math.floor(PetConfig.RarityIncome[rarity] * mult * 10 + 0.5) / 10,
			Weight = if high then HIGH_WEIGHT[i - 4] else BASE_WEIGHT[i],
			High = high,
			Exclusive = false,
		})
	end
end
for _, e in PetConfig.ExclusiveList do
	add({ Id = idOf(e.Name), Name = e.Name, World = "Exclusive", Rarity = e.Rarity, Income = e.Income, Weight = 0, High = false, Exclusive = true })
end

-- Мутации (GDD §6, [Решение lead]): шанс при распаковке и множитель дохода. "None" — без мутации.
PetConfig.Mutations = {
	{ Id = "Gold", Chance = 0.05, Mult = 2 },
	{ Id = "Rainbow", Chance = 0.015, Mult = 4 },
	{ Id = "Crystal", Chance = 0.005, Mult = 8 },
}
PetConfig.MutationMult = { None = 1 } :: { [string]: number }
for _, m in PetConfig.Mutations do
	PetConfig.MutationMult[m.Id] = m.Mult
end

-- Улучшение питомца (GDD §8): уровни 1..MaxLevel, доход × LevelMult, цена = доход 1 ур. × UpgradeSeconds × UpgradeGrowth^(L-1).
PetConfig.MaxLevel = 10
PetConfig.LevelIncomeStep = 0.3 -- +30 % базового дохода за уровень (10 ур. = ×3.7)
PetConfig.UpgradeSeconds = 60
PetConfig.UpgradeGrowth = 1.5
-- Продажа (освобождает место): текущий доход × SellSeconds. [Решение coder, в GDD нет — вопрос Daniil]
PetConfig.SellSeconds = 30

function PetConfig.LevelMult(level: number): number
	return 1 + PetConfig.LevelIncomeStep * (math.max(1, level) - 1)
end

-- Доход питомца, $/с (без множителя перерождений).
function PetConfig.Income(petId: string, level: number, mutation: string?): number
	local p = PetConfig.ById[petId]
	if not p then
		return 0
	end
	return p.Income * PetConfig.LevelMult(level) * (PetConfig.MutationMult[mutation or "None"] or 1)
end

-- Цена улучшения с level на level + 1; nil = максимальный уровень.
function PetConfig.UpgradeCost(petId: string, level: number): number?
	local p = PetConfig.ById[petId]
	if not p or level >= PetConfig.MaxLevel then
		return nil
	end
	return math.floor(p.Income * PetConfig.UpgradeSeconds * PetConfig.UpgradeGrowth ^ (level - 1))
end

function PetConfig.SellPrice(petId: string, level: number, mutation: string?): number
	return math.floor(PetConfig.Income(petId, level, mutation) * PetConfig.SellSeconds)
end

return PetConfig
