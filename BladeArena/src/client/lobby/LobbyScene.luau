--!strict
-- Живость сцены лобби (lobby_v2, coder 23.11). Только клиент, RenderStepped, сервер не нагружается.
--   Витрины: Model с атрибутом Showcase=true. Внутри — Model с атрибутом SkinPath (заглушка builder'а, уже масштаб
--     и поза). Клинок берётся по SkinPath через KnifeModel.clone в том же масштабе и позе, эффект скина —
--     KnifeFxBind lite; заглушка прячется (LocalTransparencyModifier). Клинок плавно вращается по SpinRPM витрины
--     вокруг вертикали через центр и мягко покачивается. Нет модели ножа — вращается заглушка.
--   Подарок FREE SKIN: Model Gift — коробка (всё, кроме Pad/Glow/Sign) вращается и покачивается, табличка — только
--     покачивается, пад и свечение на месте.
--   PostFX лобби: эффекты из Workspace.Lobby.PostFX (сервер кладёт копию ServerStorage.Lobby_v2.PostFX в клон
--     концепта) клонируются в CurrentCamera, плавно включаются в лобби и плавно гаснут при PLAY.
-- Работает с любой сценой Workspace.Lobby (A «Тир», B «Ночной додзё», заглушка) и со сменой сцены на лету.
-- Настройки — CameraConfig.LobbyScene.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local KnifeFxBind = require(ReplicatedStorage.shared.vfx.KnifeFxBind)
local ShowcasePose = require(script.Parent.ShowcasePose)

local CFG = CameraConfig.LobbyScene
local TAU = math.pi * 2
local SCAN_EVERY = 0.5 -- секунды: поиск витрин/подарка (StreamingEnabled — части приходят не сразу)

type Showcase = {
	root: Model,
	model: Model, -- то, что крутим: клон ножа или заглушка
	placeholder: Model,
	base: CFrame, -- исходный pivot
	center: Vector3, -- ось вращения (центр клинка)
	rpm: number,
	phase: number,
	fx: KnifeFxBind.Handle?,
	pose: CFrame?, -- stands_fix: кадр витрины (центр ножа, Y вверх, -Z к центру зала); nil — старое вращение от base
	inv: CFrame?, -- обратный «осевой кадр» модели в её pivot-пространстве (Grip→Tip = Y)
}

type GiftPart = { part: BasePart, cf: CFrame, spin: boolean }
type Gift = { root: Model, parts: { GiftPart }, center: Vector3 }

type Fx = { inst: PostEffect, base: { [string]: any } }

local LobbyScene = {}

local inLobby = false
local lobby: Instance? = nil
local showcases: { [Model]: Showcase } = {}
local gift: Gift? = nil
local fxList: { Fx } = {}
local fxK = 0 -- 0..1, текущая сила PostFX
local scanT = math.huge
local count = 0
local started = false

-- "ReplicatedStorage.Assets.Knives.Dragon" → ("Dragon", nil); "...KnifeSkins.Kunai.Grave" → ("Kunai", "Grave");
-- "Kunai@Grave" → ("Kunai", "Grave").
local function parseSkinPath(path: string): (string?, string?)
	if path:find("@", 1, true) then
		return KnifeModel.split(path)
	end
	local parts = string.split(path, ".")
	for i, p in parts do
		if p == "KnifeSkins" then
			return parts[i + 1], parts[i + 2]
		elseif p == "Knives" then
			return parts[i + 1], nil
		end
	end
	return if #parts > 0 then parts[#parts] else nil, nil
end

local function setHidden(m: Instance, on: boolean)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = if on then 1 else 0
		end
	end
end

local function dropShowcase(s: Showcase)
	KnifeFxBind.detach(s.fx)
	s.fx = nil
	if s.model ~= s.placeholder then
		s.model:Destroy()
	end
	showcases[s.root] = nil
end

local function addShowcase(root: Model)
	local placeholder: Model? = nil
	-- витрина кейса (SkinKey "case:<id>"): вращаем саму CaseModel, без подмены ножом и без KnifeFx
	local skinKey = root:GetAttribute("SkinKey")
	if type(skinKey) == "string" and string.sub(skinKey, 1, 5) == "case:" then
		local cm = root:FindFirstChild("CaseModel")
		if not cm or not cm:IsA("Model") or not cm:FindFirstChildWhichIsA("BasePart", true) then
			return -- ещё не подгрузилось
		end
		local cf, _ = cm:GetBoundingBox()
		count += 1
		local rpm = root:GetAttribute("SpinRPM")
		showcases[root] = {
			root = root,
			model = cm,
			placeholder = cm,
			base = cm:GetPivot(),
			center = cf.Position,
			rpm = if type(rpm) == "number" then rpm else 12,
			phase = count * 1.7,
			fx = nil,
		}
		return
	end
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("SkinPath") ~= nil then
			placeholder = d
			break
		end
	end
	if not placeholder or not placeholder:FindFirstChildWhichIsA("BasePart", true) then
		return -- ещё не подгрузилось
	end
	local ph = placeholder :: Model
	local base = ph:GetPivot()
	local model = ph
	local fx: KnifeFxBind.Handle? = nil
	local axis: CFrame? = nil
	local id, skin = parseSkinPath(tostring(ph:GetAttribute("SkinPath")))
	if id then
		local ok, m = pcall(KnifeModel.clone, id, skin)
		if ok and m then
			local knife = m :: Model
			knife.Name = "LobbyKnife"
			knife:ScaleTo(ph:GetScale())
			knife:PivotTo(base)
			knife.Parent = root
			setHidden(ph, true)
			model = knife
			axis = ShowcasePose.axisFrame(knife) -- до KnifeFx: части эффекта не должны влиять на габарит
			local okFx, h = pcall(KnifeFxBind.attach, knife, id, skin, true)
			fx = if okFx then h else nil
		else
			warn(`[LobbyScene] {root.Name}: нож {id} — {m}`)
		end
	end
	local cf, _ = model:GetBoundingBox()
	count += 1
	local rpm = root:GetAttribute("SpinRPM")
	if model == ph then
		axis = ShowcasePose.axisFrame(ph)
	end
	local pose = if axis then ShowcasePose.standFrame(root, CFG.ShowcaseMidHeight, CFG.ShowcaseLeanDeg) else nil
	if not pose then
		warn(`[LobbyScene] {root.Name}: нет Grip/Tip или Pad — старая поза`)
	end
	showcases[root] = {
		root = root,
		model = model,
		placeholder = ph,
		base = base,
		center = cf.Position,
		rpm = if pose then CFG.ShowcaseRPM elseif type(rpm) == "number" then rpm else 12,
		phase = if pose then 0 else count * 1.7, -- одна поза: у всех одна фаза (относительно своего центра зала)
		fx = fx,
		pose = pose,
		inv = if axis then axis:Inverse() else nil,
	}
end

local function addGift(root: Model)
	local parts: { GiftPart } = {}
	local box: BasePart? = nil
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "Pad" or d.Name == "Glow" then
				continue
			end
			if d.Name == "Box" then
				box = d
			end
			table.insert(parts, { part = d, cf = d.CFrame, spin = d.Name ~= "Sign" })
		end
	end
	if #parts == 0 then
		return
	end
	local center = if box then box.Position else root:GetBoundingBox().Position
	gift = { root = root, parts = parts, center = center }
end

local function restoreGift()
	local g = gift
	if g then
		for _, p in g.parts do
			if p.part.Parent then
				p.part.CFrame = p.cf
			end
		end
	end
	gift = nil
end

-- PostFX ------------------------------------------------------------------------------------------------------------

local function clearFx()
	for _, f in fxList do
		f.inst:Destroy()
	end
	table.clear(fxList)
end

local function buildFx()
	clearFx()
	local cam = Workspace.CurrentCamera
	local src = lobby and lobby:FindFirstChild("PostFX")
	if not cam or not src then
		return
	end
	for _, e in src:GetChildren() do
		if e:IsA("BloomEffect") or e:IsA("ColorCorrectionEffect") then
			local c = e:Clone()
			c.Name = "BA_Lobby_" .. e.Name
			local base: { [string]: any } = {}
			if c:IsA("BloomEffect") then
				base.Intensity = c.Intensity
			elseif c:IsA("ColorCorrectionEffect") then
				base.Saturation = c.Saturation
				base.Contrast = c.Contrast
				base.Brightness = c.Brightness
				base.TintColor = c.TintColor
			end
			c.Enabled = false
			c.Parent = cam
			table.insert(fxList, { inst = c, base = base })
		end
	end
end

local function applyFx(k: number)
	for _, f in fxList do
		local e = f.inst
		e.Enabled = k > 0.001
		if e:IsA("BloomEffect") then
			e.Intensity = f.base.Intensity * k
		elseif e:IsA("ColorCorrectionEffect") then
			e.Saturation = f.base.Saturation * k
			e.Contrast = f.base.Contrast * k
			e.Brightness = f.base.Brightness * k
			e.TintColor = Color3.new(1, 1, 1):Lerp(f.base.TintColor, k)
		end
	end
end

-- lobby_v3: экран TOP PLAYERS в хабе — части с атрибутом LobbyBoard="Top" (SurfaceGui → Rows → Row1..RowN, в строке
-- TextLabel Name / Value). Заполняется игроками сервера по уровню (атрибут Player Level), раз в скан.
local function fillBoards(cur: Instance)
	local list = {}
	for _, p in game:GetService("Players"):GetPlayers() do
		local lv = p:GetAttribute("Level")
		table.insert(list, { name = p.DisplayName, lv = if type(lv) == "number" then lv else 1 })
	end
	table.sort(list, function(a, b)
		return a.lv > b.lv
	end)
	for _, d in cur:GetDescendants() do
		if d:IsA("Frame") and d.Name == "Rows" and d:GetAttribute("LobbyBoard") == "Top" then
			for _, row in d:GetChildren() do
				local i = tonumber(string.match(row.Name, "^Row(%d+)$"))
				if i then
					local e = list[i]
					local n = row:FindFirstChild("Name")
					local v = row:FindFirstChild("Value")
					if n and n:IsA("TextLabel") then
						n.Text = if e then `{i}. {e.name}` else ""
					end
					if v and v:IsA("TextLabel") then
						v.Text = if e then `LV {e.lv}` else ""
					end
				end
			end
		end
	end
end

-- Скан сцены ---------------------------------------------------------------------------------------------------------

local function scan()
	local cur = Workspace:FindFirstChild(MatchConfig.LobbyFolder)
	if cur ~= lobby then
		for _, s in showcases do
			dropShowcase(s)
		end
		restoreGift()
		lobby = cur
		buildFx()
		applyFx(fxK)
	end
	-- камера могла смениться — эффекты переложить
	local cam = Workspace.CurrentCamera
	if #fxList > 0 and cam and fxList[1].inst.Parent ~= cam then
		buildFx()
		applyFx(fxK)
	end
	-- выгруженные/удалённые витрины
	for root, s in showcases do
		if not root:IsDescendantOf(Workspace) or not s.placeholder:IsDescendantOf(Workspace) then
			dropShowcase(s)
		end
	end
	if gift and not gift.root:IsDescendantOf(Workspace) then
		gift = nil
	end
	if not cur then
		return
	end
	fillBoards(cur)
	for _, d in cur:GetDescendants() do
		if d:IsA("Model") then
			if d:GetAttribute("Showcase") == true and not showcases[d] then
				addShowcase(d)
			elseif d.Name == "Gift" and not gift then
				addGift(d)
			end
		end
	end
end

-- Кадр ---------------------------------------------------------------------------------------------------------------

local function step(dt: number)
	-- PostFX: плавный вход/выход (экспонента, без ступенек)
	local target = if inLobby then 1 else 0
	if fxK ~= target then
		local tau = if target > fxK then CFG.FxFadeIn else CFG.FxFadeOut
		fxK += (target - fxK) * (1 - math.exp(-dt * 3 / math.max(tau, 0.05)))
		if math.abs(target - fxK) < 0.003 then
			fxK = target
		end
		applyFx(fxK)
	end
	if not inLobby then
		return
	end
	scanT += dt
	if scanT >= SCAN_EVERY then
		scanT = 0
		scan()
	end
	local t = os.clock()
	for _, s in showcases do
		local a = t * s.rpm / 60 * TAU + s.phase
		local bob = math.sin(t / CFG.ShowcaseBobPeriod * TAU + s.phase) * CFG.ShowcaseBobAmp
		local pose, inv = s.pose, s.inv
		if pose and inv then
			s.model:PivotTo(CFrame.new(0, bob, 0) * pose * CFrame.Angles(0, a, 0) * inv)
		else
			local c = s.center
			s.model:PivotTo(CFrame.new(c.X, c.Y + bob, c.Z) * CFrame.Angles(0, a, 0) * CFrame.new(-c) * s.base)
		end
	end
	local g = gift
	if g then
		local a = t * CFG.GiftRPM / 60 * TAU
		local w = t / CFG.GiftBobPeriod * TAU
		local bob = math.sin(w) * CFG.GiftBobAmp
		local tilt = math.rad(CFG.GiftTiltDeg) * math.sin(w * 0.5)
		local c = g.center
		local spin = CFrame.new(c.X, c.Y + bob, c.Z) * CFrame.Angles(tilt, a, tilt * 0.6) * CFrame.new(-c)
		local lift = CFrame.new(0, bob, 0)
		for _, p in g.parts do
			p.part.CFrame = if p.spin then spin * p.cf else lift * p.cf
		end
	end
end

-- Вход/выход из лобби (LobbyClient.applyMode).
function LobbyScene.setInLobby(on: boolean)
	inLobby = on
	if on then
		scanT = math.huge -- сразу найти сцену
	end
	for _, s in showcases do
		KnifeFxBind.setVisible(s.fx, on)
	end
end

-- Один кадр вручную (проверка из Studio, когда окно не рендерит и RenderStepped стоит).
LobbyScene.step = step

function LobbyScene.start()
	if started then
		return
	end
	started = true
	RunService.RenderStepped:Connect(step)
end

return LobbyScene
