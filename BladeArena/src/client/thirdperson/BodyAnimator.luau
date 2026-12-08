--!strict
-- Проигрыватель анимаций тела R15 от 3-го лица из данных shared/anims/BodyAnims (без ассетов анимаций).
-- Как работает: Animator (стандартная ходьба/бег у игроков, BotConfig.Animations у ботов) пишет Transform
-- суставов до RunService.PreSimulation; step() в PreSimulation берёт эту позу как основу и накладывает клипы
-- (руки/ноги — замена с весом, корпус — добавка). Только визуал на этом клиенте, ничего не реплицируется.
-- Суставы — Motor6D или AnimationConstraint (новые аватары) с R15-именами; выключенные (рэгдолл) пропускаются.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BodyAnims = require(ReplicatedStorage.shared.anims.BodyAnims)

type Clip = BodyAnims.Clip
type Key = BodyAnims.Key

local JOINTS = {
	"Root", "Waist", "Neck",
	"RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist",
	"RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle",
}
local ARMS = { RightShoulder = true, RightElbow = true, RightWrist = true, LeftShoulder = true, LeftElbow = true, LeftWrist = true }
local LEGS = { RightHip = true, RightKnee = true, RightAnkle = true, LeftHip = true, LeftKnee = true, LeftAnkle = true }

type Joint = { inst: any, last: CFrame?, base: CFrame }
type Playing = { name: string, clip: Clip, t: number, speed: number, w: number, target: number, mirror: boolean, events: number }

local BodyAnimator = {}
BodyAnimator.__index = BodyAnimator

export type Animator = typeof(setmetatable(
	{} :: {
		model: Model,
		joints: { [string]: Joint },
		playing: { Playing },
		loopName: string?,
		bobPhase: number,
		scanAt: number,
		onEvent: ((name: string, hand: string?, clip: string) -> ())?,
	},
	BodyAnimator
))

-- ЗЕРКАЛО: Right↔Left, повороты Y/Z и смещение X меняют знак.
local function swapSide(name: string): string
	if name:sub(1, 5) == "Right" then
		return "Left" .. name:sub(6)
	elseif name:sub(1, 4) == "Left" then
		return "Right" .. name:sub(5)
	elseif name == "KnifeR" then
		return "KnifeL"
	elseif name == "KnifeL" then
		return "KnifeR"
	end
	return name
end

local function mirrorClip(clip: Clip): Clip
	local tracks: { [string]: { Key } } = {}
	for name, keys in clip.tracks do
		local out: { Key } = {}
		for _, k in keys do
			local r, p = k.r, k.p
			table.insert(out, {
				t = k.t,
				e = k.e,
				r = if r then Vector3.new(r.X, -r.Y, -r.Z) else nil,
				p = if p then Vector3.new(-p.X, p.Y, p.Z) else nil,
			})
		end
		tracks[swapSide(name)] = out
	end
	local show = nil
	if clip.show then
		show = {}
		for side, keys in clip.show do
			show[if side == "R" then "L" elseif side == "L" then "R" else side] = keys
		end
	end
	local events = nil
	if clip.events then
		events = {}
		for _, e in clip.events do
			table.insert(events, { t = e.t, name = e.name, hand = if e.hand == "R" then "L" elseif e.hand == "L" then "R" else e.hand })
		end
	end
	local copy = table.clone(clip)
	copy.tracks = tracks
	copy.show = show
	copy.events = events
	return copy
end

local mirrored: { [Clip]: Clip } = {}
local function getClip(name: string, mirror: boolean): Clip?
	local clip = BodyAnims.Clips[name]
	if not clip and name == "throw_L" then
		clip = BodyAnims.Clips.throw_R
		mirror = not mirror
	end
	if not clip then
		return nil
	end
	if not mirror then
		return clip
	end
	local m = mirrored[clip]
	if not m then
		m = mirrorClip(clip)
		mirrored[clip] = m
	end
	return m
end
BodyAnimator.getClip = getClip

-- EASING
local function ease(e: string?, a: number): number
	if e == nil or e == "linear" then
		return a
	elseif e == "step" then
		return 0
	elseif e == "sineInOut" then
		return -(math.cos(math.pi * a) - 1) / 2
	elseif e == "quadIn" then
		return a * a
	elseif e == "quadOut" then
		return 1 - (1 - a) * (1 - a)
	elseif e == "cubicOut" then
		return 1 - (1 - a) ^ 3
	elseif e == "cubicInOut" then
		return if a < 0.5 then 4 * a * a * a else 1 - (-2 * a + 2) ^ 3 / 2
	elseif e == "expoOut" then
		return if a >= 1 then 1 else 1 - 2 ^ (-10 * a)
	elseif e == "backOut" then
		local c1 = 1.70158
		return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
	end
	return a
end

local function sampleVec(keys: { Key }, t: number, field: "r" | "p"): Vector3
	local n = #keys
	local first = keys[1]
	if n == 1 or t <= first.t then
		return (first :: any)[field] or Vector3.zero
	end
	for i = 2, n do
		local k = keys[i]
		if t <= k.t then
			local prev = keys[i - 1]
			local span = k.t - prev.t
			local a = if span > 0 then ease(k.e, (t - prev.t) / span) else 1
			local v0: Vector3 = (prev :: any)[field] or Vector3.zero
			local v1: Vector3 = (k :: any)[field] or Vector3.zero
			return v0:Lerp(v1, a)
		end
	end
	return (keys[n] :: any)[field] or Vector3.zero
end

local function sampleCF(keys: { Key }, t: number): CFrame
	local r = sampleVec(keys, t, "r")
	local p = sampleVec(keys, t, "p")
	return CFrame.new(p) * CFrame.Angles(math.rad(r.X), math.rad(r.Y), math.rad(r.Z))
end

local function sampleScalar(keys: { BodyAnims.ScalarKey }, t: number): number
	local v = keys[1].v
	for i = 2, #keys do
		local k = keys[i]
		if t < k.t then
			local prev = keys[i - 1]
			if k.e == "step" then
				return prev.v
			end
			local a = ease(k.e, (t - prev.t) / math.max(k.t - prev.t, 1e-4))
			return prev.v + (k.v - prev.v) * a
		end
		v = k.v
	end
	return v
end

local function clipTime(p: Playing): number
	local d = p.clip.duration
	if p.clip.loop then
		return p.t % d
	end
	return math.min(p.t, d)
end

-- ПЕРСОНАЖ -----------------------------------------------------------------------------------------
function BodyAnimator.new(model: Model): Animator
	local self = setmetatable({
		model = model,
		joints = {},
		playing = {},
		loopName = nil,
		bobPhase = 0,
		scanAt = 0,
		onEvent = nil,
	}, BodyAnimator)
	self:scan()
	self:play("hold")
	return self
end

-- Суставы ищем по имени (аватар может пересобрать части после спавна — пересканируем, если сустав пропал).
function BodyAnimator.scan(self: Animator)
	local found: { [string]: Joint } = {}
	local wanted: { [string]: boolean } = {}
	for _, n in JOINTS do
		wanted[n] = true
	end
	for _, d in self.model:GetDescendants() do
		if wanted[d.Name] and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) and not found[d.Name] then
			found[d.Name] = { inst = d, last = nil, base = CFrame.identity }
		end
	end
	self.joints = found
end

function BodyAnimator.play(self: Animator, name: string, opts: { speed: number?, mirror: boolean? }?)
	local mirror = (opts and opts.mirror) == true
	local clip = getClip(name, mirror)
	if not clip then
		return
	end
	local speed = ((opts and opts.speed) or 1) * (clip.speed or 1)
	for _, p in self.playing do
		if p.name == name then
			p.clip = clip
			p.t = 0
			p.speed = speed
			p.target = 1
			p.mirror = mirror
			p.events = 0
			if (clip.fadeIn or 0) <= 0.02 then
				p.w = 1
			end
			return
		end
	end
	table.insert(self.playing, {
		name = name,
		clip = clip,
		t = 0,
		speed = speed,
		w = if (clip.fadeIn or 0) > 0.02 then 0 else 1,
		target = 1,
		mirror = mirror,
		events = 0,
	})
end

function BodyAnimator.stop(self: Animator, name: string)
	for _, p in self.playing do
		if p.name == name then
			p.target = 0
		end
	end
end

function BodyAnimator.isPlaying(self: Animator, name: string): boolean
	for _, p in self.playing do
		if p.name == name and p.target > 0 then
			return true
		end
	end
	return false
end

-- Цикл движения (slide / wallrun) — один за раз; nil — только «ножи наготове».
function BodyAnimator.setLoop(self: Animator, name: string?, mirror: boolean?)
	if self.loopName == name then
		for _, p in self.playing do
			if p.name == name and p.mirror ~= (mirror == true) then
				self:play(name :: string, { mirror = mirror })
			end
		end
		return
	end
	if self.loopName then
		self:stop(self.loopName)
	end
	self.loopName = name
	if name then
		self:play(name, { mirror = mirror })
	end
end

local function advance(self: Animator, dt: number)
	local i = 1
	while i <= #self.playing do
		local p = self.playing[i]
		local prevT = p.t
		p.t += dt * p.speed
		local clip = p.clip
		if clip.events and self.onEvent then
			local ct0, ct1 = prevT, p.t
			for _, e in clip.events do
				if e.t >= ct0 and e.t < ct1 and not clip.loop then
					self.onEvent(e.name, e.hand, p.name)
				end
			end
		end
		if not clip.loop and not clip.holdEnd and p.t >= clip.duration then
			p.target = 0
		end
		local fade = if p.target > p.w then (clip.fadeIn or 0.1) else (clip.fadeOut or 0.1)
		if fade <= 0 then
			p.w = p.target
		else
			local stepW = dt / fade
			p.w = if p.target > p.w then math.min(p.target, p.w + stepW) else math.max(p.target, p.w - stepW)
		end
		if p.target == 0 and p.w <= 0 then
			table.remove(self.playing, i)
		else
			i += 1
		end
	end
end

-- Покачивание рук с ножами в такт бегу (добавка к позе hold).
local function holdBob(self: Animator, speed: number): (CFrame, CFrame)
	local T = BodyAnims.Tune
	local amp = math.clamp(speed / 16, 0, 1.4) * T.HoldBob
	if amp < 0.05 then
		return CFrame.identity, CFrame.identity
	end
	local s = math.sin(self.bobPhase)
	local r = CFrame.Angles(math.rad(s * amp), 0, 0)
	local l = CFrame.Angles(math.rad(-s * amp), 0, 0)
	return r, l
end

-- dt — с; speed — горизонтальная скорость тела (studs/s). Звать в RunService.PreSimulation.
function BodyAnimator.step(self: Animator, dt: number, speed: number)
	advance(self, dt)
	self.bobPhase = (self.bobPhase + dt * speed / BodyAnims.Tune.HoldBobStride * math.pi * 2) % (math.pi * 2)
	local bobR, bobL = holdBob(self, speed)
	for name, j in self.joints do
		local inst = j.inst
		if not inst.Parent or not inst.Enabled then
			continue
		end
		local current: CFrame = inst.Transform
		-- Animator перезаписал сустав → это новая основа; не перезаписал (на суставе нет дорожки) — старая.
		if j.last == nil or current ~= j.last then
			j.base = current
		end
		local out = j.base
		local touched = false
		for _, p in self.playing do
			local keys = p.clip.tracks[name]
			if keys and p.w > 0 then
				local pose = sampleCF(keys, clipTime(p))
				if ARMS[name] or (LEGS[name] and p.clip.legs) then
					out = out:Lerp(pose, p.w)
				else
					out = out * CFrame.identity:Lerp(pose, p.w)
				end
				touched = true
				if p.name == "hold" and name == "RightShoulder" then
					out = out * bobR
				elseif p.name == "hold" and name == "LeftShoulder" then
					out = out * bobL
				end
			end
		end
		if touched then
			inst.Transform = out
			j.last = inst.Transform
		elseif j.last ~= nil then
			inst.Transform = j.base -- клип ушёл, а Animator этот сустав не ведёт — вернуть основу
			j.last = nil
		end
	end
end

-- Видимость ножа в руке по клипам (nil — клипы не решают, решает обойма).
function BodyAnimator.knifeShow(self: Animator, side: string): number?
	local result: number? = nil
	for _, p in self.playing do
		local show = p.clip.show
		local keys = show and show[side]
		if keys and p.target > 0 then
			local v = sampleScalar(keys, clipTime(p))
			result = if result then math.min(result, v) else v
		end
	end
	return result
end

function BodyAnimator.knifeOffset(self: Animator, side: string): CFrame
	local name = if side == "R" then "KnifeR" else "KnifeL"
	local out = CFrame.identity
	for _, p in self.playing do
		local keys = p.clip.tracks[name]
		if keys and p.w > 0 then
			out = out * CFrame.identity:Lerp(sampleCF(keys, clipTime(p)), p.w)
		end
	end
	return out
end

function BodyAnimator.hasJoints(self: Animator): boolean
	return self.joints.RightShoulder ~= nil
end

-- Смерть/удаление: перестаём писать суставы (рэгдолл сам выключает их).
function BodyAnimator.destroy(self: Animator)
	table.clear(self.playing)
	table.clear(self.joints)
end

return BodyAnimator
