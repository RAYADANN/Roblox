--!strict
-- Проигрывание анимаций рук по имени (GDD §4.3). Источник клипов — ДАННЫЕ ключевых кадров
-- shared/anims/ViewmodelAnims (работают без загрузки ассетов). Если в ReplicatedStorage.Assets.Anims.Viewmodel
-- лежит Animation с тем же именем — играет она (Animator), данные для этого имени пропускаются.
-- Имена: idle, walk, run, slide, wallrun (циклы); throw_R, throw_L, throw_last, reload, equip, inspect, vault,
-- climb (разовые). Клипы складываются аддитивно с весами (плавный вход/выход), события — через onEvent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraConfig = require(ReplicatedStorage.shared.config.CameraConfig)
local ViewmodelAnims = require(ReplicatedStorage.shared.anims.ViewmodelAnims)
local ViewmodelRig = require(script.Parent.ViewmodelRig)

type Clip = ViewmodelAnims.Clip
type Key = ViewmodelAnims.Key
type ScalarKey = ViewmodelAnims.ScalarKey

export type AnimName =
	"idle"
	| "walk"
	| "run"
	| "slide"
	| "wallrun"
	| "throw_R"
	| "throw_L"
	| "throw_last"
	| "reload"
	| "equip"
	| "inspect"
	| "vault"
	| "climb"

export type PlayOptions = {
	speed: number?, -- множитель скорости
	duration: number?, -- подогнать длительность (например, под время перезарядки)
	fade: number?, -- с, плавный вход (по умолчанию — из клипа)
	mirror: boolean?, -- зеркально (левая рука / стена слева)
}

export type Frame = {
	root: CFrame, -- смещение всего рига (единицы рук)
	knifeR: number, -- видимость 0..1
	knifeL: number,
	spinR: number, -- (совместимость) градусы
	knifeOffsetR: CFrame, -- привязка ножа к кисти (studs в осях Attachment)
	knifeOffsetL: CFrame,
}

export type StepContext = { bobPhase: number?, bobAmp: number? }

type Active = {
	name: string,
	clip: Clip,
	time: number, -- с внутри клипа (в его шкале)
	rate: number, -- секунд клипа за секунду игры
	age: number, -- с с начала (для fadeIn)
	fadeIn: number,
	stopping: number?, -- остаток затухания, с
	fadeOut: number,
	firedUpTo: number, -- события с t <= этого уже отправлены
}

local VM = CameraConfig.Viewmodel
local LOOPS: { [string]: boolean } = { idle = true, walk = true, run = true, slide = true, wallrun = true }
-- Действие руками отменяет осмотр (как в шутерах: бросок/перезарядка прерывают inspect).
local CANCELS_INSPECT: { [string]: boolean } = {
	throw_R = true,
	throw_L = true,
	throw_last = true,
	reload = true,
	equip = true,
}
-- Под движение паркура: длительность = из CameraConfig (синхрон с телом).
local MATCH_DURATION: { [string]: number } = { vault = VM.VaultDuration, climb = VM.ClimbDuration }
local JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist" }

-- Сглаживание ----------------------------------------------------------------------------------------
local function ease(kind: string?, t: number): number
	if kind == nil or kind == "linear" or kind == "smooth" then
		return t
	elseif kind == "step" then
		return if t >= 1 then 1 else 0
	elseif kind == "sineIn" then
		return 1 - math.cos(t * math.pi / 2)
	elseif kind == "sineOut" then
		return math.sin(t * math.pi / 2)
	elseif kind == "sineInOut" then
		return -(math.cos(math.pi * t) - 1) / 2
	elseif kind == "quadIn" then
		return t * t
	elseif kind == "quadOut" then
		return 1 - (1 - t) * (1 - t)
	elseif kind == "cubicIn" then
		return t * t * t
	elseif kind == "cubicOut" then
		local u = 1 - t
		return 1 - u * u * u
	elseif kind == "cubicInOut" then
		return if t < 0.5 then 4 * t * t * t else 1 - (-2 * t + 2) ^ 3 / 2
	elseif kind == "quartOut" then
		return 1 - (1 - t) ^ 4
	elseif kind == "expoOut" then
		return if t >= 1 then 1 else 1 - 2 ^ (-10 * t)
	elseif kind == "backIn" then
		local c1, c3 = 1.70158, 2.70158
		return c3 * t * t * t - c1 * t * t
	elseif kind == "backOut" then
		local c1, c3 = 1.70158, 2.70158
		local u = t - 1
		return 1 + c3 * u * u * u + c1 * u * u
	end
	return t
end

local function catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return 0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (3 * p1 - p0 - 3 * p2 + p3) * t3)
end

-- Значение дорожки в момент t (с). field: "p" | "r".
local function sampleVec(keys: { Key }, field: string, t: number): Vector3?
	local first = (keys[1] :: any)[field]
	if first == nil then
		return nil
	end
	if t <= keys[1].t then
		return first
	end
	local n = #keys
	for i = 2, n do
		local b = keys[i]
		if t <= b.t then
			local a = keys[i - 1]
			local av: Vector3 = (a :: any)[field] or Vector3.zero
			local bv: Vector3 = (b :: any)[field] or Vector3.zero
			local u = (t - a.t) / math.max(b.t - a.t, 1e-4)
			if b.e == "smooth" then
				local p0: Vector3 = if i > 2 then ((keys[i - 2] :: any)[field] or av) else av
				local p3: Vector3 = if i < n then ((keys[i + 1] :: any)[field] or bv) else bv
				return catmull(p0, av, bv, p3, u)
			end
			return av:Lerp(bv, ease(b.e, u))
		end
	end
	return (keys[n] :: any)[field] or Vector3.zero
end

local function sampleScalar(keys: { ScalarKey }, t: number): number
	if t <= keys[1].t then
		return keys[1].v
	end
	for i = 2, #keys do
		local b = keys[i]
		if t <= b.t then
			local a = keys[i - 1]
			return a.v + (b.v - a.v) * ease(b.e, (t - a.t) / math.max(b.t - a.t, 1e-4))
		end
	end
	return keys[#keys].v
end

-- Зеркало клипа: правая ↔ левая, X смещения и повороты Y/Z меняют знак ---------------------------------
local SWAP: { [string]: string } = {
	RightShoulder = "LeftShoulder",
	RightElbow = "LeftElbow",
	RightWrist = "LeftWrist",
	LeftShoulder = "RightShoulder",
	LeftElbow = "RightElbow",
	LeftWrist = "RightWrist",
	KnifeR = "KnifeL",
	KnifeL = "KnifeR",
	R = "L",
	L = "R",
}
local function mirrorVec(p: Vector3?): Vector3?
	return if p then Vector3.new(-p.X, p.Y, p.Z) else nil
end
local function mirrorRot(r: Vector3?): Vector3?
	return if r then Vector3.new(r.X, -r.Y, -r.Z) else nil
end

local function mirrorClip(clip: Clip): Clip
	local tracks: { [string]: { Key } } = {}
	for name, keys in clip.tracks do
		local out = table.create(#keys)
		for i, k in keys do
			-- нож: оси Attachment левой руки уже зеркальны (ViewmodelRig) — то же правило X/Y/Z
			out[i] = {
				t = k.t,
				p = mirrorVec(k.p),
				r = mirrorRot(k.r),
				e = k.e,
			}
		end
		tracks[SWAP[name] or name] = out
	end
	local show: { [string]: { ScalarKey } }? = nil
	if clip.show then
		local s = {}
		for hand, keys in clip.show do
			s[SWAP[hand] or hand] = keys
		end
		show = s
	end
	local events: { ViewmodelAnims.Event }? = nil
	if clip.events then
		local e = {}
		for i, ev in clip.events do
			e[i] = { t = ev.t, name = ev.name, hand = if ev.hand then SWAP[ev.hand] else nil }
		end
		events = e
	end
	local copy = table.clone(clip)
	copy.tracks = tracks
	copy.show = show
	copy.events = events
	return copy
end

local CLIPS: { [string]: Clip } = table.clone(ViewmodelAnims.Clips)
for name, source in ViewmodelAnims.Mirrors do
	CLIPS[name] = mirrorClip(ViewmodelAnims.Clips[source])
end
local MIRRORED: { [string]: Clip } = {}
local function getClip(name: string, mirror: boolean?): Clip?
	local clip = CLIPS[name]
	if not clip or not mirror then
		return clip
	end
	local m = MIRRORED[name]
	if not m then
		m = mirrorClip(clip)
		MIRRORED[name] = m
	end
	return m
end

-- Аниматор --------------------------------------------------------------------------------------------
local ViewmodelAnimator = {}
ViewmodelAnimator.__index = ViewmodelAnimator

export type EventCallback = (name: string, hand: string?, clip: string) -> ()

export type ViewmodelAnimator = typeof(setmetatable(
	{} :: {
		rig: ViewmodelRig.Rig,
		folder: Instance?,
		tracks: { [string]: AnimationTrack },
		active: { [string]: Active },
		scale: number,
		loaded: { R: boolean, L: boolean }, -- есть ли нож в руке (после последнего броска — нет)
		listeners: { EventCallback },
	},
	ViewmodelAnimator
))

function ViewmodelAnimator.new(rig: ViewmodelRig.Rig): ViewmodelAnimator
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local anims = assets and assets:FindFirstChild("Anims")
	return setmetatable({
		rig = rig,
		folder = anims and anims:FindFirstChild("Viewmodel"),
		tracks = {},
		active = {},
		scale = VM.Scale,
		loaded = { R = true, L = true },
		listeners = {},
	}, ViewmodelAnimator)
end

-- Настоящий трек (если положили Animation с этим именем).
function ViewmodelAnimator._track(self: ViewmodelAnimator, name: string): AnimationTrack?
	local cached = self.tracks[name]
	if cached then
		return cached
	end
	local folder = self.folder
	local anim = folder and folder:FindFirstChild(name)
	if not anim or not anim:IsA("Animation") then
		return nil
	end
	local ok, track = pcall(function()
		return self.rig.animator:LoadAnimation(anim)
	end)
	if not ok then
		warn(`[Viewmodel] не загрузилась анимация {name}: {track}`)
		return nil
	end
	track.Looped = LOOPS[name] == true
	self.tracks[name] = track
	return track
end

-- Есть ли проигрываемая версия (ассет или данные).
function ViewmodelAnimator.hasReal(self: ViewmodelAnimator, name: AnimName): boolean
	return self:_track(name) ~= nil or CLIPS[name] ~= nil
end

function ViewmodelAnimator.onEvent(self: ViewmodelAnimator, callback: EventCallback): () -> ()
	table.insert(self.listeners, callback)
	return function()
		local i = table.find(self.listeners, callback)
		if i then
			table.remove(self.listeners, i)
		end
	end
end

function ViewmodelAnimator.setLoaded(self: ViewmodelAnimator, r: boolean, l: boolean)
	self.loaded.R, self.loaded.L = r, l
end

function ViewmodelAnimator._emit(self: ViewmodelAnimator, a: Active, ev: ViewmodelAnims.Event)
	if ev.hand == "R" or ev.hand == "L" then
		local hand = ev.hand :: string
		if ev.name == "release" and a.clip.empties then
			(self.loaded :: any)[hand] = false
		elseif ev.name == "knife_in_hand" then
			(self.loaded :: any)[hand] = true
		end
	end
	for _, cb in self.listeners do
		task.spawn(cb, ev.name, ev.hand, a.name)
	end
end

-- Проиграть по имени. Возвращает false, если клипа нет.
function ViewmodelAnimator.play(self: ViewmodelAnimator, name: AnimName, options: PlayOptions?): boolean
	local opts: PlayOptions = options or {}
	if CANCELS_INSPECT[name] then
		self:stop("inspect", 0.08)
	end
	local track = self:_track(name)
	if track then
		local speed = opts.speed or 1
		if opts.duration and track.Length > 0 then
			speed = track.Length / opts.duration
		end
		track:Play(opts.fade or VM.AnimFade, 1, speed)
		return true
	end
	local clip = getClip(name, opts.mirror)
	if not clip then
		return false
	end
	local rate = (clip.speed or 1) * (opts.speed or 1)
	local target = opts.duration or MATCH_DURATION[name]
	if target and target > 0 then
		rate = clip.duration / target * (opts.speed or 1)
	end
	local prev = self.active[name]
	if prev and clip.loop and not prev.stopping and prev.clip == clip then
		return true -- цикл уже идёт
	end
	local fadeIn = opts.fade or clip.fadeIn or VM.AnimFade
	self.active[name] = {
		name = name,
		clip = clip,
		time = 0,
		rate = math.max(rate, 1e-3),
		age = 0,
		fadeIn = fadeIn,
		fadeOut = clip.fadeOut or VM.AnimFade,
		firedUpTo = -1,
	}
	-- события в нуле (release) — в тот же кадр, что и бросок
	local a = self.active[name]
	if clip.events then
		for _, ev in clip.events do
			if ev.t <= 0 then
				self:_emit(a, ev)
			end
		end
	end
	a.firedUpTo = 0
	return true
end

function ViewmodelAnimator.stop(self: ViewmodelAnimator, name: AnimName, fade: number?)
	local track = self.tracks[name]
	if track and track.IsPlaying then
		track:Stop(fade or VM.AnimFade)
	end
	local a = self.active[name]
	if a then
		local f = fade or a.fadeOut
		if f <= 0 then
			self.active[name] = nil
		elseif not a.stopping then
			a.stopping = f
			a.fadeOut = f
		end
	end
end

function ViewmodelAnimator.isPlaying(self: ViewmodelAnimator, name: AnimName): boolean
	local track = self.tracks[name]
	local a = self.active[name]
	return (track ~= nil and track.IsPlaying) or (a ~= nil and a.stopping == nil)
end

local function toCFrame(p: Vector3, rDeg: Vector3, posScale: number): CFrame
	return CFrame.new(p * posScale) * CFrame.Angles(math.rad(rDeg.X), math.rad(rDeg.Y), math.rad(rDeg.Z))
end

-- Шаг: время клипов → суставы R15 (C0 = поза × поворот вокруг сустава в осях корня) + корень и ножи.
function ViewmodelAnimator.step(self: ViewmodelAnimator, dt: number, ctx: StepContext?): Frame
	local bobPhase = ctx and ctx.bobPhase or 0
	local bobAmp = ctx and ctx.bobAmp or 0
	local pos: { [string]: Vector3 } = {}
	local rot: { [string]: Vector3 } = {}
	local show = { R = 1, L = 1 }

	for name, a in self.active do
		local clip = a.clip
		a.age += dt
		if clip.sync == "bob" then
			a.time = ((bobPhase % (2 * math.pi)) / (2 * math.pi)) * clip.duration
		else
			a.time += dt * a.rate
		end
		local finished = false
		if clip.loop then
			if clip.sync ~= "bob" then
				a.time %= clip.duration
			end
		elseif a.time >= clip.duration then
			a.time = clip.duration
			finished = true
		end
		-- события (у разовых — по возрастанию времени)
		if clip.events and not clip.loop then
			for _, ev in clip.events do
				if ev.t > a.firedUpTo and ev.t <= a.time then
					self:_emit(a, ev)
				end
			end
			a.firedUpTo = a.time
		end

		local w = if a.fadeIn > 0 then math.min(1, a.age / a.fadeIn) else 1
		w = w * w * (3 - 2 * w)
		if a.stopping then
			a.stopping = math.max(0, (a.stopping :: number) - dt)
			local k = (a.stopping :: number) / math.max(a.fadeOut, 1e-3)
			w *= k * k * (3 - 2 * k)
		end
		if clip.ampByBob then
			w *= math.min(bobAmp, 1.25)
		end

		local t = a.time
		for track, keys in clip.tracks do
			local p = sampleVec(keys, "p", t)
			local r = sampleVec(keys, "r", t)
			if p then
				pos[track] = (pos[track] or Vector3.zero) + p * w
			end
			if r then
				rot[track] = (rot[track] or Vector3.zero) + r * w
			end
		end
		if clip.show then
			for hand, keys in clip.show do
				local v = sampleScalar(keys, t)
				local s = 1 - (1 - v) * math.min(w * 4, 1) -- скрытие ножа не размывается фейдом
				show[hand] = math.min((show :: any)[hand], s)
			end
		end

		if finished or (a.stopping and a.stopping <= 0) then
			self.active[name] = nil
		end
	end

	local rig = self.rig
	for _, joint in JOINTS do
		local motor = rig.joints[joint]
		if motor then
			local p, r = pos[joint], rot[joint]
			local base = rig.baseC0[joint]
			if p or r then
				local offset = toCFrame(p or Vector3.zero, r or Vector3.zero, self.scale)
				local jr = rig.jointRot[joint]
				motor.C0 = base * jr:Inverse() * offset * jr
			else
				motor.C0 = base
			end
		end
	end

	local zero = Vector3.zero
	return {
		root = if pos.Root or rot.Root then toCFrame(pos.Root or zero, rot.Root or zero, 1) else CFrame.identity,
		knifeR = show.R * (if self.loaded.R then 1 else 0),
		knifeL = show.L * (if self.loaded.L then 1 else 0),
		spinR = 0,
		knifeOffsetR = if pos.KnifeR or rot.KnifeR
			then toCFrame(pos.KnifeR or zero, rot.KnifeR or zero, self.scale)
			else CFrame.identity,
		knifeOffsetL = if pos.KnifeL or rot.KnifeL
			then toCFrame(pos.KnifeL or zero, rot.KnifeL or zero, self.scale)
			else CFrame.identity,
	}
end

function ViewmodelAnimator.destroy(self: ViewmodelAnimator)
	for _, track in self.tracks do
		track:Stop(0)
		track:Destroy()
	end
	table.clear(self.tracks)
	table.clear(self.active)
	table.clear(self.listeners)
end

return ViewmodelAnimator
