--!strict
-- Анимации тела бота на сервере (реплицируются всем): Idle / Run / Jump / Fall из BotConfig.Animations (пак — BotConfig.AnimPack).
-- Временная замена стандартного Animate, пока animator не сделает свои (GDD §4.3).
-- Ставит MoveState ("Run" / "Air") — как coder-feel у игроков, чтобы VFX/звук читали одинаково.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotConfig = require(ReplicatedStorage.shared.config.BotConfig)

local BotAnimator = {}

type Tracks = { [string]: AnimationTrack }

local function load(animator: Animator, id: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack?
	if id == "" then
		return nil
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	anim:Destroy()
	if not ok then
		return nil
	end
	track.Priority = priority
	track.Looped = looped
	return track
end

local function playOnly(tracks: Tracks, name: string, speed: number)
	for key, track in tracks do
		if key == name then
			if not track.IsPlaying then
				track:Play(0.15)
			end
			track:AdjustSpeed(speed)
		elseif track.IsPlaying then
			track:Stop(0.15)
		end
	end
end

-- Возвращает функцию очистки (вызывать при смерти/удалении).
function BotAnimator.attach(model: Model, humanoid: Humanoid): () -> ()
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		local created = Instance.new("Animator")
		created.Parent = humanoid
		animator = created
	end
	local a = animator :: Animator
	local tracks: Tracks = {}
	local ids = BotConfig.Animations
	local function add(name: string, id: string, priority: Enum.AnimationPriority, looped: boolean)
		local track = load(a, id, priority, looped)
		if track then
			tracks[name] = track
		end
	end
	add("Idle", ids.Idle, Enum.AnimationPriority.Idle, true)
	add("Run", ids.Run, Enum.AnimationPriority.Movement, true)
	add("Jump", ids.Jump, Enum.AnimationPriority.Movement, false)
	add("Fall", ids.Fall, Enum.AnimationPriority.Movement, true)

	local airborne = false
	local connections: { RBXScriptConnection } = {}
	table.insert(
		connections,
		humanoid.Running:Connect(function(speed)
			if airborne then
				return
			end
			if speed > 0.5 then
				playOnly(tracks, "Run", math.max(speed / BotConfig.RunAnimSpeedBase, 0.3))
			else
				playOnly(tracks, "Idle", 1)
			end
		end)
	)
	table.insert(
		connections,
		humanoid.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Jumping then
				airborne = true
				model:SetAttribute("MoveState", "Air")
				playOnly(tracks, "Jump", 1)
			elseif new == Enum.HumanoidStateType.Freefall then
				airborne = true
				model:SetAttribute("MoveState", "Air")
				playOnly(tracks, "Fall", 1)
			elseif new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
				airborne = false
				model:SetAttribute("MoveState", "Run")
			end
		end)
	)
	model:SetAttribute("MoveState", "Run")
	playOnly(tracks, "Idle", 1)

	return function()
		for _, c in connections do
			c:Disconnect()
		end
		for _, track in tracks do
			track:Stop(0.1)
		end
	end
end

return BotAnimator
