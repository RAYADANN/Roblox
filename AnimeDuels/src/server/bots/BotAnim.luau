--!strict
-- Простые анимации бота на сервере (у NPC нет клиентского Animate): стойка/ходьба + поза
-- «держит оружие». Стандартные R15-анимации Roblox — временно, до своих.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)

local BotAnim = {}

local function load(animator: Animator, id: string, priority: Enum.AnimationPriority): AnimationTrack?
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if not ok or track == nil then
		return nil
	end
	track.Priority = priority
	track.Looped = true
	return track
end

function BotAnim.attach(hum: Humanoid)
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator == nil then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local a = animator :: Animator
	local idle = load(a, CombatConfig.Anim.idle, Enum.AnimationPriority.Idle)
	local walk = load(a, CombatConfig.Anim.walk, Enum.AnimationPriority.Movement)
	local hold = load(a, CombatConfig.Anim.hold, Enum.AnimationPriority.Action)
	if idle then
		idle:Play()
	end
	if hold then
		hold:Play()
	end
	hum.Running:Connect(function(speed: number)
		if walk == nil then
			return
		end
		if speed > 0.5 then
			if not walk.IsPlaying then
				walk:Play(0.15)
			end
			walk:AdjustSpeed(speed / 16)
		elseif walk.IsPlaying then
			walk:Stop(0.2)
		end
	end)
end

return BotAnim
