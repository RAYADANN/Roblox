--!strict
-- Events (sound v2): подключает звук и музыку к сигналам игры. Чужие файлы не трогаем — только подписываемся:
--   Client/Run: WorldEntered · WorldLeft · LootboxGrabbed · GuardianWoke · GuardianChanged · GuardianRoar ·
--               GuardianImpact · GuardianStep (маркеры клипов, coder) · Caught · Safe · RunDone ·
--               DoorPlaced · BuyResult
--   Client/Systems: Unpacked · Announcement · StealAlert · BatSwung · BatHit · SpeedTrain · OfflineEarnings ·
--               RebirthDone · PurchaseResult · Notify · DataChanged (доход) · BaseChanged (защита вкл/выкл)
--   UI: любая GuiButton.Activated в PlayerGui → клик (ui-файлы не трогаем; отказ — атрибут NoClickSfx = true).
-- Музыка: Lobby ↔ Forest (вход/выход из мира) ↔ Chase (хранитель проснулся → погоня; кончилась/поймали/сейф → Forest).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RarityConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RarityConfig"))
local Music = require(script.Parent.Music)
local Sfx = require(script.Parent.Sfx)
local Guardian3D = require(script.Parent.Guardian3D)

local Events = {}

local player = Players.LocalPlayer

-- Музыка мира по id мира (WorldConfig); неизвестный мир — лес.
local WORLD_MUSIC: { [string]: Music.Mode } = { Forest = "Forest" }

local function on(sig: any, fn: (...any) -> ())
	if sig then
		sig:Connect(fn)
	end
end

local function later(t: number, fn: () -> ())
	task.delay(t, fn)
end

function Events.Start(Run: any, Systems: any)
	-- ── музыка ────────────────────────────────────────────────────────────────────────────────────────────
	local chasing = false
	local function updateMusic()
		if Run.State == "Lobby" then
			chasing = false
			Music.Set("Lobby")
		elseif chasing then
			Music.Set("Chase")
		else
			Music.Set(WORLD_MUSIC[tostring(Run.World)] or "Forest")
		end
	end
	updateMusic()
	on(Run.StateChanged, function()
		updateMusic()
	end)
	on(Run.WorldEntered, function()
		Sfx.Play("PortalEnter")
		updateMusic()
	end)
	on(Run.WorldLeft, function()
		chasing = false
		Sfx.Play("PortalExit")
		updateMusic()
	end)

	-- ── забег ─────────────────────────────────────────────────────────────────────────────────────────────
	on(Run.LootboxGrabbed, function()
		Sfx.Play("LootboxGrab")
		later(0.12, function()
			Sfx.Play("LootboxSparkle")
		end)
	end)
	on(Run.GuardianRoar, function(base: number)
		Guardian3D.Roar(base, "GuardianRoar") -- маркер Roar клипа (Wake / кат-сцена); 3D у хранителя
	end)
	on(Run.GuardianImpact, function(base: number, kind: string)
		-- Swipe — удар при поимке (рык удара), Slam — лапы в землю (тяжёлый топот)
		Guardian3D.Roar(base, if kind == "Swipe" then "GuardianGrowl" else "GuardianStep")
	end)
	on(Run.GuardianStep, function(base: number)
		Guardian3D.Step(base)
	end)
	on(Run.GuardianWoke, function(base: number)
		if base == Run.Base and Run.State ~= "Lobby" then
			chasing = true
			Music.Duck(0.45, 1.6) -- рык поверх, музыка погони поднимается следом
			updateMusic()
		end
	end)
	on(Run.GuardianChanged, function(p: any)
		if type(p) ~= "table" then
			return
		end
		if (p.state == "Return" or p.state == "Stop" or p.state == "Idle") and p.base == Run.Base and chasing then
			chasing = false
			updateMusic()
		end
	end)
	on(Run.Caught, function()
		chasing = false
		Sfx.Play("Caught")
		later(0.06, function()
			Sfx.Play("CaughtCrack")
		end)
		Music.Duck(0.35, 1.2)
		updateMusic()
	end)
	on(Run.Safe, function()
		chasing = false
		Sfx.Play("Safe")
		Music.Duck(0.5, 2.2)
		updateMusic()
	end)
	on(Run.RunDone, function()
		Sfx.Play("RunDone")
		Music.Duck(0.5, 2.5)
	end)

	-- ── двери ─────────────────────────────────────────────────────────────────────────────────────────────
	local lastError = 0
	local function errorSound()
		local now = os.clock()
		if now - lastError > 0.3 then -- BuyResult и Notify приходят вместе — один звук
			lastError = now
			Sfx.Play("Error")
		end
	end
	on(Run.BuyResult, function(r: any)
		if type(r) == "table" and r.ok then
			Sfx.Play("Purchase")
		else
			errorSound()
		end
	end)
	on(Run.DoorPlaced, function(d: any)
		if type(d) == "table" and d.ownerId == player.UserId then
			later(0.15, function()
				Sfx.Play("PortalOpen")
			end)
		end
	end)

	-- ── распаковка, перерождение, покупки ───────────────────────────────────────────────────────────────────
	on(Systems.Unpacked, function(u: any)
		if type(u) ~= "table" then
			return
		end
		local info = RarityConfig.ById[u.rarity]
		local rank = if info then info.Order else 1
		if rank <= 2 then
			Sfx.Play("UnpackL1")
		elseif rank <= 5 then
			Sfx.Play("UnpackL2")
		else
			Sfx.Play("UnpackL3")
			Sfx.Play("UnpackL3Layer")
			Music.Duck(0.4, 3)
		end
	end)
	on(Systems.Announcement, function(a: any)
		if type(a) == "table" and (a.kind == "Unpack" or a.kind == "Rebirth") and a.player ~= player.DisplayName then
			Sfx.Play("Announce")
		end
	end)
	on(Systems.RebirthDone, function()
		Sfx.Play("RebirthBreach")
		later(0.25, function()
			Sfx.Play("Rebirth")
		end)
		Music.Duck(0.4, 3)
	end)
	on(Systems.PurchaseResult, function(r: any)
		if type(r) == "table" and r.ok then
			Sfx.Play("Purchase")
		else
			errorSound()
		end
	end)
	on(Systems.OfflineEarnings, function()
		Sfx.Play("CashBag")
	end)
	on(Systems.Notify, function(n: any)
		if type(n) ~= "table" then
			return
		end
		local text = tostring(n.text)
		if n.kind == "Error" or string.find(text, "Not enough", 1, true) then
			errorSound()
		elseif n.kind == "Success" then
			Sfx.Play("Upgrade") -- «New slot unlocked!», «<pet> is now level N!», трейл и т.п.
		elseif n.kind == "Cash" then
			Sfx.Play("CashBag") -- продажа питомца
		end
	end)

	-- ── кража, бита ───────────────────────────────────────────────────────────────────────────────────────
	on(Systems.StealAlert, function(a: any)
		if type(a) ~= "table" then
			return
		end
		local k = a.kind
		if k == "Stolen" then
			Sfx.Play("StealAlarm") -- у меня крадут
			Music.Duck(0.55, 1.8)
		elseif k == "Lost" then
			errorSound()
		elseif k == "Taking" or k == "Recovered" then
			Sfx.Play("LootboxGrab")
		elseif k == "Delivered" then
			Sfx.Play("CashBag")
		elseif k == "Dropped" then
			Sfx.Play("StealDrop")
		elseif k == "Returned" then
			Sfx.Play("LootboxSparkle")
		end
	end)
	on(Systems.BatSwung, function()
		Sfx.Play("BatSwing")
	end)
	on(Systems.BatHit, function(h: any)
		if type(h) ~= "table" or h.victim == 0 then
			return -- промах: замах уже озвучен
		end
		local pos = h.position
		local mine = h.victim == player.UserId
		local opts = if mine then nil else { volume = 0.8 }
		if typeof(pos) == "Vector3" then
			Sfx.PlayAt("BatHit", pos, opts, 120)
			Sfx.PlayAt("BatHitLayer", pos, opts, 120)
		else
			Sfx.Play("BatHit", opts)
			Sfx.Play("BatHitLayer", opts)
		end
		if h.dropped and mine then
			later(0.15, function()
				Sfx.Play("StealDrop")
			end)
		end
	end)

	-- ── дорожка, доход ────────────────────────────────────────────────────────────────────────────────────
	on(Systems.SpeedTrain, function()
		Sfx.Hold("Treadmill", 2.5) -- SpeedTrain приходит пачками, пока игрок на дорожке
	end)
	local lastCash: number? = nil
	local lastTick, series = 0, 0
	on(Systems.DataChanged, function(d: any)
		if type(d) ~= "table" then
			return
		end
		local cash = d.cash :: number
		local prev = lastCash
		lastCash = cash
		if prev and cash > prev and Run.State == "Lobby" then
			local now = os.clock()
			series = if now - lastTick < 3 then math.min(series + 1, 10) else 0
			if now - lastTick > 1.0 then -- тик дохода не чаще раза в секунду, тон растёт серией
				lastTick = now
				Sfx.Play("CoinTick", { pitch = 1 + series * 0.04 })
			end
		end
		-- защита: срок мог измениться вместе с данными игрока
	end)

	-- ── защита базы: вкл по кнопке, выкл по истечении ──────────────────────────────────────────────────────
	local lastUntil = 0
	local protectToken = 0
	on(Systems.BaseChanged, function(base: number, b: any)
		if type(b) ~= "table" or base ~= Systems.MyBase() or base == 0 then
			return
		end
		local untilAt = b.protectedUntil :: number
		local left = untilAt - Systems.Now()
		if left > 0 and untilAt > lastUntil + 0.5 then
			Sfx.Play("ProtectOn")
			protectToken += 1
			local my = protectToken
			later(left, function()
				if my == protectToken then
					Sfx.Play("ProtectOff")
				end
			end)
		end
		lastUntil = untilAt
	end)

	-- ── UI: клик любой кнопки ─────────────────────────────────────────────────────────────────────────────
	local gui = player:WaitForChild("PlayerGui")
	local function hook(d: Instance)
		if d:IsA("GuiButton") and not d:GetAttribute("NoClickSfx") then
			d.Activated:Connect(function()
				Sfx.Play("UiClick")
			end)
		end
	end
	for _, d in gui:GetDescendants() do
		hook(d)
	end
	gui.DescendantAdded:Connect(hook)
end

return Events
