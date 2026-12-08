--!strict
-- Числа урона у точки попадания (coder-hs2 28.11, RA C6): тело — «100» белое, хедшот — «999» золото #FFD84A,
-- ExtraBold кита с тёмной обводкой. Только текст — без нарисованных кодом украшений.
-- Анимация: тело pop 1,3 → 1 за 0,07 с (Quad Out); хедшот pop 1,7 → 1 за 0,12 с (Back Out) + доворот наклона;
-- дрейф вверх-вправо ≈ 26 px, fade в последние 0,25 с, жизнь 0,75 с. Издалека мельче (размер по дистанции при спавне).
-- Источники: CombatClient.HitPredicted (мгновенно; «в голову?» — локальная проверка по стандартному хитбоксу Head),
-- Hit (подтверждение без предсказания), Kill (сервер знает хедшот точно → число перекрашивается и пере-«попает»).
-- Перф: пул UiConfig.DamageNumbers.pool TextLabel в одном ScreenGui, без новых инстансов в бою; RenderStepped
-- подключён, только пока на экране есть числа. Настройка: Settings → HUD → Damage numbers (hud.damageNumbers).
-- Все числа — UiConfig.DamageNumbers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local UiConfig = require(script.Parent.Parent.Parent.arena.UiConfig)
local Tokens = require(script.Parent.Parent.kit.Tokens)
local SettingsBridge = require(script.Parent.Parent.settings.Bridge)

local CFG = UiConfig.DamageNumbers
local COLOR_BODY = Color3.new(1, 1, 1)
local COLOR_HEAD = Color3.fromHex("#FFD84A")
local REF = Vector2.new(1920, 1080)
local TOUCH_BOOST = 1.4 -- как HudCanvas

type Slot = {
	label: TextLabel,
	stroke: UIStroke,
	scale: UIScale,
	active: boolean,
	victim: Model?,
	pos: Vector3,
	born: number, -- os.clock: жизнь и дрейф
	popAt: number, -- os.clock: pop (перезапускается при поправке сервера)
	head: boolean,
	tilt: number,
}

local DamageNumbers = {}

local function ease(a: number, style: Enum.EasingStyle, dir: Enum.EasingDirection?): number
	return TweenService:GetValue(math.clamp(a, 0, 1), style, dir or Enum.EasingDirection.Out)
end

local function enabled(): boolean
	local sc = SettingsBridge.client()
	if not sc then
		return true
	end
	local s = sc.get()
	return not (s and s.hud and s.hud.damageNumbers == false)
end

-- design px → экранные px (как HudCanvas: 1080p, телефон крупнее)
local function uiScale(): number
	local cam = Workspace.CurrentCamera
	local vp = if cam then cam.ViewportSize else REF
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	return math.min(vp.X / REF.X, vp.Y / REF.Y) * (if touch then TOUCH_BOOST else 1)
end

-- Локальное предсказание хедшота: точка входа ножа в стандартном хитбоксе Head (+запас). Сервер поправит.
local function predictHead(victim: Model, pos: Vector3): boolean
	local head = victim:FindFirstChild(CombatConfig.HeadshotPart)
	if not head or not head:IsA("BasePart") then
		return false
	end
	local size = CombatConfig.StandardHitbox[head.Name] or head.Size
	local half = size * 0.5 + Vector3.one * CFG.predictPad
	local p = head.CFrame:PointToObjectSpace(pos)
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

function DamageNumbers.start(combat: any): () -> ()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "BA_DamageNumbers"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true -- координаты = WorldToViewportPoint
	gui.DisplayOrder = 18 -- под HUD v4 (19): прицел и баннер поверх чисел
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local slots: { Slot } = {}
	for i = 1, CFG.pool do
		local label = Instance.new("TextLabel")
		label.Name = "N" .. i
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.AutomaticSize = Enum.AutomaticSize.XY
		label.Size = UDim2.new()
		label.BackgroundTransparency = 1
		label.FontFace = Tokens.Font.ExtraBold
		label.TextColor3 = COLOR_BODY
		label.Visible = false
		local stroke = Instance.new("UIStroke")
		stroke.Color = Tokens.C.outline
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = label
		local scale = Instance.new("UIScale")
		scale.Parent = label
		label.Parent = gui
		slots[i] = { label = label, stroke = stroke, scale = scale, active = false, victim = nil, pos = Vector3.zero, born = 0, popAt = 0, head = false, tilt = 0 }
	end
	gui.Parent = player:WaitForChild("PlayerGui")

	local activeCount = 0
	local render: RBXScriptConnection? = nil
	local seed = 0

	local function hide(s: Slot)
		if s.active then
			s.active = false
			s.victim = nil
			s.label.Visible = false
			activeCount -= 1
		end
	end

	local function style(s: Slot, head: boolean, now: number)
		s.head = head
		s.popAt = now
		seed += 1
		s.tilt = if head then (if seed % 2 == 0 then 9 else -9) else 0
		s.label.Text = if head then CFG.head else CFG.body
		s.label.TextColor3 = if head then COLOR_HEAD else COLOR_BODY
		local k = uiScale()
		local cam = Workspace.CurrentCamera
		local dist = if cam then (cam.CFrame.Position - s.pos).Magnitude else CFG.nearDist
		local far = math.clamp((dist - CFG.nearDist) / math.max(CFG.farDist - CFG.nearDist, 1), 0, 1)
		local px = (CFG.sizeNear + (CFG.sizeFar - CFG.sizeNear) * far) * (if head then CFG.headSizeMul else 1)
		s.label.TextSize = math.max(10, math.floor(px * k + 0.5))
		s.stroke.Thickness = math.max(1, CFG.stroke * k)
	end

	local function step()
		local now = os.clock()
		local cam = Workspace.CurrentCamera
		local k = uiScale()
		for _, s in slots do
			if not s.active then
				continue
			end
			local age = now - s.born
			if age >= CFG.life or not cam then
				hide(s)
				continue
			end
			local sp = cam:WorldToViewportPoint(s.pos)
			if sp.Z <= 0 then
				s.label.Visible = false -- за спиной камеры
				continue
			end
			local d = ease(age / CFG.life, Enum.EasingStyle.Quad)
			s.label.Position = UDim2.fromOffset(sp.X + CFG.drift.X * d * k, sp.Y + CFG.drift.Y * d * k)
			local popT = if s.head then CFG.headPopTime else CFG.popTime
			local popS = if s.head then CFG.headPopScale else CFG.popScale
			local p = ease((now - s.popAt) / popT, if s.head then Enum.EasingStyle.Back else Enum.EasingStyle.Quad)
			s.scale.Scale = popS - (popS - 1) * p
			s.label.Rotation = s.tilt * (1 - p)
			local fadeFrom = CFG.life - CFG.fade
			local a = if age > fadeFrom then ease((age - fadeFrom) / CFG.fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In) else 0
			s.label.TextTransparency = a
			s.stroke.Transparency = a
			s.label.Visible = true
		end
		if activeCount <= 0 and render then
			render:Disconnect()
			render = nil
		end
	end

	local function find(victim: Model, now: number): Slot?
		local best: Slot? = nil
		for _, s in slots do
			if s.active and s.victim == victim and now - s.born <= CFG.confirmWindow and (not best or s.born > best.born) then
				best = s
			end
		end
		return best
	end

	local function spawn(victim: Model?, pos: Vector3, head: boolean)
		if not enabled() then
			return
		end
		local now = os.clock()
		local slot: Slot? = nil
		for _, s in slots do
			if not s.active then
				slot = s
				break
			end
			if not slot or s.born < slot.born then
				slot = s -- все заняты — переиспользуем старейшее
			end
		end
		local s = slot :: Slot
		if not s.active then
			s.active = true
			activeCount += 1
		end
		s.victim = victim
		s.pos = pos
		s.born = now
		style(s, head, now)
		if not render then
			render = RunService.RenderStepped:Connect(step)
		end
	end

	local conns: { any } = {}
	table.insert(conns, combat.HitPredicted:Connect(function(victim: Model, position: Vector3)
		if typeof(victim) == "Instance" and typeof(position) == "Vector3" then
			spawn(victim, position, predictHead(victim, position))
		end
	end))
	table.insert(conns, combat.Hit:Connect(function(victim: Model, position: Vector3, mine: boolean)
		-- подтверждение сервера: число уже есть от предсказания — не дублируем
		if mine and typeof(victim) == "Instance" and typeof(position) == "Vector3" and not find(victim, os.clock()) then
			spawn(victim, position, predictHead(victim, position))
		end
	end))
	local function onMyKill(victim: Model, headshot: boolean?)
		local head = headshot == true
		local s = find(victim, os.clock())
		if s then
			if s.head ~= head then
				style(s, head, os.clock()) -- сервер решил иначе, чем предсказание: перекрасить и «попнуть» заново
			end
		else
			local part = victim:FindFirstChild(if head then CombatConfig.HeadshotPart else "HumanoidRootPart")
			if part and part:IsA("BasePart") then
				spawn(victim, part.Position, head)
			end
		end
	end
	table.insert(conns, combat.Kill:Connect(function(killer: Model?, victim: Model?, _kn: any, _vn: any, _st: any, _kid: any, _coins: any, headshot: boolean?)
		if killer and victim and killer == player.Character then
			onMyKill(victim, headshot)
		end
	end))
	-- Studio: проверка без боя — LocalPlayer.BA_DmgTest:Fire("hit", victim, pos) / :Fire("kill", victim, headshot) / :Fire("step")
	if RunService:IsStudio() then
		local ev = Instance.new("BindableEvent")
		ev.Name = "BA_DmgTest"
		ev.Parent = player
		table.insert(conns, ev.Event:Connect(function(kind: string, victim: Model, a: any)
			if kind == "hit" then
				spawn(victim, a, predictHead(victim, a))
			elseif kind == "kill" then
				onMyKill(victim, a)
			elseif kind == "step" then
				step() -- кадр вручную: окно Studio без рендера не крутит RenderStepped
			end
		end))
		table.insert(conns, { Disconnect = function()
			ev:Destroy()
		end })
	end

	return function()
		for _, c in conns do
			c:Disconnect()
		end
		if render then
			render:Disconnect()
			render = nil
		end
		gui:Destroy()
	end
end

return DamageNumbers
