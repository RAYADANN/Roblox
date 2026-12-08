--!strict
-- AnalyticsWhere (client, analytics v2 19.11): «где сейчас игрок» → сервер (Zap AnalyticsClient kind Where) при смене.
-- Сервер держит последнее значение и в момент выхода пишет его в событие Leave (Analytics/Session сверяет с RideState).
-- Значения — только из белого списка Config.Where сервера: Loading · Cutscene · Lobby · PlayMenu · Shop · CashShop · Case ·
-- <окно> · OtherWindow · Starting · Returning · Riding · Tut:<Turn|Tuck|Jump|Spin|Flip|Uber|Ready|Ride> · Crashed ·
-- ReviveOffer · Results. Опрос раз в CONFIG.Poll с (дёшево: несколько чтений), отправка только при смене,
-- не чаще CONFIG.MaxPerWindow за CONFIG.Window с (последнее значение всё равно уйдёт, когда окно освободится).
local Players = game:GetService("Players")

local WINDOWS = {
	Play = "PlayMenu", Shop = "Shop", CashShop = "CashShop", Boards = "Boards", Locker = "Locker", Daily = "Daily",
	Zones = "Zones", Settings = "Settings", Offer = "Offer", FreeReward = "FreeReward", Playtime = "Playtime",
}
local TUT = { [1] = "Tut:Turn", [2] = "Tut:Jump", [3] = "Tut:Spin", [4] = "Tut:Flip", [5] = "Tut:Uber", [6] = "Tut:Ready", [7] = "Tut:Tuck" }

local CONFIG = { Poll = 0.25, MaxPerWindow = 12, Window = 10 }

return function(Analytics: any)
	local player = Players.LocalPlayer
	local client = script.Parent

	local function opt(path: { string }): any
		local ok, m = pcall(function()
			local inst: Instance = client
			for _, n in path do
				inst = inst:WaitForChild(n, 10) :: Instance
			end
			return require(inst :: ModuleScript)
		end)
		return if ok then m else nil
	end

	local RunClient = opt({ "RunClient" })
	local Revive = opt({ "RunClient", "Revive" })
	local Tutorial = opt({ "Tutorial" })
	local WindowStore = opt({ "ui", "WindowStore" })
	local CaseOpening = opt({ "ui", "CaseOpening" })

	local returning = false
	if RunClient and RunClient.Returning then
		RunClient.Returning:Connect(function(on: boolean)
			returning = on == true
		end)
	end

	local t0 = os.clock()
	local function compute(): string
		local ls = player:GetAttribute("LoadingState")
		if ls == "Loading" or (ls == nil and os.clock() - t0 < 3) then -- nil в первые кадры (как LoadingGate)
			return if player:GetAttribute("LoadingStage") == "Cutscene" then "Cutscene" else "Loading"
		end
		local phase = if RunClient then RunClient.Phase() else "Lobby"
		if phase == "Riding" then
			if Tutorial and Tutorial.Active() then
				return TUT[Tutorial.Step() or 0] or "Tut:Ride"
			end
			return "Riding"
		elseif phase == "Crashed" then
			return if Revive and Revive.Pending() then "ReviveOffer" else "Crashed"
		elseif phase == "Results" then
			return "Results"
		elseif phase == "Starting" or phase == "Countdown" then
			return "Starting"
		end
		if returning then
			return "Returning"
		end
		if CaseOpening and CaseOpening.IsPlaying() then
			return "Case"
		end
		local id = if WindowStore then WindowStore.get() else nil
		if id ~= nil then
			return WINDOWS[id] or "OtherWindow"
		end
		return "Lobby"
	end

	local sent: string? = nil
	local count, since = 0, os.clock()
	task.spawn(function()
		while true do
			local ok, w = pcall(compute)
			if ok and w ~= sent then
				local now = os.clock()
				if now - since > CONFIG.Window then
					count, since = 0, now
				end
				if count < CONFIG.MaxPerWindow then
					count += 1
					sent = w
					Analytics.Where(w)
				end
			end
			task.wait(CONFIG.Poll)
		end
	end)
end
