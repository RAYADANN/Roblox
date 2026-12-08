--!strict
-- MonetizationConfig (coder-systems): товары за Robux (GDD §9). Id = 0 — ЗАГЛУШКА: Daniil создаёт товары в Creator Hub
-- и вписывает Id. При Id = 0 в Studio покупка выдаётся бесплатно (тест), в живой игре кнопка ничего не делает.
-- Цены — [Открыто] у Daniil, числа ниже — ориентир для витрины (Robux).
export type Item = {
	Key: string, -- ключ для RobuxPurchase.key
	Kind: "Pass" | "Product",
	Id: number,
	Price: number, -- для подписи на кнопке; реальная цена — в Creator Hub
	Pet: string?, -- эксклюзивный питомец (PetConfig.Id)
	Speed: number?, -- Speed Shop: сколько стата Speed добавить
}

local MonetizationConfig = {}

MonetizationConfig.List = {
	{ Key = "SpeedX2", Kind = "Pass", Id = 0, Price = 149 }, -- [Утверждено] x2 прирост на беговой дорожке
	{ Key = "VIP", Kind = "Pass", Id = 0, Price = 299 }, -- +10 с защиты (атрибут игрока Vip). VIP-двери нет (GDD §18)
	{ Key = "ServerLuck", Kind = "Product", Id = 0, Price = 199 }, -- x2 удача всему серверу, имя покупателя видно всем
	{ Key = "SkipUnpack", Kind = "Product", Id = 0, Price = 29 }, -- мгновенная распаковка одного лутбокса
	-- Эксклюзивы: порядок = Showcase.Pedestal1..3 (GDD §18).
	{ Key = "Pet.CrystalUnicorn", Kind = "Product", Id = 0, Price = 249, Pet = "CrystalUnicorn" },
	{ Key = "Pet.NeonUnicorn", Kind = "Product", Id = 0, Price = 499, Pet = "NeonUnicorn" },
	{ Key = "Pet.CrownDragon", Kind = "Product", Id = 0, Price = 999, Pet = "CrownDragon" },
	-- Speed Shop (GDD §15): паки стата Speed. Ключ "Speed.<размер>".
	{ Key = "Speed.150K", Kind = "Product", Id = 0, Price = 49, Speed = 150_000 },
	{ Key = "Speed.1M", Kind = "Product", Id = 0, Price = 129, Speed = 1_000_000 },
	{ Key = "Speed.10M", Kind = "Product", Id = 0, Price = 349, Speed = 10_000_000 },
	{ Key = "Speed.100M", Kind = "Product", Id = 0, Price = 899, Speed = 100_000_000 },
	{ Key = "Speed.1B", Kind = "Product", Id = 0, Price = 1999, Speed = 1_000_000_000 },
} :: { Item }

MonetizationConfig.ByKey = {} :: { [string]: Item }
for _, it in MonetizationConfig.List do
	MonetizationConfig.ByKey[it.Key] = it
end

-- x2 Luck сервера: длительность покупки (продлевается при повторной), множитель весов старших питомцев и мутаций.
MonetizationConfig.ServerLuck = { Seconds = 15 * 60, Mult = 2 }

return MonetizationConfig
