--!strict
-- Лобби на клиенте (UI v4 этап 3, ui-lobby 22.11). Источник правды «в лобби или нет» — атрибут Player InLobby
-- (ставит сервер, server/match/LobbyService). Здесь: режим лобби (камера на подиум, свой аватар виден, руки и HUD
-- матча скрыты, курсор свободен, бег выключен), страницы меню (Loadout / Cases / Tasks / …), кэш голосования
-- за карту и запросы PLAY / Lobby (Zap LobbyRequest). Отрисовка — ui/ra/lobby (чистая: state + actions).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local client = script.Parent.Parent

local function softRequire(path: { string }): any
	local node: Instance? = client
	for _, name in path do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("ModuleScript") then
		local ok, result = pcall(require, node)
		if ok then
			return result
		end
		warn(`[Lobby] {table.concat(path, ".")}: {result}`)
	end
	return nil
end

export type Vote = {
	options: { { mapId: string, name: string } },
	endsAt: number,
	counts: { number },
	yourVote: number?,
	voters: { { key: string, name: string, userId: number, option: number } }?, -- ui-vote2: кто за что (аватарки на карточках)
	winner: number?, -- итог (за VoteRevealTime до конца)
	wonAt: number?, -- os.clock() объявления итога
}

export type State = {
	inLobby: boolean,
	page: string?, -- открытая страница меню: "Loadout" | "Cases" | "Tasks" | "Pass" | "Ranked" | "Shop" | "Settings"
	vote: Vote?,
	pending: boolean, -- PLAY / Lobby отправлен, ждём сервер
	seq: number,
}

local LobbyClient = {}

-- Камера лобби: от точки LobbySpawn (персонаж смотрит на камеру) — вперёд/вверх. Параметры — CameraConfig.Lobby,
-- сцена может перекрыть их атрибутами Workspace.Lobby (CamDistance, CamHeight, CamLookHeight, CamSide, CamFov).
local CAM = CameraConfig.Lobby
local function camParam(folder: Instance?, attr: string, default: number): number
	local v = folder and folder:GetAttribute(attr)
	return if type(v) == "number" then v else default
end

local player = Players.LocalPlayer
local ATTR = MatchConfig.InLobbyAttribute
local state: State = { inLobby = player:GetAttribute(ATTR) == true, page = nil, vote = nil, pending = false, seq = 0 }
local listeners: { (State) -> () } = {}
local Zap: any = nil
local Camera: any = nil
local Viewmodel: any = nil
local Movement: any = nil
local CombatClient: any = nil
local Loadout: any = nil
local SoundManager: any = nil
local Scene: any = nil
local started = false
local applied: boolean? = nil

local function emit()
	for _, fn in listeners do
		task.spawn(fn, state)
	end
end

local function update(fn: (State) -> ())
	local n = table.clone(state)
	fn(n)
	n.seq = state.seq + 1
	state = n
	emit()
end

local function click()
	if SoundManager then
		pcall(SoundManager.play, "ui_click")
	end
end

function LobbyClient.getState(): State
	return state
end

function LobbyClient.subscribe(fn: (State) -> ()): () -> ()
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

-- HUD матча (GameUI + HudV4) — выключен в лобби и пока открыта страница меню.
local function setMatchHud(on: boolean)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	for _, name in { "GameUI", "HudV4", "BA_VMPoseHint" } do
		local g = pg:FindFirstChild(name)
		if g and g:IsA("ScreenGui") then
			g.Enabled = on
		end
	end
end

local function wantHud(): boolean
	return not state.inLobby and state.page == nil and not (Loadout and Loadout.isOpen())
end

local avatarHide = 0 -- 0 — аватар виден, 1 — скрыт (открыто окно)
local bodyOf: Instance? = nil
local bodyParts: { Instance } = {}
local bodyConn: RBXScriptConnection? = nil

-- lobby_v3 (принцип RA): лобби — социальный хаб. Игрок ходит сам, камера 3-го лица за спиной (орбита: ПКМ-драг /
-- свайп справа / правый стик, колесо — зум), корпус смотрит по ходу. Вход в портал PLAY = PLAY.
-- Режим: CameraConfig.Lobby.Mode ("Follow" | "Front"); сцена может перекрыть атрибутом CamMode на Workspace.Lobby.
local followPivot: Vector3? = nil
local followZoom = CAM.FollowDistance or 15
local followFace = Vector3.new(0, 0, -1)
local rmbHeld = false
local rmbDelta = Vector2.zero -- lobby_v4: сдвиг мыши за кадр при зажатой ПКМ (InputChanged.Delta)
local rmbLastPos: Vector2? = nil
local followInit = false

local function lobbyFolder(): Instance?
	return Workspace:FindFirstChild(MatchConfig.LobbyFolder)
end

local function isFollow(): boolean
	local f = lobbyFolder()
	local m = f and f:GetAttribute("CamMode")
	if type(m) == "string" then
		return m == "Follow"
	end
	return CAM.Mode == "Follow"
end

local function spawnLook(): Vector3
	local folder = lobbyFolder()
	local sp = folder and folder:FindFirstChild(MatchConfig.LobbySpawnName, true)
	local lv = if sp and sp:IsA("BasePart") then sp.CFrame.LookVector else Vector3.new(0, 0, -1)
	local flat = Vector3.new(lv.X, 0, lv.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
end

-- взгляд камеры за спиной персонажа (по точке лобби) — при входе в лобби и при респавне в нём
local function resetFollow()
	local look = spawnLook()
	followFace = look
	followPivot = nil
	followZoom = CAM.FollowDistance or 15
	followInit = true
	if Camera and Camera.setYawPitch then
		Camera.setYawPitch(math.atan2(-look.X, -look.Z), math.rad(CAM.FollowPitchDeg or -12))
	end
end

local portalCooldown = 0
local function checkPortal(root: BasePart)
	if state.pending or state.page ~= nil or (Loadout and Loadout.isOpen()) or os.clock() < portalCooldown then
		return
	end
	local folder = lobbyFolder()
	local zone = folder and folder:FindFirstChild("PlayPortalZone", true)
	if not zone or not zone:IsA("BasePart") then
		return
	end
	local p = zone.CFrame:PointToObjectSpace(root.Position)
	local h = zone.Size / 2
	if math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z then
		portalCooldown = os.clock() + 3
		LobbyClient.play()
	end
end

local followRay = RaycastParams.new()
followRay.FilterType = Enum.RaycastFilterType.Exclude
followRay.RespectCanCollide = true

local function followCamera(dt: number, cam: Camera, root: BasePart, char: Model)
	if not followInit then
		resetFollow()
	end
	local yaw, pitch = 0, 0
	if Camera and Camera.getYawPitch then
		yaw, pitch = Camera.getYawPitch()
	end
	if not rmbHeld then
		-- mouse_fix: вне ПКМ-орбиты курсор в лобби всегда свободен и виден (страховка от чужих сбросов)
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = true
		end
	end
	if rmbHeld then
		-- lobby_v4: сдвиг копится из InputChanged (MouseMovement.Delta). GetMouseDelta отдаёт 0, пока на экране
		-- виден Modal-элемент (курсор свободен) — из-за этого орбита ПКМ в лобби не крутилась.
		local md = rmbDelta
		local k = math.rad(CAM.FollowMouseDegPerPixel or 0.32)
		yaw -= md.X * k
		pitch -= md.Y * k
	end
	rmbDelta = Vector2.zero
	pitch = math.clamp(pitch, math.rad(CAM.FollowPitchMinDeg or -60), math.rad(CAM.FollowPitchMaxDeg or 20))
	if Camera and Camera.setYawPitch then
		Camera.setYawPitch(yaw, pitch)
	end
	if CombatClient and CombatClient.isAiming and CombatClient.isAiming() then
		pcall(CombatClient.setAiming, false) -- ПКМ в лобби — орбита, не прицел
	end
	local target = root.Position + Vector3.yAxis * (CAM.FollowLookHeight or 2.2)
	local pv = followPivot
	if pv == nil or (pv - target).Magnitude > 30 then
		pv = target
	else
		pv = pv:Lerp(target, 1 - math.exp(-(CAM.FollowLag or 16) * dt))
	end
	followPivot = pv
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local right = rot.RightVector * (CAM.FollowSide or 0)
	local back = rot.LookVector * -followZoom
	followRay.FilterDescendantsInstances = { char }
	local dist = followZoom
	local hit = Workspace:Raycast(pv :: Vector3, back + right, followRay)
	if hit then
		dist = math.max(2, hit.Distance - 0.8)
	end
	local dir = (back + right).Unit
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.new((pv :: Vector3) + dir * dist) * rot.Rotation
	cam.Focus = CFrame.new(pv :: Vector3)
	cam.FieldOfView = CAM.FollowFov or 70
	checkPortal(root)
end

local function lobbyCamera(dt: number)
	if not state.inLobby then
		return
	end
	local cam = Workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not cam or not root or not root:IsA("BasePart") then
		return
	end
	if isFollow() then
		followCamera(dt, cam, root, char :: Model)
	else
		followInit = false
	-- опора — точка лобби (LobbySpawn), а не корень: персонаж может повернуться
	local folder = Workspace:FindFirstChild(MatchConfig.LobbyFolder)
	local sp = folder and folder:FindFirstChild(MatchConfig.LobbySpawnName, true)
	local cf = if sp and sp:IsA("BasePart") then sp.CFrame else root.CFrame
	local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
	-- взгляд FirstPersonCamera = направление точки лобби → ядро движения держит персонажа лицом к камере лобби
	if Camera and Camera.setYawPitch then
		Camera.setYawPitch(math.atan2(-flat.X, -flat.Z), 0)
	end
	local base = Vector3.new(cf.Position.X, root.Position.Y, cf.Position.Z)
	local right = flat:Cross(Vector3.yAxis)
	local t = os.clock()
	local sway = math.rad(CAM.SwayDeg) * math.sin(t / CAM.SwayPeriod * math.pi * 2)
	local dist = camParam(folder, "CamDistance", CAM.Distance)
	local height = camParam(folder, "CamHeight", CAM.Height)
	local side = camParam(folder, "CamSide", CAM.Side)
	local pos = base + flat * dist + Vector3.yAxis * height + right * side
	local target = base + Vector3.yAxis * camParam(folder, "CamLookHeight", CAM.LookHeight)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(pos, target) * CFrame.Angles(0, sway, 0)
	cam.FieldOfView = camParam(folder, "CamFov", CAM.Fov)
	-- персонаж лицом к камере (ядро движения крутит корень по взгляду камеры — в лобби правим кадр отрисовки)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
	end
	-- FirstPersonCamera прячет своё тело каждый кадр (LocalTransparencyModifier = 1) — в лобби аватар виден.
	-- ui-fix3 23.11 (Daniil): пока открыто любое окно (Cases, Loadout, Shop…), аватар плавно гаснет — иначе он
	-- просвечивает за панелями и сквозь 3D-кейс; при закрытии плавно возвращается. Экспонента ~0,2 с, без ступенек.
	local hide = if state.page ~= nil or (Loadout and Loadout.isOpen()) then 1 else 0
	local k = 1 - math.exp(-(if hide > avatarHide then 14 else 9) * dt)
	avatarHide += (hide - avatarHide) * k
	if math.abs(hide - avatarHide) < 0.004 then
		avatarHide = hide
	end
	-- список частей кэшируется (раньше GetDescendants каждый кадр — аллокация в горячем цикле)
	if bodyOf ~= char then
		bodyOf = char
		bodyParts = {}
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				table.insert(bodyParts, d)
			end
		end
		if bodyConn then
			bodyConn:Disconnect()
		end
		bodyConn = char.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") or d:IsA("Decal") then
				table.insert(bodyParts, d)
			end
		end)
	end
	for _, d in bodyParts do
		(d :: any).LocalTransparencyModifier = avatarHide
	end
end

-- Применить режим (вход/выход из лобби). Повторно не применяется.
local function applyMode()
	local lobby = state.inLobby
	if applied == lobby then
		setMatchHud(wantHud())
		return
	end
	applied = lobby
	-- Камера лобби: тот же приоритет, что у FirstPersonCamera (Camera+1), привязка позже — выполняется после неё и
	-- ДО превью Kill FX (Camera+2), которое ставит манекен перед итоговой камерой.
	RunService:UnbindFromRenderStep("BA_LobbyCamera")
	if lobby then
		RunService:BindToRenderStep("BA_LobbyCamera", Enum.RenderPriority.Camera.Value + 1, lobbyCamera)
	end
	if Scene then
		Scene.setInLobby(lobby) -- витрины, подарок, PostFX лобби (плавно гаснут при PLAY)
	end
	if CombatClient then
		pcall(CombatClient.setTriggerHeld, false)
		pcall(CombatClient.setAiming, false)
	end
	local follow = lobby and isFollow()
	if Movement and Movement.setInputEnabled then
		Movement.setInputEnabled(not lobby or follow) -- Follow: в лобби ходим (как RA)
	end
	if Movement and Movement.setLookOverride then
		Movement.setLookOverride(if follow
			then function(move: Vector3): Vector3?
				if move.Magnitude > 0.1 then
					followFace = followFace:Lerp(move.Unit, 0.35)
					if followFace.Magnitude < 1e-3 then
						followFace = move.Unit
					end
					followFace = followFace.Unit
				end
				return followFace
			end
			else nil)
	end
	if follow then
		resetFollow()
	else
		followInit = false
		rmbHeld = false
	end
	if Viewmodel then
		Viewmodel.setVisible(not lobby)
	end
	if Camera then
		if Camera.setLookEnabled then
			Camera.setLookEnabled(not lobby or follow) -- Follow: свайп/стик крутят орбиту
		end
		if Camera.setMouseForceFree then
			Camera.setMouseForceFree(lobby) -- лобби: курсор виден и свободен, даже если матч/итоги просят захват
		end
		if Camera.setMouseLocked then
			Camera.setMouseLocked(not lobby and not (Loadout and Loadout.isOpen()))
		end
	end
	setMatchHud(wantHud())
end

local function onAttr()
	local v = player:GetAttribute(ATTR) == true
	if v ~= state.inLobby or state.pending then
		update(function(s)
			s.inLobby = v
			s.pending = false
			if not v then
				s.page = nil
			end
		end)
	end
	if not v and Loadout and Loadout.isOpen() then
		Loadout.close()
	end
	applyMode()
end

function LobbyClient.inLobby(): boolean
	return state.inLobby
end

-- PLAY: из лобби в текущий матч.
function LobbyClient.play()
	if not state.inLobby or state.pending or not Zap then
		return
	end
	click()
	if Loadout and Loadout.isOpen() then
		Loadout.close()
	end
	update(function(s)
		s.pending = true
		s.page = nil
	end)
	Zap.LobbyRequest.Fire({ play = true })
	task.delay(3, function() -- сервер не ответил — кнопку снова можно нажать
		if state.pending then
			update(function(s)
				s.pending = false
			end)
		end
	end)
end

-- Lobby (L): из матча в лобби.
function LobbyClient.toLobby()
	if state.inLobby or state.pending or not Zap then
		return
	end
	if Loadout and Loadout.isOpen() then
		Loadout.close()
	end
	update(function(s)
		s.pending = true
	end)
	Zap.LobbyRequest.Fire({ play = false })
	task.delay(3, function()
		if state.pending and not state.inLobby then
			update(function(s)
				s.pending = false
			end)
		end
	end)
end

-- Страницы меню из дока. Loadout — настоящий экран (LoadoutController), остальные — заготовки «скоро».
function LobbyClient.openPage(name: string?)
	if name == state.page and name ~= "Loadout" then
		return
	end
	click()
	if name == "Loadout" then
		update(function(s)
			s.page = nil
		end)
		if Loadout and not Loadout.isOpen() then
			Loadout.open()
		end
	else
		if Loadout and Loadout.isOpen() then
			Loadout.close()
		end
		update(function(s)
			s.page = name
		end)
	end
	if Camera and Camera.setMouseLocked then
		Camera.setMouseLocked(state.page == nil and not state.inLobby and not (Loadout and Loadout.isOpen()))
	end
	setMatchHud(wantHud())
end

function LobbyClient.closePage()
	if state.page == nil then
		return
	end
	LobbyClient.openPage(nil)
end

function LobbyClient.castVote(option: number)
	local m = softRequire({ "match", "MatchClient" })
	if m then
		click()
		m.castVote(option)
	end
end

function LobbyClient.start()
	if started then
		return
	end
	started = true
	Zap = softRequire({ "net", "NetClient" })
	Camera = softRequire({ "camera", "FirstPersonCamera" })
	Viewmodel = softRequire({ "viewmodel", "Viewmodel" })
	Movement = softRequire({ "movement", "MovementController" })
	CombatClient = softRequire({ "combat", "CombatClient" })
	Loadout = softRequire({ "loadout", "LoadoutController" })
	SoundManager = softRequire({ "core", "SoundManager" })
	Scene = softRequire({ "lobby", "LobbyScene" })
	if Scene then
		Scene.start()
	end
	local MatchClient = softRequire({ "match", "MatchClient" })

	if Loadout then
		-- док внутри Loadout: Leave — закрыть, остальные вкладки — страницы лобби
		Loadout.setDockHandler(function(name: string)
			if name == "Leave" or name == "Loadout" then
				Loadout.close()
			else
				LobbyClient.openPage(name)
			end
		end)
		Loadout.subscribe(function()
			setMatchHud(wantHud())
		end)
	end

	if MatchClient then
		MatchClient.VoteStarted:Connect(function(options, endsAt)
			update(function(s)
				s.vote = { options = options, endsAt = endsAt, counts = table.create(#options, 0), yourVote = nil, voters = {} }
			end)
		end)
		MatchClient.VoteUpdated:Connect(function(counts, yourVote, voters)
			local v = state.vote
			if v then
				update(function(s)
					s.vote = { options = v.options, endsAt = v.endsAt, counts = counts, yourVote = yourVote, voters = voters or v.voters, winner = v.winner, wonAt = v.wonAt }
				end)
			end
		end)
		MatchClient.VoteEnded:Connect(function(winner)
			local v = state.vote
			if v then
				update(function(s)
					s.vote = { options = v.options, endsAt = v.endsAt, counts = v.counts, yourVote = v.yourVote, voters = v.voters, winner = winner, wonAt = os.clock() }
				end)
			end
		end)
		-- ui-vote 30.11: итог приходит за VoteRevealTime до конца фазы — голосование держим до смены фазы
		-- (StateChanged ниже), иначе лобби на 2,5 с показало бы «матч идёт».
		MatchClient.StateChanged:Connect(function(st)
			if st.phase ~= "Voting" and state.vote then
				update(function(s)
					s.vote = nil
				end)
			end
		end)
	end

	-- Тип устройства для значка в списке сервера: тач без клавиатуры = телефон (сервер ставит атрибут Device)
	task.spawn(function()
		local ev = ReplicatedStorage:WaitForChild("DeviceType", 30)
		if ev and ev:IsA("RemoteEvent") then
			local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
			local rem = ev :: RemoteEvent
			rem:FireServer(if phone then "phone" else "pc")
		end
	end)

	player:GetAttributeChangedSignal(ATTR):Connect(onAttr)
	-- HUD матча v4: кнопка Lobby / клавиша L / LOBBY на карточке смерти ставят LobbyRequested
	player:GetAttributeChangedSignal("LobbyRequested"):Connect(function()
		LobbyClient.toLobby()
	end)
	-- HudV4 создаётся позже — выключить и его, если мы в лобби
	local pg = player:WaitForChild("PlayerGui")
	pg.ChildAdded:Connect(function(child)
		if child.Name == "HudV4" or child.Name == "GameUI" then
			task.defer(setMatchHud, wantHud())
		end
	end)
	player.CharacterAdded:Connect(function()
		task.defer(function()
			if state.inLobby and Viewmodel then
				Viewmodel.setVisible(false)
			end
			if state.inLobby and isFollow() then
				resetFollow() -- новый персонаж в лобби — камера снова за спиной, лицом к PLAY
			end
		end)
	end)
	-- lobby_v3: ПКМ-драг — орбита камеры, колесо — зум (только в лобби в режиме Follow)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.UserInputType == Enum.UserInputType.MouseButton2 and state.inLobby and isFollow()
			and state.page == nil and not (Loadout and Loadout.isOpen()) then
			rmbHeld = true
			rmbDelta = Vector2.zero
			rmbLastPos = Vector2.new(input.Position.X, input.Position.Y)
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and rmbHeld then
			rmbHeld = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		-- ПКМ-драг: движение мыши считаем и над ui (processed), раз орбита уже начата мимо кнопок
		if rmbHeld and input.UserInputType == Enum.UserInputType.MouseMovement then
			local dl = Vector2.new(input.Delta.X, input.Delta.Y)
			local pos = Vector2.new(input.Position.X, input.Position.Y)
			-- Delta пуст, если курсор не захвачен (Modal/другой скрипт сбросил MouseBehavior) — тогда по сдвигу позиции
			if dl.Magnitude < 1e-3 and rmbLastPos then
				dl = pos - rmbLastPos
			end
			rmbLastPos = pos
			rmbDelta += dl
			return
		end
		if not processed and input.UserInputType == Enum.UserInputType.MouseWheel and state.inLobby and isFollow() then
			followZoom = math.clamp(followZoom - input.Position.Z * 2, CAM.FollowZoomMin or 8, CAM.FollowZoomMax or 26)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		-- Bksp закрывает страницу; не во время выбора клавиши в Settings (там Bksp = отмена)
		if input.KeyCode == Enum.KeyCode.Backspace and state.page and player:GetAttribute("BA_KeyCapture") ~= true then
			LobbyClient.closePage()
		end
	end)
	-- Studio-only хук для агентов (perf-v3): модули из command bar — отдельная копия, поэтому через атрибут игрока
	-- BA_DevLobby = "page|Cases" / "page|" (закрыть) / "play" / "lobby". В игре не подключается.
	if game:GetService("RunService"):IsStudio() then
		player:GetAttributeChangedSignal("BA_DevLobby"):Connect(function()
			local v = player:GetAttribute("BA_DevLobby")
			if type(v) ~= "string" or v == "" then
				return
			end
			local cmd, arg = table.unpack(string.split(v, "|"))
			if cmd == "page" then
				LobbyClient.openPage(if arg and arg ~= "" then arg else nil)
			elseif cmd == "play" then
				LobbyClient.play()
			elseif cmd == "lobby" then
				LobbyClient.toLobby()
			end
		end)
	end
	onAttr()
	Logger.info("Lobby", `client ready, inLobby={state.inLobby}`)
end

return LobbyClient
