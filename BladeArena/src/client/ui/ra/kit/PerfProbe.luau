--!strict
-- perf_case 30.11: Studio-замер открытия кейса. Включается workspace.BA_PerfProbe = true (только Studio).
-- add(name, dt) — сумма/число/максимум по шагу; frames(sec) — кадры (Heartbeat dt) за окно наблюдения;
-- результат — строка в атрибуте LocalPlayer.BA_PerfCase (читается из command bar / MCP).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Probe = {}
type Stat = { sum: number, n: number, max: number }
local stats: { [string]: Stat } = {}
local frameList: { number } = {}
local watching = false
local t0w = 0
local marks: { string } = {}
local spikes: { string } = {}
local buckets: { { n: number, sum: number } } = {}

-- метка времени от начала окна наблюдения
function Probe.mark(name: string)
	if watching then
		table.insert(marks, string.format("%s@%.0f", name, (os.clock() - t0w) * 1000))
	end
end

function Probe.on(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("BA_PerfProbe") == true
end

function Probe.add(name: string, dt: number)
	if not Probe.on() then
		return
	end
	local s = stats[name]
	if not s then
		s = { sum = 0, n = 0, max = 0 }
		stats[name] = s
	end
	s.sum += dt
	s.n += 1
	if dt > s.max then
		s.max = dt
	end
end

local function dump()
	local parts = {}
	for k, s in stats do
		table.insert(parts, string.format("%s: sum=%.1fms n=%d max=%.2fms", k, s.sum * 1000, s.n, s.max * 1000))
	end
	table.sort(parts)
	table.sort(frameList, function(a, b)
		return a > b
	end)
	local top = {}
	for i = 1, math.min(8, #frameList) do
		table.insert(top, string.format("%.1f", frameList[i] * 1000))
	end
	local bl = {}
	for i = 1, #buckets do
		local bk = buckets[i]
		table.insert(bl, if bk then string.format("%.0f", bk.sum / bk.n * 1000) else "-")
	end
	table.insert(top, " | avg per 0.5s: " .. table.concat(bl, ","))
	local lp = Players.LocalPlayer
	if lp then
		lp:SetAttribute("BA_PerfCase", table.concat(parts, " | ") .. " || frames(ms) top: " .. table.concat(top, ",")
			.. " || marks: " .. table.concat(marks, ",") .. " || spikes(end@ms:dt): " .. table.concat(spikes, ","))
	end
end

-- окно наблюдения: сбрасывает статистику, считает кадры, через sec секунд пишет итог
function Probe.watch(sec: number)
	if not Probe.on() or watching then
		return
	end
	watching = true
	table.clear(stats)
	table.clear(frameList)
	table.clear(marks)
	table.clear(spikes)
	table.clear(buckets)
	t0w = os.clock()
	local t = 0
	local c
	c = RunService.Heartbeat:Connect(function(dt)
		t += dt
		table.insert(frameList, dt)
		local b = math.floor((os.clock() - t0w) / 0.5) + 1
		buckets[b] = buckets[b] or { n = 0, sum = 0 }
		buckets[b].n += 1
		buckets[b].sum += dt
		if dt > 0.07 then
			table.insert(spikes, string.format("%.0f:%.0f", (os.clock() - t0w) * 1000, dt * 1000))
		end
		if t >= sec then
			c:Disconnect()
			watching = false
			dump()
		end
	end)
end

Probe.dump = dump
return Probe
