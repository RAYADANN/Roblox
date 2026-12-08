--!strict
-- Юнит-тест логики Loadout (владение / надеть / купить / починка сохранения).
local LoadoutLogic = require("../src/shared/loadout/LoadoutLogic")

local ITEMS = {
	Kunai = { id = "Kunai", default = true, source = { kind = "Shop", coins = 0, gems = 0 } },
	Hunter = { id = "Hunter", source = { kind = "Shop", coins = 2500, gems = 25 } },
	Tanto = { id = "Tanto", source = { kind = "Case" } },
	["Kunai@Grave"] = { id = "Kunai@Grave", knife = "Kunai", source = { kind = "Shop", coins = 2500, gems = 25 } },
}
local function lookup(_kind: string, id: string): any
	return (ITEMS :: any)[id]
end
local function fresh(): any
	return { knife = "Kunai", skin = "QuartzWhite", killFx = "Default", owned = { Knife = {}, Skin = {}, KillFx = {} } }
end

return {
	["isOwned: предмет по умолчанию всегда куплен"] = function(expect)
		expect(LoadoutLogic.isOwned(fresh(), "Knife", ITEMS.Kunai)).toBe(true)
		expect(LoadoutLogic.isOwned(fresh(), "Knife", ITEMS.Hunter)).toBe(false)
	end,
	["equip: некупленный нельзя, купленный можно"] = function(expect)
		local d = fresh()
		local ok, why = LoadoutLogic.equip(d, "Knife", ITEMS.Hunter)
		expect(ok).toBe(false)
		expect(why).toEqual("locked")
		d.owned.Knife.Hunter = true
		expect((LoadoutLogic.equip(d, "Knife", ITEMS.Hunter))).toBe(true)
		expect(d.knife).toEqual("Hunter")
	end,
	["equip: ownsAll (Studio) открывает всё"] = function(expect)
		local d = fresh()
		expect((LoadoutLogic.equip(d, "Knife", ITEMS.Tanto, true))).toBe(true)
		expect(d.knife).toEqual("Tanto")
	end,
	["buy: монеты списываются, предмет куплен"] = function(expect)
		local d = fresh()
		local w = { coins = 3000, gems = 0 }
		local ok, _, price = LoadoutLogic.buy(d, w, "Knife", ITEMS.Hunter, false)
		expect(ok).toBe(true)
		expect(price).toEqual(2500)
		expect(w.coins).toEqual(500)
		expect(d.owned.Knife.Hunter).toBe(true)
	end,
	["buy: не хватает гемов"] = function(expect)
		local d = fresh()
		local w = { coins = 0, gems = 10 }
		local ok, why = LoadoutLogic.buy(d, w, "Knife", ITEMS.Hunter, true)
		expect(ok).toBe(false)
		expect(why).toEqual("funds")
		expect(w.gems).toEqual(10)
	end,
	["buy: кейсовый предмет не продаётся"] = function(expect)
		local ok, why = LoadoutLogic.buy(fresh(), { coins = 99999, gems = 999 }, "Knife", ITEMS.Tanto, false)
		expect(ok).toBe(false)
		expect(why).toEqual("notForSale")
	end,
	["sanitize: неизвестный выбор → по умолчанию"] = function(expect)
		local d = fresh()
		d.knife = "Nope"
		LoadoutLogic.sanitize(d, { Knife = "Kunai", Skin = "QuartzWhite", KillFx = "Default" }, lookup)
		expect(d.knife).toEqual("Kunai")
	end,
	["skins: скин свой у каждого ножа, KnifeSkin = имя"] = function(expect)
		local d = fresh()
		d.owned.Skin["Kunai@Grave"] = true
		d.owned.Knife.Hunter = true
		expect((LoadoutLogic.equip(d, "Skin", ITEMS["Kunai@Grave"]))).toBe(true)
		expect(d.skin).toEqual("Kunai@Grave")
		expect(LoadoutLogic.skinName(d.skin)).toEqual("Grave")
		LoadoutLogic.equip(d, "Knife", ITEMS.Hunter)
		expect(d.skin).toEqual("Hunter") -- у Hunter скина нет → базовая модель
		expect(LoadoutLogic.skinName(d.skin)).toEqual("")
		LoadoutLogic.equip(d, "Knife", ITEMS.Kunai)
		expect(d.skin).toEqual("Kunai@Grave") -- вернулся к Kunai — скин на месте
	end,
	["skins: некупленный скин не надеть; sanitize чистит старое"] = function(expect)
		local d = fresh()
		local ok, why = LoadoutLogic.equip(d, "Skin", ITEMS["Kunai@Grave"])
		expect(ok).toBe(false)
		expect(why).toEqual("locked")
		d.skins = { Kunai = "QuartzWhite" }
		LoadoutLogic.sanitize(d, { Knife = "Kunai", Skin = "Kunai", KillFx = "Default" }, lookup)
		expect(d.skin).toEqual("Kunai")
		expect(d.skins.Kunai).toBe(nil)
	end,
}
