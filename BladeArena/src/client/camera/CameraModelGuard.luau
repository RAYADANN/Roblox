--!strict
-- Всё, что лежит в Workspace.CurrentCamera (вьюмодель рук, ножи у глаз), — только визуал и не должно
-- сталкиваться с миром и своим персонажем.
--
-- Почему отдельный страж: у вьюмодели есть Humanoid (для Animator) и часть с именем R15 «UpperTorso».
-- Движок при попадании такой модели в workspace включает этой части CanCollide = true. Якорная часть у глаз
-- сталкивается с головой своего персонажа → физика выталкивает персонажа вниз/вверх, камера (а с ней и
-- вьюмодель) едет следом — персонаж «сам подпрыгивает» каждые ~0,6–1 с даже стоя на месте (movement_fix_v1).
-- Страж выключает коллизии один раз при появлении части и возвращает, если их снова включат.

local Workspace = game:GetService("Workspace")

local CameraModelGuard = {}

local started = false
local cameraConns: { RBXScriptConnection } = {}
local guarded: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function strip(part: BasePart)
	if part.CanCollide then
		part.CanCollide = false
	end
	if part.CanTouch then
		part.CanTouch = false
	end
end

local function guard(inst: Instance)
	if not inst:IsA("BasePart") or guarded[inst] then
		return
	end
	guarded[inst] = true
	strip(inst)
	-- Движок может включить коллизию позже (deferred) — возвращаем сразу.
	inst:GetPropertyChangedSignal("CanCollide"):Connect(function()
		if inst.CanCollide and inst:IsDescendantOf(Workspace.CurrentCamera) then
			inst.CanCollide = false
		end
	end)
end

local function watchCamera(camera: Camera?)
	for _, c in cameraConns do
		c:Disconnect()
	end
	table.clear(cameraConns)
	if not camera then
		return
	end
	for _, d in camera:GetDescendants() do
		guard(d)
	end
	table.insert(cameraConns, camera.DescendantAdded:Connect(guard))
end

function CameraModelGuard.start()
	if started then
		return
	end
	started = true
	watchCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watchCamera(Workspace.CurrentCamera)
	end)
end

return CameraModelGuard
