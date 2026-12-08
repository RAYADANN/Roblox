--!strict
-- PlaytimeConfig (progression, 11.11 — GDD «Решения Daniil 11.11 12:06» п.2): награды за время в игре, перенос Kart
-- (PlaytimeRewardsConfig + Logic). Отличия Snowboard: Cash вместо Bucks, кейсы CosmeticConfig (Gear / Style), часы
-- копятся за ДЕНЬ (сброс 00:00 UTC вместе с заданиями — у Kart за всё время, а «за сессию» = бесконечные награды
-- перезаходом), забирать можно любую готовую (у Kart — строго по порядку).
local PlaytimeConfig = {}

export type Slot = { id: string, min: number, kind: "Cash" | "Case", amount: number?, caseId: string? }

PlaytimeConfig.Slots = {
	{ id = "p1", min = 1, kind = "Cash", amount = 300 },
	{ id = "p2", min = 3, kind = "Cash", amount = 500 },
	{ id = "p3", min = 6, kind = "Case", caseId = "Gear" },
	{ id = "p4", min = 10, kind = "Cash", amount = 1000 },
	{ id = "p5", min = 15, kind = "Cash", amount = 1500 },
	{ id = "p6", min = 20, kind = "Case", caseId = "Style" },
	{ id = "p7", min = 30, kind = "Cash", amount = 2500 },
	{ id = "p8", min = 40, kind = "Cash", amount = 3500 },
	{ id = "p9", min = 50, kind = "Case", caseId = "Gear" },
	{ id = "p10", min = 60, kind = "Cash", amount = 5000 },
	{ id = "p11", min = 90, kind = "Cash", amount = 8000 },
	{ id = "p12", min = 120, kind = "Case", caseId = "Style" },
} :: { Slot }

PlaytimeConfig.SaveEvery = 10 -- с: часы пишутся в профиль (без PlayerDataSync)
PlaytimeConfig.SyncEvery = 30 -- с: PlaytimeState клиенту (между ними клиент дорисовывает сам)

local byId: { [string]: Slot } = {}
for _, s in PlaytimeConfig.Slots do
	byId[s.id] = s
end
function PlaytimeConfig.Get(id: string): Slot?
	return byId[id]
end

-- секунды на момент now (seconds — на момент at)
function PlaytimeConfig.Played(seconds: number, at: number, now: number): number
	return math.max(0, math.floor((seconds or 0) + math.max(0, now - (at or now))))
end

function PlaytimeConfig.Remaining(slot: Slot, played: number): number
	return math.max(0, slot.min * 60 - played)
end

function PlaytimeConfig.ClaimedSet(ids: { string }?): { [string]: boolean }
	local set = {}
	for _, id in ids or {} do
		if type(id) == "string" then
			set[id] = true
		end
	end
	return set
end

-- ближайшая незабранная: (slot, ready)
function PlaytimeConfig.Next(played: number, claimed: { [string]: boolean }): (Slot?, boolean)
	for _, s in PlaytimeConfig.Slots do
		if not claimed[s.id] and played >= s.min * 60 then
			return s, true
		end
	end
	for _, s in PlaytimeConfig.Slots do
		if not claimed[s.id] then
			return s, false
		end
	end
	return nil, false
end

function PlaytimeConfig.ReadyCount(played: number, claimed: { [string]: boolean }): number
	local n = 0
	for _, s in PlaytimeConfig.Slots do
		if not claimed[s.id] and played >= s.min * 60 then
			n += 1
		end
	end
	return n
end

function PlaytimeConfig.Clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h, m = s // 3600, (s % 3600) // 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s % 60)
	end
	return string.format("%02d:%02d", m, s % 60)
end

return PlaytimeConfig
