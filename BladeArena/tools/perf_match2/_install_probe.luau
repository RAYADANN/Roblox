local m = Instance.new("ModuleScript")
m.Name = "BA_Probe2"
m.Source = [==[-- perf-match2: Studio-профайлер (v2: + события mydeath/myspawn/botspawn/kill, кадр события = макс. из 3 кадров)
-- perf-match: Studio-профайлер кадра в матче (command bar, Client). DUR секунд записи.
-- Результат: LocalPlayer атрибут BA_PerfMatch (JSON). Стадии кадра — разрывы между метками
-- PreRender → PreAnimation → PreSimulation → PostSimulation → Heartbeat (включают чужие скрипты этих событий).
return function(DUR)
local RS = game:GetService("RunService")
local S = game:GetService("Stats")
local HS = game:GetService("HttpService")
local p = game.Players.LocalPlayer
local frames = {}
local cur = { tags = {} }
local t = {}
local conns = {}
local function tag(k) cur.tags[k] = (cur.tags[k] or 0) + 1 end
local function on(sig, f) table.insert(conns, sig:Connect(f)) end
local lastHB, lastPR
local renders = 0
on(RS.PreRender, function()
	local c = os.clock()
	renders += 1
	if lastPR then cur.rdt = (c - lastPR) * 1000 end
	lastPR = c
	t.pr = c
end)
on(RS.PreAnimation, function() t.pa = os.clock() end)
on(RS.PreSimulation, function() t.ps = os.clock() end)
on(RS.PostSimulation, function() t.po = os.clock() end)
local watchWs = {
	ParticleEmitter = "pe", Highlight = "hl", Sound = "snd", Trail = "trail", Beam = "beam",
	BillboardGui = "bb", PointLight = "light", SpotLight = "light", Attachment = "att", Model = "model",
	Explosion = "expl", BallSocketConstraint = "ragdoll",
}
on(workspace.DescendantAdded, function(d)
	local k = watchWs[d.ClassName]
	if d:IsA("Model") or d:IsA("Highlight") then tag("M:" .. d.Name .. "<" .. (d.Parent and d.Parent.Name or "?")) end
	if k then tag("+" .. k) elseif d:IsA("BasePart") then tag("+part") end
	tag("+ws")
end)
on(workspace.DescendantRemoving, function(d) tag("-ws") end)
on(p.PlayerGui.DescendantAdded, function(d) tag("+gui") local sg = d:FindFirstAncestorWhichIsA("LayerCollector") tag("G:" .. (sg and sg.Name or d.Name)) end)
on(p.PlayerGui.DescendantRemoving, function(d) tag("-gui") end)
local camera = workspace.CurrentCamera
on(camera.DescendantAdded, function(d) tag("+cam") end)
-- убийства/смерти: Humanoid.Died у участников
local parts = workspace:FindFirstChild("Participants")
local function hookChar(m)
	local h = m:FindFirstChildOfClass("Humanoid") or m:WaitForChild("Humanoid", 2)
	if h then table.insert(conns, h.Died:Connect(function() tag("death") end)) end
end
local function hookMe(ch)
	tag("myspawn")
	local h = ch:WaitForChild("Humanoid", 5)
	if h then table.insert(conns, h.Died:Connect(function() tag("mydeath") end)) end
end
on(p.CharacterAdded, function(ch) task.spawn(hookMe, ch) end)
if p.Character then task.defer(function() local h = p.Character:FindFirstChildOfClass("Humanoid") if h then table.insert(conns, h.Died:Connect(function() tag("mydeath") end)) end end) end
if parts then
	for _, m in parts:GetChildren() do task.spawn(hookChar, m) end
	on(parts.ChildAdded, function(m) tag("spawn") if m:GetAttribute("IsBot") then tag("botspawn") end task.spawn(hookChar, m) end)
end
on(RS.Heartbeat, function()
	local c = os.clock()
	if lastHB then
		cur.dt = (c - lastHB) * 1000
		if t.pr and t.pa and t.ps and t.po then
			cur.render = (t.pa - t.pr) * 1000 -- PreRender..PreAnimation (скрипты PreRender + рендер)
			cur.anim = (t.ps - t.pa) * 1000
			cur.phys = (t.po - t.ps) * 1000
			cur.post = (c - t.po) * 1000
		end
		cur.hbms = S.HeartbeatTimeMs
		cur.cpu = S.RenderCPUFrameTime * 1000
		cur.gpu = S.RenderGPUFrameTime * 1000
		table.insert(frames, cur)
	end
	cur = { tags = {} }
	t = {}
	lastHB = c
end)
local t0 = os.clock()
local drawMax, triMax, shMax, instMin, instMax = 0, 0, 0, math.huge, 0
while os.clock() - t0 < DUR do
	task.wait(0.25)
	drawMax = math.max(drawMax, S.SceneDrawcallCount)
	triMax = math.max(triMax, S.SceneTriangleCount)
	shMax = math.max(shMax, S.ShadowsDrawcallCount)
	instMin = math.min(instMin, S.InstanceCount)
	instMax = math.max(instMax, S.InstanceCount)
end
for _, c in conns do c:Disconnect() end
-- сводка
local dts = {}
local sum = 0
for _, f in frames do table.insert(dts, f.dt) sum += f.dt end
table.sort(dts)
local n = #dts
local function pct(q) return dts[math.clamp(math.ceil(n * q), 1, n)] end
-- 1%-low: среднее худшего 1 % кадров → FPS
local worst = 0
local k = math.max(1, math.floor(n * 0.01))
for i = n - k + 1, n do worst += dts[i] end
worst /= k
local avgSt = { render = 0, anim = 0, phys = 0, post = 0, hbms = 0, cpu = 0, gpu = 0 }
for _, f in frames do for key in avgSt do avgSt[key] += (f[key] or 0) end end
for key in avgSt do avgSt[key] = math.floor(avgSt[key] / n * 100) / 100 end
-- кадр события: макс. dt из кадра с тегом и двух следующих (работа может уйти в следующий кадр)
local ev = {}
local EVK = { kill = "M:KillFxBody", mydeath = "mydeath", myspawn = "myspawn", botspawn = "botspawn" }
for i, f in frames do
	for name, tg in EVK do
		local hit = false
		if name == "kill" then
			for kk in f.tags do if string.find(kk, "KillFx", 1, true) then hit = true break end end
		else
			hit = f.tags[tg] ~= nil
		end
		if hit then
			local m = 0
			for j = i, math.min(#frames, i + 2) do m = math.max(m, frames[j].dt or 0) end
			ev[name] = ev[name] or {}
			table.insert(ev[name], math.floor(m * 10) / 10)
		end
	end
end
local evSum = {}
for name, list in ev do
	local sm, mx = 0, 0
	for _, v in list do sm += v mx = math.max(mx, v) end
	evSum[name] = { n = #list, avg = math.floor(sm / #list * 10) / 10, max = mx }
end
-- топ-12 кадров с тегами
table.sort(frames, function(a, b) return a.dt > b.dt end)
local top = {}
for i = 1, math.min(12, #frames) do
	local f = frames[i]
	local tg = {}
	for kk, v in f.tags do table.insert(tg, kk .. "=" .. v) end
	table.sort(tg)
	table.insert(top, string.format("%.1f [r%.1f a%.1f p%.1f h%.1f hb%.1f] %s", f.dt, f.render or -1, f.anim or -1, f.phys or -1, f.post or -1, f.hbms or -1, table.concat(tg, " ")))
end
-- кадры > 22 мс: какие теги чаще
local over, tagOver = 0, {}
for _, f in frames do
	if f.dt > 22 then
		over += 1
		for kk in f.tags do tagOver[kk] = (tagOver[kk] or 0) + 1 end
	end
end
local res = {
	map = workspace:FindFirstChild("Map") and workspace.Map:GetAttribute("MapId"),
	frames = n, avgMs = math.floor(sum / n * 100) / 100, fps = math.floor(1000 / (sum / n) * 10) / 10,
	p99 = pct(0.99), max = dts[n], low1Fps = math.floor(1000 / worst * 10) / 10,
	over22 = over, tagOver = tagOver, renders = renders, stages = avgSt,
	draw = drawMax, tris = triMax, shadowDraw = shMax, inst = { instMin, instMax }, events = evSum, top = top,
}
local json = HS:JSONEncode(res)
p:SetAttribute("BA_PerfMatch", json)
return json
end
]==]
m.Parent = game.Players.LocalPlayer
return "installed"