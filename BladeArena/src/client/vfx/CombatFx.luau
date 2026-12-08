--!strict
-- Боевые эффекты (vfx, combat v1). Код ТОЛЬКО проигрывает шаблоны, собранные в Studio:
--   ReplicatedStorage.Assets.Vfx.Combat.<Имя> — Part-держатель (невидимый) с ParticleEmitter / Beam / PointLight.
-- Атрибуты шаблона-эмиттера: EmitCount (число частиц за раз), EmitDelay (с). Beam: Life (с) — затухание.
-- PointLight: Life (с) — затухание яркости. Part: Life (с) — когда вернуть держатель в пул.
-- Подписки: CombatClient (Thrown/RemoteThrown/Stuck/HitPredicted/Hit/Kill), Viewmodel.onAnimEvent("release"),
-- атрибут Invulnerable на персонажах и ботах. Чужой код не меняется.
-- Отчёт: docs/reports/vfx_combat_v1.md.
-- Kill FX v1 (косметика убийства): ReplicatedStorage.Assets.Vfx.KillFx.<Имя>, выбор — атрибут KillFx у убийцы
-- (модель или его Player), по умолчанию Default. Отчёт: docs/reports/killfx_v1.md.
-- Kill FX v2: атрибут шаблона BodyMode → трансформация тела (KillFxBody.luau), частицы — шаблон. docs/reports/killfx_v2.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SurfaceKind = require(ReplicatedStorage.shared.combat.SurfaceKind)
local Logger = require(ReplicatedStorage.shared.util.Logger)
-- KillFxBody: сосед по папке; если модуль запущен клоном (плагин превью BA VFX) — ищем в StarterPlayerScripts и берём клон
local KillFxBody = (function(): any
	local m = script.Parent and script.Parent:FindFirstChild("KillFxBody")
	if m then
		return require(m :: ModuleScript)
	end
	local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	for _, d in (if sps then sps:GetDescendants() else {}) do
		if d.Name == "KillFxBody" and d:IsA("ModuleScript") then
			return require(d:Clone() :: any)
		end
	end
	return { has = function() return false end, bodyCenter = function() return nil end, play = function() return false end }
end)()

local CombatFx = {}
CombatFx.KillFxBody = KillFxBody -- для отладки (замедление KillFxBody.speed)

local player = Players.LocalPlayer
local PARK = CFrame.new(0, -10000, 0)
local MAX_DIST = 260 -- дальше эффекты не играем (мобильный бюджет)
local MAX_ACTIVE_PER = 8 -- одновременно одного типа (старые переиспользуются)

local root: Folder? = nil
local killRoot: Folder? = nil
local fxFolder: Folder? = nil
local pools: { [string]: { Part } } = {}
local active: { [string]: { { part: Part, until_: number } } } = {}
local fades: { { inst: Instance, t0: number, life: number, base: any, kind: string } } = {}
local log = false
local logged = 0

local function dbg(...)
	if log and logged < 60 and Logger.isDebug() then -- dev-флаг workspace.BA_DevLogs
		logged += 1
		print("[CombatFx]", ...)
	end
end

local function templates(): Folder?
	if root and root.Parent then
		return root
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local vfx = assets and assets:FindFirstChild("Vfx")
	local c = vfx and vfx:FindFirstChild("Combat")
	root = if c and c:IsA("Folder") then c else nil
	return root
end

local function killTemplates(): Folder?
	if killRoot and killRoot.Parent then
		return killRoot
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local vfx = assets and assets:FindFirstChild("Vfx")
	local c = vfx and vfx:FindFirstChild("KillFx")
	killRoot = if c and c:IsA("Folder") then c else nil
	return killRoot
end

local function folder(): Folder
	if fxFolder and fxFolder.Parent then
		return fxFolder
	end
	local f = workspace:FindFirstChild("CombatFX")
	if not (f and f:IsA("Folder")) then
		local nf = Instance.new("Folder")
		nf.Name = "CombatFX"
		nf.Parent = workspace
		f = nf
	end
	fxFolder = f :: Folder
	return fxFolder :: Folder
end

local function acquire(name: string, group: string?): Part?
	local t = if group == "KillFx" then killTemplates() else templates()
	local template = t and t:FindFirstChild(name)
	if not template or not template:IsA("BasePart") then
		return nil
	end
	if group then
		name = group .. "/" .. name -- отдельный пул на группу (имена могут совпадать)
	end
	local now = os.clock()
	local list = active[name]
	if not list then
		list = {}
		active[name] = list
	end
	if not pools[name] then
		pools[name] = {}
	end
	-- вернуть отыгравшие
	for i = #list, 1, -1 do
		if list[i].until_ <= now then
			local e = table.remove(list, i) :: any
			e.part.CFrame = PARK
			table.insert(pools[name], e.part)
		end
	end
	local pool = pools[name]
	if not pool then
		pool = {}
		pools[name] = pool
	end
	local part: Part
	if #pool > 0 then
		part = table.remove(pool) :: Part
	elseif #list >= MAX_ACTIVE_PER then
		local e = table.remove(list, 1) :: any
		part = e.part
	else
		part = template:Clone() :: Part
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.CFrame = PARK
		part.Parent = folder()
	end
	local life = template:GetAttribute("Life")
	table.insert(list, { part = part, until_ = now + (if typeof(life) == "number" then life else 1.5) })
	return part
end

local function fire(part: Part)
	local now = os.clock()
	for _, d in part:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			local n = d:GetAttribute("EmitCount")
			local count = if typeof(n) == "number" then n else 0
			if count > 0 then
				local delay = d:GetAttribute("EmitDelay")
				if typeof(delay) == "number" and delay > 0 then
					task.delay(delay, function()
						d:Emit(count)
					end)
				else
					d:Emit(count)
				end
			end
		elseif d:IsA("Beam") or d:IsA("PointLight") then
			local life = d:GetAttribute("Life")
			if typeof(life) == "number" then
				local base = if d:IsA("Beam") then d:GetAttribute("BaseTransparency") else d:GetAttribute("BaseBrightness")
				if base == nil then
					base = if d:IsA("Beam") then 0 else (d :: PointLight).Brightness
					d:SetAttribute(if d:IsA("Beam") then "BaseTransparency" else "BaseBrightness", base)
				end
				local delay = d:GetAttribute("EmitDelay")
				local t0 = now + (if typeof(delay) == "number" then delay else 0)
				table.insert(fades, { inst = d, t0 = t0, life = life, base = base, kind = d.ClassName })
				if d:IsA("Beam") then
					d.Enabled = true
					d.Transparency = NumberSequence.new(1)
				else
					(d :: PointLight).Enabled = true;
					(d :: PointLight).Brightness = 0
				end
			end
		end
	end
end

local function updateFades()
	if #fades == 0 then
		return
	end
	local now = os.clock()
	for i = #fades, 1, -1 do
		local f = fades[i]
		local t = (now - f.t0) / f.life
		if t >= 1 then
			if f.inst:IsA("Beam") then
				f.inst.Enabled = false
			elseif f.inst:IsA("PointLight") then
				f.inst.Enabled = false
			end
			table.remove(fades, i)
		elseif t >= 0 then
			-- резкий старт (10 % — пик), медленный хвост (квадратичное затухание)
			local k = if t < 0.1 then t / 0.1 else 1 - ((t - 0.1) / 0.9) ^ 0.6
			if f.inst:IsA("Beam") then
				local b = f.inst :: Beam
				local base = f.base :: number
				local tr = 1 - (1 - base) * k
				b.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.15, tr),
					NumberSequenceKeypoint.new(0.85, tr),
					NumberSequenceKeypoint.new(1, 1),
				})
				local w = b:GetAttribute("Width")
				if typeof(w) == "number" then
					local grow = b:GetAttribute("WidthEnd")
					local we = if typeof(grow) == "number" then grow else w
					local ww = w + (we - w) * (1 - (1 - t) ^ 3)
					b.Width0 = ww
					b.Width1 = ww
				end
			elseif f.inst:IsA("PointLight") then
				(f.inst :: PointLight).Brightness = (f.base :: number) * k
			end
		end
	end
end

local function near(pos: Vector3): boolean
	local cam = workspace.CurrentCamera
	return cam == nil or (cam.CFrame.Position - pos).Magnitude <= MAX_DIST
end

-- Ориентация: Up = normal (эмиттеры шаблонов смотрят EmissionDirection = Top).
local function upFrame(pos: Vector3, normal: Vector3): CFrame
	local up = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local ref = if math.abs(up.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
	local right = ref:Cross(up).Unit
	local back = right:Cross(up).Unit
	return CFrame.fromMatrix(pos, right, up, back)
end

function CombatFx.play(name: string, cf: CFrame): Part?
	if not near(cf.Position) then
		return nil
	end
	local part = acquire(name)
	if not part then
		dbg("no template", name)
		return nil
	end
	part.CFrame = cf
	fire(part)
	dbg("play", name)
	return part
end

-- Бакет SurfaceKind → шаблон удара (маппинг поверхностей общий со звуком: shared/combat/SurfaceKind).
local KIND_FX: { [string]: string } = {
	metal = "Impact_Metal", concrete = "Impact_Concrete", wood = "Impact_Wood", ground = "Impact_Dirt", other = "Impact_Default",
}

function CombatFx.impactName(material: string, part: Instance?): string
	if material == "Shield" then
		return "Impact_Shield"
	end
	return KIND_FX[SurfaceKind.resolve(part, material)] or "Impact_Default"
end

function CombatFx.playImpact(material: string, position: Vector3, normal: Vector3, part: Instance?)
	local name = CombatFx.impactName(material, part)
	if log and Logger.isDebug() then -- dev-флаг workspace.BA_DevLogs (coder-hitreg)
		print("[CombatFx] impact", material, "->", name)
	end
	local p = CombatFx.play(name, upFrame(position + normal.Unit * 0.05, normal))
	if not p and name ~= "Impact_Default" then
		CombatFx.play("Impact_Default", upFrame(position, normal))
	end
end

-- Попадание в игрока: стилизованный удар, «смотрит» по направлению полёта (от камеры).
local lastHit: { [Model]: number } = {}
function CombatFx.playHit(victim: Model?, position: Vector3)
	local now = os.clock()
	if victim then
		local t = lastHit[victim]
		if t and now - t < 0.35 then
			return -- уже сыграно предсказанием
		end
		lastHit[victim] = now
	end
	local cam = workspace.CurrentCamera
	local dir = if cam then (position - cam.CFrame.Position) else Vector3.zAxis
	CombatFx.play("Hit_Player", upFrame(position, -dir))
end

-- Смерть: вспышка + осколки по силуэту, тело растворяется (локально, LocalTransparencyModifier).
local dissolving: { [Model]: boolean } = {}
local function setBodyAlpha(model: Model, a: number)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = a
		end
	end
end

function CombatFx.playDeath(victim: Model)
	local function anchorPart(): BasePart?
		return (victim:FindFirstChild("HumanoidRootPart") or victim:FindFirstChild("UpperTorso")
			or victim:FindFirstChild("Torso") or victim:FindFirstChild("Head")) :: BasePart?
	end
	local anchor = anchorPart()
	if not anchor or not near(anchor.Position) or dissolving[victim] then
		return
	end
	local t = templates()
	local tpl = t and t:FindFirstChild("Death")
	CombatFx.play("Death", CFrame.new(anchor.Position))
	if not tpl then
		return
	end
	local fade = tpl:GetAttribute("DissolveBody") == true
	local delay = (tpl:GetAttribute("DissolveDelay") :: number?) or 0.45
	local dur = (tpl:GetAttribute("DissolveTime") :: number?) or 0.4
	dissolving[victim] = true
	-- белая заливка силуэта (удар), гаснет к растворению
	local hl = t and t:FindFirstChild("DeathFlash")
	local flash: Highlight? = nil
	if hl and hl:IsA("Highlight") then
		flash = hl:Clone() :: Highlight
		flash.Adornee = victim
		flash.Parent = victim
	end
	task.spawn(function()
		local t0 = os.clock()
		local burst = false
		while victim.Parent and dissolving[victim] do
			local e = os.clock() - t0
			if flash then
				local k = math.clamp(e / (delay + dur), 0, 1)
				flash.FillTransparency = 0.1 + 0.9 * k
				flash.OutlineTransparency = k
			end
			if e >= delay then
				if not burst then
					burst = true
					local p = anchorPart()
					if p then
						CombatFx.play("DeathDissolve", CFrame.new(p.Position))
					end
				end
				if not fade then
					if e >= delay + dur then
						break
					end
				else
					local a = math.clamp((e - delay) / dur, 0, 1)
					setBodyAlpha(victim, a * a)
					if a >= 1 then
						break
					end
				end
			end
			RunService.Heartbeat:Wait()
		end
		if flash then
			flash:Destroy()
		end
	end)
end

local function restoreBody(model: Model)
	if dissolving[model] then
		dissolving[model] = nil
		setBodyAlpha(model, 0)
	end
end

-- Вернуть тело после смерти/Kill FX (витрина, манекены без респауна).
function CombatFx.restoreBody(model: Model)
	restoreBody(model)
end

-- Kill FX: косметика убийства на теле жертвы (видна всем). Default → playDeath (combat v1).
local KILLFX_DEFAULT = "Default"
function CombatFx.killFxName(killer: Instance?): string
	local name: any = nil
	if killer then
		name = killer:GetAttribute("KillFx")
		if (typeof(name) ~= "string" or name == "") and killer:IsA("Model") then
			local pl = Players:GetPlayerFromCharacter(killer)
			name = pl and pl:GetAttribute("KillFx")
		end
	end
	if typeof(name) ~= "string" or name == "" then
		return KILLFX_DEFAULT
	end
	local t = killTemplates()
	if not (t and t:FindFirstChild(name)) then
		return KILLFX_DEFAULT
	end
	return name
end

function CombatFx.playKillFx(name: string, victim: Model)
	local t = killTemplates()
	local tpl = t and t:FindFirstChild(name)
	local bodyMode = tpl and tpl:GetAttribute("BodyMode")
	if not tpl or tpl:GetAttribute("UseDeath") == true or (name == KILLFX_DEFAULT and typeof(bodyMode) ~= "string") then
		dbg("killfx", KILLFX_DEFAULT)
		CombatFx.playDeath(victim)
		return
	end
	local anchor = (victim:FindFirstChild("HumanoidRootPart") or victim:FindFirstChild("UpperTorso")
		or victim:FindFirstChild("Torso") or victim:FindFirstChild("Head")) :: BasePart?
	if not anchor or not near(anchor.Position) or dissolving[victim] then
		return
	end
	local _, yaw, _ = anchor.CFrame:ToOrientation()
	local center = if typeof(bodyMode) == "string" then KillFxBody.bodyCenter(victim) else nil
	local cf = CFrame.new(center or anchor.Position) * CFrame.Angles(0, yaw, 0)
	local part = acquire(name, "KillFx")
	if not part then
		return
	end
	part.CFrame = cf
	fire(part)
	dbg("killfx", name)
	-- v2: трансформация тела (прокси), оригинал прячется по частям внутри KillFxBody
	if typeof(bodyMode) == "string" and KillFxBody.has(bodyMode) then
		dissolving[victim] = true
		local ok = KillFxBody.play(bodyMode, victim, part, folder(), function()
			return dissolving[victim] == true and victim.Parent ~= nil
		end, function()
			if dissolving[victim] then
				setBodyAlpha(victim, 1)
			end
		end)
		if not ok then
			setBodyAlpha(victim, 1) -- лимит/нет частей: только частицы, тело исчезает
		end
		return
	end
	-- подсветка жертвы (заморозка / затемнение / вспышка) и исчезновение тела
	local flashTime = (tpl:GetAttribute("FlashTime") :: number?) or 0
	local hideDelay = tpl:GetAttribute("HideDelay") :: number?
	local hideTime = (tpl:GetAttribute("HideTime") :: number?) or 0.1
	local hl: Highlight? = nil
	local fc = tpl:GetAttribute("FlashColor")
	if typeof(fc) == "Color3" and flashTime > 0 then
		local h = Instance.new("Highlight")
		h.FillColor = fc
		local oc = tpl:GetAttribute("FlashOutline")
		h.OutlineColor = if typeof(oc) == "Color3" then oc else fc
		h.FillTransparency = 1
		h.OutlineTransparency = 1
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = victim
		h.Parent = victim
		hl = h
	end
	dissolving[victim] = true
	local fill = (tpl:GetAttribute("FlashFill") :: number?) or 0.1
	task.spawn(function()
		local t0 = os.clock()
		local stop = math.max(flashTime, (hideDelay or 0) + hideTime)
		while victim.Parent and dissolving[victim] do
			local e = os.clock() - t0
			if hl then
				-- быстрый набег (0.08 с), держим, гаснет к концу FlashTime
				local k = if e < 0.08 then e / 0.08 else 1 - math.clamp((e - flashTime * 0.75) / (flashTime * 0.25 + 0.05), 0, 1)
				hl.FillTransparency = 1 - (1 - fill) * k
				hl.OutlineTransparency = 1 - k
			end
			if hideDelay and e >= hideDelay then
				local a = math.clamp((e - hideDelay) / math.max(hideTime, 0.01), 0, 1)
				setBodyAlpha(victim, a * a)
			end
			if e >= stop + 0.05 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		if hl then
			hl:Destroy()
		end
	end)
end

-- Настройка Effects → Kill effects (ui-settings): "All" — эффект убийцы; "Mine" — только где я убийца или жертва,
-- остальные — простой; "Simple" — всегда простой (KILLFX_DEFAULT).
CombatFx.killFxMode = "All"

function CombatFx.playKill(killer: Instance?, victim: Model)
	local mode = CombatFx.killFxMode
	local name = CombatFx.killFxName(killer)
	if mode == "Simple" then
		name = KILLFX_DEFAULT
	elseif mode == "Mine" then
		local me = Players.LocalPlayer.Character
		if not (me and (killer == me or victim == me)) then
			name = KILLFX_DEFAULT
		end
	end
	CombatFx.playKillFx(name, victim)
end

-- Респаун + неуязвимость.
local shields: { [Model]: { hl: Highlight?, motes: ParticleEmitter? } } = {}
local function stopShield(model: Model)
	local s = shields[model]
	if s then
		shields[model] = nil
		if s.hl then
			s.hl:Destroy()
		end
		if s.motes then
			s.motes.Enabled = false
			local m = s.motes
			task.delay(1, function()
				m:Destroy()
			end)
		end
	end
end

local function startShield(model: Model)
	if shields[model] then
		return
	end
	local t = templates()
	local tpl = t and t:FindFirstChild("Invulnerable")
	if not tpl then
		return
	end
	local s: { hl: Highlight?, motes: ParticleEmitter? } = {}
	local hl = tpl:FindFirstChildOfClass("Highlight")
	if hl then
		local c = hl:Clone()
		c.Adornee = model
		c.Parent = model
		s.hl = c
	end
	local motes = tpl:FindFirstChildOfClass("ParticleEmitter")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if motes and hrp then
		local c = motes:Clone()
		c.Parent = hrp
		c.Enabled = true
		s.motes = c
	end
	shields[model] = s
end

local function updateShields()
	local now = os.clock()
	for model, s in shields do
		if not model.Parent then
			shields[model] = nil
		elseif s.hl then
			-- мягкая пульсация ореола 3 Гц
			local k = 0.5 + 0.5 * math.sin(now * math.pi * 2 * 1.6)
			s.hl.FillTransparency = 0.72 + 0.14 * k
			s.hl.OutlineTransparency = 0.15 + 0.35 * k
		end
	end
end

local watched: { [Model]: boolean } = {}
local function watchModel(model: Model)
	if watched[model] then
		return
	end
	watched[model] = true
	if KillFxBody and KillFxBody.prewarm then
		KillFxBody.prewarm(model) -- perf-match: прокси тела для Kill FX — заранее, в фоне
	end
	local function onInv()
		local v = model:GetAttribute("Invulnerable") == true
		if v then
			restoreBody(model)
			local hrp = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				CombatFx.play("Spawn", CFrame.new(hrp.Position - Vector3.new(0, hrp.Size.Y * 0.5 + 2, 0)))
			end
			startShield(model)
		else
			stopShield(model)
		end
	end
	model:GetAttributeChangedSignal("Invulnerable"):Connect(onInv)
	local hum = model:FindFirstChildOfClass("Humanoid") or model:WaitForChild("Humanoid", 5)
	if hum and hum:IsA("Humanoid") then
		hum.Died:Connect(function()
			stopShield(model)
		end)
	end
	if model:GetAttribute("Invulnerable") == true then
		onInv()
	end
	model.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			watched[model] = nil
			dissolving[model] = nil
			stopShield(model)
		end
	end)
end

-- Цвет следа: 1) атрибут TrailColor модели ножа/скина (или её детали Glow); 2) цвет детали Glow модели
-- (Assets.KnifeSkins.<Нож>.<Скин> / Assets.Knives.<Id> — пул клонирует именно их); 3) прежний путь: GlowColor/TrailColor
-- папки Assets.KnifeFx.<скин> (атрибут KnifeFx модели, иначе CombatConfig.DefaultKnifeFx). Нет цвета — шаблонный.
local function legacyTrailColor(model: Instance): Color3?
	local name = model:GetAttribute("KnifeFx")
	if typeof(name) ~= "string" or name == "" then
		local ok, cfg = pcall(function()
			return require(ReplicatedStorage.shared.config.CombatConfig) :: any
		end)
		name = if ok and typeof(cfg.DefaultKnifeFx) == "string" then cfg.DefaultKnifeFx else nil
	end
	if not name then
		return nil
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("KnifeFx")
	local skin = folder and folder:FindFirstChild(name :: string)
	if not skin then
		return nil
	end
	local c = skin:GetAttribute("TrailColor") or skin:GetAttribute("GlowColor")
	return if typeof(c) == "Color3" then c else nil
end

local function skinTrailColor(model: Instance): Color3?
	local attr = model:GetAttribute("TrailColor")
	if typeof(attr) == "Color3" then
		return attr
	end
	local glow = model:FindFirstChild("Glow", true)
	if glow then
		local ga = glow:GetAttribute("TrailColor")
		if typeof(ga) == "Color3" then
			return ga
		end
		if glow:IsA("BasePart") then
			return glow.Color
		end
	end
	return legacyTrailColor(model)
end

-- Лента: у ножа почти белое ядро, к хвосту — цвет скина (mix: доля цвета у головы).
local function tintTrail(tr: Trail, color: Color3, headMix: number)
	local white = Color3.new(1, 1, 1)
	tr.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, white:Lerp(color, headMix)),
		ColorSequenceKeypoint.new(0.35, white:Lerp(color, math.max(headMix, 0.7))),
		ColorSequenceKeypoint.new(1, color),
	})
end

-- След ножа: доп. ленты (Glow + Air) к пуловым ножам; включаются вместе с основным Trail KnifePool.
local trailed: { [Model]: boolean } = {}
local function addTrails(model: Model)
	if trailed[model] then
		return
	end
	local t = templates()
	if not t then
		return
	end
	local main: Trail? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("Trail") and d.Name ~= "FxTrail" then
			main = d
			break
		end
	end
	if not main or not main.Attachment0 or not main.Attachment1 then
		return
	end
	trailed[model] = true
	local skinColor = skinTrailColor(model)
	if skinColor then
		tintTrail(main, skinColor, 0.2)
	end
	if workspace:GetAttribute("DebugTrailColor") == true then
		print(("[CombatFx] trail color %s -> %s"):format(model.Name, if skinColor then tostring(skinColor) else "template"))
	end
	local a0 = main.Attachment0 :: Attachment
	local a1 = main.Attachment1 :: Attachment
	local mid = (a0.Position + a1.Position) / 2
	local axis = (a1.Position - a0.Position)
	axis = if axis.Magnitude > 1e-4 then axis.Unit else Vector3.yAxis
	local extras: { Trail } = {}
	for _, name in { "KnifeTrailGlow", "KnifeTrailAir" } do
		local tpl = t:FindFirstChild(name)
		if tpl and tpl:IsA("Trail") then
			local w = (tpl:GetAttribute("Width") :: number?) or 0.2
			local x0 = Instance.new("Attachment")
			x0.Name = name .. "_A"
			x0.Position = mid - axis * w / 2
			x0.Parent = a0.Parent
			local x1 = Instance.new("Attachment")
			x1.Name = name .. "_B"
			x1.Position = mid + axis * w / 2
			x1.Parent = a0.Parent
			local tr = tpl:Clone()
			tr.Name = "FxTrail"
			tr.Attachment0 = x0
			tr.Attachment1 = x1
			tr.Enabled = main.Enabled
			if skinColor then
				tintTrail(tr, skinColor, if name == "KnifeTrailAir" then 0.1 else 0.6)
			end
			tr.Parent = a0.Parent
			table.insert(extras, tr)
		end
	end
	main:GetPropertyChangedSignal("Enabled"):Connect(function()
		for _, tr in extras do
			tr.Enabled = main.Enabled
			if not main.Enabled then
				tr:Clear()
			end
		end
	end)
end

local function watchKnifeFolder(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("Model") then
			addTrails(c)
		end
	end
	f.ChildAdded:Connect(function(c)
		if c:IsA("Model") then
			task.defer(addTrails, c)
		end
	end)
end

-- Вспышка-«срыв» у кисти в момент броска (FP — маленькая версия, у чужих — мировая).
local lastRelease: { [string]: number } = {}
local viewmodel: any = nil
function CombatFx.playRelease(hand: string)
	local now = os.clock()
	if lastRelease[hand] and now - lastRelease[hand] < 0.1 then
		return
	end
	lastRelease[hand] = now
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local point: Vector3? = nil
	if viewmodel and viewmodel.getKnifePoint then
		local ok, p = pcall(viewmodel.getKnifePoint, hand)
		if ok and typeof(p) == "Vector3" then
			point = p
		end
	end
	local look = cam.CFrame.LookVector
	if not point then
		point = cam.CFrame * Vector3.new(if hand == "Left" then -0.35 else 0.35, -0.3, -1)
	end
	local p = point :: Vector3
	CombatFx.play("ThrowRelease_FP", upFrame(p, look))
end

function CombatFx.playRemoteRelease(shooter: Model, hand: string)
	local h = shooter:FindFirstChild(if hand == "Left" then "LeftHand" else "RightHand")
		or shooter:FindFirstChild(if hand == "Left" then "Left Arm" else "Right Arm")
	if not h or not h:IsA("BasePart") then
		return
	end
	local hrp = shooter:FindFirstChild("HumanoidRootPart") :: BasePart?
	local look = if hrp then hrp.CFrame.LookVector else h.CFrame.LookVector
	CombatFx.play("ThrowRelease", upFrame(h.Position, look))
end

local started = false
function CombatFx.start(opts: { combat: any?, viewmodel: any?, log: boolean? }?)
	if started then
		return
	end
	started = true
	log = (opts and opts.log) == true
	viewmodel = opts and opts.viewmodel
	local combat = opts and opts.combat

	RunService.Heartbeat:Connect(function()
		updateFades()
		updateShields()
	end)

	if combat then
		combat.Thrown:Connect(function(hand: string)
			CombatFx.playRelease(hand)
		end)
		combat.RemoteThrown:Connect(function(shooter: Model, hand: string)
			CombatFx.playRemoteRelease(shooter, hand)
		end)
		combat.Stuck:Connect(function(part, material: string, position: Vector3, normal: Vector3)
			CombatFx.playImpact(material, position, normal, part)
		end)
		-- coder-hitreg 30.11: эффект попадания — только по подтверждению сервера (Hit), не по HitPredicted
		combat.Hit:Connect(function(victim: Model, position: Vector3)
			CombatFx.playHit(victim, position)
		end)
		combat.Kill:Connect(function(killer, victim: Model?)
			if victim then
				CombatFx.playKill(killer, victim)
			end
		end)
	end
	if viewmodel and viewmodel.onAnimEvent then
		viewmodel.onAnimEvent(function(name: string, hand: string?)
			if name == "release" then
				CombatFx.playRelease(if hand == "L" then "Left" else "Right")
			end
		end)
	end

	-- персонажи и боты
	local function onPlayer(p: Player)
		if p.Character then
			watchModel(p.Character)
		end
		p.CharacterAdded:Connect(watchModel)
	end
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerAdded:Connect(onPlayer)
	local function onParticipants(f: Instance)
		for _, c in f:GetChildren() do
			if c:IsA("Model") then
				task.spawn(watchModel, c)
			end
		end
		f.ChildAdded:Connect(function(c)
			if c:IsA("Model") then
				task.spawn(watchModel, c)
			end
		end)
	end
	local cfgOk, cfg = pcall(function()
		return require(ReplicatedStorage.shared.config.CombatConfig) :: any
	end)
	local partsName = if cfgOk and cfg.ParticipantsFolder then cfg.ParticipantsFolder else "Participants"
	local knifeName = if cfgOk and cfg.ClientFxFolder then cfg.ClientFxFolder else "KnifeFX"
	for _, c in workspace:GetChildren() do
		if c.Name == partsName then
			onParticipants(c)
		elseif c.Name == knifeName then
			watchKnifeFolder(c)
		end
	end
	workspace.ChildAdded:Connect(function(c)
		if c.Name == partsName then
			onParticipants(c)
		elseif c.Name == knifeName then
			watchKnifeFolder(c)
		end
	end)

	-- прогрев: по одному держателю каждого шаблона, эмит за кадром (нет фриза при первом показе)
	local t = templates()
	if t then
		for _, c in t:GetChildren() do
			if c:IsA("BasePart") then
				local p = acquire(c.Name)
				if p then
					p.CFrame = PARK
					fire(p)
				end
			end
		end
	end
	local kt = killTemplates()
	if kt then
		for _, c in kt:GetChildren() do
			if c:IsA("BasePart") and c:GetAttribute("UseDeath") ~= true then
				local p = acquire(c.Name, "KillFx")
				if p then
					p.CFrame = PARK
					fire(p)
				end
			end
		end
	end
	dbg("started")
	local _ = player
end

return CombatFx
