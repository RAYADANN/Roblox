--!nonstrict
-- FxTemplate (owner: vfx) — plays READY VFX templates built in Studio (ReplicatedStorage.Assets.Vfx.V5.<Card>.<Event>).
-- All look + timing live on the template (edit it by hand in Studio); code only clones, positions, emits and cleans up.
--
-- Template = Model/Folder. Children:
--   Attachment            attrs: Anchor ("Point" | "Floor", default Point), Offset (Vector3), ScaleWithRadius (bool),
--                                 Rot (Vector3 degrees, extra rotation after Offset; vfx batch 1)
--     ParticleEmitter     attrs: EmitCount (n, burst), EmitDelay (s, -1 = at the end of `duration`), EmitDuration (s, Enabled for that long;
--                                 -1 = for the event's `duration` param, absent + no EmitCount = until handle:Stop()),
--                                 LifetimeFromParam (bool: Lifetime = duration param + LifetimePad)
--     PointLight          attrs: Delay, Duration (-1 = param), FadeIn (bool: ramps 0 → Brightness), ScaleWithRadius
--   MeshPart / BasePart   attrs: Anchor, Offset, ScaleWithRadius (X/Z × radius scale), Delay, Duration (-1 = param),
--                                 StartSize, EndSize (Vector3), StartTransparency, EndTransparency, FadeOut (s, after
--                                 Duration + Hold), Spin (deg over Duration), Rise (studs over Duration), Style (EasingStyle name),
--                                 Hold (s, -1 = param; wait before FadeOut), RandomYaw (false = keep the template's yaw),
--                                 Rot (Vector3 deg), ScaleUniform (bool: Size and Offset x scale on all axes - kart auras)
--   Trail                 used by code (attachments set by the caller)
-- Event params: cf (CFrame at the hit point), opts = { floor = Vector3?, scale = number?, duration = number?, parent = Instance?,
--   follow = (() -> Vector3?)? }  follow (coder-combat 04.11, homing SkyHammer): world offset added every frame to the
--   whole effect (parts then tween only Size/Transparency, Spin/Rise ignored); nil from it = keep the last offset.
-- Preview in Edit: require(ReplicatedStorage.Shared.FxTemplate).preview("SkyHammer", "Slam") — plays on _VfxLibStage.
-- workspace attribute FxPreviewFreeze = N freezes the effect N s after start (for screenshots).
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = {}

local function scaleSeq(seq: NumberSequence, k: number): NumberSequence
	local kp = {}
	for _, p in seq.Keypoints do table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end
	return NumberSequence.new(kp)
end

local function freezeAt(): number?
	local f = workspace:GetAttribute("FxPreviewFreeze")
	return type(f) == "number" and f or nil
end

function M.get(card: string, event: string): Instance?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	local v = a and a:FindFirstChild("Vfx")
	local v5 = v and v:FindFirstChild("V5")
	local c = v5 and v5:FindFirstChild(card)
	return c and c:FindFirstChild(event)
end

-- Runtime folder (vfx-integrator 04.11). Play: a fresh folder "FxRuntime" (attribute FxLive) owned by this machine;
-- copies of Edit preview folders saved into the place (stale "FxRuntime" / "_VfxPreviewRuntime") are destroyed
-- locally, so FindFirstChild("FxRuntime") (raycast ignore lists) always finds the live one.
-- Edit (preview loops): "_VfxPreviewRuntime" — never used in Play. Fx.luau and FxCards use the same folder.
local PREVIEW_RUNTIME = "_VfxPreviewRuntime"
M.PREVIEW_RUNTIME = PREVIEW_RUNTIME
local runtime: Folder? = nil
local function isStale(c: Instance): boolean
	return (c.Name == "FxRuntime" and c:GetAttribute("FxLive") ~= true) or c.Name == PREVIEW_RUNTIME
end
local staleWatch = false
function M.cleanStale()
	if not RunService:IsRunning() then return end
	for _, c in workspace:GetChildren() do
		if isStale(c) then pcall(c.Destroy, c) end
	end
	if not staleWatch then
		staleWatch = true
		workspace.ChildAdded:Connect(function(c)
			if isStale(c) then task.defer(function() pcall(c.Destroy, c) end) end
		end)
	end
end
local function runtimeFolder(): Folder
	if runtime and runtime.Parent then return runtime end
	if RunService:IsRunning() then
		M.cleanStale()
		local f = Instance.new("Folder")
		f.Name = "FxRuntime"
		f:SetAttribute("FxLive", true)
		f.Parent = workspace
		runtime = f
	else
		local f = workspace:FindFirstChild(PREVIEW_RUNTIME) or Instance.new("Folder")
		f.Name = PREVIEW_RUNTIME
		f.Parent = workspace
		runtime = f
	end
	return runtime :: Folder
end
M.runtimeFolder = runtimeFolder

local function param(v, dur)
	if v == -1 then return dur or 0.5 end
	return v
end

-- returns handle { Stop = fn, Root = Folder, Parts = {[name]=instance} }
function M.play(tpl: Instance?, cf: CFrame, opts)
	if not tpl then return nil end
	opts = opts or {}
	local k = opts.scale or 1
	local dur = opts.duration
	local floor = opts.floor or cf.Position
	local freeze = freezeAt()
	local tweens, emitters, maxT = {}, {}, 0.2
	local spawned = {}
	local h = { Parts = {} }
	local follow = opts.follow
	local followers = {} -- { inst, baseCF } moved by `follow`

	local function anchorCF(inst: Instance): CFrame
		local base = (inst:GetAttribute("Anchor") == "Floor") and (CFrame.new(floor) * cf.Rotation) or cf
		local off = inst:GetAttribute("Offset")
		if typeof(off) == "Vector3" then base = base * CFrame.new(inst:GetAttribute("ScaleUniform") and off * k or off) end
		local rot = inst:GetAttribute("Rot")
		if typeof(rot) == "Vector3" then base = base * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z)) end
		return base
	end
	local function tw(inst, t, style, props)
		local x = TweenService:Create(inst, TweenInfo.new(t, style, Enum.EasingDirection.Out), props)
		x:Play()
		table.insert(tweens, x)
		return x
	end

	for _, src in tpl:GetChildren() do
		if src:IsA("Attachment") then
			local a = src:Clone()
			local scaled = a:GetAttribute("ScaleWithRadius") == true
			a.Parent = opts.parent or workspace.Terrain
			if opts.parent and opts.parent:IsA("BasePart") then a.Position = (a:GetAttribute("Offset") or Vector3.zero) else
				a.WorldCFrame = anchorCF(a)
				if follow then table.insert(followers, { a, a.WorldCFrame }) end
			end
			table.insert(spawned, a)
			h.Parts[a.Name] = a
			for _, e in a:GetChildren() do
				if e:IsA("ParticleEmitter") then
					table.insert(emitters, e)
					e.Enabled = false
					if scaled and k ~= 1 then e.Size = scaleSeq(e.Size, k) end
					if e:GetAttribute("LifetimeFromParam") then e.Lifetime = NumberRange.new((dur or 0.5) + (e:GetAttribute("LifetimePad") or 0)) end
					local delay = param(e:GetAttribute("EmitDelay") or 0, dur)
					local count = e:GetAttribute("EmitCount")
					local on = e:GetAttribute("EmitDuration")
					if on then on = param(on, dur) end
					maxT = math.max(maxT, delay + (on or 0) + e.Lifetime.Max)
					local function fire()
						if not e.Parent then return end
						if count and count > 0 then e:Emit(count) end
						if on and on > 0 then
							e.Enabled = true
							task.delay(on, function() e.Enabled = false end)
						elseif not count and not on then
							e.Enabled = true -- continuous until Stop
							maxT = math.huge
						end
					end
					if delay > 0 then task.delay(delay, fire) else fire() end
				elseif e:IsA("PointLight") then
					local b = e.Brightness
					local d = param(e:GetAttribute("Duration") or 0.5, dur)
					local delay = e:GetAttribute("Delay") or 0
					if scaled then e.Range = math.min(e.Range * k, 60) end
					maxT = math.max(maxT, delay + d)
					if e:GetAttribute("FadeIn") then
						e.Brightness = 0
						task.delay(delay, function() if e.Parent then tw(e, d, Enum.EasingStyle.Quad, { Brightness = b }) end end)
					elseif d > 0 then
						e.Enabled = delay <= 0
						task.delay(delay, function()
							if not e.Parent then return end
							e.Enabled = true
							tw(e, d, Enum.EasingStyle.Quad, { Brightness = 0 })
						end)
					end
				end
			end
		elseif src:IsA("BasePart") then
			local p = src:Clone()
			local scaled = p:GetAttribute("ScaleWithRadius") == true
			local function sz(v: Vector3?): Vector3
				v = v or p.Size
				if p:GetAttribute("ScaleUniform") then return v * k end
				return scaled and Vector3.new(v.X * k, v.Y, v.Z * k) or v
			end
			local delay = p:GetAttribute("Delay") or 0
			local d = param(p:GetAttribute("Duration") or 0.4, dur)
			local fade = p:GetAttribute("FadeOut") or 0
			local hold = param(p:GetAttribute("Hold") or 0, dur)
			local style = Enum.EasingStyle[p:GetAttribute("Style") or "Quint"] or Enum.EasingStyle.Quint
			local yaw = p:GetAttribute("RandomYaw") == false and 0 or math.random() * math.pi * 2
			local base = anchorCF(p) * CFrame.Angles(0, yaw, 0)
			local endCF = base * CFrame.new(0, p:GetAttribute("Rise") or 0, 0) * CFrame.Angles(0, math.rad(p:GetAttribute("Spin") or 0), 0)
			local t0 = p:GetAttribute("StartTransparency")
			local t1 = p:GetAttribute("EndTransparency")
			p.Size = sz(p:GetAttribute("StartSize"))
			p.CFrame = base
			p.Transparency = delay > 0 and 1 or (t0 or p.Transparency)
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.Parent = runtimeFolder()
			if follow then table.insert(followers, { p, base }) end
			table.insert(spawned, p)
			h.Parts[p.Name] = p
			maxT = math.max(maxT, delay + d + hold + fade)
			task.delay(delay, function()
				if not p.Parent then return end
				if t0 then p.Transparency = t0 end
				if follow then tw(p, d, style, { Size = sz(p:GetAttribute("EndSize")) })
				else tw(p, d, style, { Size = sz(p:GetAttribute("EndSize")), CFrame = endCF }) end
				if t1 then tw(p, d, Enum.EasingStyle.Quad, { Transparency = t1 }) end
				if fade > 0 then
					task.delay(d + hold, function()
						if p.Parent and not (freeze and h.Frozen) then tw(p, fade, Enum.EasingStyle.Quad, { Transparency = 1 }) end
					end)
				end
			end)
		end
	end

	if follow and #followers > 0 then
		local off = Vector3.zero
		local conn
		conn = (RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat):Connect(function()
			local o = follow()
			if typeof(o) == "Vector3" then off = o end
			local alive = false
			for _, f in followers do
				local inst = f[1]
				if inst.Parent then
					alive = true
					if inst:IsA("Attachment") then inst.WorldCFrame = f[2] + off else inst.CFrame = f[2] + off end
				end
			end
			if not alive then conn:Disconnect() end
		end)
		h.FollowConn = conn
	end

	local function cleanup(after: number)
		for _, x in spawned do Debris:AddItem(x, after) end
	end
	function h.Stop(linger: number?)
		for _, e in emitters do e.Enabled = false end
		local life = 0
		for _, e in emitters do life = math.max(life, e.Lifetime.Max) end
		if not freeze then cleanup((linger or 0) + life + 0.2) end
	end

	if freeze then
		task.delay(freeze, function()
			h.Frozen = true
			for _, e in emitters do if e.Parent then e.TimeScale = 0 end end
			for _, x in tweens do x:Cancel() end
		end)
	elseif maxT < math.huge then
		cleanup(maxT + 0.3)
	end
	return h
end

-- Edit-mode preview on the lead's stage (or at `at`)
function M.preview(card: string, event: string, at: Vector3?, opts)
	local tpl = M.get(card, event)
	if not tpl then return "no template " .. card .. "." .. event end
	local stage = workspace:FindFirstChild("_VfxLibStage")
	local mark = stage and stage:FindFirstChild("V5_" .. card .. "_" .. event)
	local p = at or (mark and mark.Position + Vector3.new(0, 0.5, 0)) or Vector3.new(8000, 1, 200)
	opts = opts or {}
	opts.floor = opts.floor or p
	opts.scale = opts.scale or tpl:GetAttribute("PreviewScale")
	opts.duration = opts.duration or tpl:GetAttribute("PreviewDuration")
	M.play(tpl, CFrame.new(p + Vector3.new(0, tpl:GetAttribute("PreviewHeight") or 0, 0)), opts)
	return "played " .. card .. "." .. event
end

return M
