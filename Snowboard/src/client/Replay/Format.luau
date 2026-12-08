--!strict
-- Replay.Format: sample layout of the replay buffer (one fixed-size record per sample).
--   t f32 | anchor (HRP) position f32×3 | per part: offset from anchor i16×3 (1/100 stud, ±327) + quaternion i16×4
--   | board position f32×3 + quaternion i16×4 | flags u8 (bit0 = board visible)
local Format = {}

Format.Parts = {
	"HumanoidRootPart", "LowerTorso", "UpperTorso", "Head",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}
Format.NP = #Format.Parts
Format.Index = {} :: { [string]: number }
for i, n in Format.Parts do
	Format.Index[n] = i
end
Format.Focus = 3 -- UpperTorso: what the cameras look at

local PART = 14
local O_ANCHOR = 4
local O_PARTS = 16
local O_BOARD = O_PARTS + Format.NP * PART
local O_FLAGS = O_BOARD + 20
Format.Stride = O_FLAGS + 1
local POS_Q = 100
local Q = 32767

local function quat(cf: CFrame): (number, number, number, number)
	local _, _, _, m00, m01, m02, m10, m11, m12, m20, m21, m22 = cf:GetComponents()
	local tr = m00 + m11 + m22
	if tr > 0 then
		local s = math.sqrt(tr + 1) * 2
		return (m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, 0.25 * s
	elseif m00 > m11 and m00 > m22 then
		local s = math.sqrt(1 + m00 - m11 - m22) * 2
		return 0.25 * s, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s
	elseif m11 > m22 then
		local s = math.sqrt(1 + m11 - m00 - m22) * 2
		return (m01 + m10) / s, 0.25 * s, (m12 + m21) / s, (m02 - m20) / s
	end
	local s = math.sqrt(1 + m22 - m00 - m11) * 2
	return (m02 + m20) / s, (m12 + m21) / s, 0.25 * s, (m10 - m01) / s
end

local function q16(v: number): number
	return math.round(math.clamp(v, -1, 1) * Q)
end

local function writeQuat(b: buffer, o: number, cf: CFrame)
	local x, y, z, w = quat(cf)
	buffer.writei16(b, o, q16(x))
	buffer.writei16(b, o + 2, q16(y))
	buffer.writei16(b, o + 4, q16(z))
	buffer.writei16(b, o + 6, q16(w))
end

local function readCf(b: buffer, o: number, x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z, buffer.readi16(b, o) / Q, buffer.readi16(b, o + 2) / Q, buffer.readi16(b, o + 4) / Q,
		buffer.readi16(b, o + 6) / Q)
end

-- parts: CFrame per Format.Parts (nil = missing → stored as the anchor); board: CFrame or nil (hidden)
function Format.Write(b: buffer, i: number, t: number, parts: { CFrame? }, board: CFrame?)
	local o = i * Format.Stride
	local anchor = parts[1] or CFrame.identity
	local ap = anchor.Position
	buffer.writef32(b, o, t)
	buffer.writef32(b, o + O_ANCHOR, ap.X)
	buffer.writef32(b, o + O_ANCHOR + 4, ap.Y)
	buffer.writef32(b, o + O_ANCHOR + 8, ap.Z)
	for k = 1, Format.NP do
		local cf = parts[k] or anchor
		local d = (cf.Position - ap) * POS_Q
		local po = o + O_PARTS + (k - 1) * PART
		buffer.writei16(b, po, math.round(math.clamp(d.X, -Q, Q)))
		buffer.writei16(b, po + 2, math.round(math.clamp(d.Y, -Q, Q)))
		buffer.writei16(b, po + 4, math.round(math.clamp(d.Z, -Q, Q)))
		writeQuat(b, po + 6, cf)
	end
	local bo = o + O_BOARD
	local bcf = board or anchor
	local bp = bcf.Position
	buffer.writef32(b, bo, bp.X)
	buffer.writef32(b, bo + 4, bp.Y)
	buffer.writef32(b, bo + 8, bp.Z)
	writeQuat(b, bo + 12, bcf)
	buffer.writeu8(b, o + O_FLAGS, if board then 1 else 0)
end

function Format.Time(b: buffer, i: number): number
	return buffer.readf32(b, i * Format.Stride)
end

function Format.Anchor(b: buffer, i: number): Vector3
	local o = i * Format.Stride + O_ANCHOR
	return Vector3.new(buffer.readf32(b, o), buffer.readf32(b, o + 4), buffer.readf32(b, o + 8))
end

-- part k (1..NP) of sample i
function Format.Part(b: buffer, i: number, k: number): CFrame
	local o = i * Format.Stride
	local ax, ay, az = buffer.readf32(b, o + O_ANCHOR), buffer.readf32(b, o + O_ANCHOR + 4), buffer.readf32(b, o + O_ANCHOR + 8)
	local po = o + O_PARTS + (k - 1) * PART
	return readCf(b, po + 6, ax + buffer.readi16(b, po) / POS_Q, ay + buffer.readi16(b, po + 2) / POS_Q,
		az + buffer.readi16(b, po + 4) / POS_Q)
end

function Format.Board(b: buffer, i: number): (CFrame, boolean)
	local o = i * Format.Stride
	local bo = o + O_BOARD
	local cf = readCf(b, bo + 12, buffer.readf32(b, bo), buffer.readf32(b, bo + 4), buffer.readf32(b, bo + 8))
	return cf, buffer.readu8(b, o + O_FLAGS) % 2 == 1
end

-- position of part k at sample i (cheap: no rotation)
function Format.PartPos(b: buffer, i: number, k: number): Vector3
	local o = i * Format.Stride
	local po = o + O_PARTS + (k - 1) * PART
	return Vector3.new(
		buffer.readf32(b, o + O_ANCHOR) + buffer.readi16(b, po) / POS_Q,
		buffer.readf32(b, o + O_ANCHOR + 4) + buffer.readi16(b, po + 2) / POS_Q,
		buffer.readf32(b, o + O_ANCHOR + 8) + buffer.readi16(b, po + 4) / POS_Q
	)
end

-- binary search: last sample with time ≤ t (0..count-1)
function Format.Find(b: buffer, count: number, t: number): number
	local lo, hi = 0, count - 1
	if hi <= 0 or t <= Format.Time(b, 0) then
		return 0
	end
	if t >= Format.Time(b, hi) then
		return hi
	end
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if Format.Time(b, mid) <= t then
			lo = mid
		else
			hi = mid
		end
	end
	return lo
end

return Format
