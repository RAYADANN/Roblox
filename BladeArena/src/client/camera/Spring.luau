--!strict
-- Демпфированная пружина (Vector3) для камеры и вьюмодели. Не зависит от FPS: шаг дробится.
-- freq — Гц, damping — 1 = без перелёта, < 1 — пружинит. Скаляр — используй X.

local MAX_SUBSTEP = 1 / 120

local Spring = {}
Spring.__index = Spring

export type Spring = typeof(setmetatable(
	{} :: {
		position: Vector3,
		velocity: Vector3,
		target: Vector3,
		freq: number,
		damping: number,
	},
	Spring
))

export type Params = { Freq: number, Damping: number }

function Spring.new(params: Params, initial: Vector3?): Spring
	local start = initial or Vector3.zero
	return setmetatable({
		position = start,
		velocity = Vector3.zero,
		target = start,
		freq = params.Freq,
		damping = params.Damping,
	}, Spring)
end

function Spring.step(self: Spring, dt: number): Vector3
	local omega = 2 * math.pi * self.freq
	local k = omega * omega
	local c = 2 * self.damping * omega
	local remaining = math.min(dt, 0.1)
	while remaining > 0 do
		local h = math.min(remaining, MAX_SUBSTEP)
		local accel = (self.target - self.position) * k - self.velocity * c
		self.velocity += accel * h
		self.position += self.velocity * h
		remaining -= h
	end
	return self.position
end

-- Мгновенный толчок (кик, приземление).
function Spring.impulse(self: Spring, velocity: Vector3)
	self.velocity += velocity
end

function Spring.reset(self: Spring, value: Vector3?)
	local v = value or Vector3.zero
	self.position = v
	self.target = v
	self.velocity = Vector3.zero
end

return Spring
