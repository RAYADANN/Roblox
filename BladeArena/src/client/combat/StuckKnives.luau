--!strict
-- Воткнутые в мир ножи (клиент): дрожание с затуханием, жизнь ~8 с, лимит (старые уходят первыми).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local KnifePool = require(script.Parent.KnifePool)

type Entry = {
	key: string,
	item: KnifePool.Item,
	base: CFrame, -- pivot без дрожания
	tip: Vector3,
	axis: Vector3, -- ось качания (перпендикулярна лезвию)
	bornAt: number,
}

local StuckKnives = {}

local entries: { Entry } = {}

local function removeAt(i: number)
	local e = table.remove(entries, i)
	if e then
		KnifePool.release(e.item)
	end
end

-- Втыкает уже имеющийся (летевший) нож. incoming — направление полёта.
function StuckKnives.stick(key: string, item: KnifePool.Item, position: Vector3, normal: Vector3, incoming: Vector3)
	while #entries >= CombatConfig.MaxStuckKnives do
		removeAt(1)
	end
	local inDir = incoming.Unit
	local intoSurface = -normal.Unit
	local forward = inDir:Lerp(intoSurface, CombatConfig.StickNormalAlign)
	forward = if forward.Magnitude > 1e-3 then forward.Unit else intoSurface
	local tip = position + forward * CombatConfig.StickDepth
	local base = KnifeModel.pivotForTip(item.info, tip, forward, 0)
	local axis = forward:Cross(Vector3.yAxis)
	if axis.Magnitude < 1e-3 then
		axis = forward:Cross(Vector3.xAxis)
	end
	KnifePool.setTrail(item, false)
	item.model:PivotTo(base)
	table.insert(entries, {
		key = key,
		item = item,
		base = base,
		tip = position,
		axis = axis.Unit,
		bornAt = os.clock(),
	})
end

function StuckKnives.remove(key: string)
	for i = #entries, 1, -1 do
		if entries[i].key == key then
			removeAt(i)
		end
	end
end

function StuckKnives.update()
	local now = os.clock()
	local life = CombatConfig.StuckLifetime
	local fade = CombatConfig.StuckFadeTime
	local amp = math.rad(CombatConfig.WobbleAngleDeg)
	local omega = CombatConfig.WobbleFrequency * math.pi * 2
	local decay = CombatConfig.WobbleDecay
	for i = #entries, 1, -1 do
		local e = entries[i]
		local age = now - e.bornAt
		if age >= life then
			removeAt(i)
		else
			-- Дрожание вокруг точки входа: быстро затухающая синусоида.
			local envelope = math.exp(-age / decay)
			if envelope > 0.01 then
				local angle = amp * envelope * math.sin(age * omega)
				local pivot = CFrame.new(e.tip) * CFrame.fromAxisAngle(e.axis, angle) * CFrame.new(-e.tip)
				e.item.model:PivotTo(pivot * e.base)
			end
			if age > life - fade then
				KnifePool.setFade(e.item, (age - (life - fade)) / fade)
			end
		end
	end
end

function StuckKnives.count(): number
	return #entries
end

return StuckKnives
