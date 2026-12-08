--!strict
-- Шторки на переходе лобби ↔ матч (ui-victory 27.11). Ничего не решает: слушает LobbyClient (pending / inLobby).
-- PLAY или Lobby (кнопка, клавиша L, LOBBY на карточке смерти / экране итогов) → запрос ушёл → шторки съезжаются
-- (запрос и закрытие идут параллельно) → сервер сменил режим и выдал нового персонажа → кадр готов → раздвигаются.
-- Сервер отказал / не ответил (LobbyClient снимает pending через 3 с) → сразу раздвигаются.

local Players = game:GetService("Players")

local Curtain = require(script.Parent.Curtain)

local LobbyTransition = {}

local READY_TIMEOUT = 4 -- с: персонаж так и не пришёл — всё равно открыть
local SETTLE = 0.1 -- с после появления персонажа: сервер ставит его в точку (PivotTo) — ждём репликацию

type Wait = { toLobby: boolean, char: Model?, id: number }

local started = false

function LobbyTransition.start(lobby: any)
	if started or not lobby then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local last = lobby.getState()
	local waiting: Wait? = nil
	local nextId = 0

	local function finish(w: Wait)
		if waiting ~= w then
			return
		end
		waiting = nil
		Curtain.open()
	end

	-- Новый персонаж (или прежний, если сервер его не менял) с корнем + пара кадров на камеру лобби / матча.
	local function waitReady(w: Wait)
		task.spawn(function()
			local t0 = os.clock()
			while waiting == w and os.clock() - t0 < READY_TIMEOUT do
				local char = player.Character
				if char and char ~= w.char and char:FindFirstChild("HumanoidRootPart") then
					break
				end
				task.wait()
			end
			task.wait(SETTLE) -- + кадр на камеру (не RenderStepped: в свёрнутом Studio рендер ~2 fps)
			finish(w)
		end)
	end

	lobby.subscribe(function(s: any)
		local prev = last
		last = s
		if s.pending and not prev.pending then
			nextId += 1
			local w: Wait = { toLobby = not s.inLobby, char = player.Character, id = nextId }
			waiting = w
			Curtain.close(if w.toLobby then "LOBBY" else "ARENA")
			return
		end
		local w = waiting
		if w and not s.pending then
			if s.inLobby == w.toLobby then
				waitReady(w)
			else
				finish(w) -- отказ или таймаут запроса
			end
		end
	end)
end

return LobbyTransition
