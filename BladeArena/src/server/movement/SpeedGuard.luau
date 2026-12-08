--!strict
-- Мягкий серверный анти-чит скорости игроков (боты не проверяются: их физика на сервере).
-- Раз в SampleInterval сравнивает пройденный путь персонажа с «бюджетом» (AntiCheatConfig):
-- горизонталь и подъём отдельно, падение не ограничено. Превысил — откат к последней честной позиции,
-- обнуление скорости, предупреждение в лог (не чаще LogInterval). Кика нет.
-- Телепорты сервера (спавн) обязаны звать SpeedGuard.reset(character) — иначе это «рывок».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AntiCheatConfig = require(ReplicatedStorage.shared.config.AntiCheatConfig)
local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

type Track = {
	character: Model,
	lastPos: Vector3, -- последняя принятая позиция корня
	hBudget: number, -- studs, которые ещё можно пройти по горизонтали
	upBudget: number, -- studs, на которые ещё можно подняться
	graceUntil: number,
	strikes: number,
	loggedAt: number,
}

local SpeedGuard = {}

local tracks: { [Model]: Track } = {}
local started = false

local function limits(): (number, number, number, number)
	local tol = AntiCheatConfig.Tolerance
	local hRate = AntiCheatConfig.HorizontalMax * tol
	local jumpV = math.sqrt(2 * workspace.Gravity * MovementConfig.JumpHeight)
	-- Подъём в среднем медленнее, чем мгновенная скорость прыжка: бюджет пополняется за окно 1,5 с.
	local upRate = math.max(AntiCheatConfig.UpBurst / 1.5, AntiCheatConfig.WallJumpUp) * tol
	local upCap = math.max(AntiCheatConfig.UpBurst, jumpV * 0.2) * tol
	return hRate, hRate * AntiCheatConfig.BurstWindow, upRate, upCap
end

local function rootOf(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function SpeedGuard.reset(character: Model)
	local track = tracks[character]
	local root = rootOf(character)
	if not track or not root then
		return
	end
	local _, hCap, _, upCap = limits()
	track.lastPos = root.Position
	track.hBudget = hCap
	track.upBudget = upCap
	track.graceUntil = os.clock() + AntiCheatConfig.GraceAfterTeleport
end

-- CharacterAdded может прийти до того, как персонаж попал в workspace: родителя не требуем,
-- вне workspace check() только запоминает позицию.
local function watch(character: Model)
	local root = rootOf(character) or character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	tracks[character] = {
		character = character,
		lastPos = root.Position,
		hBudget = 0,
		upBudget = 0,
		graceUntil = 0,
		strikes = 0,
		loggedAt = -math.huge,
	}
	SpeedGuard.reset(character)
	character.Destroying:Connect(function()
		tracks[character] = nil
	end)
end

local function rollback(track: Track, root: BasePart, player: Player, h: number, up: number, dt: number)
	local character = track.character
	character:PivotTo(character:GetPivot() + (track.lastPos - root.Position))
	root.AssemblyLinearVelocity = Vector3.zero
	track.strikes += 1
	local now = os.clock()
	if now - track.loggedAt >= AntiCheatConfig.LogInterval then
		track.loggedAt = now
		local state = character:GetAttribute("MoveState")
		Logger.warn(
			"AntiCheat",
			`{player.Name}: рывок h={string.format("%.1f", h)} up={string.format("%.1f", up)} studs за {string.format("%.2f", dt)} с, MoveState={tostring(state)}, откатов {track.strikes}`
		)
	end
end

local function check(player: Player, track: Track, dt: number, now: number)
	local character = track.character
	local root = rootOf(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local inWorld = character:IsDescendantOf(workspace)
	if not root or not humanoid or not inWorld or humanoid.Health <= 0 or root.Anchored or humanoid.SeatPart then
		if root then
			track.lastPos = root.Position
		end
		return
	end
	local hRate, hCap, upRate, upCap = limits()
	track.hBudget = math.min(track.hBudget + hRate * dt, hCap)
	track.upBudget = math.min(track.upBudget + upRate * dt, upCap)
	local delta = root.Position - track.lastPos
	if now < track.graceUntil then
		track.lastPos = root.Position
		return
	end
	local h = Vector3.new(delta.X, 0, delta.Z).Magnitude
	local up = math.max(delta.Y, 0)
	if h > track.hBudget or up > track.upBudget then
		rollback(track, root, player, h, up, dt)
		return
	end
	track.hBudget -= h
	track.upBudget -= up
	track.lastPos = root.Position
end

function SpeedGuard.start()
	if started or not AntiCheatConfig.Enabled then
		return
	end
	started = true
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(watch)
		player.CharacterRemoving:Connect(function(character: Model)
			tracks[character] = nil
		end)
		if player.Character then
			task.spawn(watch, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < AntiCheatConfig.SampleInterval then
			return
		end
		local step = acc
		acc = 0
		local now = os.clock()
		for character, track in tracks do
			local player = Players:GetPlayerFromCharacter(character)
			if player then
				check(player, track, step, now)
			end
		end
	end)
	Logger.info("AntiCheat", "speed guard started")
end

return SpeedGuard
