--!strict
-- Analytics/ClientEvents (coder analytics, 14.11): Zap AnalyticsClient (C→S). Клиенту не доверяем: каждый kind —
-- белый список значений (Config), лимит частоты Config.ClientMax, свободные строки — с потолком кардинальности.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local CaseConfig = require(Shared:WaitForChild("CaseConfig"))
local Config = require(script.Parent:WaitForChild("Config"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))

local TUTORIAL = Config.TutorialSteps

return function(A: any)
	local function allowed(st: any): boolean
		local now = os.clock()
		local c = st.client
		if now - c.since > Config.ClientMax.Window then
			c.n, c.since = 0, now
		end
		c.n += 1
		return c.n <= Config.ClientMax.Count
	end

	local function caseId(v: string): string?
		return if CaseConfig.ById[v] then v else nil
	end

	local function onClient(player: Player, v: { kind: string, a: string, b: string })
		local st = A.State(player)
		if not allowed(st) then
			return
		end
		local k, a, b = v.kind, v.a, v.b
		if k == "Device" then
			if Config.Devices[a] and st.device ~= a then
				local first = st.device == "?"
				st.device = a
				if first then
					A.SessionStart(player)
				end
			end
		elseif k == "Loading" then
			A.Onboarding(player, "LoadingDone")
		elseif k == "Spawned" then
			A.Onboarding(player, "LoadingDone") -- нет экрана загрузки (Studio SkipLoading) → шаг 2 закрывается тут
			A.Onboarding(player, "LobbySpawned")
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
			local n = tonumber(a)
			local name = n and TUTORIAL[n]
			if name then
				A.Onboarding(player, name)
				if n == #TUTORIAL then
					st.tutorial = true
				end
			end
			if not n and Config.OnboardingUi[a] then -- onboarding v3: UI spotlight steps (names, not numbers)
				A.Onboarding(player, a)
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
