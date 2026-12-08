--!strict
-- RarityConfig (coder-systems): редкости питомцев и дверей. Порядок = ценность (индекс растёт).
-- Цвета — черновые для ui/vfx (финал по стиль-гайду). Числа баланса — [Решение coder, тюнит Daniil].
export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Godly" | "Secret"
export type DoorRarity = "Common" | "Rare" | "Epic" | "Legendary" | "Mythic"

export type Info = {
	Id: Rarity,
	Order: number, -- 1..8
	Color: Color3,
	Announce: boolean, -- распаковку видит весь сервер (ServerAnnouncement, GDD §6)
}

local RarityConfig = {}

RarityConfig.List = {
	{ Id = "Common", Order = 1, Color = Color3.fromRGB(185, 190, 200), Announce = false },
	{ Id = "Uncommon", Order = 2, Color = Color3.fromRGB(90, 210, 110), Announce = false },
	{ Id = "Rare", Order = 3, Color = Color3.fromRGB(70, 150, 255), Announce = false },
	{ Id = "Epic", Order = 4, Color = Color3.fromRGB(175, 90, 255), Announce = false },
	{ Id = "Legendary", Order = 5, Color = Color3.fromRGB(255, 185, 40), Announce = true },
	{ Id = "Mythic", Order = 6, Color = Color3.fromRGB(255, 70, 110), Announce = true },
	{ Id = "Godly", Order = 7, Color = Color3.fromRGB(255, 240, 120), Announce = true },
	{ Id = "Secret", Order = 8, Color = Color3.fromRGB(20, 20, 30), Announce = true },
} :: { Info }

RarityConfig.ById = {} :: { [string]: Info }
for _, r in RarityConfig.List do
	RarityConfig.ById[r.Id] = r
end

-- Редкости дверей (GDD §3). Luck — множитель веса «старших» питомцев мира (5–6) при распаковке лутбокса
-- из двери этой редкости: та же Forest из Rare-двери щедрее, чем из Common. [Решение coder, тюнит Daniil]
RarityConfig.Doors = { "Common", "Rare", "Epic", "Legendary", "Mythic" } :: { DoorRarity }
RarityConfig.DoorLuck = {
	Common = 1,
	Rare = 1.35,
	Epic = 1.7,
	Legendary = 2.1,
	Mythic = 2.6,
} :: { [string]: number }

-- Время распаковки лутбокса по редкости двери, секунды (GDD §6: дольше для редких). [Решение coder, тюнит Daniil]
RarityConfig.UnpackSeconds = {
	Common = 20,
	Rare = 60,
	Epic = 180,
	Legendary = 480,
	Mythic = 900,
} :: { [string]: number }

function RarityConfig.Order(id: string): number
	local r = RarityConfig.ById[id]
	return if r then r.Order else 0
end

function RarityConfig.IsDoor(id: string): boolean
	return RarityConfig.DoorLuck[id] ~= nil
end

return RarityConfig
