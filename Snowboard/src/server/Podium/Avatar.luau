--!strict
-- Podium/Avatar (lb 19.11): общий код аватаров лобби — статуи пьедестала (PodiumService) и чемпионы табло
-- TOP SPENDERS / MOST PLAYED (Progression/StatChampionService).
--   R15 из HumanoidDescription игрока (кэш по UserId), скрипт Animate удалён (никаких скриптов игрока), корень Anchored,
--   все части без коллизий / касаний / запросов. Строится на сервере один раз на смену игрока, не каждый кадр.
--   Анимация — через Animator модели на сервере (трек реплицируется клиентам сам).
local Players = game:GetService("Players")

local Avatar = {}

-- стандартные R15-танцы из Animate (emote /e dance, dance2, dance3) — ассеты Roblox, ничего не загружаем
Avatar.Dances = {
	Dance = "rbxassetid://507771019",
	Dance2 = "rbxassetid://507776043",
	Dance3 = "rbxassetid://507777268",
}

local descCache: { [number]: HumanoidDescription } = {}

function Avatar.Description(userId: number): HumanoidDescription
	local d = descCache[userId]
	if d then
		return d
	end
	local ok, res = pcall(Players.GetHumanoidDescriptionFromUserId, Players, math.max(userId, 1))
	local desc = if ok and res then res :: HumanoidDescription else Instance.new("HumanoidDescription")
	descCache[userId] = desc
	return desc
end

-- R15-риг игрока: Animate удалён, HRP Anchored, Humanoid без физики. nil — Roblox не отдал модель.
function Avatar.Rig(userId: number, name: string): (Model?, Humanoid?, BasePart?)
	local ok, model = pcall(Players.CreateHumanoidModelFromDescription, Players, Avatar.Description(userId), Enum.HumanoidRigType.R15)
	if not ok or not model then
		warn("[Avatar] rig build failed:", model)
		return nil, nil, nil
	end
	local m = model :: Model
	m.Name = name
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		m:Destroy()
		return nil, nil, nil
	end
	local animate = m:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	hum.DisplayName = name
	hum.PlatformStand = true
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	root.Anchored = true
	return m, hum, root
end

-- ноги на верхней грани точки, лицом по LookVector точки
function Avatar.StandOn(m: Model, hum: Humanoid, root: BasePart, spot: BasePart): number
	local floorY = hum.HipHeight + root.Size.Y / 2
	local top = spot.CFrame * CFrame.new(0, spot.Size.Y / 2, 0)
	m:PivotTo(top * CFrame.new(0, floorY + 0.02, 0))
	return floorY
end

-- анкерится только корень (остальное держат Motor6D), никаких коллизий
function Avatar.Seal(m: Model, root: BasePart)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
end

-- зацикленная анимация через Animator (сервер, один раз). nil — не загрузилась (лог, модель стоит в T/A-позе).
function Avatar.PlayLoop(m: Model, animId: string): AnimationTrack?
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum then
		return nil
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local anim = Instance.new("Animation")
	anim.Name = "Loop"
	anim.AnimationId = animId
	anim.Parent = m
	local ok, track = pcall((animator :: Animator).LoadAnimation, animator :: Animator, anim)
	if not ok or not track then
		warn("[Avatar] animation failed:", animId, track)
		return nil
	end
	local t = track :: AnimationTrack
	t.Looped = true
	t.Priority = Enum.AnimationPriority.Action
	t:Play(0.3)
	return t
end

return Avatar
