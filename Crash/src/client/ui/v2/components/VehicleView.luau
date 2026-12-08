--!strict
-- Live 3D vehicle in a ViewportFrame (Index cards, case reveal). Models.vehicle(vehicleId)
-- (ReplicatedStorage.VehiclePreviews via the coder's Previews helper, loaded in useEffect),
-- framed from its bounding
-- box at a 3/4 front view. `silhouette = true` renders it as a flat ink shape (unknown
-- vehicles in the Index). `spin` turns it slowly (reveal); otherwise the camera is static,
-- so 6 views cost one render each.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Models = require(script.Parent.Parent.Models)
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    vehicleId: string,
    caseId: string,
    silhouette: boolean?,
    spin: boolean?,
    aspect: number?, -- box width / height
    Size: UDim2,
    Position: any?,
    AnchorPoint: Vector2?,
    ZIndex: number?,
}

local FOV = 20
local YAW = math.rad(-35) -- 3/4 front view
local PITCH = math.rad(16)
local FILL = 0.9

return function(p: Props)
    local ref = React.useRef(nil :: ViewportFrame?)
    local L = T.Light3D.vehicle
    React.useEffect(function()
        local vf = ref.current
        if not vf then
            return
        end
        local alive = true
        local cleanup: (() -> ())? = nil
        task.spawn(function()
            local loaded = Models.vehicle(p.vehicleId)
            if not loaded then
                return
            end
            if not alive then
                loaded:Destroy()
                return
            end
            cleanup = (function(model: Model): () -> ()
                local m = model
                local cf, size = m:GetBoundingBox()
                m:PivotTo(cf:Inverse() * m:GetPivot()) -- bounding-box centre -> origin, axes aligned
                m.Parent = vf
                local cam = Instance.new("Camera")
                cam.FieldOfView = FOV
                cam.Parent = vf
                vf.CurrentCamera = cam
                -- fit: horizontal half-extent of the turned box vs the box aspect, vertical vs height
                local aspect = p.aspect or 1.6
                local function place(yaw: number)
                    local dir = Vector3.new(
                        math.sin(yaw) * math.cos(PITCH),
                        math.sin(PITCH),
                        math.cos(yaw) * math.cos(PITCH)
                    )
                    local camCF = CFrame.lookAt(dir, Vector3.zero)
                    -- project the 8 box corners onto the camera plane
                    local maxX, maxY = 0, 0
                    for _, sx in { -1, 1 } do
                        for _, sy in { -1, 1 } do
                            for _, sz in { -1, 1 } do
                                local c = camCF:VectorToObjectSpace(
                                    Vector3.new(size.X * sx, size.Y * sy, size.Z * sz) / 2
                                )
                                maxX = math.max(maxX, math.abs(c.X))
                                maxY = math.max(maxY, math.abs(c.Y))
                            end
                        end
                    end
                    local half = math.max(maxX / aspect, maxY) / FILL
                    -- + a small margin for the near corners' perspective growth
                    local dist = half / math.tan(math.rad(FOV / 2)) + size.Magnitude * 0.12
                    cam.CFrame = CFrame.lookAt(dir * dist, Vector3.zero)
                    vf.LightDirection = cam.CFrame:VectorToWorldSpace(L.dir.Unit)
                end
                place(YAW)
                local conn: RBXScriptConnection? = nil
                if p.spin then
                    local yaw = YAW
                    conn = RunService.Heartbeat:Connect(function(dt)
                        yaw += dt * 0.6
                        place(yaw)
                    end)
                end
                return function()
                    if conn then
                        conn:Disconnect()
                    end
                    m:Destroy()
                    cam:Destroy()
                end
            end)(loaded)
        end)
        return function()
            alive = false
            if cleanup then
                cleanup()
            end
        end
    end, { p.vehicleId, p.caseId, p.spin } :: { any })

    local sil = p.silhouette == true
    return e("ViewportFrame", {
        ref = ref,
        BackgroundTransparency = 1,
        Size = p.Size,
        Position = p.Position,
        AnchorPoint = p.AnchorPoint,
        ZIndex = p.ZIndex,
        Ambient = if sil then Color3.new(0, 0, 0) else L.ambient,
        LightColor = if sil then Color3.new(0, 0, 0) else L.color,
        ImageColor3 = if sil then Color3.fromRGB(40, 34, 84) else Color3.new(1, 1, 1),
        ImageTransparency = if sil then 0.05 else 0,
    })
end
