--!strict
-- Рендер предмета: 3D-модель скина в ViewportFrame (правило 11 README: иконки предметов —
-- рендеры самих моделей). Модели нет (ещё не сделал 3d) — плейсхолдер Icon с именем skin_<id>.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local SkinCatalog = require(ReplicatedStorage.shared.data.SkinCatalog)
local Icon = require(script.Parent.Icon)

local e = React.createElement

local function findModel(id: string): Model?
	local skin = SkinCatalog[id]
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local weapons = assets and assets:FindFirstChild("Weapons")
	if skin == nil or weapons == nil then
		return nil
	end
	local folder = weapons:FindFirstChild(if skin.slot == "BladeSkin" then "Blades" else "Guns")
	local m = folder and folder:FindFirstChild(id)
	return if m and m:IsA("Model") then m else nil
end

export type Props = {
	id: string, -- id скина (SkinCatalog) или техники
	icon: string, -- имя иконки-заглушки
	size: number,
	position: UDim2?,
	anchor: Vector2?,
	transparency: number?,
}

local function WeaponView(p: Props): React.Node
	local vpRef = React.useRef(nil :: ViewportFrame?)
	local model = findModel(p.id)

	React.useEffect(function()
		local vp = vpRef.current
		if vp == nil or model == nil then
			return
		end
		local clone = model:Clone()
		clone.Parent = vp
		local cf, size = clone:GetBoundingBox()
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local dist = math.max(size.X, size.Y, size.Z) / (2 * math.tan(math.rad(15))) * 1.15
		local dir = Vector3.new(1, 0.35, 0.9).Unit
		cam.CFrame = CFrame.lookAt(cf.Position + dir * dist, cf.Position)
		cam.Parent = vp
		vp.CurrentCamera = cam
		return function()
			clone:Destroy()
			cam:Destroy()
		end
	end, { p.id })

	if model == nil then
		return e(Icon, { name = p.icon, size = p.size, position = p.position, anchor = p.anchor, transparency = p.transparency })
	end
	return e("ViewportFrame", {
		ref = vpRef,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(p.size, p.size),
		Position = p.position,
		AnchorPoint = p.anchor,
		ImageTransparency = p.transparency or 0,
		Ambient = Color3.fromRGB(200, 200, 210),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-1, -1, -0.5),
	})
end

return WeaponView
