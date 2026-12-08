--!nocheck
-- BA VFX Preview — ядро плагина (ModuleScript «Core» внутри Script плагина).
-- Проигрывает витрины Workspace.VFX_Showcase прямо в Edit, без Play. Отчёт: docs/reports/vfx_preview_plugin.md
-- Код эффектов берётся ИЗ ИГРЫ: свежие клоны модулей CombatFx, KnifeFx.Runtime, Vfx.SkinReveal (правки видны со следующего включения).
-- Ничего не сохраняет: перед стартом снимок свойств витрины, при выключении — возврат; всё созданное помечено Archivable=false и удаляется.
local RunService = game:GetService("RunService")
local Selection = game:GetService("Selection")
local RS = game:GetService("ReplicatedStorage")

local Core = {}
local ROOT = "VFX_Showcase"
local PERIOD = 3 -- цикл слотов, с (как в игре)
local STAGGER = 0.25 -- сдвиг между слотами одной витрины
local SKIN_PERIOD = 6 -- смена скина в SkinReveal
local MANUAL_IDLE = 6 -- «Повторить выбранный» без цикла: авто-выкл через N с
local DROP = Vector3.new(0, -2000, 0) -- куда временно убирается статичный EditPreview

local S = nil -- активная сессия
local stateCb = nil
local lastStop = 0
local applySrc = nil

local function say(...) print("[BA VFX Preview]", ...) end
local function notify() if stateCb then pcall(stateCb, S ~= nil, S ~= nil and S.loop) end end
function Core.onState(cb) stateCb = cb end
function Core.isActive() return S ~= nil end
function Core.isLooping() return S ~= nil and S.loop end
function Core.session() return S end

-- свежий require: клон модуля (не кэш прошлого включения)
local function fresh(m)
	if not (m and m:IsA("ModuleScript")) then return nil end
	local ok, res = pcall(require, m:Clone())
	if ok then return res end
	warn("[BA VFX Preview] require " .. m:GetFullName() .. ": " .. tostring(res))
	return nil
end
local function findCombatFx()
	local sp = game:GetService("StarterPlayer")
	local m = sp:FindFirstChild("StarterPlayerScripts")
	m = m and m:FindFirstChild("client"); m = m and m:FindFirstChild("vfx"); m = m and m:FindFirstChild("CombatFx")
	if m then return m end
	for _, d in sp:GetDescendants() do if d.Name == "CombatFx" and d:IsA("ModuleScript") then return d end end
	return nil
end
local function asset(...)
	local a = RS:FindFirstChild("Assets")
	for _, n in { ... } do a = a and a:FindFirstChild(n) end
	return a
end

---------------------------------------------------------------- снимок / возврат
local PROPS = {
	{ "BasePart", { "CFrame", "Color", "Transparency" } },
	{ "Attachment", { "CFrame" } },
	{ "Beam", { "Enabled", "Transparency", "Width0", "Width1", "CurveSize0", "CurveSize1", "Color" } },
	{ "Trail", { "Enabled" } },
	{ "ParticleEmitter", { "Enabled", "Color" } },
	{ "Light", { "Enabled", "Brightness" } },
	{ "Highlight", { "Enabled", "FillTransparency", "OutlineTransparency" } },
}
local function snapOne(snap, d)
	for _, e in PROPS do
		if d:IsA(e[1]) then
			local t = {}
			for _, p in e[2] do t[p] = d[p] end
			snap[d] = t
			return
		end
	end
end
local function resetLTM(root)
	for _, d in root:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.LocalTransparencyModifier ~= 0 then d.LocalTransparencyModifier = 0 end
	end
end
local function restore(s)
	for d, t in s.snap do
		if d.Parent then
			for p, v in t do
				if d[p] ~= v then pcall(function() d[p] = v end) end
			end
		end
	end
	if s.root.Parent then
		resetLTM(s.root)
		for _, d in s.root:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("Trail") then d:Clear() end
		end
	end
end
local function markCreated(s, inst)
	s.created[inst] = true
	pcall(function() inst.Archivable = false end) -- не попадёт в place, даже если сохранить во время превью
end

---------------------------------------------------------------- общий проигрыватель (новые витрины без своего кода)
local function emitGeneric(s, inst)
	local list = inst:GetDescendants()
	table.insert(list, inst)
	for _, d in list do
		if d:IsA("ParticleEmitter") then
			local n = d:GetAttribute("EmitCount")
			if typeof(n) ~= "number" then n = if (not d.Enabled or d.Rate == 0) then 12 else 0 end
			if n > 0 then
				local dl = d:GetAttribute("EmitDelay")
				if typeof(dl) == "number" and dl > 0 then task.delay(dl, function() if s.alive then d:Emit(n) end end) else d:Emit(n) end
			end
		elseif d:IsA("Beam") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("Trail") then
			local life = d:GetAttribute("Life")
			if typeof(life) == "number" then
				if not s.snap[d] then snapOne(s.snap, d) end
				local dl = d:GetAttribute("EmitDelay")
				task.delay(if typeof(dl) == "number" then dl else 0, function()
					if not s.alive then return end
					d.Enabled = true
					task.delay(life, function() if s.alive then d.Enabled = false end end)
				end)
			end
		end
	end
end
local function hasTimed(inst)
	for _, d in inst:GetDescendants() do
		if d:GetAttribute("EmitCount") ~= nil or d:GetAttribute("Life") ~= nil then return true end
	end
	return false
end
local function slotsBy(show, attr)
	local t = {}
	for _, c in show:GetChildren() do if c:GetAttribute(attr) ~= nil then table.insert(t, c) end end
	table.sort(t, function(a, b) return a.Name < b.Name end)
	return t
end
local function waitAlive(s, sec)
	local t0 = os.clock()
	while s.alive and os.clock() - t0 < sec do task.wait(0.05) end
	return s.alive
end

---------------------------------------------------------------- драйверы витрин
local Drivers = {}

-- Combat: слоты с атрибутом Effect. Логика 1:1 со скриптом витрины ShowcasePlayer (тот же CombatFx).
Drivers.combat = {
	match = function(show) return #slotsBy(show, "Effect") > 0 end,
	slots = function(show) return slotsBy(show, "Effect") end,
	play = function(s, st, slot)
		local fx = s.fx
		local kind = slot:GetAttribute("Effect")
		local at = slot:FindFirstChild("At")
		if not (fx and kind and at) then return emitGeneric(s, slot) end
		local cf = at.CFrame
		if kind == "Release" then
			fx.play("ThrowRelease", cf)
		elseif kind == "Trail" then
			local knife = slot:FindFirstChild("FlyKnife")
			local a, b = slot:FindFirstChild("From"), slot:FindFirstChild("To")
			if knife and a and b then
				local trails = {}
				for _, d in knife:GetDescendants() do if d:IsA("Trail") then d.Enabled = true; table.insert(trails, d) end end
				for i = 0, 20 do
					if not s.alive then return end
					local p = a.Position:Lerp(b.Position, i / 20)
					knife:PivotTo(CFrame.lookAt(p, b.Position) * CFrame.Angles(0, 0, i * 0.9))
					task.wait(1 / 60)
				end
				for _, t in trails do t.Enabled = false end
				fx.playImpact("Concrete", b.Position, (a.Position - b.Position).Unit)
				if not waitAlive(s, 0.6) then return end
				for _, t in trails do t:Clear() end
				knife:PivotTo(CFrame.lookAt(a.Position, b.Position))
			end
		elseif kind == "Hit" then
			fx.play("Hit_Player", cf)
		elseif kind == "Death" then
			fx.play("Death", cf)
			task.delay(0.45, function() if s.alive then fx.play("DeathDissolve", cf) end end)
		elseif kind == "Spawn" then
			fx.play("Spawn", cf)
		else
			fx.playImpact(kind, cf.Position, cf.UpVector)
		end
	end,
}

-- KillFx: слоты с атрибутом KillFx и манекеном Dummy (CombatFx.playKillFx, как в игре).
Drivers.killfx = {
	match = function(show) return #slotsBy(show, "KillFx") > 0 end,
	slots = function(show) return slotsBy(show, "KillFx") end,
	play = function(s, st, slot)
		local fx = s.fx
		local dummy = slot:FindFirstChild("Dummy")
		local name = slot:GetAttribute("KillFx")
		if not (fx and dummy and name) then return emitGeneric(s, slot) end
		st.busy = st.busy or {}
		if st.busy[slot] then return end
		st.busy[slot] = true
		fx.restoreBody(dummy)
		fx.playKillFx(name, dummy)
		waitAlive(s, 2.2)
		fx.restoreBody(dummy)
		st.busy[slot] = nil
	end,
}

-- SkinReveal: сцена показа скина (модуль Assets.Vfx.SkinReveal), смена скина каждые 6 с, атрибут Lock — один скин.
local function skinList()
	local t = {}
	local kf = asset("KnifeFx")
	if kf then for _, c in kf:GetChildren() do if c:IsA("Folder") and c.Name:sub(1, 1) ~= "_" then table.insert(t, c.Name) end end end
	return t
end
Drivers.skinreveal = {
	match = function(show) return show.Name == "SkinReveal" or show:GetAttribute("Preview") == "SkinReveal" end,
	start = function(s, st)
		local SR = fresh(asset("Vfx", "SkinReveal"))
		if not SR then return end
		local show = st.show
		local ep = show:FindFirstChild("EditPreview")
		local pos = if ep then ep:GetPivot().Position else Vector3.new(0, 330, 0)
		if ep then ep:PivotTo(ep:GetPivot() + DROP) end -- статичную копию убираем вниз (CFrame вернётся из снимка)
		st.list = skinList()
		st.i = 1
		local ok, h = pcall(SR.show, { skin = st.list[1] or "QuartzWhite", cframe = CFrame.new(pos), parent = show })
		if not ok then warn("[BA VFX Preview] SkinReveal.show: " .. tostring(h)); return end
		st.h = h
		markCreated(s, h.scene)
		table.insert(s.handles, h)
	end,
	next = function(s, st, name)
		if not st.h then return end
		if not name then
			local lock = st.show:GetAttribute("Lock")
			if typeof(lock) == "string" and lock ~= "" then name = lock
			else st.i = st.i % math.max(#st.list, 1) + 1; name = st.list[st.i] end
		end
		if name then pcall(st.h.SetSkin, st.h, name) end
	end,
	loop = function(s, st)
		while waitAlive(s, SKIN_PERIOD) do
			if s.loop and st.show:GetAttribute("Loop") ~= false then Drivers.skinreveal.next(s, st) end
		end
	end,
	play = function(s, st, slot) Drivers.skinreveal.next(s, st) end,
}

-- Своя витрина со своим кодом: ModuleScript «PreviewDriver» в модели витрины
-- (необязательные функции slots(show), start(show, api), play(slot, api), stop(api)).
Drivers.custom = {
	match = function(show) local m = show:FindFirstChild("PreviewDriver"); return m ~= nil and m:IsA("ModuleScript") end,
	start = function(s, st)
		st.mod = fresh(st.show:FindFirstChild("PreviewDriver"))
		st.api = { CombatFx = s.fx, Runtime = s.rt, alive = function() return s.alive end, emit = function(i) emitGeneric(s, i) end }
		if st.mod and st.mod.start then pcall(st.mod.start, st.show, st.api) end
	end,
	slots = function(show) return {} end,
	play = function(s, st, slot) if st.mod and st.mod.play then st.mod.play(slot, st.api) else emitGeneric(s, slot) end end,
	stop = function(s, st) if st.mod and st.mod.stop then pcall(st.mod.stop, st.api) end end,
}

-- Любая новая витрина: слоты = дети, где есть эмиттеры с EmitCount или Beam/Light/Highlight с Life.
Drivers.generic = {
	match = function(show) return hasTimed(show) end,
	slots = function(show)
		local t = {}
		for _, c in show:GetChildren() do if hasTimed(c) then table.insert(t, c) end end
		table.sort(t, function(a, b) return a.Name < b.Name end)
		return t
	end,
	play = function(s, st, slot) emitGeneric(s, slot) end,
}
local ORDER = { "custom", "skinreveal", "combat", "killfx", "generic" }

---------------------------------------------------------------- анимация скинов (FX_Anim → KnifeFx.Runtime)
local function underEditPreview(inst)
	local a = inst.Parent
	while a do if a.Name == "EditPreview" then return true end; a = a.Parent end
	return false
end
local function runKnife(s, sc)
	if not s.rt or s.rtDone[sc] or not sc:IsA("Script") or underEditPreview(sc) then return end
	local body = sc.Parent
	if not (body and body:IsA("BasePart")) then return end
	local name = sc:GetAttribute("KnifeFx") or body:GetAttribute("KnifeFxName")
	if not name then return end
	s.rtDone[sc] = true
	local ok, conn = pcall(s.rt.run, body, name)
	if ok and conn then table.insert(s.conns, conn) end
end

---------------------------------------------------------------- проигрывание слота
local function safePlay(s, st, slot)
	local ok, err = pcall(st.driver.play, s, st, slot)
	if not ok then warn("[BA VFX Preview] " .. slot:GetFullName() .. ": " .. tostring(err)) end
end
local function showLoop(s, st)
	task.wait(0.2)
	while s.alive do
		if s.loop and st.show.Parent and st.show:GetAttribute("Loop") ~= false then
			for _, slot in st.slots do
				if not s.alive then return end
				task.spawn(safePlay, s, st, slot)
				task.wait(STAGGER)
			end
		end
		if not waitAlive(s, PERIOD) then return end
	end
end
local function startLoops(s)
	if s.loopsStarted then return end
	s.loopsStarted = true
	for _, st in s.shows do
		if st.driver.loop then task.spawn(st.driver.loop, s, st)
		elseif st.driver.play and #st.slots > 0 then task.spawn(showLoop, s, st) end
	end
end

---------------------------------------------------------------- старт / стоп
function Core.start(loop)
	if S then
		if loop and not S.loop then S.loop = true; startLoops(S) end
		notify()
		return S
	end
	local root = workspace:FindFirstChild(ROOT)
	if not root then warn("[BA VFX Preview] нет Workspace." .. ROOT); return nil end
	if os.clock() - lastStop < 2.7 then task.wait(2.7 - (os.clock() - lastStop)) end -- дать доиграть хвостам прошлого запуска
	if S then return S end
	local s = { root = root, alive = true, loop = loop == true, snap = {}, created = {}, conns = {}, handles = {},
		shows = {}, byShow = {}, rtDone = {}, lastReplay = os.clock() }
	S = s
	resetLTM(root)
	for _, d in root:GetDescendants() do snapOne(s.snap, d) end
	-- что создают эффекты — пометить и потом удалить
	local cfx = workspace:FindFirstChild("CombatFX")
	if cfx then table.insert(s.conns, cfx.ChildAdded:Connect(function(c) markCreated(s, c) end)) end
	table.insert(s.conns, workspace.ChildAdded:Connect(function(c)
		if c.Name == "CombatFX" then markCreated(s, c) end
	end))
	table.insert(s.conns, root.DescendantAdded:Connect(function(d)
		if d:IsA("Highlight") or ((d:IsA("ParticleEmitter") or d:IsA("Beam")) and not s.snap[d]) then markCreated(s, d) end
		if d.Name == "FX_Anim" then task.defer(runKnife, s, d) end
	end))
	-- код игры
	s.fx = fresh(findCombatFx())
	if s.fx and s.fx.start then
		local ok, err = pcall(s.fx.start, {})
		if not ok then warn("[BA VFX Preview] CombatFx.start: " .. tostring(err)) end
	end
	s.rt = fresh(asset("KnifeFx", "Runtime"))
	-- Apply SkinReveal берёт обычным require (кэш плагина): если его правили — нужен перезапуск плагина
	local ap = asset("KnifeFx", "Apply")
	if ap then
		if applySrc and applySrc ~= ap.Source then warn("[BA VFX Preview] KnifeFx.Apply изменён: для сцены SkinReveal перезапусти Studio или плагин") end
		applySrc = applySrc or ap.Source
	end
	-- витрины
	for _, show in root:GetChildren() do
		for _, key in ORDER do
			local dr = Drivers[key]
			if dr.match(show) then
				local st = { show = show, driver = dr, kind = key }
				st.slots = if dr.slots then dr.slots(show) else {}
				if dr.start then local ok, err = pcall(dr.start, s, st); if not ok then warn("[BA VFX Preview] " .. show.Name .. ": " .. tostring(err)) end end
				table.insert(s.shows, st)
				s.byShow[show] = st
				break
			end
		end
	end
	for _, d in root:GetDescendants() do if d.Name == "FX_Anim" then runKnife(s, d) end end
	if s.loop then startLoops(s) end
	-- режим «только повтор»: сам выключается
	task.spawn(function()
		while S == s do
			task.wait(0.5)
			if S == s and not s.loop and os.clock() - s.lastReplay > MANUAL_IDLE then Core.stop() end
		end
	end)
	local names = {}
	for _, st in s.shows do table.insert(names, st.show.Name .. "(" .. st.kind .. ", " .. #st.slots .. ")") end
	say((if s.loop then "вкл: " else "повтор: ") .. table.concat(names, ", "))
	notify()
	return s
end

function Core.stop()
	local s = S
	if not s then return end
	S = nil
	s.alive = false
	lastStop = os.clock()
	for _, c in s.conns do c:Disconnect() end
	for _, st in s.shows do if st.driver.stop then pcall(st.driver.stop, s, st) end end
	for _, h in s.handles do pcall(h.Destroy, h) end
	restore(s)
	for inst in s.created do if inst.Parent then pcall(inst.Destroy, inst) end end
	-- хвосты (растворение тела, поздние Emit) — второй проход
	task.delay(2.6, function()
		if S == nil then
			restore(s)
			for inst in s.created do if inst.Parent then pcall(inst.Destroy, inst) end end
		end
	end)
	say("выкл, витрины возвращены как были")
	notify()
end

function Core.toggle()
	if S and S.loop then Core.stop() else Core.start(true) end
end

---------------------------------------------------------------- «Повторить выбранный»
local function locate(root, inst)
	local a = inst
	while a and a ~= root and a ~= game do
		local p = a.Parent
		if p == root then return a, nil end
		if p and p.Parent == root then return p, a end
		a = p
	end
	return nil, nil
end
local function playShow(s, st, slot)
	if slot and table.find(st.slots, slot) then return task.spawn(safePlay, s, st, slot) end
	if st.driver.play and (st.kind == "skinreveal" or st.kind == "custom") then return task.spawn(safePlay, s, st, slot or st.show) end
	if slot and hasTimed(slot) then return emitGeneric(s, slot) end
	for i, sl in st.slots do task.delay((i - 1) * STAGGER, safePlay, s, st, sl) end
end

function Core.replay(inst)
	if not inst then warn("[BA VFX Preview] выдели в Explorer слот витрины или шаблон эффекта"); return false end
	local s = S or Core.start(false)
	if not s then return false end
	s.lastReplay = os.clock()
	-- 1) объект витрины
	local show, slot = locate(s.root, inst)
	if show then
		local st = s.byShow[show]
		if st then playShow(s, st, slot) else emitGeneric(s, inst) end
		return true
	end
	-- 2) скин ножа: Assets.KnifeFx.<скин> → сцена SkinReveal
	local kf = asset("KnifeFx")
	if kf and inst.Parent == kf and inst:IsA("Folder") then
		for _, st in s.shows do if st.kind == "skinreveal" then Drivers.skinreveal.next(s, st, inst.Name); return true end end
	end
	-- 3) шаблон Kill FX → слот витрины с этим KillFx
	local kt = asset("Vfx", "KillFx")
	if kt and inst.Parent == kt then
		for _, st in s.shows do
			if st.kind == "killfx" then
				for _, sl in st.slots do if sl:GetAttribute("KillFx") == inst.Name then playShow(s, st, sl); return true end end
			end
		end
	end
	-- 4) шаблон Combat → перед камерой
	local ct = asset("Vfx", "Combat")
	if ct and s.fx and inst.Parent == ct and inst:IsA("BasePart") then
		local cam = workspace.CurrentCamera
		local p = cam.CFrame.Position + cam.CFrame.LookVector * 14
		s.fx.play(inst.Name, CFrame.new(p))
		return true
	end
	-- 5) что угодно с эмиттерами
	emitGeneric(s, inst)
	return true
end
function Core.replaySelected()
	return Core.replay(Selection:Get()[1])
end

return Core
