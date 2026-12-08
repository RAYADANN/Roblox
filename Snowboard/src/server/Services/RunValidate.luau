--!strict
-- RunValidate (coder-systems): серверная проверка заявки RunEnd и расчёт денег (GDD §5.1, §9). Чистые функции.
-- Клиенту не доверяем: всё обрезается до правдоподобного, нарушения пишутся в Flags (лог [Run] suspicious).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local BoneConfig = require(Shared:WaitForChild("BoneConfig"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))

local RunValidate = {}

export type Combo = { points: number, multiplier: number, cash: number }

export type Claim = {
	finished: boolean,
	aborted: boolean,
	crashed: boolean, -- сервер получил RunCrashed
	distance: number, -- studs
	time: number,
	maxSpeed: number,
	pickups: number,
	bones: { { bone: string, speed: number } },
	stunts: { tumble: number, airtime: number, flips: number }?, -- coder-crash v2
	combos: { Combo }?, -- v4: банки комбо (Ride.ComboBanked)
}

export type Context = {
	zone: number,
	boardId: string,
	trackLength: number, -- studs
	trackPickups: number,
	serverElapsed: number, -- с от goTime до прихода RunEnd
	crashElapsed: number?, -- coder-crash v2: с от RunCrashed до RunEnd на сервере (nil — краха не было)
	pausedTime: number?, -- v3: с между крахом и возрождением (сумма) — не идут во время езды клиента
}

export type Result = {
	finished: boolean,
	aborted: boolean,
	distance: number, -- studs
	meters: number,
	time: number,
	maxSpeed: number,
	pickups: number,
	bones: { { bone: string, cash: number } },
	cashDistance: number,
	cashBones: number,
	cashPickups: number,
	cashFinish: number,
	tumble: number, -- м (после потолков)
	airtime: number, -- с
	flips: number,
	cashStunts: number,
	combos: { Combo }, -- v4: после потолков
	cashCombos: number,
	bestCombo: number, -- очки × множитель лучшего комбо
	styleCombos: number, -- v3: Σ очки × множитель (после потолков)
	styleCrash: number, -- v3: EconomyConfig.CrashStyle (только при крахе)
	subtotal: number, -- до множителя, после потолка
	flags: { string },
}

local function num(x: any, default: number): number
	return if type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge then x else default
end

-- v4: банки комбо. time — уже проверенное время заезда. Возвращает (банки, cash, лучший комбо).
function RunValidate.Combos(list: { Combo }?, time: number, zone: number, flags: { string }): ({ Combo }, number, number)
	local C = EconomyConfig.Combo
	local out: { Combo } = {}
	if type(list) ~= "table" or #list == 0 then
		return out, 0, 0
	end
	local maxBanks = math.floor(time / C.MinBankInterval) + 1
	if #list > maxBanks then
		table.insert(flags, ("combos %d banks > %d"):format(#list, maxBanks))
	end
	local pointsCap = C.MaxPointsPerSecond * time + C.PointsSlack
	local sum = 0
	for i = 1, math.min(#list, maxBanks) do
		local b = list[i]
		local mult = math.clamp(math.floor(num(b.multiplier, 1)), 1, C.MaxMultiplier)
		local points = math.clamp(math.floor(num(b.points, 0)), 0, C.MaxPointsPerCombo)
		if num(b.multiplier, 1) > C.MaxMultiplier or num(b.points, 0) > C.MaxPointsPerCombo then
			table.insert(flags, ("combo %d x%d over cap"):format(math.floor(num(b.points, 0)), math.floor(num(b.multiplier, 1))))
		end
		sum += points
		table.insert(out, { points = points, multiplier = mult, cash = math.max(0, math.floor(num(b.cash, 0))) })
	end
	local scale = 1
	if sum > pointsCap then
		table.insert(flags, ("combo points %d > %d/%.0fs"):format(sum, math.floor(pointsCap), time))
		scale = pointsCap / sum
	end
	local cash, best = 0, 0
	for _, b in out do
		b.points = math.floor(b.points * scale)
		local cap = EconomyConfig.ComboCash(b.points, b.multiplier)
		if b.cash > cap + 1 then
			table.insert(flags, ("combo cash %d > %d"):format(b.cash, cap))
		end
		b.cash = math.min(b.cash, cap)
		cash += b.cash
		best = math.max(best, b.points * b.multiplier)
	end
	local ceiling = C.MaxCashPerRun[zone] or C.MaxCashPerRun[#C.MaxCashPerRun]
	if cash > ceiling then
		table.insert(flags, ("combo cash %d > ceiling %d"):format(cash, ceiling))
		cash = ceiling
	end
	return out, cash, best
end

-- errors 19.11 («cash 2506–2721 > ceiling 2500» у честных игроков): статичный потолок 2500 придуман для старой трассы
-- (1290 м) и без трюков падения; трасса участка 1 сейчас 13 667 studs ≈ 3827 м → один честный финиш ≈ 1990 + 300 + 280.
-- Каждая часть уже обрезана своим потолком выше, поэтому общий потолок = сумма их максимумов (×1.05 на округления),
-- но не ниже EconomyConfig.MaxCashPerRun. Множители (x2 Cash, VIP) идут ПОСЛЕ проверки (RunManager) — тут не нужны.
local BONES_MAX = (function(): number
	local sum = 0
	for _, b in BoneConfig.List do
		sum += EconomyConfig.BoneCash(b.Base, b.Mult, math.huge)
	end
	return sum
end)()

function RunValidate.CashCeiling(ctx: Context): number
	local S = EconomyConfig.Stunt
	local distMax = ctx.trackLength * RunConfig.DistanceTolerance * RunConfig.MetersPerStud * EconomyConfig.DistanceRate
	local stuntsMax = EconomyConfig.StuntCash("Tumble", S.MaxTumble) + EconomyConfig.StuntCash("Air", S.MaxSeconds)
		+ EconomyConfig.StuntCash("Flip", S.MaxFlips)
	local honest = distMax + ctx.trackPickups * EconomyConfig.PickupCash + (EconomyConfig.FinishBonus[ctx.zone] or 0)
		+ BONES_MAX + stuntsMax
	local base = EconomyConfig.MaxCashPerRun[ctx.zone] or EconomyConfig.MaxCashPerRun[#EconomyConfig.MaxCashPerRun]
	return math.max(base, math.floor(honest * 1.05))
end

function RunValidate.Check(c: Claim, ctx: Context): Result
	local flags: { string } = {}
	local board = BoardConfig.Get(ctx.boardId)

	-- время: не больше прошедшего на сервере (+ задержка сети), не меньше 0
	local time = math.max(0, num(c.time, 0))
	local maxTime = math.max(0, ctx.serverElapsed + RunConfig.TimeLatency)
	if time > maxTime then
		table.insert(flags, ("time %.1f > server %.1f"):format(time, maxTime))
		time = maxTime
	end

	-- скорость: потолок игры
	local maxSpeed = math.clamp(num(c.maxSpeed, 0), 0, RunConfig.AbsoluteMaxSpeed)
	if num(c.maxSpeed, 0) > RunConfig.AbsoluteMaxSpeed then
		table.insert(flags, "maxSpeed " .. math.floor(num(c.maxSpeed, 0)))
	end

	-- дистанция: ≤ длины трассы и ≤ maxSpeed × time
	local distance = math.max(0, num(c.distance, 0))
	local capTrack = ctx.trackLength * RunConfig.DistanceTolerance
	local capSpeed = maxSpeed * time + RunConfig.DistanceSlack
	local cap = math.min(capTrack, capSpeed)
	if distance > cap then
		table.insert(flags, ("distance %d > cap %d"):format(math.floor(distance), math.floor(cap)))
		distance = cap
	end

	-- финиш: почти вся трасса, время ≥ минимального по скорости, и время сходится с сервером
	local finished = c.finished == true and not c.aborted and not c.crashed
	if finished then
		local minTime = ctx.trackLength * RunConfig.FinishMinFraction / math.max(maxSpeed, 1)
		if distance < ctx.trackLength * RunConfig.FinishMinFraction then
			table.insert(flags, "finish: short distance")
			finished = false
		elseif time < minTime then
			table.insert(flags, ("finish: time %.1f < min %.1f"):format(time, minTime))
			finished = false
		elseif math.abs(ctx.serverElapsed - (ctx.pausedTime or 0) - time) > RunConfig.FinishTimeWindow + RunConfig.TimeLatency then
			table.insert(flags, ("finish: time %.1f vs server %.1f"):format(time, ctx.serverElapsed))
			finished = false
		end
	end

	-- пикапы
	local pickups = math.max(0, math.floor(num(c.pickups, 0)))
	local pickCap = math.min(ctx.trackPickups, math.floor(time * RunConfig.MaxPickupsPerSecond) + 1)
	if pickups > pickCap then
		table.insert(flags, ("pickups %d > %d"):format(pickups, pickCap))
		pickups = pickCap
	end

	-- кости: только при крахе, уникальные, известные, скорость удара ≤ maxSpeed + падение
	local bones: { { bone: string, cash: number } } = {}
	local cashBones = 0
	if c.crashed and not c.aborted then
		local seen: { [string]: boolean } = {}
		local speedCap = math.max(maxSpeed, board.MaxSpeed) + RunConfig.BoneFallAllowance
		for _, b in c.bones do
			local cfg = BoneConfig.ById[b.bone]
			if cfg and not seen[b.bone] and #bones < BoneConfig.Count then
				seen[b.bone] = true
				local speed = math.clamp(num(b.speed, 0), 0, speedCap)
				local cash = EconomyConfig.BoneCash(cfg.Base, cfg.Mult, speed)
				table.insert(bones, { bone = b.bone, cash = cash })
				cashBones += cash
			elseif not cfg or seen[b.bone] then
				table.insert(flags, "bad bone " .. tostring(b.bone))
			end
		end
	elseif #c.bones > 0 then
		table.insert(flags, "bones without crash")
	end

	-- трюки падения (coder-crash v2): только при крахе; всё ограничено временем падения по серверу
	local tumble, airtime, flips, cashStunts = 0, 0, 0, 0
	local st = c.stunts
	if st and c.crashed and not c.aborted then
		local S = EconomyConfig.Stunt
		-- errors 19.11 («stunts … > caps» с небольшим перебором): RunCrashed и RunEnd идут разными пакетами, на телефоне
		-- разброс задержки больше TimeLatency → запас ×2. Сами потолки (MaxTumble / MaxSeconds / MaxFlips) не меняются.
		local crashT = math.clamp(num(ctx.crashElapsed, 0) + 2 * RunConfig.TimeLatency, 0, S.MaxSeconds + 2 * RunConfig.TimeLatency)
		local speedCap = math.max(maxSpeed, board.MaxSpeed) + RunConfig.BoneFallAllowance
		local tumbleCap = math.min(S.MaxTumble, speedCap * crashT * RunConfig.MetersPerStud)
		local airCap = math.min(S.MaxSeconds, crashT)
		local flipCap = math.min(S.MaxFlips, math.floor(S.MaxFlipsPerSecond * crashT))
		tumble = math.clamp(num(st.tumble, 0), 0, tumbleCap)
		airtime = math.clamp(num(st.airtime, 0), 0, airCap)
		flips = math.clamp(math.floor(num(st.flips, 0)), 0, flipCap)
		if num(st.tumble, 0) > tumbleCap + 0.5 or num(st.airtime, 0) > airCap + 0.05 or num(st.flips, 0) > flipCap then
			table.insert(flags, ("stunts %.0fm %.1fs %d > caps %.0f %.1f %d"):format(
				num(st.tumble, 0), num(st.airtime, 0), num(st.flips, 0), tumbleCap, airCap, flipCap))
		end
		cashStunts = EconomyConfig.StuntCash("Tumble", tumble) + EconomyConfig.StuntCash("Air", airtime)
			+ EconomyConfig.StuntCash("Flip", flips)
	elseif st and (num(st.tumble, 0) > 0 or num(st.flips, 0) > 0) and not c.crashed then
		table.insert(flags, "stunts without crash")
	end

	local meters = distance * RunConfig.MetersPerStud
	local cashDistance = math.floor(meters * EconomyConfig.DistanceRate)
	local cashPickups = if c.aborted then 0 else pickups * EconomyConfig.PickupCash
	if c.aborted and not EconomyConfig.AbortPaysDistance then
		cashDistance = 0
	end
	local cashFinish = if finished then (EconomyConfig.FinishBonus[ctx.zone] or 0) else 0
	local subtotal = cashDistance + cashBones + cashPickups + cashFinish + cashStunts
	local ceiling = RunValidate.CashCeiling(ctx)
	if subtotal > ceiling then
		table.insert(flags, ("cash %d > ceiling %d"):format(subtotal, ceiling))
		subtotal = ceiling
	end
	-- v4: банки комбо платятся и при рестарте R (уже «забраны»), и при крахе (сгорает только незабанкованный)
	local combos, cashCombos, bestCombo = RunValidate.Combos(c.combos, time, ctx.zone, flags)
	subtotal += cashCombos
	-- v3: очки крутости (не валюта) — из уже обрезанных значений
	local styleCombos = 0
	for _, b in combos do
		styleCombos += b.points * b.multiplier
	end
	local styleCrash = if c.crashed and not c.aborted then EconomyConfig.CrashStyle(tumble, airtime, flips, #bones) else 0

	return {
		finished = finished,
		aborted = c.aborted == true,
		distance = distance,
		meters = meters,
		time = time,
		maxSpeed = maxSpeed,
		pickups = pickups,
		bones = bones,
		cashDistance = cashDistance,
		cashBones = cashBones,
		cashPickups = cashPickups,
		cashFinish = cashFinish,
		tumble = tumble,
		airtime = airtime,
		flips = flips,
		cashStunts = cashStunts,
		combos = combos,
		cashCombos = cashCombos,
		bestCombo = bestCombo,
		styleCombos = styleCombos,
		styleCrash = styleCrash,
		subtotal = subtotal,
		flags = flags,
	}
end

return RunValidate
