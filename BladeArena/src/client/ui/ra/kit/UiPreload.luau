--!strict
-- perf_case 30.11: фоновая предзагрузка после входа в игру — чтобы окно кейсов и открытие кейса были готовы сразу.
-- 1) картинки UI: все rbxassetid из таблиц Tokens / EcoData / LoadoutTokens / PassData (иконки, рамки, фоны,
--    текстуры и меши кейсов, превью Kill FX) — ContentProvider:PreloadAsync порциями по IMG_CHUNK;
-- 2) меши/текстуры ножей: LOD-модели (сетки, лента рулетки) — везде, полные (reveal, превью) — только на ПК
--    (на телефоне полная модель грузится по требованию: выигрыш известен за ~6 с до reveal);
-- 3) эталоны моделей ножей из пулов кейсов (KnifeViewport prewarm, LOD) — клон + ракурс заранее, ≤ 2 мс на кадр.
-- Между порциями — кадр (task.wait), чтобы не просаживать FPS. Studio A/B: workspace.BA_PerfLegacy = "case" — выкл.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Probe = require(script.Parent.PerfProbe)
local ViewportHold = require(script.Parent.ViewportHold)

local IMG_CHUNK = 12
local MESH_CHUNK = 20
local START_DELAY = 2 -- с после первого кадра лобби: даём войти без конкуренции за сеть

local UiPreload = {}
local started = false
UiPreload.failed = {} :: { string } -- id, которые не загрузились (для отчёта / Studio-проверки)
UiPreload.done = false

local function legacy(): boolean
	if not RunService:IsStudio() then
		return false
	end
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return v == true or v == "v2" or v == "case"
end

local function isPhone(): boolean
	local lp = Players.LocalPlayer
	if lp and lp:GetAttribute("BA_ForceTouch") == true then
		return true
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- все строки rbxassetid://… из таблицы (рекурсивно, без повторов)
local function collect(t: any, out: { string }, seen: { [any]: boolean }, depth: number)
	if depth > 6 or seen[t] then
		return
	end
	seen[t] = true
	for _, v in t do
		if type(v) == "string" then
			if string.find(v, "^rbxassetid://%d+$") and not seen[v] then
				seen[v] = true
				table.insert(out, v)
			end
		elseif type(v) == "table" then
			collect(v, out, seen, depth + 1)
		end
	end
end

local function tryRequire(inst: Instance?): any
	if not inst or not inst:IsA("ModuleScript") then
		return nil
	end
	local ok, m = pcall(require, inst)
	return if ok then m else nil
end

local function preload(list: { any }, chunk: number)
	for i = 1, #list, chunk do
		local part = table.move(list, i, math.min(i + chunk - 1, #list), 1, {})
		local t0 = os.clock()
		pcall(function()
			ContentProvider:PreloadAsync(part, function(id: string, status: Enum.AssetFetchStatus)
				if status == Enum.AssetFetchStatus.Failure then
					table.insert(UiPreload.failed, id)
				end
			end)
		end)
		Probe.add("preload.chunk", os.clock() - t0)
		task.wait()
	end
end

local function meshParts(folder: Instance?, out: { Instance })
	if not folder then
		return
	end
	for _, d in folder:GetDescendants() do
		if d:IsA("MeshPart") or d:IsA("SpecialMesh") or d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
			table.insert(out, d)
		end
	end
end

-- ключи KnifeModel всех ножей/скинов из пулов кейсов
local function caseKnifeKeys(EcoData: any): { string }
	local keys, seen = {}, {}
	for _, list in EcoData.pools do
		for _, en in list do
			if en.kind == "Skin" or en.kind == "Knife" then
				local k = EcoData.item(en.kind, en.id).knife
				if k and not seen[k] then
					seen[k] = true
					table.insert(keys, k)
				end
			end
		end
	end
	return keys
end

function UiPreload.start()
	if started or legacy() then
		return
	end
	started = true
	task.delay(START_DELAY, function()
		local ui = script.Parent.Parent -- ra
		local t0 = os.clock()
		-- 1) картинки UI
		local imgs, seen = {}, {}
		for _, m in {
			tryRequire(script.Parent:FindFirstChild("Tokens")),
			tryRequire(ui.eco:FindFirstChild("EcoData")),
			tryRequire(ui.Parent.loadout:FindFirstChild("LoadoutTokens")),
			tryRequire(ui.pass:FindFirstChild("PassData")),
		} do
			if type(m) == "table" then
				collect(m, imgs, seen, 0)
			end
		end
		-- PreloadAsync со строкой id не знает тип ассета (картинки отдавали Failure, меши — «type does not match»):
		-- грузим через экземпляры — ImageLabel для картинок, SpecialMesh для мешей кейсов (EcoData.Shapes)
		local meshIds: { [string]: boolean } = {}
		local EcoShapes = tryRequire(ui.eco:FindFirstChild("EcoData"))
		if EcoShapes and EcoShapes.Shapes then
			for _, sh in EcoShapes.Shapes do
				for _, def in sh.parts do
					meshIds[def.mesh] = true
				end
			end
		end
		local objs: { Instance } = {}
		for _, id in imgs do
			if meshIds[id] then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.FileMesh
				m.MeshId = id
				table.insert(objs, m)
			else
				local il = Instance.new("ImageLabel")
				il.Image = id
				table.insert(objs, il)
			end
		end
		preload(objs, IMG_CHUNK)
		for _, o in objs do
			o:Destroy()
		end
		local tImg = os.clock() - t0
		-- 2) эталоны ножей кейсов (LOD) — параллельно с загрузкой мешей (Heartbeat-бюджет)
		local EcoData = tryRequire(ui.eco:FindFirstChild("EcoData"))
		local prewarm = ViewportHold.prewarm
		if EcoData and prewarm then
			prewarm(caseKnifeKeys(EcoData), nil)
		end
		-- 3) меши/текстуры ножей
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		local meshes = {}
		if assets then
			meshParts(assets:FindFirstChild("KnivesLOD"), meshes)
			meshParts(assets:FindFirstChild("KnifeSkinsLOD"), meshes)
			if not isPhone() then
				meshParts(assets:FindFirstChild("Knives"), meshes)
				meshParts(assets:FindFirstChild("KnifeSkins"), meshes)
			end
		end
		preload(meshes, MESH_CHUNK)
		UiPreload.done = true
		if RunService:IsStudio() then
			local lp = Players.LocalPlayer
			if lp then
				lp:SetAttribute("BA_Preload", string.format("imgs=%d (%.1fs) meshObjs=%d total=%.1fs failed=%s", #imgs, tImg, #meshes, os.clock() - t0, table.concat(UiPreload.failed, ",")))
			end
		end
	end)
end

return UiPreload
