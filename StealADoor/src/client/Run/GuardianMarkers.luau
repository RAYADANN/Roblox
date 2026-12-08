--!strict
-- GuardianMarkers (coder-core, клиент): отклик хранителя по маркерам клипов (animator_v1), а не по началу состояния.
-- Клипы играет сервер (Animator реплицирует треки) — ловим их через Animator.AnimationPlayed и узнаём по AnimationId
-- из Assets.Anims.<World><Key>. Маркеры: Wake — Roar/Impact("Slam"), Hit — Impact("Swipe"), Run — Step("Front"/"Hind").
-- Страховка: клипа нет (заглушка) — событие сразу; маркер не пришёл — через Fallback[key] с начала состояния.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuardianMarkers = {}

-- marker: "Roar" | "Impact" | "Step"; key: клип ("Wake" | "Hit" | "Run" | "Cutscene"); param — значение маркера
export type Handler = (guardian: Model, key: string, marker: string, param: string) -> ()

-- главное событие состояния → маркер, который его «закрывает», и страховка по времени (с)
local MAIN: { [string]: { marker: string, fallback: number } } = {
	Wake = { marker = "Roar", fallback = 0.6 }, -- ForestWake: Roar 0.42
	Hit = { marker = "Impact", fallback = 0.45 }, -- ForestHit: Impact 0.30 (= WorldConfig.Guardian.HitImpactMax)
}
local MARKERS = { "Roar", "Impact", "Step" }

local handler: Handler = function() end
local pending: { [Model]: { [string]: number } } = {} -- guardian → key → токен ожидания главного маркера
local hooked: { [Animator]: boolean } = {}

local function animOf(world: string, key: string): Animation?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Anims")
	local a = folder and folder:FindFirstChild(world .. key)
	return if a and a:IsA("Animation") then a else nil
end

local function keyOf(world: string, track: AnimationTrack): string?
	local id = track.Animation and track.Animation.AnimationId
	for _, key in { "Wake", "Hit", "Run", "Cutscene", "Sleep", "Idle" } do
		local a = animOf(world, key)
		if a and a.AnimationId == id then
			return key
		end
	end
	return nil
end

local function emit(guardian: Model, key: string, marker: string, param: string)
	local main = MAIN[key]
	if main and main.marker == marker then
		local p = pending[guardian]
		if not (p and p[key]) then
			return -- уже отыграно (страховкой) или состояние сменилось
		end
		p[key] = nil
	end
	local ok, err = pcall(function()
		handler(guardian, key, marker, param)
	end)
	if not ok then
		warn("[GuardianMarkers] handler error:", err)
	end
end

-- Подписать маркеры трека (и для локальных треков, напр. кат-сцены).
function GuardianMarkers.Hook(guardian: Model, key: string, track: AnimationTrack)
	for _, m in MARKERS do
		track:GetMarkerReachedSignal(m):Connect(function(param: any)
			if m == "Step" then
				guardian:SetAttribute("AnimSteps", true) -- локально: шаги идут маркерами → таймеры vfx/звука молчат
			end
			emit(guardian, key, m, tostring(param or ""))
		end)
	end
end

local function hookAnimator(guardian: Model, animator: Animator)
	if hooked[animator] then
		return
	end
	hooked[animator] = true
	animator.AnimationPlayed:Connect(function(track: AnimationTrack)
		local world = guardian:GetAttribute("World")
		local key = if type(world) == "string" then keyOf(world, track) else nil
		if key and key ~= "Cutscene" then -- Cutscene подписывает Cutscene.luau (локальный трек)
			GuardianMarkers.Hook(guardian, key, track)
		end
	end)
	animator.AncestryChanged:Connect(function()
		if not animator:IsDescendantOf(workspace) then
			hooked[animator] = nil
		end
	end)
end

local watched: { [Model]: boolean } = {}

local function watch(guardian: Model)
	if watched[guardian] then
		return
	end
	watched[guardian] = true
	guardian.Destroying:Connect(function()
		watched[guardian] = nil
		pending[guardian] = nil
	end)
	local function scan(d: Instance)
		local owner = d.Parent
		if d:IsA("Animator") and owner and (owner:IsA("AnimationController") or owner:IsA("Humanoid")) then
			hookAnimator(guardian, d :: Animator)
		end
	end
	for _, d in guardian:GetDescendants() do
		scan(d)
	end
	guardian.DescendantAdded:Connect(scan)
end

-- Сервер сменил состояние хранителя: ждём главный маркер; нет клипа — сразу; не пришёл — по страховке.
function GuardianMarkers.OnState(guardian: Model?, state: string)
	if not guardian then
		return
	end
	local p = pending[guardian] or {}
	pending[guardian] = p
	table.clear(p)
	local main = MAIN[state]
	if not main then
		return
	end
	local world = guardian:GetAttribute("World")
	if type(world) ~= "string" or not animOf(world, state) then
		p[state] = 1
		emit(guardian, state, main.marker, "")
		return
	end
	local token = os.clock()
	p[state] = token
	task.delay(main.fallback, function()
		if p[state] == token and guardian.Parent then
			emit(guardian, state, main.marker, "")
		end
	end)
end

function GuardianMarkers.Start(onMarker: Handler)
	handler = onMarker
	local function onCopy(copy: Instance)
		local function check(d: Instance)
			if d:IsA("Model") and d.Name == "Guardian" then
				watch(d)
			end
		end
		for _, c in copy:GetChildren() do
			check(c)
		end
		copy.ChildAdded:Connect(check)
	end
	task.spawn(function()
		local copies = workspace:WaitForChild("WorldCopies")
		for _, c in copies:GetChildren() do
			onCopy(c)
		end
		copies.ChildAdded:Connect(onCopy)
		copies.ChildRemoved:Connect(function()
			for g in pending do
				if not g.Parent then
					pending[g] = nil
				end
			end
		end)
	end)
end

return GuardianMarkers
