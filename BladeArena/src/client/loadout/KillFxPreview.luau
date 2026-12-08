--!strict
-- Превью Kill FX как в RA: красный блочный манекен в мире прямо перед камерой, в прямоугольнике превью экрана
-- Loadout; эффект проигрывается тем же CombatFx.playKillFx, что и в бою, и повторяется. Только локально.
-- Фон размыт DepthOfField (манекен в фокусе), у остальных вкладок — BlurEffect (LoadoutController).

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local KillFxPreview = {}

local RED = Color3.fromRGB(214, 26, 38)
local HEIGHT = 5.2 -- studs, ноги 2 + торс 2 + голова 1.2
local FILL = 0.88 -- доля высоты прямоугольника превью
local STEP = "BA_LoadoutKillFx"

local CombatFx: any = nil
local dummy: Model? = nil
local active = false
local effect = "Default"
local zoom = 1
local rectPos = Vector2.zero
local rectSize = Vector2.zero
local replayEvery = 3.2
local nextPlay = 0
local dof: DepthOfFieldEffect? = nil
local playToken = 0
local SHOW_AGAIN = 2.0 -- с после старта эффекта: манекен снова виден (пауза перед повтором, как в RA)

local function part(name: string, size: Vector3, offset: Vector3, model: Model, visible: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = RED
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = if visible then 0 else 1
	p.CFrame = CFrame.new(offset)
	p.Parent = model
	return p
end

local function build(): Model
	local m = Instance.new("Model")
	m.Name = "LoadoutKillFxDummy"
	local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 0.4, 0), m, false)
	part("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 0.4, 0), m, true)
	part("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 2.0, 0), m, true)
	part("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 0.4, 0), m, true)
	part("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 0.4, 0), m, true)
	part("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, -1.6, 0), m, true)
	part("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, -1.6, 0), m, true)
	m.PrimaryPart = hrp
	m.WorldPivot = CFrame.new(0, 0, 0) -- центр по высоте
	return m
end

local function distance(cam: Camera): number
	local h = math.max(rectSize.Y, 40) * FILL * zoom
	return HEIGHT * cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * h)
end

local function update()
	local cam = Workspace.CurrentCamera
	local m = dummy
	if not cam or not m or rectSize.X <= 0 then
		return
	end
	local c = rectPos + rectSize / 2
	local ray = cam:ViewportPointToRay(c.X, c.Y)
	local d = distance(cam)
	local pos = ray.Origin + ray.Direction * d
	local camPos = cam.CFrame.Position
	m:PivotTo(CFrame.lookAt(pos, Vector3.new(camPos.X, pos.Y, camPos.Z)))
	local fx = dof
	if fx then
		fx.FocusDistance = d
	end
	if os.clock() >= nextPlay and CombatFx then
		KillFxPreview.replay()
	end
end

function KillFxPreview.setCombatFx(mod: any)
	CombatFx = mod
end

function KillFxPreview.setReplayEvery(seconds: number)
	replayEvery = seconds
end

function KillFxPreview.setRect(pos: Vector2, size: Vector2)
	rectPos, rectSize = pos, size
end

function KillFxPreview.setZoom(value: number)
	zoom = value
end

function KillFxPreview.setEffect(name: string)
	if name ~= effect then
		effect = name
		if active then
			nextPlay = 0 -- новый эффект — сразу
		end
	end
end

function KillFxPreview.replay()
	local m = dummy
	if not m or not CombatFx then
		return
	end
	nextPlay = os.clock() + replayEvery
	playToken += 1
	local token = playToken
	pcall(CombatFx.restoreBody, m)
	pcall(CombatFx.playKillFx, effect, m)
	task.delay(math.min(SHOW_AGAIN, replayEvery - 0.2), function()
		if token == playToken and active then
			pcall(CombatFx.restoreBody, m)
		end
	end)
end

function KillFxPreview.start()
	if active then
		return
	end
	active = true
	if not dummy then
		dummy = build()
	end
	local folder = Workspace:FindFirstChild("LoadoutPreview") or Instance.new("Folder")
	folder.Name = "LoadoutPreview"
	folder.Parent = Workspace
	local m = dummy :: Model
	if CombatFx then
		pcall(CombatFx.restoreBody, m)
	end
	m.Parent = folder
	do
		local fx = Instance.new("DepthOfFieldEffect")
		fx.Name = "LoadoutDOF"
		fx.FarIntensity = 1
		fx.NearIntensity = 0
		fx.InFocusRadius = 2.5
		fx.FocusDistance = 10
		fx.Parent = game:GetService("Lighting")
		dof = fx
	end
	nextPlay = os.clock() + 0.35 -- дать кадру встать на место
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, update)
end

function KillFxPreview.stop()
	if not active then
		return
	end
	active = false
	RunService:UnbindFromRenderStep(STEP)
	if dof then
		dof:Destroy()
		dof = nil
	end
	local m = dummy
	if m then
		if CombatFx then
			pcall(CombatFx.restoreBody, m)
		end
		m.Parent = nil
	end
end

return KillFxPreview
