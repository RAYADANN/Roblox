--!strict
-- Analytics (client, coder analytics 14.11): клиентские шаги аналитики → Zap AnalyticsClient → сервер
-- (src/server/Services/AnalyticsService + Analytics/ClientEvents валидирует и логирует; AnalyticsService Roblox
-- работает только на сервере). Здесь — только «что увидел/нажал игрок»: окна, вкладки, туториал, первый трюк, крах,
-- промпт Robux, настройки. Деньги, заезды, покупки сервер видит сам.
-- API для других модулей (одна строка, без yield):
--   Analytics.Send(kind, a?, b?)            — сырое событие (kind из net.zap AnalyticsClient)
--   Analytics.Prompt(key)                   — перед PromptProductPurchase / PromptGamePassPurchase (ключ ProductConfig)
--   Analytics.Tab(shopKind, tab)            — вкладка магазина ("Robux"|"Cash", id секции)
--   Analytics.CaseContents(caseId) / Analytics.CaseReveal(result) — окно содержимого кейса / конец рулетки
--   Analytics.Setting(name, value)          — "Ghost" On|Off, "Music" Next|Prev|Pause|Play
-- Автоподписки (Analytics.Start из AnalyticsBoot): устройство, загрузка, спавн, WindowStore, Tutorial, Ride.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))

local Analytics = {}
Analytics.CONFIG = {
	RepeatGap = 1.0, -- с: то же событие с теми же a/b чаще не шлём
	MaxPerWindow = 20, -- не больше N сообщений …
	Window = 10, -- … за столько секунд (сервер режет на 30/10 с)
}

local player = Players.LocalPlayer
local last: { [string]: number } = {}
local count, since = 0, os.clock()

function Analytics.Send(kind: string, a: string?, b: string?)
	local now = os.clock()
	local key = kind .. "|" .. (a or "") .. "|" .. (b or "")
	if last[key] and now - last[key] < Analytics.CONFIG.RepeatGap then
		return
	end
	if now - since > Analytics.CONFIG.Window then
		count, since = 0, now
	end
	if count >= Analytics.CONFIG.MaxPerWindow then
		return
	end
	count += 1
	last[key] = now
	local ok, err = pcall(function()
		Net.AnalyticsClient.Fire({ kind = kind :: any, a = string.sub(a or "", 1, 32), b = string.sub(b or "", 1, 32) })
	end)
	if not ok then
		warn("[Analytics] send failed: " .. tostring(err))
	end
end

-- v2: «где игрок» (AnalyticsWhere) — мимо RepeatGap / MaxPerWindow Send: у AnalyticsWhere свой лимит,
-- а A → B → A за секунду должно дойти (иначе Leave покажет B).
function Analytics.Where(w: string)
	local ok, err = pcall(function()
		Net.AnalyticsClient.Fire({ kind = "Where" :: any, a = string.sub(w, 1, 32), b = "" })
	end)
	if not ok then
		warn("[Analytics] where failed: " .. tostring(err))
	end
end

local function windowStore(): any
	local ok, ws = pcall(function()
		return require(script.Parent:WaitForChild("ui"):WaitForChild("WindowStore")) :: any
	end)
	return if ok then ws else nil
end

-- Откуда промпт: открытое окно (Shop / CashShop / Offer / Boards …) или мир (зона лобби / итоги).
function Analytics.Prompt(key: string)
	local ws = windowStore()
	local id = ws and ws.get()
	local phase = player:GetAttribute("RideState")
	local src = if id then id
		elseif phase == "Results" or phase == "Crashed" then "Results"
		elseif phase == "Riding" then "Ride"
		else "LobbyZone"
	Analytics.Send("Prompt", key, src)
end

function Analytics.Tab(kind: string, tab: string)
	Analytics.Send("Tab", kind, tab)
end

function Analytics.CaseContents(caseId: string)
	Analytics.Send("CaseContents", caseId)
end

-- result = CaseResult {caseId, items = {{id, rarity}}}: лучшая редкость по CaseConfig.Rank
function Analytics.CaseReveal(result: any)
	if type(result) ~= "table" or type(result.caseId) ~= "string" then
		return
	end
	local ok, CaseConfig = pcall(function()
		return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CaseConfig")) :: any
	end)
	local best, rank = "", -1
	for _, it in result.items or {} do
		local r = if ok then (CaseConfig.Rank[it.rarity] or 0) else 0
		if r > rank then
			best, rank = tostring(it.rarity), r
		end
	end
	Analytics.Send("CaseReveal", result.caseId, best)
end

function Analytics.Setting(name: string, value: string)
	Analytics.Send("Setting", name, value)
end

local function device(): string
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
		return "Touch"
	elseif string.find(last.Name, "Gamepad") then
		return "Gamepad"
	end
	return "Keyboard"
end

local started = false
function Analytics.Start()
	if started then
		return
	end
	started = true
	require(script.Parent:WaitForChild("AnalyticsHooks"))(Analytics, device)
end

return Analytics
