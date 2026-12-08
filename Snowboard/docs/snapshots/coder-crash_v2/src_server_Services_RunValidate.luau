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

export type Claim = {
	finished: boolean,
	aborted: boolean,
	crashed: boolean, -- сервер получил RunCrashed
	distance: number, -- studs
	time: number,
	maxSpeed: number,
	pickups: number,
	bones: { { bone: string, speed: number } },
}

export type Context = {
	zone: number,
	boardId: string,
	trackLength: number, -- studs
	trackPickups: number,
	serverElapsed: number, -- с от goTime до прихода RunEnd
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
	subtotal: number, -- до множителя, после потолка
	flags: { string },
}

local function num(x: any, default: number): number
	return if type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge then x else default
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
		elseif math.abs(ctx.serverElapsed - time) > RunConfig.FinishTimeWindow + RunConfig.TimeLatency then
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

	local meters = distance * RunConfig.MetersPerStud
	local cashDistance = math.floor(meters * EconomyConfig.DistanceRate)
	local cashPickups = if c.aborted then 0 else pickups * EconomyConfig.PickupCash
	if c.aborted and not EconomyConfig.AbortPaysDistance then
		cashDistance = 0
	end
	local cashFinish = if finished then (EconomyConfig.FinishBonus[ctx.zone] or 0) else 0
	local subtotal = cashDistance + cashBones + cashPickups + cashFinish
	local ceiling = EconomyConfig.MaxCashPerRun[ctx.zone] or EconomyConfig.MaxCashPerRun[#EconomyConfig.MaxCashPerRun]
	if subtotal > ceiling then
		table.insert(flags, ("cash %d > ceiling %d"):format(subtotal, ceiling))
		subtotal = ceiling
	end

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
		subtotal = subtotal,
		flags = flags,
	}
end

return RunValidate
