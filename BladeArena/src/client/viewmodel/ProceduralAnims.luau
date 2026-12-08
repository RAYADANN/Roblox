--!strict
-- ВРЕМЕННЫЕ процедурные анимации рук (пока animator не сделал настоящие). Каждая — ключи по суставам
-- стаб-рига (ShoulderR/L, WristR/L) + корень + видимость ножей. Настоящая Animation с тем же именем
-- в ReplicatedStorage.Assets.Anims.Viewmodel автоматически заменяет процедурную.
-- Бросок — «щелчок кистью» в стиле кунаев Jett (GDD §14.2): короткий замах, резкий хлёст кисти, нож срывается.

export type Ease = "linear" | "out" | "in" | "inOut" | "outBack"

-- Ключ: время 0..1, смещение (единицы рук), поворот (градусы X/Y/Z), сглаживание участка ДО этого ключа.
export type Key = { t: number, pos: Vector3, rot: Vector3, ease: Ease? }
export type ScalarKey = { t: number, v: number, ease: Ease? }

export type Clip = {
	duration: number,
	joints: { [string]: { Key } }, -- "Root", "ShoulderR", "WristR", "ShoulderL", "WristL"
	knifeR: { ScalarKey }?, -- видимость ножа 0..1
	knifeL: { ScalarKey }?,
	spinR: { ScalarKey }?, -- вращение ножа в пальцах, градусы (inspect)
}

export type Sample = {
	joints: { [string]: CFrame },
	knifeR: number?,
	knifeL: number?,
	spinR: number?,
}

local ProceduralAnims = {}

local function ease(kind: Ease?, t: number): number
	if kind == "out" then
		local u = 1 - t
		return 1 - u * u * u
	elseif kind == "in" then
		return t * t * t
	elseif kind == "inOut" then
		return -(math.cos(math.pi * t) - 1) / 2
	elseif kind == "outBack" then
		local c1, c3 = 1.70158, 2.70158
		local u = t - 1
		return 1 + c3 * u * u * u + c1 * u * u
	end
	return t
end

local function K(t: number, pos: Vector3, rot: Vector3, e: Ease?): Key
	return { t = t, pos = pos, rot = rot, ease = e }
end

local function S(t: number, v: number, e: Ease?): ScalarKey
	return { t = t, v = v, ease = e }
end

local Z = Vector3.zero

local function toCFrame(pos: Vector3, rot: Vector3): CFrame
	return CFrame.new(pos) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
end

local function sampleKeys(keys: { Key }, t: number): CFrame
	if t <= keys[1].t then
		return toCFrame(keys[1].pos, keys[1].rot)
	end
	for i = 2, #keys do
		local b = keys[i]
		if t <= b.t then
			local a = keys[i - 1]
			local alpha = ease(b.ease, (t - a.t) / math.max(b.t - a.t, 1e-4))
			return toCFrame(a.pos:Lerp(b.pos, alpha), a.rot:Lerp(b.rot, alpha))
		end
	end
	local last = keys[#keys]
	return toCFrame(last.pos, last.rot)
end

local function sampleScalar(keys: { ScalarKey }, t: number): number
	if t <= keys[1].t then
		return keys[1].v
	end
	for i = 2, #keys do
		local b = keys[i]
		if t <= b.t then
			local a = keys[i - 1]
			return a.v + (b.v - a.v) * ease(b.ease, (t - a.t) / math.max(b.t - a.t, 1e-4))
		end
	end
	return keys[#keys].v
end

function ProceduralAnims.sample(clip: Clip, t: number): Sample
	local joints: { [string]: CFrame } = {}
	for name, keys in clip.joints do
		joints[name] = sampleKeys(keys, t)
	end
	return {
		joints = joints,
		knifeR = if clip.knifeR then sampleScalar(clip.knifeR, t) else nil,
		knifeL = if clip.knifeL then sampleScalar(clip.knifeL, t) else nil,
		spinR = if clip.spinR then sampleScalar(clip.spinR, t) else nil,
	}
end

-- Зеркало правой руки на левую: X смещения и повороты Y/Z меняют знак.
local function mirrorKeys(keys: { Key }): { Key }
	local out = {}
	for i, k in keys do
		out[i] = K(k.t, Vector3.new(-k.pos.X, k.pos.Y, k.pos.Z), Vector3.new(k.rot.X, -k.rot.Y, -k.rot.Z), k.ease)
	end
	return out
end

-- Бросок правой: замах (0–18%), хлёст кисти (18–38%), возврат с новым ножом.
local THROW_SHOULDER = {
	K(0, Z, Z),
	K(0.18, Vector3.new(0.03, 0.07, 0.14), Vector3.new(-12, -3, 6), "out"),
	K(0.38, Vector3.new(-0.07, -0.03, -0.24), Vector3.new(9, 7, -5), "out"),
	K(1, Z, Z, "inOut"),
}
local THROW_WRIST = {
	K(0, Z, Z),
	K(0.18, Z, Vector3.new(-40, 0, 4), "out"),
	K(0.38, Z, Vector3.new(46, 0, -6), "out"),
	K(0.62, Z, Vector3.new(10, 0, 0), "out"),
	K(1, Z, Z, "inOut"),
}
local THROW_KNIFE = { S(0, 1), S(0.3, 1), S(0.31, 0), S(0.8, 0), S(1, 1, "out") }

local function reloadArm(side: number): { Key }
	return {
		K(0, Z, Z),
		K(0.22, Vector3.new(0.06 * side, -0.38, 0.22), Vector3.new(-28, 0, 12 * side), "inOut"),
		K(0.5, Vector3.new(0.02 * side, -0.55, 0.32), Vector3.new(-46, 0, 18 * side), "inOut"),
		K(0.72, Vector3.new(0, -0.12, 0.05), Vector3.new(-8, 0, 4 * side), "out"),
		K(1, Z, Z, "outBack"),
	}
end

ProceduralAnims.Clips = {
	throw_R = {
		duration = 0.2,
		joints = { ShoulderR = THROW_SHOULDER, WristR = THROW_WRIST },
		knifeR = THROW_KNIFE,
	},
	throw_L = {
		duration = 0.2,
		joints = { ShoulderL = mirrorKeys(THROW_SHOULDER), WristL = mirrorKeys(THROW_WRIST) },
		knifeL = THROW_KNIFE,
	},
	reload = {
		duration = 1.5,
		joints = { ShoulderR = reloadArm(1), ShoulderL = reloadArm(-1) },
		knifeR = { S(0, 1), S(0.12, 0), S(0.58, 0), S(0.7, 1, "out") },
		knifeL = { S(0, 1), S(0.12, 0), S(0.6, 0), S(0.72, 1, "out") },
	},
	equip = {
		duration = 0.38,
		joints = {
			Root = { K(0, Vector3.new(0, -0.6, 0.25), Vector3.new(-28, 0, 0)), K(1, Z, Z, "outBack") },
		},
	},
	inspect = {
		duration = 2.3,
		joints = {
			ShoulderR = {
				K(0, Z, Z),
				K(0.15, Vector3.new(-0.18, 0.16, 0.12), Vector3.new(12, 24, -12), "inOut"),
				K(0.82, Vector3.new(-0.2, 0.18, 0.1), Vector3.new(14, 28, -10), "inOut"),
				K(1, Z, Z, "inOut"),
			},
			WristR = {
				K(0, Z, Z),
				K(0.15, Z, Vector3.new(0, 0, -20), "inOut"),
				K(0.4, Z, Vector3.new(0, 0, -95), "inOut"),
				K(0.62, Z, Vector3.new(0, 0, 70), "inOut"),
				K(0.82, Z, Vector3.new(0, 0, -10), "inOut"),
				K(1, Z, Z, "inOut"),
			},
		},
		spinR = { S(0, 0), S(0.42, 0), S(0.6, 360, "inOut"), S(1, 360) },
	},
	vault = {
		duration = 0.32,
		joints = {
			ShoulderL = {
				K(0, Z, Z),
				K(0.3, Vector3.new(0.12, -0.38, -0.12), Vector3.new(-42, 0, -12), "out"),
				K(0.65, Vector3.new(0.1, -0.42, 0.05), Vector3.new(-30, 0, -10)),
				K(1, Z, Z, "inOut"),
			},
			ShoulderR = { K(0, Z, Z), K(0.4, Vector3.new(0, 0.08, 0.08), Vector3.new(6, 0, 0), "out"), K(1, Z, Z, "inOut") },
		},
	},
	climb = {
		duration = 0.48,
		joints = {
			ShoulderR = {
				K(0, Z, Z),
				K(0.3, Vector3.new(-0.05, 0.5, -0.12), Vector3.new(58, 0, 0), "out"),
				K(0.75, Vector3.new(0, -0.3, 0.12), Vector3.new(-22, 0, 0), "inOut"),
				K(1, Z, Z, "inOut"),
			},
			ShoulderL = {
				K(0, Z, Z),
				K(0.3, Vector3.new(0.05, 0.5, -0.12), Vector3.new(58, 0, 0), "out"),
				K(0.75, Vector3.new(0, -0.3, 0.12), Vector3.new(-22, 0, 0), "inOut"),
				K(1, Z, Z, "inOut"),
			},
		},
	},
} :: { [string]: Clip }

return ProceduralAnims
