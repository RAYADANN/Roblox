--!strict
-- Sfx (sound v2): проигрыватель из SfxConfig. Play — 2D (для своего игрока), PlayAt — 3D у части/в точке мира.
-- Variants + случайный pitch; Start/Dur — окно из длинной записи. Петля — Sfx.Hold(key, seconds): держится, пока
-- вызов повторяют (дорожка), затем плавно гаснет.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SfxConfig"))
local Groups = require(script.Parent.Groups)

local Sfx = {}

export type Opts = { volume: number?, pitch: number? }

local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "Sfx"

local function make(key: string, opts: Opts?): (Sound?, Cfg.SfxDef?)
	local d = Cfg[key]
	if not d or d.Asset == "" then
		return nil, nil
	end
	local o: Opts = opts or {}
	local s = Instance.new("Sound")
	local vars = d.Variants
	s.SoundId = if vars and #vars > 0 then vars[rng:NextInteger(1, #vars)] else d.Asset
	s.Volume = d.Volume * (o.volume or 1)
	local j = d.PitchJitter or 0
	s.PlaybackSpeed = (d.Pitch or 1) * (o.pitch or 1) * (1 + rng:NextNumber(-j, j))
	s.SoundGroup = Groups.ByName(d.Group)
	s.Looped = d.Loop == true
	if d.Start then
		s.TimePosition = d.Start
	end
	return s, d
end

local function finish(s: Sound, d: Cfg.SfxDef)
	local dur = d.Dur
	if dur then -- хвост гасим за 0.05 с
		task.delay(math.max(dur - 0.05, 0.02), function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(0.05), { Volume = 0 }):Play()
				task.delay(0.06, function()
					if s.Parent then
						s:Destroy()
					end
				end)
			end
		end)
	end
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(12, function() -- страховка, если Ended не пришёл
		if s.Parent then
			s:Destroy()
		end
	end)
end

function Sfx.Play(key: string, opts: Opts?): Sound?
	local s, d = make(key, opts)
	if not s or not d then
		return nil
	end
	s.Parent = folder
	s:Play()
	finish(s, d)
	return s
end

-- 3D: at — часть (звук едет с ней) или позиция в мире (временная невидимая часть).
function Sfx.PlayAt(key: string, at: BasePart | Vector3, opts: Opts?, maxDist: number?): Sound?
	local s, d = make(key, opts)
	if not s or not d then
		return nil
	end
	local parent: Instance
	if typeof(at) == "Vector3" then
		local p = Instance.new("Part")
		p.Name = "SfxEmitter"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.one
		p.Position = at
		p.Parent = workspace
		s.Ended:Once(function()
			p:Destroy()
		end)
		task.delay(12, function()
			if p.Parent then
				p:Destroy()
			end
		end)
		parent = p
	else
		parent = at
	end
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = maxDist or 160
	s.Parent = parent
	s:Play()
	finish(s, d)
	return s
end

-- ── петли с удержанием ──────────────────────────────────────────────────────────────────────────────────
type Loop = { Sound: Sound, Target: number, Level: number, Until: number, Base: number }
local loops: { [string]: Loop } = {}
local RATE_UP, RATE_DOWN = 1 / 0.25, 1 / 0.6 -- уровень в секунду: набор / затухание

function Sfx.Hold(key: string, seconds: number, vol: number?)
	local l = loops[key]
	if not l then
		local s, d = make(key, nil)
		if not s or not d then
			return
		end
		s.Volume = 0
		s.Parent = folder
		l = { Sound = s, Target = 1, Level = 0, Until = 0, Base = d.Volume }
		loops[key] = l
	end
	local loop = l :: Loop
	loop.Until = os.clock() + seconds
	loop.Target = vol or 1
	if not loop.Sound.IsPlaying then
		loop.Sound:Play()
	end
end

function Sfx.Start()
	folder.Parent = workspace
	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()
		for key, l in loops do
			local want = if now < l.Until then l.Target else 0
			if want > l.Level then
				l.Level = math.min(want, l.Level + dt * RATE_UP)
			else
				l.Level = math.max(want, l.Level - dt * RATE_DOWN)
			end
			l.Sound.Volume = l.Base * l.Level
			if l.Level <= 0 and want == 0 then
				l.Sound:Destroy()
				loops[key] = nil
			end
		end
	end)
end

return Sfx
