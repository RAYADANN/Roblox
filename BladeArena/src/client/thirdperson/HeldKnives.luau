--!strict
-- Кунаи в руках персонажа от 3-го лица (игроки и боты, как их видят другие). Локальный визуал этого клиента:
-- модель Assets.Knives.<Id> (через shared/combat/KnifeModel; Id — атрибут модели KnifeId, иначе
-- CombatConfig.DefaultKnifeId; модельный скин — атрибут KnifeSkin → Assets.KnifeSkins.<Id>.<Skin>), эффект-скин Assets.KnifeFx (атрибут KnifeFx, иначе CombatConfig.DefaultKnifeFx)
-- БЕЗ Highlight (лимит 31 на клиент). Клинок продолжает кисть (по оси -Y руки), позиция — каждый кадр.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyAnims = require(ReplicatedStorage.shared.anims.BodyAnims)
local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local KnifeFxBind = require(ReplicatedStorage.shared.vfx.KnifeFxBind)

type Hand = {
	model: Model,
	hand: BasePart?,
	handName: string,
	gripName: string,
	grip: CFrame, -- pivot ножа относительно его Grip
	parts: { BasePart },
	base: { number },
	shown: number,
	fx: any,
	fxOn: boolean,
	fx5: KnifeFxBind.Handle?, -- KnifeFxV5 по скину, lite (чужой нож)
	fx5On: boolean,
	near: boolean, -- perf-v3: ближе FX_FAR к камере — эффект скина живёт; дальше — спит (таймлайн и частицы стоят)
	key: string, -- perf-match: ключ пула
	skip: number?, -- perf-match3: кадров подряд без PivotTo (нож за кадром)
}

-- perf-v3 (28.11): LOD по дистанции для эффектов чужих ножей. Дальше FX_FAR (studs) нож — пара пикселей, частицы
-- и Heartbeat-таймлайн Mythic там не видны, но стоили кадр. Гистерезис FX_NEAR, чтобы не мигало на границе.
-- Studio A/B: workspace.BA_PerfLegacy = true — без LOD, как раньше.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
-- телефон (только тач): экран меньше, GPU слабее — граница ближе
local PHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local FX_FAR = if PHONE then 60 else 90
local FX_NEAR = if PHONE then 50 else 75
local function lodOff(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("BA_PerfLegacy") == true
end

local HeldKnives = {}
HeldKnives.__index = HeldKnives

export type Knives = typeof(setmetatable({} :: { owner: Model, knifeId: string, skinId: string, fxId: string?, hands: { [string]: Hand }, folder: Instance }, HeldKnives))

-- -Z ножа (клинок) → -Y кисти (продолжение предплечья).
local HAND_TO_BLADE = CFrame.Angles(math.rad(-90), 0, 0)

local fxModule: any = false
local function fx(): any
	if fxModule == false then
		fxModule = nil
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		local folder = assets and assets:FindFirstChild("KnifeFx")
		local mod = folder and folder:FindFirstChild("Apply")
		if mod and mod:IsA("ModuleScript") then
			local ok, result = pcall(require, mod)
			if ok then
				fxModule = result
			end
		end
	end
	return fxModule
end

-- perf-match 30.11: пул рук-ножей. Боец умирает и появляется заново (новая модель) с тем же ножом — раньше
-- на каждое появление клонировались 2 полные модели (~7,5k tris) + эффект скина: 3,5–6 мс в кадре спавна.
-- Теперь нож уходит в пул (Parent = nil, эффект спит) и берётся обратно. Studio A/B: BA_PerfLegacy = true / "match".
local POOL_MAX = 3 -- рук на ключ (нож|скин|эффект|сторона); 8 бойцов с одним ножом укладываются
local pool: { [string]: { Hand } } = {}
local function poolOff(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match")
end
local function poolKey(knifeId: string, skinId: string, fxId: string?, side: string): string
	return `{knifeId}|{skinId}|{fxId or ""}|{side}`
end

local prewarmDeathCard: (string, string) -> ()

local function makeHand(owner: Model, folder: Instance, knifeId: string, skinId: string, fxId: string?, side: string): Hand
	local key = poolKey(knifeId, skinId, fxId, side)
	local free = pool[key]
	local reused = if free and not poolOff() then table.remove(free) else nil
	if RunService:IsStudio() then -- счётчик для замеров (perf-match): руки из пула / новые клоны
		local a = if reused then "BA_HeldPoolHit" else "BA_HeldPoolMiss"
		workspace:SetAttribute(a, (workspace:GetAttribute(a) or 0) + 1)
	end
	if reused then
		reused.model.Name = `{owner.Name}_{side}`
		reused.model.Parent = folder
		reused.hand = nil
		reused.shown = -1 -- setShown применит прозрачность и эффекты заново
		reused.near = true
		return reused
	end
	local model = KnifeModel.clone(knifeId, skinId)
	local scale = BodyAnims.Tune.KnifeScale
	if scale ~= 1 then
		model:ScaleTo(model:GetScale() * scale)
	end
	local gripAtt = KnifeModel.findAttachment(model, "Grip")
	local grip = if gripAtt then gripAtt.WorldCFrame:ToObjectSpace(model:GetPivot()) else CFrame.identity
	local parts: { BasePart } = {}
	local base: { number } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			table.insert(parts, d)
			table.insert(base, d.Transparency)
		end
	end
	model.Name = `{owner.Name}_{side}`
	model.Parent = folder
	local f = fx()
	local fxOn = false
	if f and fxId then
		local ok, err = pcall(f.apply, model, fxId, { noHighlight = true })
		if ok then
			fxOn = true
		else
			warn("[Anim3P] KnifeFx.apply: " .. tostring(err))
		end
	end
	local handName = if side == "R" then "RightHand" else "LeftHand"
	return {
		model = model,
		hand = nil,
		handName = handName,
		gripName = if side == "R" then "RightGripAttachment" else "LeftGripAttachment",
		grip = grip,
		parts = parts,
		base = base,
		shown = 1,
		fx = if fxOn then f else nil,
		fxOn = fxOn,
		fx5 = KnifeFxBind.attach(model, knifeId, skinId, true),
		fx5On = true,
		near = true,
		key = key,
	}
end

local function knifeIdOf(owner: Model): string
	local id = owner:GetAttribute("KnifeId")
	return if type(id) == "string" and id ~= "" then id else CombatConfig.DefaultKnifeId
end

local function fxIdOf(owner: Model): string?
	local id = owner:GetAttribute("KnifeFx")
	if type(id) == "string" then
		return if id ~= "" then id else nil -- "" = скин без эффекта
	end
	local d = (CombatConfig :: any).DefaultKnifeFx
	return if type(d) == "string" and d ~= "" then d else nil
end

-- perf-match: нож убийцы на карточке смерти (KnifeViewport live, tilt 16) — эталон модели готовится заранее в фоне,
-- когда нож появляется в матче (иначе клон + подбор ракурса в кадре своей смерти).
local warmedKeys: { [string]: boolean } = {}
prewarmDeathCard = function(knifeId: string, skinId: string)
	local key = if skinId ~= "" then KnifeModel.key(knifeId, skinId) else knifeId
	if warmedKeys[key] or poolOff() then
		return
	end
	warmedKeys[key] = true
	task.defer(function()
		local ok, vh = pcall(function()
			return require(script.Parent.Parent:WaitForChild("ui"):WaitForChild("ra"):WaitForChild("kit"):WaitForChild("ViewportHold")) :: any
		end)
		if ok and vh and vh.prewarm then
			vh.prewarm({ key }, { live = true, tilt = 16 })
		end
	end)
end

function HeldKnives.new(owner: Model, folder: Instance): Knives
	local self = setmetatable({ owner = owner, knifeId = "", skinId = "", fxId = nil :: string?, hands = {}, folder = folder }, HeldKnives)
	self:rebuild()
	return self
end

-- Нож/скин участника сменился (атрибуты KnifeId / KnifeSkin / KnifeFx) — пересобрать.
function HeldKnives.rebuild(self: Knives)
	local id, fxId = knifeIdOf(self.owner), fxIdOf(self.owner)
	local skinId = KnifeModel.skinOf(self.owner) or ""
	if id == self.knifeId and skinId == self.skinId and fxId == self.fxId and next(self.hands) then
		return
	end
	self:clear()
	self.knifeId, self.skinId, self.fxId = id, skinId, fxId
	prewarmDeathCard(id, skinId)
	self.hands.R = makeHand(self.owner, self.folder, id, skinId, fxId, "R")
	self.hands.L = makeHand(self.owner, self.folder, id, skinId, fxId, "L")
end

local function setShown(h: Hand, value: number)
	if math.abs(h.shown - value) < 0.01 then
		return
	end
	h.shown = value
	for i, p in h.parts do
		p.Transparency = 1 - (1 - h.base[i]) * value
	end
	if h.fx then
		local on = value > 0.5
		if on ~= h.fxOn then
			h.fxOn = on
			pcall(h.fx.setVisible, h.model, on)
		end
	end
	local on5 = value > 0.5 and h.near
	if on5 ~= h.fx5On then
		h.fx5On = on5
		KnifeFxBind.setVisible(h.fx5, on5)
	end
end

local function gripFrame(self: Knives, h: Hand): CFrame?
	local hand = h.hand
	if not hand or hand.Parent == nil then
		local found = self.owner:FindFirstChild(h.handName)
		if not found or not found:IsA("BasePart") then
			return nil
		end
		h.hand = found
		hand = found
	end
	local part = hand :: BasePart
	local att = part:FindFirstChild(h.gripName)
	local pos = if att and att:IsA("Attachment") then att.Position else BodyAnims.Tune.KnifeGripOffset
	return part.CFrame * CFrame.new(pos) * HAND_TO_BLADE
end

local function updateNear(h: Hand, pos: Vector3)
	local near = true
	if h.fx5 and not lodOff() then
		local cam = workspace.CurrentCamera
		if cam then
			local d = (pos - cam.CFrame.Position).Magnitude
			near = if h.near then d < FX_FAR else d < FX_NEAR
		end
	end
	if near ~= h.near then
		h.near = near
		local on5 = h.shown > 0.5 and near
		if on5 ~= h.fx5On then
			h.fx5On = on5
			KnifeFxBind.setVisible(h.fx5, on5)
		end
	end
end

-- perf-match3 (01.12): нож за кадром не двигаем. PivotTo 4 мешей ножа — самая дорогая строка клиента в бою
-- (14 ножей каждый кадр); теней у ножей нет (CastShadow = false), значит за кадром его не видно совсем.
-- В кадр нож возвращается в том же PreRender, до рендера, — разницы на экране нет. Запас — на длину ножа
-- и широкий FOV. Studio A/B: workspace.BA_PerfLegacy = "match3" (или true/"match"/"match2") — двигаем всегда.
local CULL_NEAR = 8 -- studs: ближе — всегда двигаем (нож может торчать в кадр, когда кисть за краем)
local CULL_MARGIN = 0.12 -- доля ширины экрана за краем, где нож ещё двигаем
local FX_OFFSCREEN_EVERY = 4 -- нож с эффектом скина за кадром двигаем раз в 4 кадра
local function cullOff(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match" or v == "match2" or v == "match3")
end
local function onScreen(pos: Vector3): boolean
	local cam = workspace.CurrentCamera
	if not cam then
		return true
	end
	local camPos = cam.CFrame.Position
	if (pos - camPos).Magnitude < CULL_NEAR then
		return true
	end
	local v, _ = cam:WorldToViewportPoint(pos)
	if v.Z <= 0 then
		return false -- за камерой
	end
	local vs = cam.ViewportSize
	local m = vs.X * CULL_MARGIN
	return v.X > -m and v.X < vs.X + m and v.Y > -m and v.Y < vs.Y + m
end

-- vis — 0..1 по рукам, off — поворот ножа из анимации (дорожки KnifeR/KnifeL). Звать в PreRender.
function HeldKnives.update(self: Knives, visR: number, visL: number, offR: CFrame, offL: CFrame)
	local cull = not cullOff()
	for side, h in self.hands do
		local frame = gripFrame(self, h)
		if not frame then
			setShown(h, 0)
			continue
		end
		updateNear(h, frame.Position)
		setShown(h, if side == "R" then visR else visL)
		if h.shown > 0 then
			local move = not cull or onScreen(frame.Position)
			if not move and h.fx5On then
				-- у ножа живой эффект скина: частицы за кадром не должны остаться «облаком» на старом месте
				h.skip = (h.skip or 0) + 1
				move = h.skip >= FX_OFFSCREEN_EVERY
			end
			if move then
				h.skip = 0
				h.model:PivotTo(frame * (if side == "R" then offR else offL) * h.grip)
			end
		end
	end
end

function HeldKnives.clear(self: Knives)
	for _, h in self.hands do
		local free = pool[h.key]
		if not free then
			free = {}
			pool[h.key] = free
		end
		if not poolOff() and #free < POOL_MAX and h.model.Parent ~= nil then
			-- в пул: эффекты спят, модель вне мира
			if h.fx and h.fxOn then
				h.fxOn = false
				pcall(h.fx.setVisible, h.model, false)
			end
			if h.fx5On then
				h.fx5On = false
				KnifeFxBind.setVisible(h.fx5, false)
			end
			h.model.Parent = nil
			h.hand = nil
			table.insert(free, h)
		else
			KnifeFxBind.detach(h.fx5)
			h.fx5 = nil
			h.model:Destroy()
		end
	end
	table.clear(self.hands)
end

HeldKnives.destroy = HeldKnives.clear

return HeldKnives
