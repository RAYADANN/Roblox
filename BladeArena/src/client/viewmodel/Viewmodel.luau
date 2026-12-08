--!strict
-- Руки от первого лица (GDD §4.3): риг у камеры, рендер «поверх мира» (уменьшенная модель у самых глаз +
-- компенсация FOV = собственный FOV рук; у стены руки отводятся назад), bob/sway/инерция, ножи в кистях,
-- руки = Roblox-«палки» цвета аватара, как в RA/Knife Duels (ViewmodelRig v3, пересборка при смене цвета), анимации по имени.
-- Ставится каждый кадр сразу после камеры.
--
-- Публичное: Viewmodel.play(name, opts), stop(name), isPlaying(name), getKnifePoint(hand), setVisible(bool).

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local ViewmodelAnims = require(ReplicatedStorage.shared.anims.ViewmodelAnims)
local ViewmodelAnimator = require(script.Parent.ViewmodelAnimator)
local ViewmodelKnives = require(script.Parent.ViewmodelKnives)
local ViewmodelMotion = require(script.Parent.ViewmodelMotion)
local ViewmodelRig = require(script.Parent.ViewmodelRig)

export type AnimName = ViewmodelAnimator.AnimName

export type Providers = {
	getState: () -> string,
	getVelocity: () -> Vector3,
	getWallSide: () -> number,
	getLookDelta: () -> (number, number),
	getKnives: () -> (number, boolean), -- (ножей в обойме, идёт перезарядка)
	isReduceMotion: (() -> boolean)?,
}

local VM = CameraConfig.Viewmodel
local INSPECT_ACTION = "BA_Inspect"
local INSPECT_PAD = { Enum.KeyCode.DPadUp } -- клавиатура — из настроек (Keybinds "Inspect": F)
local ANCHOR = Vector3.new(0, -0.6, -1.05) -- якорь рук перед камерой, единицы рук

local Viewmodel = {}

local player = Players.LocalPlayer
local providers: Providers? = nil
local rig: ViewmodelRig.Rig? = nil
local animator: ViewmodelAnimator.ViewmodelAnimator? = nil
local knives: ViewmodelKnives.Knives? = nil
local visible = true
local wallPull = 0
local loopName: AnimName? = nil
local loopMirror = false
local eventListeners: { ViewmodelAnimator.EventCallback } = {}
local sendAt: { [string]: number } = {} -- поза G: время жеста «отправить» по сторонам
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true
wallParams.IgnoreWater = true

local function destroyRig()
	if knives then
		ViewmodelKnives.destroy(knives) -- таймлайны KnifeFxV5 (vfx-enable): без утечек при пересборке
	end
	if animator then
		animator:destroy()
	end
	if rig then
		ViewmodelRig.destroy(rig)
	end
	rig, animator, knives, loopName = nil, nil, nil, nil
end

-- perf-match2 30.11: «подпись» вида рук — всё, из чего ViewmodelRig/ViewmodelKnives строят модель (цвет рук из
-- BodyColors/частей, шаблон рубашки, поза, нож/скин/эффект). Респаун с той же подписью не пересобирает руки
-- (было ~36 мс на кадр респауна): риг и ножи остаются, сбрасывается только аниматор.
-- Studio A/B: workspace.BA_PerfLegacy = true / "match" / "match2" — пересборка всегда, как было.
local RunService = game:GetService("RunService")
local function reuseOff(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match" or v == "match2")
end

local function armColor(character: Model, prefix: string): string
	local bc = character:FindFirstChildOfClass("BodyColors")
	if bc then
		return tostring((bc :: any)[prefix .. "ArmColor3"])
	end
	local part = character:FindFirstChild(prefix .. "LowerArm") or character:FindFirstChild(prefix .. " Arm")
	return if part and part:IsA("BasePart") then tostring(part.Color) else "-"
end

local function lookSignature(character: Model?): string
	if not character then
		return "none"
	end
	local shirt = character:FindFirstChildOfClass("Shirt")
	local parts = {
		armColor(character, "Right"),
		armColor(character, "Left"),
		if shirt then shirt.ShirtTemplate else "",
	}
	for _, attr in { "KnifeId", "KnifeFx", "KnifeSkin", "VMPose" } do
		table.insert(parts, tostring(player:GetAttribute(attr)))
	end
	return table.concat(parts, "|")
end

local rigSignature: string? = nil

local function newAnimator(built: ViewmodelRig.Rig)
	animator = ViewmodelAnimator.new(built)
	animator:onEvent(function(name, hand, clip)
		for _, cb in eventListeners do
			task.spawn(cb, name, hand, clip)
		end
	end)
end

-- Собирает руки из текущего персонажа (его R15-руки, цвета, рубашка). Анимации-циклы перезапустятся сами.
local function buildRig(character: Model?)
	destroyRig()
	local built = ViewmodelRig.build(character)
	built.model.Parent = Workspace.CurrentCamera
	rig = built
	newAnimator(built)
	knives = ViewmodelKnives.new(built)
	rigSignature = lookSignature(character)
end

-- Тот же вид — оставить риг и ножи, заново только аниматор (активные клипы/обойма в руках сбрасываются).
local function reuseRig(character: Model?): boolean
	local r = rig
	if not r or reuseOff() or rigSignature ~= lookSignature(character) or not r.model.Parent then
		return false
	end
	if animator then
		animator:destroy()
	end
	loopName = nil
	table.clear(sendAt)
	for name, joint in r.joints do
		local c0 = r.baseC0[name]
		if c0 then
			joint.C0 = c0
		end
	end
	newAnimator(r)
	return true
end

local function ensureRig(character: Model?)
	if not reuseRig(character) then
		buildRig(character)
	end
end

local rebuildToken = 0
local function scheduleRebuild(character: Model)
	rebuildToken += 1
	local token = rebuildToken
	task.delay(VM.RebuildDebounce, function()
		if token == rebuildToken and player.Character == character and character.Parent then
			ensureRig(character)
		end
	end)
end

local characterConns: { RBXScriptConnection } = {}
local function disconnectCharacter()
	for _, c in characterConns do
		c:Disconnect()
	end
	table.clear(characterConns)
end

local SOURCE_SET: { [string]: boolean } = {}
for _, n in ViewmodelRig.SourceNames do
	SOURCE_SET[n] = true
end

local function isLookSource(inst: Instance): boolean
	return SOURCE_SET[inst.Name] == true or inst:IsA("Shirt") or inst:IsA("BodyColors")
end

-- Смена аватара/одежды/цвета (ApplyDescription, догрузка внешности) → пересборка рук с дебаунсом.
local function watchLook(character: Model)
	disconnectCharacter()
	local function watchPart(inst: Instance)
		if inst:IsA("BasePart") and SOURCE_SET[inst.Name] then
			table.insert(characterConns, inst:GetPropertyChangedSignal("Color"):Connect(function()
				scheduleRebuild(character)
			end))
		elseif inst:IsA("BodyColors") or inst:IsA("Shirt") then
			-- v4: цвет рук берётся из BodyColors — ApplyDescription меняет его свойства на месте (не пересоздаёт),
			-- без этой подписки руки оставались в цветах на момент спавна (баг «цвет не подхватился» в v3).
			table.insert(characterConns, inst.Changed:Connect(function()
				scheduleRebuild(character)
			end))
		end
	end
	for _, child in character:GetChildren() do
		watchPart(child)
	end
	table.insert(characterConns, character.ChildAdded:Connect(function(child)
		if isLookSource(child) then
			watchPart(child)
			scheduleRebuild(character)
		end
	end))
	table.insert(characterConns, character.ChildRemoved:Connect(function(child)
		if isLookSource(child) then
			scheduleRebuild(character)
		end
	end))
end

local function onCharacter(character: Model)
	ViewmodelMotion.reset()
	wallParams.FilterDescendantsInstances = { character }
	character:WaitForChild("RightHand", 2)
	character:WaitForChild("LeftHand", 1)
	if player.Character ~= character then
		return
	end
	ensureRig(character)
	watchLook(character)
	Viewmodel.play("equip")
end

-- Руки уходят назад/вниз, когда перед лицом стена (не входят в геометрию).
local function wallPullback(cameraCF: CFrame, dt: number): number
	local reach = VM.WallProbe * VM.Scale
	local hit = Workspace:Raycast(cameraCF.Position, cameraCF.LookVector * reach, wallParams)
	local target = if hit then 1 - hit.Distance / reach else 0
	wallPull += (target - wallPull) * math.min(1, dt * 14)
	return wallPull
end

local function knifeVisibility(frame: ViewmodelAnimator.Frame): (number, number)
	local p = providers
	local count, reloading = 8, false
	if p then
		count, reloading = p.getKnives()
	end
	if reloading or count > 0 then
		if not reloading and count >= 2 and animator then
			animator:setLoaded(true, true) -- сверка: в обойме ≥ 2 — в обеих руках по ножу
		end
		return frame.knifeR, frame.knifeL
	end
	return 0, 0
end

-- Циклы рук для настоящих анимаций (у процедурной версии циклы ведёт ViewmodelMotion).
local function locomotionLoop(state: string, speed: number): AnimName
	if state == "Slide" then
		return "slide"
	elseif state == "WallRun" then
		return "wallrun"
	elseif state == "Run" and speed > MovementConfig.RunSpeed * ViewmodelAnims.Tune.RunFromSpeed then
		return "run"
	elseif state == "Run" and speed > 2 then
		return "walk"
	end
	return "idle"
end

local function updateLoop(anim: ViewmodelAnimator.ViewmodelAnimator, state: string, velocity: Vector3, wallSide: number)
	local name = locomotionLoop(state, Vector3.new(velocity.X, 0, velocity.Z).Magnitude)
	local mirror = name == "wallrun" and wallSide < 0 -- клип написан для стены справа
	if name == loopName and mirror == loopMirror then
		return
	end
	if loopName then
		anim:stop(loopName)
	end
	loopName, loopMirror = name, mirror
	if anim:hasReal(name) then
		anim:play(name, { mirror = mirror })
	end
end

-- Точки ножей в руках (для getKnifePoint); пишутся каждый кадр.
local lastKnifePoint: { [string]: { pos: Vector3, at: number } } = {}
local function sideOf(hand: string): string
	return if hand == "Left" or hand == "L" then "L" else "R"
end

local function samplePoint(side: string): Vector3?
	local kn = knives
	if not kn then
		return nil
	end
	local p = kn:tipPosition(side)
	if not p and rig then
		local att = if side == "L" then rig.knifeL else rig.knifeR
		p = att.WorldPosition
	end
	return p
end

local function recordKnifePoints()
	local now = os.clock()
	for _, side in { "R", "L" } do
		local p = samplePoint(side)
		if p then
			lastKnifePoint[side] = { pos = p, at = now }
		end
	end
end

-- Поза G (парящие ножи): жест «отправить» — кисть броска коротко толкается вперёд-вверх поверх клипа броска.
-- Аниматор каждый шаг ставит C0 заново, поэтому добавка после step не копится.
local function applySendGesture(r: ViewmodelRig.Rig, _dt: number)
	local g = (r.pose :: any).Float
	local cfgSend = g and g.Send
	if not cfgSend then
		return
	end
	local now = os.clock()
	for side, t0 in sendAt do
		local age = now - t0
		local dur = cfgSend.Duration
		if age > dur then
			sendAt[side] = nil
			continue
		end
		local x = age / dur
		local peak = cfgSend.Peak
		local w = if x < peak then 1 - (1 - x / peak) ^ 2 else (1 - (x - peak) / (1 - peak)) ^ 2
		local motor = r.joints[(if side == "L" then "Left" else "Right") .. "Shoulder"]
		if motor then
			local sign = if side == "L" then -1 else 1
			local off: Vector3 = cfgSend.Offset
			local push = Vector3.new(off.X * sign, off.Y, off.Z) * w
			motor.C0 = CFrame.new(push) * motor.C0 * CFrame.Angles(math.rad(cfgSend.PitchDeg * w), 0, 0)
		end
	end
end

-- Каждый кадр после камеры (FirstPersonCamera.Updated).
function Viewmodel.update(cameraCF: CFrame, dt: number)
	local p = providers
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local r = rig
	if not r or not p or not visible or not humanoid or humanoid.Health <= 0 then
		if r then
			r.root.CFrame = cameraCF * CFrame.new(0, 0, 50) -- спрятать за камерой (без пересоздания)
		end
		if knives then
			knives:update(0, 0, 0, nil, nil, nil, nil, dt) -- ножи тоже (раньше висели в кадре на экране смерти)
		end
		return
	end
	local anim = animator :: ViewmodelAnimator.ViewmodelAnimator
	local state = p.getState()
	local velocity = p.getVelocity()
	updateLoop(anim, state, velocity, p.getWallSide())
	local bobPhase, bobAmp = ViewmodelMotion.getBob()
	local frame = anim:step(dt, { bobPhase = bobPhase, bobAmp = bobAmp })
	local yawDelta, pitchDelta = p.getLookDelta()
	local motion = ViewmodelMotion.update({
		dt = dt,
		camera = cameraCF,
		state = state,
		velocity = velocity,
		wallSide = p.getWallSide(),
		aiming = player:GetAttribute("Aiming") == true,
		yawRate = if dt > 0 then yawDelta / dt else 0,
		pitchRate = if dt > 0 then pitchDelta / dt else 0,
		reduceMotion = if p.isReduceMotion then p.isReduceMotion() else false,
	})
	local pull = wallPullback(cameraCF, dt) * VM.WallPullback
	local local0 = CFrame.new(ANCHOR + VM.Offset + Vector3.new(0, -pull * 0.6, pull)) * motion * frame.root

	-- Собственный FOV рук: позиция масштабируется к камере так, чтобы размер на экране не зависел от FOV.
	local camera = Workspace.CurrentCamera
	local fov = if camera then camera.FieldOfView else VM.OwnFov
	local k = math.tan(math.rad(VM.OwnFov) / 2) / math.tan(math.rad(fov) / 2)
	local placed = CFrame.new(local0.Position * (VM.Scale * k)) * local0.Rotation
	r.root.CFrame = cameraCF * placed

	local kr, kl = knifeVisibility(frame)
	local kn = knives :: ViewmodelKnives.Knives
	local count, reloading = p.getKnives()
	if kn.float then
		applySendGesture(r, dt)
	end
	kn:update(kr, kl, frame.spinR, frame.knifeOffsetR, frame.knifeOffsetL, count, reloading, dt)
	recordKnifePoints()
end

local function onInspect(_: string, inputState: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin and not Viewmodel.isPlaying("throw_R") and not Viewmodel.isPlaying("throw_L") then
		Viewmodel.play("inspect")
	end
	return Enum.ContextActionResult.Pass
end

-- Тестовый переключатель позы для сравнения в игре (Daniil, 21.11): V по кругу «обычная → G3 → обычная».
-- Меняет только атрибут VMPose на LocalPlayer (руки пересобираются, как при смене ножа); обойма и бросок не трогаются.
-- Подсказка — маленькая надпись внизу слева. Только ПК/геймпад: на мобилке пока не нужно.
local POSE_ACTION = "BA_VMPoseCycle"
local POSE_CYCLE = { { id = "", name = "Default" }, { id = "G", name = "G3 Blade Storm" } }
local poseHint: TextLabel? = nil

local function poseIndex(): number
	local cur = player:GetAttribute("VMPose")
	cur = if type(cur) == "string" then cur else ""
	if cur == "G3" then
		cur = "G"
	end
	for i, e in POSE_CYCLE do
		if e.id == cur then
			return i
		end
	end
	return 0 -- другой пресет (A..F, G1, G2): следующее нажатие вернёт обычную
end

local function updatePoseHint()
	local label = poseHint
	if not label then
		return
	end
	local i = poseIndex()
	local cur = player:GetAttribute("VMPose")
	local name = if i > 0 then POSE_CYCLE[i].name else tostring(cur)
	label.Text = "Pose: " .. name .. "   [V]"
end

local function makePoseHint()
	local UserInputService = game:GetService("UserInputService")
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "BA_VMPoseHint"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 24, 1, -64)
	label.Size = UDim2.fromOffset(260, 22)
	label.BackgroundColor3 = Color3.fromRGB(14, 18, 32)
	label.BackgroundTransparency = 0.35
	label.TextColor3 = Color3.fromRGB(235, 238, 245)
	label.TextTransparency = 0.05
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.AutomaticSize = Enum.AutomaticSize.X
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = label
	label.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	poseHint = label
	updatePoseHint()
end

local function onPoseCycle(_: string, inputState: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	local i = poseIndex()
	local nextEntry = POSE_CYCLE[(i % #POSE_CYCLE) + 1]
	player:SetAttribute("VMPose", nextEntry.id)
	return Enum.ContextActionResult.Sink
end

function Viewmodel.start(p: Providers)
	providers = p
	local Keybinds = require(script.Parent.Parent.settings.Keybinds)
	local function bindInspect()
		ContextActionService:UnbindAction(INSPECT_ACTION)
		ContextActionService:BindAction(INSPECT_ACTION, onInspect, false, table.unpack(Keybinds.casInputs("Inspect", INSPECT_PAD)))
	end
	bindInspect()
	Keybinds.onChanged(bindInspect)
	ContextActionService:BindAction(POSE_ACTION, onPoseCycle, false, Enum.KeyCode.V)
	player:GetAttributeChangedSignal("VMPose"):Connect(updatePoseHint)
	task.spawn(makePoseHint)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	-- Loadout (ui_loadout_v1): сменили нож/скин — пересобрать руки с новым ножом.
	-- VMPose — тестовый переключатель пресета позы ножей (vm-pose): "A".."F" или "" (базовая поза).
	for _, attr in { "KnifeId", "KnifeFx", "KnifeSkin", "VMPose" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			local character = player.Character
			if character and rig then
				scheduleRebuild(character)
			end
		end)
	end
end

-- API анимаций (аниматор подставляет настоящие в Assets.Anims.Viewmodel — код не меняется).
-- Бросок, после которого в обойме ≤ 1 ножа, — «последний нож» (рука возвращается пустой).
function Viewmodel.play(name: AnimName, options: ViewmodelAnimator.PlayOptions?): boolean
	local a = animator
	if not a then
		return false
	end
	if (name == "throw_R" or name == "throw_L" or name == "throw_last") and knives and knives.float then
		sendAt[if name == "throw_L" or (options and options.mirror) then "L" else "R"] = os.clock()
	end
	if (name == "throw_R" or name == "throw_L") and providers then
		local count = (providers :: Providers).getKnives()
		if count <= 1 then
			local opts: ViewmodelAnimator.PlayOptions = table.clone(options or {})
			opts.mirror = name == "throw_L"
			return a:play("throw_last", opts)
		end
	end
	return a:play(name, options)
end

-- События анимаций рук (звук/VFX): name = "release" | "knife_in_hand" | "clink" | "flip" | "plant" | "grab",
-- hand = "R" | "L" | nil, clip = имя клипа. Возвращает функцию отписки. Переживает пересборку рук.
function Viewmodel.onAnimEvent(callback: ViewmodelAnimator.EventCallback): () -> ()
	table.insert(eventListeners, callback)
	return function()
		local i = table.find(eventListeners, callback)
		if i then
			table.remove(eventListeners, i)
		end
	end
end

function Viewmodel.stop(name: AnimName, fade: number?)
	local a = animator
	if a then
		a:stop(name, fade)
	end
end

function Viewmodel.isPlaying(name: AnimName): boolean
	local a = animator
	return if a then a:isPlaying(name) else false
end

-- Мировая точка ножа в руке ("Right"/"Left" или "R"/"L") — откуда визуально вылетает свой нож.
-- Отдаётся всегда, пока есть риг: острие ножа → точка Attachment кисти → последняя точка, записанная в кадре
-- (на release нож уже скрыт/сорван, но кисть и кэш живы). nil — только если рига нет совсем (нет персонажа).
function Viewmodel.getKnifePoint(hand: string): Vector3?
	local side = sideOf(hand)
	if not visible or not rig then
		return nil -- руки спрятаны за камерой: точка бессмысленна, вызывающий берёт смещение от камеры
	end
	local p = samplePoint(side)
	if p then
		return p
	end
	local cached = lastKnifePoint[side]
	if cached and os.clock() - cached.at < 0.5 then
		return cached.pos
	end
	return nil
end

function Viewmodel.setVisible(value: boolean)
	visible = value
end

-- Разовые анимации на смену состояния движения (перелаз, подъём).
function Viewmodel.onStateChanged(new: string, _old: string)
	if new == "Vault" then
		Viewmodel.play("vault")
	elseif new == "Climb" then
		Viewmodel.play("climb")
	end
	if new ~= "Run" and Viewmodel.isPlaying("inspect") then
		Viewmodel.stop("inspect")
	end
end

-- Толчки движения (подключает FeelBoot).
Viewmodel.onLanded = ViewmodelMotion.onLanded
Viewmodel.onJumped = ViewmodelMotion.onJumped

return Viewmodel
