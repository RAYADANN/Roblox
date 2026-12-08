--!strict
-- Ножи в кистях вьюмодели: модель из shared/combat/KnifeModel (настоящая из Assets.Knives или заглушка),
-- Grip ножа совмещается с Attachment KnifeR/KnifeL руки. Видимость — от анимации (бросок: нож сорвался,
-- новый появился) и обоймы. Только визуал.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local KnifeFxBind = require(ReplicatedStorage.shared.vfx.KnifeFxBind)
local ViewmodelFloat = require(script.Parent.ViewmodelFloat)
local ViewmodelRig = require(script.Parent.ViewmodelRig)

-- extras — дополнительные ножи «веером» (пресет позы с Fan, vm-pose): { model, offset (от Attachment руки), parts, base }.
type Extra = { model: Model, offset: CFrame, parts: { BasePart }, base: { number }, fx5: KnifeFxBind.Handle? }
type Hand = { fx: any, fxOn: boolean, fx5: KnifeFxBind.Handle?, fx5On: boolean, model: Model, grip: CFrame, tip: Attachment?, parts: { BasePart }, baseTransparency: { number }, shown: number, attach: Attachment, extras: { Extra } }

local ViewmodelKnives = {}
ViewmodelKnives.__index = ViewmodelKnives

export type Knives = typeof(setmetatable({} :: { hands: { [string]: Hand }, float: ViewmodelFloat.Float? }, ViewmodelKnives))

local function knifeModule(): any
	local combat = ReplicatedStorage.shared:FindFirstChild("combat")
	local mod = combat and combat:FindFirstChild("KnifeModel")
	if mod and mod:IsA("ModuleScript") then
		local ok, result = pcall(require, mod)
		if ok then
			return result
		end
	end
	return nil
end

local Players = game:GetService("Players")

-- Loadout (ui_loadout_v1): выбранный игроком нож/скин — атрибуты KnifeId / KnifeFx на LocalPlayer (ставит сервер).
local function playerAttr(name: string): string?
	local v = Players.LocalPlayer and Players.LocalPlayer:GetAttribute(name)
	return if type(v) == "string" then v else nil
end

local function knifeId(): string
	local chosen = playerAttr("KnifeId")
	if chosen and chosen ~= "" then
		return chosen
	end
	local cfgModule = ReplicatedStorage.shared.config:FindFirstChild("CombatConfig")
	if cfgModule and cfgModule:IsA("ModuleScript") then
		local ok, cfg = pcall(require, cfgModule)
		if ok and type(cfg) == "table" and type((cfg :: any).DefaultKnifeId) == "string" then
			return (cfg :: any).DefaultKnifeId
		end
	end
	return "Default"
end

-- Эффект-скин ножа (ReplicatedStorage.Assets.KnifeFx, docs/reports/vfx_kunai_skins_v2.md). nil, если модуля нет.
local function fxApply(): any
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("KnifeFx")
	local mod = folder and folder:FindFirstChild("Apply")
	if mod and mod:IsA("ModuleScript") then
		local ok, result = pcall(require, mod)
		if ok then
			return result
		end
	end
	return nil
end

local function fxName(): string?
	local chosen = playerAttr("KnifeFx")
	if chosen then
		return if chosen ~= "" then chosen else nil
	end
	local cfgModule = ReplicatedStorage.shared.config:FindFirstChild("CombatConfig")
	if cfgModule and cfgModule:IsA("ModuleScript") then
		local ok, cfg = pcall(require, cfgModule)
		if ok and type(cfg) == "table" and type((cfg :: any).DefaultKnifeFx) == "string" and (cfg :: any).DefaultKnifeFx ~= "" then
			return (cfg :: any).DefaultKnifeFx
		end
	end
	return nil
end

-- Множитель «визуальной массы» (CameraConfig.Viewmodel.KnifeVisual): узкий клинок крупнее, широкий чуть мельче.
local function visualScale(id: string, skin: string): number
	local kv = (CameraConfig.Viewmodel :: any).KnifeVisual
	if not kv then
		return 1
	end
	local key = if skin ~= "" then id .. "@" .. skin else id
	local override = kv.Override[key] or kv.Override[id]
	if override then
		return override
	end
	local area = kv.Area[key] or kv.Area[id]
	if not area or area <= 0 then
		return 1
	end
	return math.clamp((kv.RefArea / area) ^ kv.Exp, kv.Min, kv.Max)
end
ViewmodelKnives.visualScale = visualScale

-- Насколько глубже нож в кулаке (доля длины Grip→Tip); per-key из KnifeVisual.GripSink, иначе .default.
local function gripSink(id: string, skin: string): number
	local kv = (CameraConfig.Viewmodel :: any).KnifeVisual
	local t = kv and kv.GripSink
	if not t then
		return 0
	end
	local key = if skin ~= "" then id .. "@" .. skin else id
	return t[key] or t[id] or t.default or 0
end

local function makeHand(rig: ViewmodelRig.Rig, attach: Attachment): Hand?
	local KnifeModel = knifeModule()
	if not KnifeModel then
		return nil
	end
	-- Модельный скин (skins_system_v1): атрибут KnifeSkin на LocalPlayer ("" — базовый нож).
	local id, skin = knifeId(), playerAttr("KnifeSkin") or ""
	local model: Model = KnifeModel.clone(id, skin)
	if skin ~= "" and not KnifeModel.skinTemplate(id, skin) then
		skin = "" -- модели скина нет: показан базовый нож, его и выравниваем
	end
	local pose = rig.pose or CameraConfig.Viewmodel.Pose
	local knifeScale = (pose.Knife :: any).Scale or 1 -- крупнее только во вьюмодели (из пресета позы, если он включён)
	-- Масштаб: общий Scale вьюмодели × Pose.Knife.Scale × выравнивание по визуальной массе (только в руках).
	model:ScaleTo(model:GetScale() * CameraConfig.Viewmodel.Scale * knifeScale * visualScale(id, skin))
	local gripAtt = KnifeModel.findAttachment(model, "Grip")
	local tipAtt = KnifeModel.findAttachment(model, "Tip")
	local grip = CFrame.identity
	if gripAtt then
		-- Кулак держит не точку Grip, а точку чуть ближе к гарде (GripSink × длина Grip→Tip): рукоять уходит в кулак,
		-- гарда встаёт у края кисти. Доля длины — одинаково выглядит при любом масштабе.
		local anchor = gripAtt.WorldCFrame
		if tipAtt then
			local along = tipAtt.WorldPosition - gripAtt.WorldPosition
			anchor += along * gripSink(id, skin)
		end
		grip = anchor:ToObjectSpace(model:GetPivot())
	end
	local parts: { BasePart } = {}
	local base: { number } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(base, d.Transparency)
		end
	end
	model.Parent = rig.model
	local fx = fxApply()
	local fxId = fxName()
	local fxOn = false
	if fx and fxId then
		-- Highlight только на правом ноже (лимит 31 на клиент), левый получает остальные слои.
		local ok, err = pcall(fx.apply, model, fxId, { noHighlight = attach ~= rig.knifeR })
		if ok then
			fxOn = true
		else
			warn("[Viewmodel] KnifeFx.apply: " .. tostring(err))
		end
	end
	-- Веер (Pose.Fan.R / Fan.L): копии того же ножа со своим сдвигом/поворотом от Attachment руки (единицы рук).
	local extras: { Extra } = {}
	local fan = pose.Fan and pose.Fan[if attach == rig.knifeR then "R" else "L"]
	if fan then
		local vmScale = CameraConfig.Viewmodel.Scale
		for _, f in fan do
			local copy = model:Clone()
			local rd: Vector3 = f.RotDeg or Vector3.zero
			local offset = CFrame.new((f.Pos or Vector3.zero) * vmScale)
				* CFrame.Angles(math.rad(rd.X), math.rad(rd.Y), math.rad(rd.Z))
			local eparts: { BasePart } = {}
			local ebase: { number } = {}
			for _, d in copy:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(eparts, d)
					table.insert(ebase, d.Transparency)
				elseif d:IsA("Highlight") then
					d:Destroy() -- лимит Highlight на клиент: только у главного ножа
				end
			end
			copy.Parent = rig.model
			table.insert(extras, { model = copy, offset = offset, parts = eparts, base = ebase, fx5 = nil :: KnifeFxBind.Handle? })
		end
	end
	-- KnifeFxV5 по скину (vfx-enable): свой нож в руке — полный, копии веера — lite. Ставится после копий веера,
	-- чтобы :Clone() не унёс папку эффекта без таймлайна.
	local fx5 = KnifeFxBind.attach(model, id, skin, false)
	for _, e in extras do
		e.fx5 = KnifeFxBind.attach(e.model, id, skin, true)
	end
	return {
		extras = extras,
		fx = if fxOn then fx else nil,
		fxOn = fxOn,
		fx5 = fx5,
		fx5On = true,
		model = model,
		grip = grip,
		tip = KnifeModel.findAttachment(model, "Tip"),
		parts = parts,
		baseTransparency = base,
		shown = 1,
		attach = attach,
	}
end

function ViewmodelKnives.new(rig: ViewmodelRig.Rig): Knives
	-- Поза G «Blade Storm» (Pose.Float): ножей в руках нет, парящие ножи ведёт ViewmodelFloat.
	if (rig.pose :: any).Float then
		local float = ViewmodelFloat.new(rig, {
			knifeModule = knifeModule,
			knifeId = knifeId,
			playerAttr = playerAttr,
			fxApply = fxApply,
			fxName = fxName,
			visualScale = visualScale,
		})
		return setmetatable({ hands = {}, float = float }, ViewmodelKnives)
	end
	local hands: { [string]: Hand } = {}
	local r = makeHand(rig, rig.knifeR)
	local l = makeHand(rig, rig.knifeL)
	if r then
		hands.R = r
	end
	if l then
		hands.L = l
	end
	if not r or not l then
		warn("[Viewmodel] KnifeModel недоступен — ножи в руках не показаны")
	end
	return setmetatable({ hands = hands }, ViewmodelKnives)
end

local function setShown(hand: Hand, value: number)
	if math.abs(hand.shown - value) < 0.01 then
		return
	end
	hand.shown = value
	for i, p in hand.parts do
		p.Transparency = 1 - (1 - hand.baseTransparency[i]) * value
	end
	for _, e in hand.extras do
		for i, p in e.parts do
			p.Transparency = 1 - (1 - e.base[i]) * value
		end
	end
	-- лучи/частицы не зависят от Transparency частей: прячем отдельно (бросок, смерть, нож ушёл за кадр)
	if hand.fx then
		local on = value > 0.5
		if on ~= hand.fxOn then
			hand.fxOn = on
			pcall(hand.fx.setVisible, hand.model, on)
		end
	end
	local on5 = value > 0.5
	if on5 ~= hand.fx5On then
		hand.fx5On = on5
		KnifeFxBind.setVisible(hand.fx5, on5)
		for _, e in hand.extras do
			KnifeFxBind.setVisible(e.fx5, on5)
		end
	end
end

-- visR/visL — видимость 0..1, spinR — поворот ножа вокруг клинка (совместимость), градусы;
-- offR/offL — привязка ножа из анимации (ViewmodelAnims: дорожки KnifeR/KnifeL, оси Attachment).
-- count/reloading/dt — обойма для парящих ножей (поза G); count = nil — руки спрятаны.
function ViewmodelKnives.update(self: Knives, visR: number, visL: number, spinR: number, offR: CFrame?, offL: CFrame?, count: number?, reloading: boolean?, dt: number?)
	local float = self.float
	if float then
		ViewmodelFloat.update(float, dt or 0, count, reloading, count == nil)
		return
	end
	local r = self.hands.R
	if r then
		setShown(r, visR)
		local cf = r.attach.WorldCFrame * (offR or CFrame.identity)
		r.model:PivotTo(cf * CFrame.Angles(0, 0, math.rad(spinR)) * r.grip)
		for _, e in r.extras do
			e.model:PivotTo(cf * e.offset * r.grip)
		end
	end
	local l = self.hands.L
	if l then
		setShown(l, visL)
		local cf = l.attach.WorldCFrame * (offL or CFrame.identity)
		l.model:PivotTo(cf * l.grip)
		for _, e in l.extras do
			e.model:PivotTo(cf * e.offset * l.grip)
		end
	end
end

function ViewmodelKnives.tipPosition(self: Knives, side: string): Vector3?
	if self.float then
		return ViewmodelFloat.frontPoint(self.float, side)
	end
	local hand = self.hands[side]
	if not hand then
		return nil
	end
	return if hand.tip then hand.tip.WorldPosition else hand.attach.WorldPosition
end

-- Перед уничтожением рук (пересборка: скин, поза V, респавн): отключить таймлайны эффектов, без утечек Heartbeat.
function ViewmodelKnives.destroy(self: Knives)
	if self.float then
		ViewmodelFloat.destroy(self.float)
		self.float = nil
	end
	for _, hand in self.hands do
		KnifeFxBind.detach(hand.fx5)
		hand.fx5 = nil
		for _, e in hand.extras do
			KnifeFxBind.detach(e.fx5)
			e.fx5 = nil
		end
	end
end

return ViewmodelKnives
