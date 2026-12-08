--!strict
-- Шторки на переходе лобби ↔ матч (ui-victory 27.11, ui-curtain2 27.11). Ничего не решает: слушает LobbyClient (pending / inLobby).
-- PLAY или Lobby → запрос ушёл → шторки съезжаются (запрос и закрытие параллельно) → сервер сменил режим → ждём,
-- пока игрок РЕАЛЬНО может играть → раздвигаются. Готовность (все пункты, каждый со своей страховкой):
--   1) новый персонаж с HumanoidRootPart и Humanoid (Health > 0);
--   2) карта вокруг него догружена (StreamingEnabled: RequestStreamAroundAsync) и под ногами есть пол (луч вниз);
--   3) в матче: собраны руки-вьюмодель (Camera.Viewmodel, создан после нового персонажа) и камера стоит у головы;
--   4) ещё пара кадров на первый рендер.
-- Сервер отказал / не ответил (LobbyClient снимает pending через 3 с) → сразу раздвигаются.
-- Страховки: READY_TIMEOUT здесь + Curtain.MaxHold (шторки никогда не зависают навсегда).

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Curtain = require(script.Parent.Curtain)

local LobbyTransition = {}

local READY_TIMEOUT = 6 -- с: общий потолок ожидания готовности
local STREAM_TIMEOUT = 3 -- с: потолок на догрузку карты вокруг персонажа
local SETTLE = 0.1 -- с: сервер ставит персонажа в точку (PivotTo) — ждём репликацию

type Wait = { toLobby: boolean, char: Model?, id: number, vmAt: number?, t0: number }

local started = false

local function alive(w: Wait, waiting: () -> Wait?): boolean
	return waiting() == w and os.clock() - w.t0 < READY_TIMEOUT
end

function LobbyTransition.start(lobby: any)
	if started or not lobby then
		return
	end
	started = true
	local player = Players.LocalPlayer
	local last = lobby.getState()
	local waiting: Wait? = nil
	local nextId = 0
	local function getWaiting(): Wait?
		return waiting
	end

	-- Руки-вьюмодель пересобираются на каждого нового персонажа (Viewmodel.buildRig → Camera.Viewmodel).
	local function hookCamera(cam: Camera?)
		if not cam then
			return
		end
		cam.ChildAdded:Connect(function(child)
			local w = waiting
			if w and child.Name == "Viewmodel" then
				w.vmAt = os.clock()
			end
		end)
	end
	hookCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		hookCamera(Workspace.CurrentCamera)
	end)

	local function finish(w: Wait, why: string?)
		if waiting ~= w then
			return
		end
		waiting = nil
		if why then
			warn(`[LobbyTransition] открыто по таймауту: {why}`)
		end
		Curtain.open()
	end

	local function waitReady(w: Wait)
		task.spawn(function()
			-- 1) новый персонаж
			local char: Model? = nil
			local root: BasePart? = nil
			while alive(w, getWaiting) do
				local c = player.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				local h = c and c:FindFirstChildOfClass("Humanoid")
				-- новый персонаж; или прежний, если сервер его лишь переставил (телепорт вместо пересоздания) — через 0,5 с
				local fresh = c ~= w.char or os.clock() - w.t0 > 0.5
				if c and fresh and r and r:IsA("BasePart") and h and h.Health > 0 then
					char, root = c, r
					break
				end
				task.wait()
			end
			if not char or not root then
				finish(w, "персонаж")
				return
			end
			task.wait(SETTLE)
			-- 2) карта вокруг (StreamingEnabled) + пол под ногами
			local okStream = pcall(function()
				player:RequestStreamAroundAsync(root.Position, STREAM_TIMEOUT)
			end)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local floor = false
			while alive(w, getWaiting) and root.Parent do
				if Workspace:Raycast(root.Position, Vector3.new(0, -40, 0), params) then
					floor = true
					break
				end
				task.wait(0.05)
			end
			-- 3) матч: руки собраны (после нового персонажа) и камера у головы
			local vmOk, camOk = true, true
			if not w.toLobby then
				vmOk, camOk = false, false
				while alive(w, getWaiting) do
					local cam = Workspace.CurrentCamera
					local head = char:FindFirstChild("Head")
					vmOk = (w.vmAt ~= nil or char == w.char) and cam ~= nil and cam:FindFirstChild("Viewmodel") ~= nil
					camOk = cam ~= nil
						and head ~= nil
						and head:IsA("BasePart")
						and (cam.CFrame.Position - head.Position).Magnitude < 6
					if vmOk and camOk then
						break
					end
					task.wait()
				end
			end
			-- 4) пара кадров на первый рендер
			task.wait()
			task.wait()
			local dt = os.clock() - w.t0
			if not (floor and vmOk and camOk) then
				finish(w, `пол={floor} руки={vmOk} камера={camOk} стрим={okStream} {string.format("%.2f", dt)}с`)
			else
				if player:GetAttribute("BA_CurtainDebug") then
					print(`[LobbyTransition] готово за {string.format("%.2f", dt)} с (стрим={okStream})`)
				end
				finish(w)
			end
		end)
	end

	lobby.subscribe(function(s: any)
		local prev = last
		last = s
		if s.pending and not prev.pending then
			nextId += 1
			local w: Wait = { toLobby = not s.inLobby, char = player.Character, id = nextId, vmAt = nil, t0 = os.clock() }
			waiting = w
			Curtain.close()
			return
		end
		local w = waiting
		if w and not s.pending then
			if s.inLobby == w.toLobby then
				w.t0 = os.clock()
				waitReady(w)
			else
				finish(w) -- отказ или таймаут запроса
			end
		end
	end)
end

return LobbyTransition
