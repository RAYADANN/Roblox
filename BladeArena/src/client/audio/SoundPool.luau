--!strict
-- Пул голосов звука боя (perf v4 28.11). Раньше CombatAudio создавал новый Sound (+ Attachment для 3D) на каждое
-- событие и уничтожал по таймеру: в замесе 8 ботов — десятки Instance.new/Destroy в секунду и неограниченное
-- число одновременных 3D-голосов. Теперь:
--   * 3D — не больше MAX_3D (16) одновременных голосов, каждый = постоянный Attachment на Terrain + Sound;
--     свободного нет → занимаем самый дальний голос, если новый звук ближе; иначе новый (дальний) не играет;
--   * 2D — не больше MAX_2D (24) голосов в SoundService; свободного нет → занимаем самый старый.
-- Голос «свободен», когда звук доиграл (Ended), его остановили или вышло время entry.length (с затуханием FADE).
-- Таймеры старого запуска не трогают голос после переиспользования (номер поколения gen).
-- Механика только воспроизведения: id, громкость, питч, start/length берутся из SoundDatabase как раньше (configure).

local TweenService = game:GetService("TweenService")

local SoundPool = {}

SoundPool.MAX_3D = 16
SoundPool.MAX_2D = 24
local FADE = 0.08
local NO_LENGTH_TIMEOUT = 6 -- как раньше: звук без length освобождается по Ended или через 6 с

type Voice = {
	sound: Sound,
	att: Attachment?,
	gen: number,
	endsAt: number,
	startedAt: number,
	dist: number,
	tween: Tween?,
}

local voices3D: { Voice } = {}
local voices2D: { Voice } = {}
local stats = { played3D = 0, played2D = 0, stolen = 0, skipped = 0 }

local function newVoice(parent: Instance, is3D: boolean): Voice
	local sound = Instance.new("Sound")
	sound.Name = if is3D then "Voice3D" else "Voice2D"
	local att: Attachment? = nil
	if is3D then
		local a = Instance.new("Attachment")
		a.Name = "BA_SoundVoice"
		a.Parent = parent
		sound.Parent = a
		att = a
	else
		sound.Parent = parent
	end
	local v: Voice = { sound = sound, att = att, gen = 0, endsAt = 0, startedAt = 0, dist = 0, tween = nil }
	sound.Ended:Connect(function()
		v.endsAt = 0
	end)
	return v
end

local function isFree(v: Voice, now: number): boolean
	return now >= v.endsAt or not v.sound.Playing
end

-- Свободный голос, новый (если до лимита) или «жертва»; nil — новый звук не играет.
local function acquire(list: { Voice }, max: number, parent: Instance, is3D: boolean, dist: number): Voice?
	local now = os.clock()
	local victim: Voice? = nil
	for _, v in list do
		if isFree(v, now) then
			return v
		end
		if victim == nil then
			victim = v
		elseif is3D then
			if v.dist > (victim :: Voice).dist then
				victim = v
			end
		elseif v.startedAt < (victim :: Voice).startedAt then
			victim = v
		end
	end
	if #list < max then
		local v = newVoice(parent, is3D)
		table.insert(list, v)
		return v
	end
	if victim and (not is3D or victim.dist > dist) then
		stats.stolen += 1
		return victim
	end
	stats.skipped += 1
	return nil
end

-- configure(sound) — выставить SoundId/Volume/PlaybackSpeed/TimePosition (как раньше в CombatAudio).
local function start(v: Voice, group: SoundGroup, length: number?, configure: (Sound) -> ())
	v.gen += 1
	local gen = v.gen
	if v.tween then
		v.tween:Cancel()
		v.tween = nil
	end
	local sound = v.sound
	sound:Stop()
	configure(sound)
	sound.SoundGroup = group
	sound:Play()
	local now = os.clock()
	v.startedAt = now
	if length then
		v.endsAt = now + length
		task.delay(math.max(0, length - FADE), function()
			if v.gen == gen then
				local tw = TweenService:Create(sound, TweenInfo.new(FADE), { Volume = 0 })
				v.tween = tw
				tw:Play()
			end
		end)
		task.delay(length, function()
			if v.gen == gen then
				sound:Stop()
				v.endsAt = 0
			end
		end)
	else
		v.endsAt = now + NO_LENGTH_TIMEOUT
	end
end

function SoundPool.play2D(parent: Instance, group: SoundGroup, length: number?, configure: (Sound) -> ()): boolean
	local v = acquire(voices2D, SoundPool.MAX_2D, parent, false, 0)
	if not v then
		return false
	end
	v.dist = 0
	start(v, group, length, configure)
	stats.played2D += 1
	return true
end

-- dist — расстояние до камеры (для выбора, кого вытеснить); configure должен выставить RollOff-параметры.
function SoundPool.play3D(parent: Instance, position: Vector3, dist: number, group: SoundGroup, length: number?, configure: (Sound) -> ()): boolean
	local v = acquire(voices3D, SoundPool.MAX_3D, parent, true, dist)
	if not v then
		return false
	end
	local att = v.att :: Attachment
	if att.Parent ~= parent then
		att.Parent = parent
	end
	att.WorldPosition = position
	v.dist = dist
	start(v, group, length, configure)
	stats.played3D += 1
	return true
end

-- Сейчас звучит (для замеров/отладки).
function SoundPool.active(): (number, number)
	local now = os.clock()
	local a3, a2 = 0, 0
	for _, v in voices3D do
		if not isFree(v, now) then
			a3 += 1
		end
	end
	for _, v in voices2D do
		if not isFree(v, now) then
			a2 += 1
		end
	end
	return a3, a2
end

function SoundPool.stats(): { [string]: number }
	return {
		played3D = stats.played3D,
		played2D = stats.played2D,
		stolen = stats.stolen,
		skipped = stats.skipped,
		voices3D = #voices3D,
		voices2D = #voices2D,
	}
end

return SoundPool
