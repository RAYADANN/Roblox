--!strict
-- AnalyticsHooks (client, coder analytics 14.11; v2 19.11): автоподписки Client.Analytics на чужие модули (без правок
-- в них): устройство, экран загрузки / кат-сцена / управление, окна (WindowStore), туториал (Tutorial +
-- Setting_TutorialDone), первый трюк и крах заезда (Ride), призрак (Setting_HideGhost), «где игрок» (AnalyticsWhere).
-- Каждая подписка в pcall: нет модуля — аналитика молчит, игра живёт.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(Analytics: any, device: () -> string)
	local player = Players.LocalPlayer
	local Client = script.Parent

	local function try(what: string, fn: () -> ())
		local ok, err = pcall(fn)
		if not ok then
			warn("[Analytics] hook " .. what .. ": " .. tostring(err))
		end
	end

	-- устройство: сразу и при смене способа ввода (не чаще раза в 30 с)
	try("device", function()
		local cur, lastSent = device(), os.clock()
		Analytics.Send("Device", cur)
		UserInputService.LastInputTypeChanged:Connect(function()
			local d = device()
			if d ~= cur and os.clock() - lastSent > 30 then
				cur, lastSent = d, os.clock()
				Analytics.Send("Device", d)
			end
		end)
	end)

	-- онбординг 2–3: 2D-экран ушёл (кат-сцена: атрибут LoadingStage = "Cutscene" от ReplicatedFirst/Loading) →
	-- LoadingDone; LoadingState Done + персонаж → LobbyControl (kind Spawned)
	-- loading-dataready (19.11): Loading + Spawned уходят строго ДО первого окна (было: UI открывал PLAY раньше, чем этот
	-- поток дожидался персонажа → «LobbyControl skipped, closed by PlayOpen»). Экран загрузки теперь выпускает только
	-- с профилем и персонажем, так что LobbyControl честный; lobbySteps идемпотентна.
	local stepsSent = false
	local function lobbySteps()
		if stepsSent then
			return
		end
		stepsSent = true
		if player:GetAttribute("LoadingState") == "Done" then -- нет экрана (Studio-сторис) → только Spawned, как раньше
			Analytics.Send("Loading")
		end
		Analytics.Send("Spawned")
	end
	task.spawn(try, "loading", function()
		local function cutscene()
			if player:GetAttribute("LoadingStage") == "Cutscene" then
				Analytics.Send("Loading", "Cutscene")
			end
		end
		player:GetAttributeChangedSignal("LoadingStage"):Connect(cutscene)
		cutscene()
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LoadingGate")).Wait()
		if not player.Character then
			player.CharacterAdded:Wait()
		end
		lobbySteps() -- сразу (v1 ждал 1 с → быстрый PLAY приходил раньше LobbyControl)
	end)

	-- окна: открытие (id + источник из WindowStore.source()) и закрытие; замена окна = закрытие старого + открытие
	task.spawn(try, "windows", function()
		local WindowStore = require(Client:WaitForChild("ui"):WaitForChild("WindowStore")) :: any
		local prev: string? = nil
		WindowStore.changed:Connect(function(id: string?)
			if prev and prev ~= id then
				Analytics.Send("WindowClose")
			end
			if id and id ~= prev then
				lobbySteps() -- окно в лобби = загрузка уже прошла: шаги 2–3 раньше PlayOpen
				Analytics.Send("Window", id, if WindowStore.source then WindowStore.source() else "HUD")
			end
			prev = id
		end)
	end)

	-- туториал заезда: шаги 1–5 — Tutorial.Completed; 6 (READY) — флаг Setting_TutorialDone false → true;
	-- подсказка TUCK (7): показана (Changed) / удержана (Completed) → TuckShown / TuckHeld
	task.spawn(try, "tutorial", function()
		local Tutorial = require(Client:WaitForChild("Tutorial")) :: any
		Tutorial.Completed:Connect(function(step: number)
			Analytics.Send("Tutorial", if step == Tutorial.STEP.TUCK then "TuckHeld" else tostring(step))
		end)
		Tutorial.Changed:Connect(function(step: number?)
			if step == Tutorial.STEP.TUCK then
				Analytics.Send("Tutorial", "TuckShown")
			elseif step == Tutorial.STEP.READY then
				Analytics.Send("Tutorial", "6") -- READY на экране (флаг ниже — дубль, сервер отсеет; без него — «SHOW AGAIN» / dev)
			end
		end)
		local was = player:GetAttribute("Setting_TutorialDone")
		player:GetAttributeChangedSignal("Setting_TutorialDone"):Connect(function()
			local v = player:GetAttribute("Setting_TutorialDone")
			if v == true and was == false then
				Analytics.Send("Tutorial", "6")
			end
			was = v
		end)
	end)

	-- заезд: первый трюк (один раз на заезд), тип краха
	task.spawn(try, "ride", function()
		local Ride = require(Client:WaitForChild("Ride")) :: any
		local RunClient = require(Client:WaitForChild("RunClient")) :: any
		local tricked = false
		RunClient.RunStarted:Connect(function()
			tricked = false
		end)
		Ride.Trick:Connect(function(info: any)
			if not tricked and type(info) == "table" then
				tricked = true
				Analytics.Send("Trick", tostring(info.kind))
			end
		end)
		Ride.Crashed:Connect(function(info: any)
			if type(info) == "table" then
				Analytics.Send("Crash", tostring(info.crashType or info.reason or "Generic"))
			end
		end)
	end)

	-- призрак рекорда: Hide Ghost вкл/выкл в Settings (первое значение из профиля — не событие)
	task.spawn(try, "ghost", function()
		local was = player:GetAttribute("Setting_HideGhost")
		player:GetAttributeChangedSignal("Setting_HideGhost"):Connect(function()
			local v = player:GetAttribute("Setting_HideGhost")
			if was ~= nil and v ~= was and type(v) == "boolean" then
				Analytics.Setting("Ghost", if v then "Off" else "On")
			end
			was = v
		end)
	end)

	-- «где игрок» для события Leave (v2)
	task.spawn(try, "where", function()
		require(Client:WaitForChild("AnalyticsWhere"))(Analytics)
	end)
end
