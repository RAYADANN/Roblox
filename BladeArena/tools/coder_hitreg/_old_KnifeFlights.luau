--!strict
-- Летящие ножи на клиенте. Свой нож рисуется сразу (предсказание), чужие — по KnifeThrown.
-- Траектория та же, что у сервера (KnifeBallistics). Итог полёта: локальный луч по миру
-- или точка KnifeImpact от сервера — что ближе по пути.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeBallistics = require(ReplicatedStorage.shared.combat.KnifeBallistics)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local KnifePool = require(script.Parent.KnifePool)
local StuckKnives = require(script.Parent.StuckKnives)

export type Terminal = {
	position: Vector3,
	normal: Vector3,
	part: Instance?,
	material: string,
	victim: Instance?,
}

export type LaunchParams = {
	key: string,
	knifeId: string,
	origin: Vector3,
	direction: Vector3,
	startTau: number,
	visualStart: Vector3?, -- точка руки: нож визуально сходится к лучу
	own: boolean,
}

export type Callbacks = {
	onStuck: (part: BasePart, material: string, position: Vector3, normal: Vector3, own: boolean) -> (),
	onPredictedHit: (victim: Model, position: Vector3) -> (),
}

type Flight = {
	key: string,
	item: KnifePool.Item,
	origin: Vector3,
	direction: Vector3,
	startClock: number,
	visualOffset: Vector3,
	own: boolean,
	prevTip: Vector3,
	terminal: Terminal?,
	terminalDist: number,
}

local KnifeFlights = {}

local flights: { Flight } = {}
local recentlyEnded: { [string]: number } = {}
local callbacks: Callbacks? = nil
local lifetime = KnifeBallistics.lifetime()

local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Exclude
worldParams.RespectCanCollide = true
worldParams.IgnoreWater = true
local charParams = RaycastParams.new()
charParams.FilterType = Enum.RaycastFilterType.Include
local lastFilterRefresh = -math.huge
local FILTER_REFRESH = 0.5

-- Мир = всё, кроме визуальных ножей и бойцов (живых и рэгдоллов): попадания в бойцов решает сервер.
local function refreshFilters(now: number)
	if now - lastFilterRefresh < FILTER_REFRESH then
		return
	end
	lastFilterRefresh = now
	local exclude: { Instance } = { KnifePool.folder() }
	local enemies: { Instance } = {}
	local localChar = Players.LocalPlayer.Character
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	local folder = Participants.folder()
	if folder then
		table.insert(exclude, folder)
	end
	for _, model in Participants.listAlive() do
		if model ~= localChar then
			table.insert(enemies, model)
		end
	end
	worldParams.FilterDescendantsInstances = exclude
	charParams.FilterDescendantsInstances = enemies
end

function KnifeFlights.setCallbacks(c: Callbacks)
	callbacks = c
end

function KnifeFlights.launch(params: LaunchParams)
	local item = KnifePool.acquire(params.knifeId)
	local visualOffset = if params.visualStart then params.visualStart - params.origin else Vector3.zero
	local tip = params.origin + visualOffset
	item.model:PivotTo(KnifeModel.pivotForTip(item.info, tip, params.direction, 0))
	item.model:SetAttribute("FxMine", params.own == true) -- Skin effects = Mine (KnifeFxBind)
	KnifePool.setTrail(item, true)
	table.insert(flights, {
		key = params.key,
		item = item,
		origin = params.origin,
		direction = params.direction,
		startClock = os.clock() - params.startTau,
		visualOffset = visualOffset,
		own = params.own,
		prevTip = params.origin,
		terminal = nil,
		terminalDist = math.huge,
	})
end

local function finish(index: number, terminal: Terminal?, incoming: Vector3)
	local f = table.remove(flights, index)
	if not f then
		return
	end
	recentlyEnded[f.key] = os.clock()
	local part = if terminal then terminal.part else nil
	if terminal and terminal.victim == nil and terminal.material ~= "Shield" and part and part:IsA("BasePart") then
		StuckKnives.stick(f.key, f.item, terminal.position, terminal.normal, incoming)
		if callbacks then
			callbacks.onStuck(part, terminal.material, terminal.position, terminal.normal, f.own)
		end
	else
		KnifePool.release(f.item) -- в бойца: торчащий нож создаёт сервер; мимо — просто исчезает
	end
end

-- Ответ сервера по ножу key. Если нож уже закончил полёт локально — игнор; если не летел
-- вовсе (бросок пришёл раньше/потерян из-за стриминга) — сразу втыкаем в мир.
function KnifeFlights.applyImpact(key: string, knifeId: string, terminal: Terminal)
	for _, f in flights do
		if f.key == key then
			f.terminal = terminal
			f.terminalDist = (terminal.position - f.origin).Magnitude
			return
		end
	end
	if recentlyEnded[key] or terminal.victim ~= nil then
		return
	end
	local part = terminal.part
	if part and part:IsA("BasePart") and terminal.material ~= "Shield" then
		local item = KnifePool.acquire(knifeId)
		StuckKnives.stick(key, item, terminal.position, terminal.normal, -terminal.normal)
		recentlyEnded[key] = os.clock()
		if callbacks then
			callbacks.onStuck(part, terminal.material, terminal.position, terminal.normal, false)
		end
	end
end

-- Сервер отклонил бросок: убрать предсказанный нож, где бы он ни был.
function KnifeFlights.cancel(key: string)
	for i = #flights, 1, -1 do
		if flights[i].key == key then
			local f = table.remove(flights, i)
			if f then
				KnifePool.release(f.item)
			end
		end
	end
	StuckKnives.remove(key)
	recentlyEnded[key] = os.clock()
end

local function localMaterial(result: RaycastResult): string
	local custom = result.Instance:GetAttribute(CombatConfig.StickMaterialAttribute)
	return if typeof(custom) == "string" and custom ~= "" then custom else result.Material.Name
end

local function poseFlight(f: Flight, tip: Vector3, velocity: Vector3, tau: number)
	local travelled = (tip - f.origin).Magnitude
	local k = 1 - math.min(1, travelled / CombatConfig.VisualConvergeDistance)
	local visualTip = tip + f.visualOffset * (k * k) -- ease-out к реальному лучу
	local forward = velocity.Unit
	local angle = math.rad(CombatConfig.SpinRate) * tau
	local info = f.item.info
	if CombatConfig.SpinMode == "Tumble" then
		local center = visualTip - forward * (info.length * 0.5)
		local tipFrame = KnifeModel.lookAlong(center, forward) * CFrame.Angles(-angle, 0, 0) * CFrame.new(0, 0, -info.length * 0.5)
		f.item.model:PivotTo(tipFrame * info.tipOffset)
	else
		local roll = if CombatConfig.SpinMode == "Roll" then angle else 0
		f.item.model:PivotTo(KnifeModel.pivotForTip(info, visualTip, forward, roll))
	end
end

-- Шаг одного ножа. true — полёт завершён (finish уже вызван).
local function stepFlight(i: number, f: Flight, now: number): boolean
	local tau = now - f.startClock
	local tip = KnifeBallistics.position(f.origin, f.direction, tau)
	local velocity = KnifeBallistics.velocity(f.direction, tau)
	local seg = tip - f.prevTip

	local terminal = f.terminal
	if terminal and (tip - f.origin).Magnitude >= f.terminalDist then
		finish(i, terminal, velocity)
		return true
	end
	if seg.Magnitude > 1e-4 then
		local hit = workspace:Raycast(f.prevTip, seg, worldParams)
		if f.own and callbacks then
			-- Предсказание: свой нож в живого врага — сразу гасим, торчащий нож создаст сервер.
			local hitChar = workspace:Raycast(f.prevTip, seg, charParams)
			-- Аксессуары (шляпы, крылья) не хитбокс: сервер их не считает (HitboxHistory) — без ложного хитмаркера.
			if hitChar and hitChar.Instance:FindFirstAncestorWhichIsA("Accessory") then
				hitChar = nil
			end
			if hitChar and (not hit or hitChar.Distance <= hit.Distance) then
				local victim = Participants.modelFromPart(hitChar.Instance)
				if victim then
					callbacks.onPredictedHit(victim, hitChar.Position)
					finish(i, nil, velocity)
					return true
				end
			end
		end
		if hit and not terminal then
			finish(i, {
				position = hit.Position,
				normal = hit.Normal,
				part = hit.Instance,
				material = localMaterial(hit),
				victim = nil,
			}, velocity)
			return true
		end
	end
	if tau >= lifetime then
		finish(i, nil, velocity)
		return true
	end
	f.prevTip = tip
	poseFlight(f, tip, velocity, tau)
	return false
end

function KnifeFlights.update()
	local now = os.clock()
	refreshFilters(now)
	for i = #flights, 1, -1 do
		stepFlight(i, flights[i], now)
	end
	StuckKnives.update()
	for key, at in recentlyEnded do
		if now - at > 5 then
			recentlyEnded[key] = nil
		end
	end
end

return KnifeFlights
