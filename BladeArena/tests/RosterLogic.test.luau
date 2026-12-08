--!strict
local RosterLogic = require("../src/shared/match/RosterLogic")

return {
	["new: 8 ботов, 0 игроков"] = function(expect)
		local r = RosterLogic.new(8)
		expect(RosterLogic.count(r, "bot")).toEqual(8)
		expect(RosterLogic.count(r, "player")).toEqual(0)
		expect(#RosterLogic.botIds(r)).toEqual(8)
	end,
	["addPlayer: вытесняет бота, всего всегда 8"] = function(expect)
		local r = RosterLogic.new(8)
		local slot, replaced = RosterLogic.addPlayer(r, 101)
		expect(slot).toEqual(1)
		expect(replaced).toEqual(1)
		expect(RosterLogic.count(r, "bot")).toEqual(7)
		expect(RosterLogic.count(r, "player")).toEqual(1)
		expect(RosterLogic.findBot(r, 1)).toEqual(nil)
	end,
	["addPlayer: выбирает бота с меньшей ценой"] = function(expect)
		local r = RosterLogic.new(8)
		local _, replaced = RosterLogic.addPlayer(r, 101, function(botId)
			return if botId == 5 then 0 else 10
		end)
		expect(replaced).toEqual(5)
	end,
	["addPlayer: повторный вход не вытесняет второго бота"] = function(expect)
		local r = RosterLogic.new(8)
		RosterLogic.addPlayer(r, 101)
		local slot, replaced = RosterLogic.addPlayer(r, 101)
		expect(slot).toEqual(1)
		expect(replaced).toEqual(nil)
		expect(RosterLogic.count(r, "bot")).toEqual(7)
	end,
	["removePlayer: бот возвращается с новым id"] = function(expect)
		local r = RosterLogic.new(8)
		RosterLogic.addPlayer(r, 101)
		local slot, botId, waiting = RosterLogic.removePlayer(r, 101)
		expect(slot).toEqual(1)
		expect(botId).toEqual(9)
		expect(waiting).toEqual(nil)
		expect(RosterLogic.count(r, "bot")).toEqual(8)
		expect(RosterLogic.findBot(r, 9)).toEqual(1)
	end,
	["removePlayer: неизвестный игрок — ничего"] = function(expect)
		local r = RosterLogic.new(8)
		local slot = RosterLogic.removePlayer(r, 999)
		expect(slot).toEqual(nil)
		expect(RosterLogic.count(r, "bot")).toEqual(8)
	end,
	["полный сервер: 8 игроков, 0 ботов; 9-й в overflow"] = function(expect)
		local r = RosterLogic.new(8)
		for i = 1, 8 do
			RosterLogic.addPlayer(r, i)
		end
		expect(RosterLogic.count(r, "bot")).toEqual(0)
		local slot, replaced = RosterLogic.addPlayer(r, 9)
		expect(slot).toEqual(nil)
		expect(replaced).toEqual(nil)
		expect(#r.overflow).toEqual(1)
	end,
	["overflow: при выходе игрока ожидающий занимает место, бот не появляется"] = function(expect)
		local r = RosterLogic.new(2)
		RosterLogic.addPlayer(r, 1)
		RosterLogic.addPlayer(r, 2)
		RosterLogic.addPlayer(r, 3)
		local slot, botId, waiting = RosterLogic.removePlayer(r, 1)
		expect(slot).toEqual(1)
		expect(botId).toEqual(nil)
		expect(waiting).toEqual(3)
		expect(RosterLogic.findPlayer(r, 3)).toEqual(1)
		expect(RosterLogic.count(r, "bot")).toEqual(0)
	end,
	["вход/выход по кругу: всегда capacity участников"] = function(expect)
		local r = RosterLogic.new(8)
		for i = 1, 20 do
			RosterLogic.addPlayer(r, i)
			if i % 3 == 0 then
				RosterLogic.removePlayer(r, i - 1)
			end
			expect(RosterLogic.count(r, "bot") + RosterLogic.count(r, "player")).toEqual(8)
		end
	end,
}
