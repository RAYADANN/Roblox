--!strict
-- Данные для stories Loadout: как у игрока в RA на кадрах (часть куплена, надеты дефолтные).

local LoadoutState = require(script.Parent.LoadoutState)
local LoadoutTypes = require(script.Parent.LoadoutTypes)

local MockLoadout = {}

function MockLoadout.state(kind: LoadoutTypes.Kind?, preview: string?): LoadoutTypes.State
	local s = LoadoutState.initial()
	s.open = true
	s.kind = kind or "Knife"
	s.coins = 1835
	s.gems = 0
	s.owned = { Knife = { Tactical = true }, Skin = { ["Kunai@Grave"] = true }, KillFx = {} }
	if preview then
		s.preview[s.kind] = preview
	end
	return s
end

function MockLoadout.actions(setState: ((fn: (LoadoutTypes.State) -> LoadoutTypes.State) -> ())?): LoadoutTypes.Actions
	local function log(name: string)
		return function(...)
			print("[loadout story]", name, ...)
		end
	end
	local function upd(fn: (LoadoutTypes.State) -> ())
		if setState then
			setState(function(old)
				local n = table.clone(old)
				n.preview = table.clone(old.preview)
				n.filter = table.clone(old.filter)
				n.equipped = table.clone(old.equipped)
				fn(n)
				n.seq += 1
				return n
			end)
		end
	end
	return {
		close = log("close"),
		setKind = function(kind)
			upd(function(s)
				s.kind = kind
			end)
		end,
		cycleKind = function(dir)
			upd(function(s)
				s.kind = LoadoutState.cycleKind(s.kind, dir)
			end)
		end,
		setFilter = function(f)
			upd(function(s)
				s.filter[s.kind] = f
			end)
		end,
		select = function(id)
			upd(function(s)
				s.preview[s.kind] = id
				local set = s.owned[s.kind]
				if (set and set[id]) or id == s.equipped[s.kind] then
					s.equipped[s.kind] = id
				end
			end)
		end,
		buy = log("buy") :: any,
		openCases = log("openCases"),
		addCurrency = log("addCurrency"),
		dock = log("dock") :: any,
		replay = log("replay"),
		zoom = log("zoom") :: any,
		setPreviewRect = function() end,
	}
end

return MockLoadout
