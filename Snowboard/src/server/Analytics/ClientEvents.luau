--!strict
-- Analytics/ClientEvents (coder analytics, 14.11; v2 19.11): Zap AnalyticsClient (C→S). Клиенту не доверяем: каждый
-- kind — белый список значений (Config), лимит частоты Config.ClientMax (kind Where — своё окно Config.WhereMax),
-- свободные строки — с потолком кардинальности.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local CaseConfig = require(Shared:WaitForChild("CaseConfig"))
local Config = require(script.Parent:WaitForChild("Config"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))

return function(A: any)
	local function under(c: { n: number, since: number }, lim: { Count: number, Window: number }): boolean
		local now = os.clock()
		if now - c.since > lim.Window then
			c.n, c.since = 0, now
		end
		c.n += 1
		return c.n <= lim.Count
	end

	local function caseId(v: string): string?
		return if CaseConfig.ById[v] then v else nil
	end

	local function onClient(player: Player, v: { kind: string, a: string, b: string })
		local st = A.State(player)
		local k, a, b = v.kind, v.a, v.b
		if k == "Where" then -- v2: только состояние для Leave (не событие Roblox) — своё окно частоты
			if under(st.whereC, Config.WhereMax) and Config.Where[a] then
				A.SetWhere(player, a)
			end
			return
		end
		if not under(st.client, Config.ClientMax) then
			return
		end
		if k == "Device" then
			if Config.Devices[a] and st.device ~= a then
				local first = st.device == "?"
				st.device = a
				if first then
					A.SessionStart(player)
				end
			end
		elseif k == "Loading" then -- a = "Cutscene" (2D-экран ушёл, пролёт) | "" (LoadingState Done)
			if a == "Cutscene" and not st.loaded then
				A.SetWhere(player, "Cutscene")
			end
			A.Onboarding(player, "LoadingDone")
		elseif k == "Spawned" then -- управление дано, персонаж в лобби (без экрана загрузки LoadingDone закроется Skip'ом)
			st.loaded = true
			A.Onboarding(player, "LobbyControl")
		elseif k == "Window" then
			A.Window(player, if Config.Windows[a] then a else "Other", if Config.WindowSources[b] then b else "HUD")
		elseif k == "WindowClose" then
			A.WindowClose(player)
		elseif k == "Tab" then
			if Config.ShopKinds[a] and Config.ShopTabs[b] then
				A.Tab(player, a, b)
			end
		elseif k == "CaseContents" then
			local id = caseId(a)
			if id then
				A.CaseContents(player, id)
			end
		elseif k == "CaseReveal" then
			local id = caseId(a)
			if id then
				A.CaseReveal(player, id, if CaseConfig.Rank[b] then b else "Other")
			end
		elseif k == "Tutorial" then
			A.TutorialStep(player, a) -- "1".."6" | TuckShown | TuckHeld (неизвестное — молча мимо)
		elseif k == "Skip" then -- прожектор новичка: SKIP на шаге b
			if a == "Guide" and Config.GuideSteps[b] then
				A.Custom(player, Config.Events.Skip, 0, "Guide", b, st.device, true)
			end
		elseif k == "Trick" then
			if Config.TrickKinds[a] then
				A.RunTrick(player, a)
			end
		elseif k == "Crash" then
			local s = player:GetAttribute("RideState")
			if s == "Riding" or s == "Crashed" then
				A.RunCrash(player, if Config.CrashTypes[a] then a else "Other")
			end
		elseif k == "Prompt" then
			if ProductConfig.ByKey[a] then
				A.Prompt(player, a, if Config.PromptSources[b] then b else "World")
			end
		elseif k == "Setting" then
			local vals = Config.Settings[a]
			if vals and vals[b] then
				A.Setting(player, a, b)
			end
		end
	end

	Net.AnalyticsClient.On(onClient)
end
