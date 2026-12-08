--!strict
-- Визуал брошенного клинка (у всех клиентов): летит по CombatLogic.throwStep — той же
-- математике, что у сервера, — вращается, втыкается в стену. Убийство решает сервер (ThrowHit/Kill).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local Fx = require(ReplicatedStorage.shared.vfx.Fx)

local B = CombatConfig.Blade
local ThrowVisual = {}

export type Handle = {
	stop: (at: Vector3?) -> (),
}

local folder: Folder? = nil
local function container(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "ThrownBlades"
	f.Parent = workspace
	folder = f
	return f
end

local function makeProjectile(skin: string?): (Model, BasePart)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local blades = assets and assets:FindFirstChild("Weapons") and (assets :: any).Weapons:FindFirstChild("Blades")
	local tpl = blades and ((skin and blades:FindFirstChild(skin)) or blades:FindFirstChild("BladeBase"))
	local model: Model
	if tpl and tpl:IsA("Model") then
		model = tpl:Clone()
	else
		model = Instance.new("Model")
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.3, 0.3, 3)
		p.Color = Color3.fromRGB(160, 160, 170)
		p.Parent = model
		model.PrimaryPart = p
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true) :: BasePart
	model.Name = "ThrownBlade"
	return model, root
end

-- ignore — модели, сквозь которые снаряд летит визуально (бросивший).
function ThrowVisual.launch(origin: Vector3, dir: Vector3, skin: string?, ignore: { Instance }): Handle
	local model, root = makeProjectile(skin)
	local pos = origin
	local vel = CombatLogic.throwVelocity(dir, B.throwSpeed)
	local age = 0
	local spin = 0
	local done = false
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local excl = table.clone(ignore)
	table.insert(excl, container())
	params.FilterDescendantsInstances = excl
	model:PivotTo(CFrame.lookAlong(pos, vel.Unit))
	model.Parent = container()
	local stopTrail = Fx.ThrowTrail(root, skin or "BladeBase")
	local conn: RBXScriptConnection? = nil

	local function finish(at: Vector3?, normal: Vector3?)
		if done then
			return
		end
		done = true
		if conn then
			conn:Disconnect()
		end
		stopTrail()
		if at then
			-- воткнулся: остриём в стену, остаётся до возврата клинка
			model:PivotTo(CFrame.lookAlong(at - vel.Unit * 0.8, vel.Unit))
			Fx.Impact(at, normal or -vel.Unit, "Blade")
			task.delay(B.returnTime, function()
				model:Destroy()
			end)
		else
			model:Destroy()
		end
	end

	conn = RunService.Heartbeat:Connect(function(dt)
		age += dt
		if age > B.throwMaxTime then
			finish(nil)
			return
		end
		local newPos, newVel = CombatLogic.throwStep(pos, vel, dt, B.throwGravity)
		local hit = workspace:Raycast(pos, newPos - pos, params)
		if hit and not (hit.Instance.Parent and hit.Instance.Parent:FindFirstChildOfClass("Humanoid")) then
			finish(hit.Position, hit.Normal)
			return
		end
		pos, vel = newPos, newVel
		spin += B.spinRate * dt
		model:PivotTo(CFrame.lookAlong(pos, vel.Unit) * CFrame.Angles(spin, 0, 0))
	end)

	return {
		stop = function(at: Vector3?)
			finish(at)
		end,
	}
end

return ThrowVisual
