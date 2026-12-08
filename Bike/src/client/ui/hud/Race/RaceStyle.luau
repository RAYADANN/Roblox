--!nonstrict
-- RaceStyle (ui play-race 14.11): race look + data access shared by the PLAY → RACE tab, the race HUD, the results and
-- the pad billboards. Colours of places (gold / silver / bronze / rest), ordinals, time formats, and a nil-safe adapter
-- over the race API of docs/contracts.md «Race» (coder-systems 14.11): Bridge.Run.Race (= RunClient.Race), Bridge.Cfg.Race
-- (= Shared.RaceConfig, optional), PlayerDataSync.race = {races, wins, podiums, bestTime}. Everything is nil-safe: the UI
-- works (and the stories run) before / without the race code.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = script.Parent.Parent.Parent
local Theme = require(ui.Theme)
local Bridge = require(ui.Bridge)

local rgb = Color3.fromRGB

local R = {}

R.Place = {
	[1] = { fill = Theme.Hud.Gold.fill, edge = Theme.Hud.Gold.edge, text = rgb(255, 214, 80) },
	[2] = { fill = { rgb(250, 252, 255), rgb(205, 214, 232), rgb(150, 160, 186) }, edge = rgb(50, 56, 80), text = rgb(222, 230, 245) },
	[3] = { fill = { rgb(255, 205, 160), rgb(230, 146, 86), rgb(170, 92, 44) }, edge = rgb(80, 36, 12), text = rgb(244, 160, 100) },
	rest = { fill = Theme.Hud.Dark.fill, edge = rgb(255, 255, 255), text = rgb(255, 255, 255) },
}
function R.PlaceLook(p: number?)
	return R.Place[p or 0] or R.Place.rest
end

function R.Ordinal(n: number): string
	local m100 = n % 100
	if m100 >= 11 and m100 <= 13 then
		return n .. "th"
	end
	local m10 = n % 10
	return n .. (if m10 == 1 then "st" elseif m10 == 2 then "nd" elseif m10 == 3 then "rd" else "th")
end
function R.Suffix(n: number): string
	return string.sub(R.Ordinal(n), #tostring(n) + 1)
end

-- 72.4 → "1:12.4"; 9.25 → "0:09.2"
function R.Time(t: number?): string
	if not t then
		return "--:--.-"
	end
	t = math.max(0, t)
	local m = math.floor(t / 60)
	return ("%d:%04.1f"):format(m, t - m * 60)
end
-- seconds until the start of a pad: 3 → "0:03"
function R.Clock(sec: number): string
	sec = math.max(0, math.ceil(sec))
	return ("%d:%02d"):format(sec // 60, sec % 60)
end
-- gap to the leader: "+1.4" / "+1:02.0"
function R.Gap(g: number): string
	if g >= 60 then
		return "+" .. R.Time(g)
	end
	return ("+%.1f"):format(g)
end

-- ── data (nil-safe) ─────────────────────────────────────────────────────────────────────────────────────────
local function cfg()
	return Bridge.Cfg and Bridge.Cfg.Race
end

-- GDD «RACE»: 2 pads — QUICK RACE (up to 6) and BIG RACE (up to 10), bots fill up to 4 riders
R.DefaultPads = {
	{ Id = "Quick", Name = "QUICK RACE", Max = 6 },
	{ Id = "Big", Name = "BIG RACE", Max = 10 },
}
-- → { { Id, Name, Max } } (RaceConfig.Pads: Id / Label|Name / Size|Max, list or map by id)
function R.Pads()
	local c = cfg()
	local src = c and c.Pads
	if not src then
		return R.DefaultPads
	end
	local out = {}
	for k, p in src do
		if type(p) == "table" then
			table.insert(out, {
				Id = p.Id or p.Pad or (if type(k) == "string" then k else tostring(k)),
				Name = p.Label or p.Name or string.upper(tostring(p.Id or k)) .. " RACE",
				Max = p.Size or p.Max or p.MaxPlayers or 6,
			})
		end
	end
	table.sort(out, function(a, b)
		return a.Max < b.Max
	end)
	return if #out > 0 then out else R.DefaultPads
end
function R.MinRiders(): number
	local c = cfg()
	return (c and (c.MinRiders or c.MinRacers or c.MinPlayers)) or 4
end
function R.Gates(): number?
	local c = cfg()
	local g = c and (c.Gates or c.GateCount)
	if type(g) == "table" then
		return #g
	end
	return g
end
-- { { place, cash, xp } } (last row may be { from = 4, cash, xp } = «4th+») or nil when RaceConfig has none
function R.Rewards()
	local c = cfg()
	local list = c and c.Rewards
	if not list then
		return nil
	end
	local out = {}
	for i, r in list do
		if type(r) == "table" then
			table.insert(out, { place = r.Place or i, cash = r.Cash or 0, xp = r.XP or r.Xp or 0, from = r.From })
		end
	end
	return if #out > 0 then out else nil
end
-- player's race stats (PlayerDataSync.race): { races, wins, podiums, bestTime } or nil
function R.Stats()
	local d = Bridge.Store and Bridge.Store.Data
	return d and d.race
end
-- RunClient.Race or nil
function R.Api()
	return Bridge.Run and Bridge.Run.Race
end
-- a race is on for me: RunClient.Race.Active() or the player attribute Mode == "Race" (RideHud hides its run Cash /
-- progress bar, UiRoot skips the normal Results window)
function R.Active(): boolean
	local api = R.Api()
	if api and api.Active then
		local ok, v = pcall(api.Active)
		if ok and v then
			return true
		end
	end
	local lp = game:GetService("Players").LocalPlayer
	return lp ~= nil and lp:GetAttribute("Mode") == "Race"
end
-- FIND RACE → RunClient.Race.GoToPads(pad?) (move to the pads). Returns false when the API is missing.
function R.FindRace(padId: string?): boolean
	local rc = R.Api()
	if rc and rc.GoToPads then
		rc.GoToPads(padId)
		return true
	end
	return false
end
-- a signal of RunClient.Race by its contract name (or the older name in RunClient's comment), nil if missing
function R.Signal(...)
	local rc = R.Api()
	if not rc then
		return nil
	end
	for _, n in { ... } do
		local s = rc[n]
		if type(s) == "table" and s.Connect then
			return s
		end
	end
	return nil
end

return R
