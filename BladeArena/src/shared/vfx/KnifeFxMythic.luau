--!nocheck
-- KnifeFxMythic (vfx-integrate2, 25.11.2026, docs/reports/vfx_integrate_v2.md): «механические» Mythic-эффекты ножей в игре.
-- Утверждены Daniil 25.11: группа C (MythicCFx) — Sweet Teddy T1, Toxic X2, Sakura S2, Jingle Bells J2;
-- группа B (MythicBFx) — Vampire V2, Antler A2, Spider Queen S2.
-- vfx-integrate3 (26.11, docs/reports/vfx_integrate_v3.md): + Christmas Tree T2 «Зажжение ёлки» (MythicA3Fx, игровая копия только с T2).
-- В отличие от v5/зонных рецептов это скриптовые эффекты (step каждый кадр: капли, орбиты, качание бубенцов, свет).
-- KnifeFxV5.apply/run/clear отдают сюда варианты из M.VARIANTS, поэтому KnifeFxBind (рука FP, чужие lite, полёт,
-- превью Loadout/кейсов), настройка Skin effects и бейдж «+VFX» работают без отдельной привязки.
--   build(body, folder, name, lite)  — собрать (folder = Body.FxV5, туда же атрибуты телеметрии)
--   run(knife, folder) -> conn       — Heartbeat: step; пока folder.Hidden — эффект РАЗОБРАН (цвета/бубенцы возвращены,
--                                      0 частей), при показе собирается заново; folder.Full = false → lite (передний нож веера)
--   destroy(folder)                  — разобрать (KnifeFxV5.clear)
--   folder.Fire = "burst"            — бросок (KnifeFxBind.burst): у Vampire стая разлетается; после скрытия на броске
--                                      нож в руке собирает стаю из-под гарды
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MythicCFx)
local B = require(script.Parent.MythicBFx)
local A3 = require(script.Parent.MythicA3Fx)

local M = {}
M.SIZE_MUL = 1.0 -- общий множитель частиц (если в руке мелко/крупно — править здесь)
M.MAX_PARTICLES = 60 -- лимит на нож (проверка телеметрии; превышение — warn)

-- вариант → модуль, код рецепта, шаблон скина (Assets.KnifeSkins.<knife>.<skin>), особые детали
M.VARIANTS = {
	SweetTeddy_T1 = { mod = C, code = "T1", knife = "Fang", skin = "SweetTeddy", display = "Sweet Teddy · T1 «Удар сердца»" },
	Toxic_X2 = { mod = C, code = "X2", knife = "Dragon", skin = "Toxic", display = "Toxic · X2 «Кислотные капли»" },
	Sakura_S2 = { mod = C, code = "S2", knife = "Dragon", skin = "Sakura", display = "Sakura · S2 «Вихрь сакуры»" },
	-- бубенцы в модели крутит KnifeSkinAnim (Anim = Sway); на время эффекта он их не трогает (KnifeSkinAnim.Hold),
	-- J2 качает их сам от позы покоя шаблона
	JingleBells_J2 = { mod = C, code = "J2", knife = "Dragon", skin = "JingleBells", display = "Jingle Bells · J2 «Волна звона»",
		hold = { "BellUp", "BellDown", "BellUp_Outline", "BellDown_Outline" } },
	Vampire_V2 = { mod = B, code = "V2", knife = "Hunter", skin = "Vampire", display = "Vampire · V2 «Кровавый вихрь»", burst = true },
	Antler_A2 = { mod = B, code = "A2", knife = "Hunter", skin = "Antler", display = "Antler · A2 «Дух леса»" },
	-- Neon-гирлянды модели мигают через KnifeSkinAnim (Blink/Chase красят Color каждый кадр) — на время эффекта
	-- цвет ведёт T2 (holdColor: Hold без смены позы, цвет из шаблона); при снятии Hold снимается, мигание возвращается
	ChristmasTree_T2 = { mod = A3, code = "T2", knife = "Tanto", skin = "ChristmasTree", display = "Christmas Tree · T2 «Зажжение ёлки»",
		holdColor = { "GarlandA", "GarlandB", "Star_Glow", "Star_Gem", "Core_Glow", "Gem" } },
	SpiderQueen_S2 = { mod = B, code = "S2", knife = "Fang", skin = "SpiderQueen", display = "Spider Queen · S2 «Королева на нити»", burst = true },
}

local states = setmetatable({}, { __mode = "k" }) -- folder -> { st, def, body, lite, hold }
local logged = {}

local skinAnim = false
local function getSkinAnim()
	if skinAnim == false then
		skinAnim = nil
		local mod = ReplicatedStorage:FindFirstChild("shared") and ReplicatedStorage.shared:FindFirstChild("combat")
		mod = mod and mod:FindFirstChild("KnifeSkinAnim")
		if mod then
			local ok, r = pcall(require, mod)
			if ok then skinAnim = r end
		end
	end
	return skinAnim
end

function M.has(name)
	return type(name) == "string" and M.VARIANTS[name] ~= nil
end

-- детали, которые эффект двигает сам: ставим в позу покоя шаблона (масштаб по Body.Size.Z) и снимаем с KnifeSkinAnim
local COLOR_ANIM = { Blink = true, Chase = true }
local function holdParts(body, def)
	if not def.hold and not def.holdColor then return nil end
	local KS = ReplicatedStorage:FindFirstChild("Assets") and ReplicatedStorage.Assets:FindFirstChild("KnifeSkins")
	local tpl = KS and KS:FindFirstChild(def.knife) and KS[def.knife]:FindFirstChild(def.skin)
	local tb = tpl and tpl:FindFirstChild("Body")
	local anim = getSkinAnim()
	local held = {}
	-- holdColor: только детали, которым KnifeSkinAnim меняет цвет (Blink/Chase, ChaseGroup без движения); цвет — исходный из шаблона
	for _, n in def.holdColor or {} do
		local p = body:FindFirstChild(n)
		local a = p and p:IsA("BasePart") and p:GetAttribute("Anim")
		if p and p:IsA("BasePart") and (COLOR_ANIM[a] or (a == nil and p:GetAttribute("ChaseGroup") ~= nil)) then
			if anim and anim.Hold then anim.Hold[p] = true end
			local tp = tb and tb:FindFirstChild(n)
			if tp and tp:IsA("BasePart") then p.Color = tp.Color end
			table.insert(held, p)
		end
	end
	for _, n in def.hold or {} do
		local p = body:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			if anim and anim.Hold then anim.Hold[p] = true end
			local tp = tb and tb:FindFirstChild(n)
			if tp and tb.Size.Z > 0 then
				local rel = tb.CFrame:ToObjectSpace(tp.CFrame)
				local k = body.Size.Z / tb.Size.Z
				p.CFrame = body.CFrame * (CFrame.new(rel.Position * k) * rel.Rotation)
			end
			table.insert(held, p)
		end
	end
	return held
end

local function release(held)
	if not held then return end
	local anim = getSkinAnim()
	for _, p in held do
		if anim and anim.Hold then anim.Hold[p] = nil end
	end
end

-- телеметрия нагрузки на нож: части, эмиттеры, лучи, следы, спрайты, свет, частицы (Σ rate × жизнь)
local function telemetry(folder, s, name)
	local n = { Parts = 0, Emitters = 0, Beams = 0, Trails = 0, Sprites = 0, Lights = 0 }
	for _, d in s.st.f:GetDescendants() do
		if d:IsA("BasePart") then n.Parts += 1
		elseif d:IsA("ParticleEmitter") then n.Emitters += 1
		elseif d:IsA("Beam") then n.Beams += 1
		elseif d:IsA("Trail") then n.Trails += 1
		elseif d:IsA("BillboardGui") then n.Sprites += 1
		elseif d:IsA("PointLight") then n.Lights += 1 end
	end
	local ok, budget = pcall(s.def.mod.budget, s.st)
	n.Particles = ok and math.floor(budget * 10 + 0.5) / 10 or -1
	for k, v in n do folder:SetAttribute("Fx" .. k, v) end
	local key = name .. (s.lite and "/lite" or "/full")
	if not logged[key] then
		logged[key] = true
		print(string.format("[KnifeFx] Mythic %s: parts %d, emitters %d, beams %d, trails %d, sprites %d, lights %d, particles ~%.1f",
			key, n.Parts, n.Emitters, n.Beams, n.Trails, n.Sprites, n.Lights, n.Particles))
		if n.Particles > M.MAX_PARTICLES then warn("[KnifeFx] Mythic " .. key .. ": частиц больше лимита " .. M.MAX_PARTICLES) end
	end
end

local function buildState(s, name, lite)
	s.hold = holdParts(s.body, s.def)
	s.lite = lite
	s.st = s.def.mod.build(s.body, s.def.code, { lite = lite, sizeMul = M.SIZE_MUL })
	telemetry(s.folder, s, name)
end

local function destroyState(s)
	if s.st then
		pcall(s.def.mod.destroy, s.st) -- возвращает цвета Neon-деталей и позы бубенцов
		s.st = nil
	end
	release(s.hold)
	s.hold = nil
end

function M.build(body, folder, name, lite)
	local def = M.VARIANTS[name]
	assert(def, "KnifeFxMythic: no variant " .. tostring(name))
	folder:SetAttribute("Mythic", true)
	local s = { def = def, body = body, folder = folder, name = name, t = Random.new():NextNumber(0, 10) }
	states[folder] = s
	buildState(s, name, lite == true)
	return s
end

function M.destroy(folder)
	local s = folder and states[folder]
	if not s then return end
	destroyState(s)
	states[folder] = nil
end

function M.run(knife, folder)
	local s = states[folder]
	if not s then return nil end
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not folder.Parent or states[folder] ~= s then
			destroyState(s)
			if conn then conn:Disconnect() end
			return
		end
		dt = math.min(dt, 0.1)
		s.t += dt
		if folder:GetAttribute("Hidden") then
			if s.st then destroyState(s); s.wasHidden = true end
			folder:SetAttribute("Fire", nil)
			return
		end
		local lite = folder:GetAttribute("Lite") == true or folder:GetAttribute("Full") == false
		if not s.st or s.lite ~= lite then
			destroyState(s)
			buildState(s, s.name, lite)
			if s.wasHidden and s.def.burst then s.st.burstT = s.t - 1.6 end -- нож вернулся в руку после броска: стая собирается
			s.wasHidden = false
		end
		if folder:GetAttribute("Fire") == "burst" then
			folder:SetAttribute("Fire", nil)
			if s.def.burst then s.st.burstT = s.t end -- бросок: разлёт
		end
		s.def.mod.step(s.st, s.t, dt)
	end)
	return conn
end

return M
