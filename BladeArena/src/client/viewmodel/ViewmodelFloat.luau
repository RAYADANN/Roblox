--!strict
-- Поза G «Blade Storm» (vm-pose-jett, docs/reports/vm_pose_jett.md): ножи не в руках, а парят перед игроком
-- дугой (как ульта Jett в Valorant, рефы docs/references/vm_pose/jett_*.jpg). Видимых ножей = текущая обойма:
-- при броске улетает «передний» (внутренний край дуги), остальные плавно сдвигаются; на перезарядке ножи
-- по одному «собираются» из ладони на свои места. Только визуал: траектория и сервер не трогаются —
-- полёт стартует из frontPoint() (точка острия переднего ножа на прошлом кадре, до списания из обоймы).
--
-- Настройка: Pose.Float (пресеты G1/G2 в CameraConfig). Группа = дуга над рукой:
--   Side "R"/"L" (L зеркалится по X), Count — ножей в группе, Center (ед. рук от корня рук), Radius,
--   ArcFrom/ArcTo — углы краёв дуги в плоскости экрана (0 = вверх, + = вправо; ArcFrom — внешний край,
--   ArcTo — внутренний, «передний»), TiltDeg — наклон острия «в экран», FaceYawDeg — поворот плоскости клинка.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeFxBind = require(ReplicatedStorage.shared.vfx.KnifeFxBind)

type Slot = {
	model: Model,
	grip: CFrame, -- pivot модели в кадре «якоря» (кадр Grip со сдвигом GripSink)
	rotFix: CFrame, -- поворот: кадр якоря → кадр «клинок X, плоскость Y» (см. measure)
	center: Vector3, -- центр ножа в кадре якоря
	tipLocal: Vector3, -- острие в кадре якоря
	parts: { BasePart },
	base: { number },
	fx: any,
	fxOn: boolean,
	fx5: KnifeFxBind.Handle?, -- KnifeFxV5 по скину: создан полным; полный только у переднего ножа группы, остальные lite
	fx5On: boolean,
	shown: boolean, -- целевая видимость
	a: number, -- 0..1 прогресс «сборки» (полёт из ладони на место)
	alpha: number, -- текущая непрозрачность (кэш, чтобы не писать Transparency каждый кадр)
	pos: Vector3?, -- сглаженная позиция слота (ед. рук), чтобы сдвиг после броска шёл плавно
	angle: number?,
	lag: CFrame?, -- своя запаздывающая ориентация камеры (раскладка Column)
	index: number,
}

type Group = { cfg: any, sign: number, side: string, slots: { Slot }, visible: number, front: Vector3? }

export type Float = {
	groups: { Group },
	rig: any,
	t: number,
	reloadStart: number?,
	follow: { [string]: Vector3 }, -- сглаженное положение кистей (ед. рук в корне): от отклонения ножи «ведутся» жестом
	cfg: any,
}

local ViewmodelFloat = {}

local VM = CameraConfig.Viewmodel

local function easeOutBack(x: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

-- Замер ножа в кадре якоря: ось клинка (Grip→Tip), «тонкая» ось (нормаль плоскости клинка), центр.
local function measure(model: Model, anchor: CFrame, tipWorld: Vector3?): (CFrame, Vector3, Vector3)
	local minV = Vector3.one * math.huge
	local maxV = -minV
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			local cf = anchor:ToObjectSpace(d.CFrame)
			local h = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = cf:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						minV = minV:Min(p)
						maxV = maxV:Max(p)
					end
				end
			end
		end
	end
	local center = (minV + maxV) / 2
	local ext = maxV - minV
	local tipLocal = if tipWorld then anchor:PointToObjectSpace(tipWorld) else Vector3.new(0, 0, -ext.Z)
	local b = if tipLocal.Magnitude > 1e-3 then tipLocal.Unit else -Vector3.zAxis
	-- нормаль плоскости: из двух осей, поперечных клинку, та, по которой нож тоньше
	local ax = math.abs(b.X)
	local ay = math.abs(b.Y)
	local az = math.abs(b.Z)
	local cands: { Vector3 } = {}
	local exts: { number } = {}
	if ax < 0.7 then
		table.insert(cands, Vector3.xAxis)
		table.insert(exts, ext.X)
	end
	if ay < 0.7 then
		table.insert(cands, Vector3.yAxis)
		table.insert(exts, ext.Y)
	end
	if az < 0.7 then
		table.insert(cands, Vector3.zAxis)
		table.insert(exts, ext.Z)
	end
	local n = cands[1] or Vector3.yAxis
	if #cands >= 2 and exts[2] < exts[1] then
		n = cands[2]
	end
	n = (n - b * n:Dot(b)).Unit
	-- поворот, переводящий «клинок → X, нормаль → Y» в кадр якоря (обратный нужен для сборки)
	local src = CFrame.fromMatrix(Vector3.zero, b, n, b:Cross(n))
	return src:Inverse(), center, tipLocal
end

local function makeSlot(rig: any, h: any, index: number, scale: number, highlight: boolean): Slot?
	local KnifeModel = h.knifeModule()
	if not KnifeModel then
		return nil
	end
	local id, skin = h.knifeId(), h.playerAttr("KnifeSkin") or ""
	local model: Model = KnifeModel.clone(id, skin) -- clone регистрирует подвижные детали скина в KnifeSkinAnim
	if skin ~= "" and not KnifeModel.skinTemplate(id, skin) then
		skin = ""
	end
	model:ScaleTo(model:GetScale() * VM.Scale * scale * h.visualScale(id, skin))
	local gripAtt = KnifeModel.findAttachment(model, "Grip")
	local tipAtt = KnifeModel.findAttachment(model, "Tip")
	local anchor = if gripAtt then gripAtt.WorldCFrame else model:GetPivot()
	local rotFix, center, tipLocal = measure(model, anchor, tipAtt and tipAtt.WorldPosition)
	local grip = anchor:ToObjectSpace(model:GetPivot())
	local parts: { BasePart } = {}
	local base: { number } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(base, d.Transparency)
			d.CastShadow = false
		end
	end
	model.Parent = rig.model
	local fx = h.fxApply()
	local fxId = h.fxName()
	local fxOn = false
	if fx and fxId then
		-- Highlight только у одного ножа (лимит 31 на клиент), остальные получают прочие слои эффекта.
		local ok, err = pcall(fx.apply, model, fxId, { noHighlight = not highlight })
		if ok then
			fxOn = true
		else
			warn("[Viewmodel] KnifeFx.apply: " .. tostring(err))
		end
	end
	return {
		fx5 = KnifeFxBind.attach(model, id, skin, false),
		fx5On = true,
		model = model,
		grip = grip,
		rotFix = rotFix,
		center = center,
		tipLocal = tipLocal,
		parts = parts,
		base = base,
		fx = if fxOn then fx else nil,
		fxOn = fxOn,
		shown = true,
		a = 1,
		alpha = 1,
		pos = nil,
		angle = nil,
		lag = nil,
		index = index,
	}
end

function ViewmodelFloat.new(rig: any, helpers: any): Float
	local cfg = rig.pose.Float
	local scale = (rig.pose.Knife :: any).Scale or 1
	local groups: { Group } = {}
	local first = true
	for _, g in cfg.Groups do
		local slots: { Slot } = {}
		for i = 1, g.Count do
			local s = makeSlot(rig, helpers, i, scale, first and i == 1)
			if s then
				table.insert(slots, s)
			end
		end
		first = false
		table.insert(groups, {
			cfg = g,
			sign = if g.Side == "L" then -1 else 1,
			side = g.Side,
			slots = slots,
			visible = g.Count,
			front = nil,
		})
	end
	return { groups = groups, rig = rig, t = 0, reloadStart = nil, follow = {}, cfg = cfg }
end

local function setAlpha(s: Slot, alpha: number)
	if math.abs(s.alpha - alpha) < 0.01 then
		return
	end
	s.alpha = alpha
	for i, p in s.parts do
		p.Transparency = 1 - (1 - s.base[i]) * alpha
	end
	if s.fx then
		local on = alpha > 0.5
		if on ~= s.fxOn then
			s.fxOn = on
			pcall(s.fx.setVisible, s.model, on)
		end
	end
	local on5 = alpha > 0.5
	if on5 ~= s.fx5On then
		s.fx5On = on5
		KnifeFxBind.setVisible(s.fx5, on5)
	end
end

-- Сколько ножей показать в каждой группе. thrown = сколько ушло из полной обоймы; броски чередуют руки
-- (KnifeMagazine: первый — правая), поэтому в G2 правая теряет ceil(thrown/2), левая floor(thrown/2).
local function distribute(self: Float, shown: number)
	local total = 0
	for _, g in self.groups do
		total += #g.slots
	end
	local thrown = math.max(0, total - shown)
	if #self.groups == 1 then
		self.groups[1].visible = math.max(0, #self.groups[1].slots - thrown)
		return
	end
	for _, g in self.groups do
		local lost = if g.side == "R" then math.ceil(thrown / 2) else math.floor(thrown / 2)
		g.visible = math.max(0, #g.slots - lost)
	end
end

-- Раскладка «Column» (G3, как кадры jett_01/02): столбик ножей у края экрана, привязан к КАМЕРЕ, а не к рукам.
-- Ножи лежат горизонтально, остриём к центру и чуть вперёд; сверху вниз, с зазором и разнесены по глубине;
-- нижние чуть ближе к центру — нижний «передний», его бросают первым, остальные подтягиваются (центровка столбика).
-- Каждый нож запаздывает за поворотом камеры со своей скоростью (LagRate × 0.75..1.25, не больше LagMaxDeg).
local function columnGroup(self: Float, g: Group, dt: number, camCF: CFrame, k: number, smooth: number)
	local cfg = self.cfg
	local c = g.cfg
	local sign = g.sign
	local scale = VM.Scale * k
	local rig = self.rig
	local attach: Attachment = if g.side == "L" then rig.knifeL else rig.knifeR
	local gatherTime = cfg.GatherTime or 0.28
	local bobAmp = cfg.BobAmp or 0.02
	local bobFreq = cfg.BobFreq or 0.5
	local rollAmp = math.rad(cfg.BobRollDeg or 4)
	local lagRate = cfg.LagRate or 14
	local lagMax = math.rad(cfg.LagMaxDeg or 4)
	local camRot = camCF.Rotation
	local n = g.visible
	-- ориентация: клинок к центру (−X для правого столбика) и чуть вперёд/вниз; плоскость клинка повёрнута к камере
	local fwd = math.rad(c.ForwardDeg or 15)
	local down = math.rad(c.DownDeg or 0)
	local dir = Vector3.new(-sign * math.cos(fwd) * math.cos(down), -math.sin(down), -math.sin(fwd) * math.cos(down)).Unit
	local face = math.rad(c.FaceUpDeg or 35) -- 0 = плоскость клинка смотрит в камеру, 90 = вверх
	-- полный эффект KnifeFxV5 — только у видимого ножа, ближайшего к центру экрана (мин. |X| места с учётом Jitter)
	local nearest, nearestX = 0, math.huge
	for i = 1, n do
		local jx = if c.Jitter and c.Jitter[i] then c.Jitter[i].X else 0
		local x = math.abs(c.X - (i - 1) * (c.Inset or 0) + jx)
		if x < nearestX then
			nearest, nearestX = i, x
		end
	end
	g.front = nil
	for i, s in g.slots do
		local visible = i <= n
		KnifeFxBind.setFull(s.fx5, i == nearest)
		if visible and not s.shown then
			s.a = 0
		end
		s.shown = visible
		if not visible then
			setAlpha(s, 0)
			s.a = 0
			s.pos = nil
			s.lag = nil
			continue
		end
		local row = (i - (n + 1) / 2) -- центрированный столбик: после броска остальные подтягиваются
		local target = Vector3.new(
			sign * (c.X - (row + (n - 1) / 2) * (c.Inset or 0)),
			c.Y - row * c.Step,
			c.Z - (if i % 2 == 0 then (c.ZStagger or 0) else 0)
		)
		-- неровный столбик (как у Jett): свой сдвиг на каждое место; X зеркалится для левого
		local jit = c.Jitter and c.Jitter[i]
		if jit then
			target += Vector3.new(jit.X * sign, jit.Y, jit.Z)
		end
		s.pos = if s.pos then (s.pos :: Vector3):Lerp(target, smooth) else target
		local phase = i * 1.3 + (if sign < 0 then 2.1 else 0)
		local bob = math.sin(self.t * bobFreq * 2 * math.pi + phase)
		local localPos = (s.pos :: Vector3) + Vector3.new(0, bob * bobAmp, 0)
		local nrm0 = Vector3.new(0, math.sin(face), math.cos(face))
		-- свой разворот каждого ножа (Twist: рысканье/тангаж, град) — столбик не «полка» из одинаковых ножей
		local tw = c.Twist and c.Twist[i]
		local d = dir
		if tw then
			d = (CFrame.fromAxisAngle(Vector3.yAxis, math.rad(tw.X * sign)) * CFrame.fromAxisAngle(Vector3.xAxis, math.rad(tw.Y))):VectorToWorldSpace(dir)
		end
		local nrm = CFrame.fromAxisAngle(d, bob * rollAmp):VectorToWorldSpace(nrm0)
		nrm = (nrm - d * nrm:Dot(d)).Unit
		local rot = CFrame.fromMatrix(Vector3.zero, d, nrm, d:Cross(nrm))
		-- своя задержка поворота камеры
		local rate = lagRate * (0.75 + 0.5 * ((i * 0.37 + (if sign < 0 then 0.5 else 0)) % 1))
		local lag = s.lag or camRot
		lag = lag:Lerp(camRot, 1 - math.exp(-dt * rate))
		local axis, ang = camRot:ToObjectSpace(lag):ToAxisAngle()
		if ang > lagMax then
			lag = camRot * CFrame.fromAxisAngle(axis, lagMax)
		end
		s.lag = lag
		local world = CFrame.new(camCF.Position) * lag * CFrame.new(localPos * scale) * rot
		local alpha = 1
		if s.a < 1 then
			s.a = math.min(1, s.a + dt / gatherTime)
			local e = easeOutBack(s.a)
			world = CFrame.new(attach.WorldPosition:Lerp(world.Position, e)) * world.Rotation
				* CFrame.Angles((1 - s.a) * math.pi * 2, 0, 0)
			alpha = math.clamp(s.a * 2.5, 0, 1)
		end
		setAlpha(s, alpha)
		local anchorCF = world * s.rotFix * CFrame.new(-s.center)
		s.model:PivotTo(anchorCF * s.grip)
		if i == n then
			g.front = anchorCF:PointToWorldSpace(s.tipLocal)
		end
	end
end

-- Каждый кадр. hidden — руки спрятаны (смерть/нет персонажа). count/reloading — обойма (CombatClient).
function ViewmodelFloat.update(self: Float, dt: number, count: number?, reloading: boolean?, hidden: boolean)
	local rig = self.rig
	local root: BasePart = rig.root
	local cfg = self.cfg
	self.t += dt
	if hidden or count == nil then
		for _, g in self.groups do
			for _, s in g.slots do
				setAlpha(s, 0)
				s.model:PivotTo(root.CFrame * CFrame.new(0, 0, 50))
			end
		end
		return
	end
	-- перезарядка: ножи возвращаются по одному равномерно за время перезарядки
	local shown = count :: number
	if reloading then
		if not self.reloadStart then
			self.reloadStart = self.t
		end
		local total = 0
		for _, g in self.groups do
			total += #g.slots
		end
		local dur = CombatConfig.ReloadTime
		local p = math.clamp((self.t - (self.reloadStart :: number)) / (dur * (cfg.GatherSpan or 0.85)), 0, 1)
		shown = math.max(shown, math.floor(p * total + 1e-4))
	else
		self.reloadStart = nil
	end
	distribute(self, shown)

	local scale = VM.Scale
	local rootCF = root.CFrame
	local smooth = 1 - math.exp(-dt * (cfg.SlideRate or 14))
	local gatherTime = cfg.GatherTime or 0.28
	local bobAmp = cfg.BobAmp or 0.03
	local bobFreq = cfg.BobFreq or 0.55
	local rollAmp = math.rad(cfg.BobRollDeg or 6)
	local followK = cfg.Follow or 0.45

	local camera = workspace.CurrentCamera
	local camCF = if camera then camera.CFrame else rootCF
	local k = if camera then math.tan(math.rad(VM.OwnFov) / 2) / math.tan(math.rad(camera.FieldOfView) / 2) else 1
	for _, g in self.groups do
		local c = g.cfg
		local sign = g.sign
		if c.Layout == "Column" then
			columnGroup(self, g, dt, camCF, k, smooth)
			continue
		end
		-- «ведение» жестом: отклонение кисти от её сглаженного положения (бросок, перезарядка, sway) тянет дугу
		local attach: Attachment = if g.side == "L" then rig.knifeL else rig.knifeR
		local handLocal = rootCF:PointToObjectSpace(attach.WorldPosition) / scale
		local avg = self.follow[g.side] or handLocal
		avg += (handLocal - avg) * (1 - math.exp(-dt * 3))
		self.follow[g.side] = avg
		local lead = (handLocal - avg) * followK

		local n = g.visible
		local count0 = #g.slots
		local spacing = if count0 > 1 then (c.ArcTo - c.ArcFrom) / (count0 - 1) else 0
		local mid = (c.ArcFrom + c.ArcTo) / 2
		local center: Vector3 = c.Center
		center = Vector3.new(center.X * sign, center.Y, center.Z) + lead
		local tilt = math.rad(c.TiltDeg or 0)
		local faceYaw = math.rad((c.FaceYawDeg or 0) * sign)
		g.front = nil
		for i, s in g.slots do
			local visible = i <= n
			KnifeFxBind.setFull(s.fx5, i == n) -- полный эффект — у переднего ножа группы
			if visible and not s.shown then
				s.a = 0 -- появился (перезарядка): летит из ладони
			end
			s.shown = visible
			if not visible then
				setAlpha(s, 0)
				s.a = 0
				s.pos = nil
				s.angle = nil
				continue
			end
			-- угол на дуге: видимые занимают места, центрированные вокруг середины дуги (сдвиг после броска)
			local targetAngle = if c.Pack == "Outer" then c.ArcFrom + (i - 1) * spacing else mid + (i - (n + 1) / 2) * spacing
			s.angle = if s.angle then (s.angle :: number) + (targetAngle - (s.angle :: number)) * smooth else targetAngle
			local ang = math.rad((s.angle :: number) * sign)
			local radial = Vector3.new(math.sin(ang), math.cos(ang), 0)
			local phase = i * 0.9 + (if sign < 0 then 2.1 else 0)
			local bob = math.sin(self.t * bobFreq * 2 * math.pi + phase)
			local slotPos = center + radial * c.Radius + Vector3.new(0, bob * bobAmp, 0)
			-- клинок: радиально наружу с наклоном острия «в экран»; плоскость — к камере
			local d = (radial * math.cos(tilt) - Vector3.zAxis * math.sin(tilt)).Unit
			local nrm = CFrame.fromAxisAngle(d, faceYaw + bob * rollAmp):VectorToWorldSpace(Vector3.zAxis)
			nrm = (nrm - d * nrm:Dot(d)).Unit
			local rot = CFrame.fromMatrix(Vector3.zero, d, nrm, d:Cross(nrm))
			-- сборка: из ладони на место по easeOutBack, с оборотом вокруг клинка
			local pos = slotPos
			local alpha = 1
			if s.a < 1 then
				s.a = math.min(1, s.a + dt / gatherTime)
				local e = easeOutBack(s.a)
				pos = handLocal:Lerp(slotPos, e)
				rot = rot * CFrame.Angles((1 - s.a) * math.pi * 2, 0, 0)
				alpha = math.clamp(s.a * 2.5, 0, 1)
			end
			setAlpha(s, alpha)
			-- кадр якоря ножа: центр ножа в точке слота
			local anchorCF = rootCF * CFrame.new(pos * scale) * rot * s.rotFix * CFrame.new(-s.center)
			s.model:PivotTo(anchorCF * s.grip)
			if i == n then
				g.front = anchorCF:PointToWorldSpace(s.tipLocal) -- передний = внутренний край дуги
			end
		end
	end
end

-- Точка вылета своего ножа: острие переднего ножа группы руки (G1 — одна группа на обе руки).
function ViewmodelFloat.frontPoint(self: Float, side: string): Vector3?
	local best: Vector3? = nil
	for _, g in self.groups do
		if g.front and (g.side == side or #self.groups == 1) then
			return g.front
		end
		best = best or g.front
	end
	return best
end

function ViewmodelFloat.destroy(self: Float)
	for _, g in self.groups do
		for _, s in g.slots do
			KnifeFxBind.detach(s.fx5)
			s.fx5 = nil
			s.model:Destroy()
		end
	end
end

return ViewmodelFloat
