--!strict
-- Anim.Player (coder-tricks v5, GDD §3-ter «Анимация»): our own key-pose player for the procedural R15 rider — no
-- uploaded assets. A pose is a table of named channels (see Anim/Library header: bike offset, pelvis, body, chest,
-- head, feet, hand grips, arms); Rider turns the channels into joints (IK keeps hands on the bike, feet in the
-- bindings). The player:
--   * layers (air / spin / fold / open / grab / uber / land / wind / press) — each a stack of clip instances; a new
--     clip on a layer cross-fades from the old one; a layer has its own weight (SetWeight, smoothed);
--   * clips = key poses with per-segment easing: Linear, Smooth, In, Out, InBack (anticipation), OutBack (overshoot);
--     time runs by itself (Speed) or is set from outside (SetTime: an Uber follows its progress);
--   * Blend: a second pose mixed in by an amount (grab → tweak);
--   * Sign: channels listed in clip.Signed are multiplied by it (spin direction, which way to wind up);
--   * the sum of all layers goes through per-channel springs (under-damped for the arms = follow-through, stiff
--     for the bike and the grips so the hand stays on the edge). Angle channels in WRAP spring the short way.

local Player = {}
Player.__index = Player

export type Pose = { [string]: number }
export type Key = { T: number, P: Pose, Ease: string? }
export type Clip = { Name: string?, Len: number, Keys: { Key }, Loop: boolean?, Signed: { [string]: boolean }? }

type Inst = {
	Clip: Clip,
	T: number,
	W: number,
	Target: number,
	Rate: number, -- weight change per second
	Speed: number,
	Manual: boolean,
	Sign: number,
	Scale: number,
	Blend: Pose?,
	BlendA: number,
}
type Layer = { Insts: { Inst }, W: number, WTarget: number, WRate: number }
type Spring = { x: number, v: number }

export type Player = typeof(setmetatable(
	{} :: { Layers: { [string]: Layer }, Springs: { [string]: Spring }, Out: Pose, Target: Pose },
	Player
))

-- angle channels (°): springs take the short way round, values wrap to (−180, 180]
local WRAP: { [string]: boolean } = { BodyPitch = true, BodyRoll = true, BodyYaw = true, BSpinX = true, BSpinY = true }

-- spring groups: k (1/s²) and ζ. Arms loose (overshoot = follow-through), bike / grips stiff, body in between.
local GROUP: { [string]: { k: number, z: number } } = {
	B = { k = 650, z = 0.8 },
	Grip = { k = 1100, z = 0.95 },
	Arm = { k = 190, z = 0.42 },
	Body = { k = 320, z = 0.62 },
	Legs = { k = 480, z = 0.72 },
}
local function groupOf(ch: string): { k: number, z: number }
	-- bike v2 channels (Anim/BikeLib): hands on/off the grips stiff, free arms loose, feet like the legs
	if ch == "FGrip" or ch == "RGrip" or string.match(ch, "^[FR]G[xyz]$") or string.match(ch, "^[LR]Off$")
		or string.match(ch, "^[LR]Seat$") then
		return GROUP.Grip
	elseif string.sub(ch, 1, 1) == "B" and ch ~= "BodyPitch" and ch ~= "BodyRoll" and ch ~= "BodyYaw" then
		return GROUP.B
	elseif string.match(ch, "^[FRL][SA][hb]$") or string.match(ch, "^[FRL]El$") then
		return GROUP.Arm
	elseif ch == "Knees" or ch == "FeetFree" or string.match(ch, "^[FRL]F[xyz]$") or string.match(ch, "^[LR]Free$")
		or string.match(ch, "^[LR]Bar$") then
		return GROUP.Legs
	end
	return GROUP.Body
end

local function wrap(a: number): number
	a = (a + 180) % 360 - 180
	return if a == -180 then 180 else a
end

-- Easing u (0..1) → 0..1 (Back overshoots / undershoots on purpose).
local BACK = 1.70158
local EASE: { [string]: (number) -> number } = {
	Linear = function(u)
		return u
	end,
	Smooth = function(u)
		return u * u * (3 - 2 * u)
	end,
	In = function(u)
		return u * u * u
	end,
	Out = function(u)
		local v = 1 - u
		return 1 - v * v * v
	end,
	InBack = function(u)
		return u * u * ((BACK + 1) * u - BACK)
	end,
	OutBack = function(u)
		local v = u - 1
		return 1 + v * v * ((BACK + 1) * v + BACK)
	end,
}
Player.Ease = EASE

function Player.new(): Player
	return setmetatable({ Layers = {}, Springs = {}, Out = {}, Target = {} }, Player)
end

-- Pose of a clip at time t (keys sorted by T; channels missing in a key are 0 = neutral).
function Player.Sample(clip: Clip, t: number): Pose
	local keys = clip.Keys
	local n = #keys
	if clip.Loop and clip.Len > 0 then
		t = t % clip.Len
	end
	if t <= keys[1].T or n == 1 then
		return keys[1].P
	elseif t >= keys[n].T then
		return keys[n].P
	end
	local i = 1
	while keys[i + 1].T < t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local u = (t - a.T) / math.max(b.T - a.T, 1e-4)
	u = (EASE[b.Ease or "Smooth"] or EASE.Smooth)(u)
	local out: Pose = {}
	for ch, va in a.P do
		out[ch] = va + ((b.P[ch] or 0) - va) * u
	end
	for ch, vb in b.P do
		if a.P[ch] == nil then
			out[ch] = vb * u
		end
	end
	return out
end

local function layer(self: Player, name: string): Layer
	local l = self.Layers[name]
	if not l then
		l = { Insts = {}, W = 1, WTarget = 1, WRate = 12 }
		self.Layers[name] = l
	end
	return l
end

export type PlayOpts = { Fade: number?, Speed: number?, Restart: boolean?, Manual: boolean?, Sign: number?, Scale: number? }

-- Plays a clip on a layer (cross-fade from what was there). Same clip already on top = only the options update.
function Player.Play(self: Player, layerName: string, clip: Clip, opts: PlayOpts?)
	local o = opts or {}
	local l = layer(self, layerName)
	local top = l.Insts[#l.Insts]
	if top and top.Clip == clip and top.Target > 0 and not o.Restart then
		top.Sign = o.Sign or top.Sign
		top.Scale = o.Scale or top.Scale
		return
	end
	local fade = o.Fade or 0.1
	for _, inst in l.Insts do
		inst.Target = 0
		inst.Rate = 1 / math.max(fade, 1e-3)
	end
	table.insert(l.Insts, {
		Clip = clip, T = 0, W = if fade <= 0 then 1 else 0, Target = 1, Rate = 1 / math.max(fade, 1e-3),
		Speed = o.Speed or 1, Manual = o.Manual == true, Sign = o.Sign or 1, Scale = o.Scale or 1, Blend = nil, BlendA = 0,
	})
end

function Player.Stop(self: Player, layerName: string, fade: number?)
	local l = self.Layers[layerName]
	if not l then
		return
	end
	for _, inst in l.Insts do
		inst.Target = 0
		inst.Rate = 1 / math.max(fade or 0.12, 1e-3)
	end
end

function Player.Playing(self: Player, layerName: string): Clip?
	local l = self.Layers[layerName]
	local top = l and l.Insts[#l.Insts]
	return if top and top.Target > 0 then top.Clip else nil
end

-- Time of the top clip (manual clips: an Uber follows its progress).
function Player.SetTime(self: Player, layerName: string, t: number)
	local l = self.Layers[layerName]
	local top = l and l.Insts[#l.Insts]
	if top then
		top.T = t
	end
end

-- Second pose mixed into the top clip by `amount` 0..1 (grab → tweak).
function Player.SetBlend(self: Player, layerName: string, pose: Pose?, amount: number)
	local l = self.Layers[layerName]
	local top = l and l.Insts[#l.Insts]
	if top then
		top.Blend, top.BlendA = pose, math.clamp(amount, 0, 1)
	end
end

function Player.SetSign(self: Player, layerName: string, sign: number)
	local l = self.Layers[layerName]
	local top = l and l.Insts[#l.Insts]
	if top then
		top.Sign = sign
	end
end

-- Layer weight 0..1 (smoothed at `rate` 1/s; nil rate = immediate).
function Player.SetWeight(self: Player, layerName: string, w: number, rate: number?)
	local l = layer(self, layerName)
	l.WTarget = math.clamp(w, 0, 1)
	if rate then
		l.WRate = rate
	else
		l.W = l.WTarget
	end
end

function Player.Clear(self: Player)
	table.clear(self.Layers)
end

local function addPose(target: Pose, p: Pose, w: number, signed: { [string]: boolean }?, sign: number)
	for ch, v in p do
		local s = if signed and signed[ch] then sign else 1
		target[ch] = (target[ch] or 0) + v * w * s
	end
end

-- Advances every layer and returns the sprung channel pose (shared table, read-only for the caller).
function Player.Step(self: Player, dt: number): Pose
	local target = self.Target
	table.clear(target)
	for _, l in self.Layers do
		l.W += (l.WTarget - l.W) * math.min(1, l.WRate * dt)
		local i = 1
		while i <= #l.Insts do
			local inst = l.Insts[i]
			inst.W = if inst.Target > inst.W then math.min(inst.Target, inst.W + inst.Rate * dt)
				else math.max(inst.Target, inst.W - inst.Rate * dt)
			if inst.Target == 0 and inst.W <= 0 then
				table.remove(l.Insts, i)
				continue
			end
			if not inst.Manual then
				inst.T += dt * inst.Speed
			end
			local w = inst.W * l.W * inst.Scale
			if w > 1e-4 then
				local p = Player.Sample(inst.Clip, inst.T)
				local signed = inst.Clip.Signed
				addPose(target, p, w * (1 - inst.BlendA), signed, inst.Sign)
				if inst.Blend and inst.BlendA > 0 then
					addPose(target, inst.Blend, w * inst.BlendA, signed, inst.Sign)
				end
			end
			i += 1
		end
	end
	-- springs (2 sub-steps at 60 fps keep the stiff ones stable)
	local steps = math.clamp(math.ceil(dt * 240), 1, 8)
	local h = dt / steps
	for ch, goal in target do
		if self.Springs[ch] == nil then
			self.Springs[ch] = { x = 0, v = 0 }
		end
	end
	for ch, s in self.Springs do
		local goal = target[ch] or 0
		local g = groupOf(ch)
		local k, d = g.k, 2 * g.z * math.sqrt(g.k)
		local isAngle = WRAP[ch] == true
		for _ = 1, steps do
			local diff = if isAngle then wrap(goal - s.x) else goal - s.x
			s.v += (diff * k - s.v * d) * h
			s.x += s.v * h
		end
		if isAngle then
			s.x = wrap(s.x)
		end
		if goal == 0 and math.abs(s.x) < 1e-3 and math.abs(s.v) < 1e-3 then
			self.Springs[ch] = nil
			self.Out[ch] = nil
		else
			self.Out[ch] = s.x
		end
	end
	return self.Out
end

-- Immediate pose (no springs): Edit-mode previews / screenshots.
function Player.Snap(self: Player)
	for ch, s in self.Springs do
		s.x, s.v = self.Target[ch] or 0, 0
		self.Out[ch] = s.x
	end
end

return Player
