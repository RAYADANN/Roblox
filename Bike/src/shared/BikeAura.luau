--!nonstrict
-- BikeAura (coder-systems v1 Bike, 13.11; было BoardAura): ауры велосипедов из ГОТОВЫХ шаблонов vfx v2
-- ReplicatedStorage.Assets.Vfx.BikeAura.<BikeId> (docs/reports/vfx_v2.md §2–3). Кодом ничего не рисуем — только ставим
-- шаблон на модель через Shared.FxBike.Mount (якоря от Attachment велосипеда: оси колёс, Seat, TrailPoint).
-- Шаблон ищется по имени папки = BikeId, иначе по атрибуту папки ShowOn = BikeId. Нет шаблона → ауры нет.
-- Режимы Apply(model, mode):
--   "Ride"     — велосипед райдера (свой и чужие; тег ставит BikeService.Attach / Ride.Bike): Loop × RIDE_RATE (0.5),
--                трейлы ауры включены, свет горит.
--   "Showcase" — витрина лобби / статуи пьедестала / выставка: Loop в полную силу (MaxRate), трейлы выключены (модель стоит).
--   "Preview"  — ViewportFrame: частицы там не рисуются → ничего не ставим.
-- Подключение: модели с тегом TAG и атрибутом AuraMode обслуживает src/client/Vfx/BikeAura.client.luau.
-- Всё созданное — Archivable = false (не попадает в place). Дальше MAX_DIST от камеры — эмиттеры выключены.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local FxBike = require(script.Parent:WaitForChild("FxBike"))

local BikeAura = {}
BikeAura.VERSION = 2
BikeAura.TAG = "BikeAura"
BikeAura.MAX_DIST = 220 -- studs от камеры
BikeAura.RIDE_RATE = 0.5 -- vfx_v2 §3: «в заезде ~×0.5» от MaxRate
BikeAura.CONFIG = {} -- совместимость (v1 хранил ауры кодом); источник — шаблоны Assets.Vfx.BikeAura

type Mode = "Ride" | "Showcase" | "Preview"

-- Папка шаблона ауры для BikeId или nil
function BikeAura.Get(bikeId: string?): Instance?
	if type(bikeId) ~= "string" or bikeId == "" then
		return nil
	end
	local root = FxBike.Tpl("BikeAura")
	if not root then
		return nil
	end
	local f = root:FindFirstChild(bikeId)
	if f then
		return f
	end
	for _, c in root:GetChildren() do
		if c:GetAttribute("ShowOn") == bikeId then
			return c
		end
	end
	return nil
end

-- Id велосипеда модели: атрибут BikeId → имя модели → имя без «Bike_» (витрина лобби: модели «Bike_<Id>»).
function BikeAura.IdOf(model: Instance): string
	local a = model:GetAttribute("BikeId")
	if type(a) == "string" and a ~= "" then
		return a
	end
	local stripped = string.match(model.Name, "^Bike_(.+)$")
	return stripped or model.Name
end

type Entry = { model: Model, mode: Mode, h: any, on: boolean, flick: { { l: PointLight, b: number, f: number } }, acc: { [ParticleEmitter]: number } }
local entries: { [Model]: Entry } = {}
local editEmit = false

function BikeAura.Remove(model: Model)
	local en = entries[model]
	entries[model] = nil
	if en and en.h then
		en.h:Destroy()
	end
end

-- Навесить ауру. true — аура стоит. bikeId по умолчанию — IdOf(model).
function BikeAura.Apply(model: Model, mode: string?, bikeId: string?): boolean
	BikeAura.Remove(model)
	local m: Mode = if mode == "Showcase" then "Showcase" elseif mode == "Preview" then "Preview" else "Ride"
	local tpl = BikeAura.Get(bikeId or BikeAura.IdOf(model))
	if not tpl or m == "Preview" then
		return tpl ~= nil
	end
	local h = FxBike.Mount(tpl, model, { rateMul = if m == "Ride" then BikeAura.RIDE_RATE else 1 })
	if not h then
		return false
	end
	h:Set(1, m == "Ride")
	local en: Entry = { model = model, mode = m, h = h, on = true, flick = {}, acc = {} }
	for _, it in h.Lights do
		if type(it.flicker) == "number" or it.flicker == true then
			table.insert(en.flick, { l = it.l, b = it.b, f = if type(it.flicker) == "number" then it.flicker else 0.5 })
		end
	end
	entries[model] = en
	return true
end

-- Атрибуты + тег для витрины (builder: модель велосипеда витрины лобби; работает в Edit и на сервере).
function BikeAura.MarkShowcase(model: Model, bikeId: string?)
	if bikeId then
		model:SetAttribute("BikeId", bikeId)
	end
	model:SetAttribute("AuraMode", "Showcase")
	CollectionService:AddTag(model, BikeAura.TAG)
end

-- Тег для велосипеда райдера (BikeService.Attach) / превью.
function BikeAura.Mark(model: Model, mode: string, bikeId: string?)
	if bikeId then
		model:SetAttribute("BikeId", bikeId)
	end
	model:SetAttribute("AuraMode", mode)
	CollectionService:AddTag(model, BikeAura.TAG)
end

local function viewPos(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

local rng = Random.new()
local lastCull = 0
local function step(dt: number)
	local t = os.clock()
	local cull = t - lastCull > 0.25
	if cull then
		lastCull = t
	end
	local cam = viewPos()
	for model, en in entries do
		if model.Parent == nil or not en.h:Alive() then
			entries[model] = nil
			continue
		end
		if cull and not editEmit then
			local p = model:GetPivot().Position
			local on = (p - cam).Magnitude < BikeAura.MAX_DIST
			if on ~= en.on then
				en.on = on
				en.h:Set(if on then 1 else 0, on and en.mode == "Ride")
			end
		end
		if not en.on then
			continue
		end
		for _, f in en.flick do
			f.l.Brightness = f.b * (1 - f.f * 0.5 + f.f * rng:NextNumber())
		end
		if editEmit then -- Edit: Studio не симулирует эмиттеры → эмитим вручную
			for _, it in en.h.Emitters do
				local a = (en.acc[it.e] or 0) + it.max * dt
				local n = math.floor(a)
				en.acc[it.e] = a - n
				if n > 0 then
					it.e:Emit(n)
				end
			end
		end
	end
end
BikeAura.Step = step

-- Запуск цикла. opts.editEmit = true — в Edit эмитить вручную (выставка). Повторный Start заменяет прежний цикл.
function BikeAura.Start(opts: { editEmit: boolean? }?)
	editEmit = (opts and opts.editEmit) == true or not RunService:IsRunning()
	local token = {}
	BikeAura._token = token
	local G = _G :: any
	G.BikeAuraToken = token
	task.spawn(function()
		local last = os.clock()
		while BikeAura._token == token and G.BikeAuraToken == token do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now
			local ok, err = pcall(step, dt)
			if not ok then
				warn("[BikeAura]", err)
				task.wait(1)
			end
			task.wait(1 / 20)
		end
	end)
end

function BikeAura.Stop()
	BikeAura._token = nil
end

function BikeAura.Count(): number
	local n = 0
	for _ in entries do
		n += 1
	end
	return n
end

return BikeAura
