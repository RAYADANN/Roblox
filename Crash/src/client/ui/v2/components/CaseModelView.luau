--!strict
-- Live 3D case in a ViewportFrame: Models.case(caseId) (ReplicatedStorage.CasePreviews via the
-- coder's Previews helper, loaded in useEffect), slowly turning.
--
-- Normalised framing (same for every case):
-- * the camera is fitted from the model's real extents (visible part corners), not a bounding
--   sphere: the turning footprint radius must fit the box width, the projected height over
--   a full turn must fit the box height;
--   whichever is larger decides, so wide and tall cases end up the same visual size;
-- * the model's lowest point sits on the same line (`floor`) in every box;
-- * the light turns with the camera (key light from the front-top-left), so the case is
--   always front-lit and never spins into shadow. Lighting presets in Tokens.Light3D.
-- Speed goes up on hover.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Models = require(script.Parent.Parent.Models)
local React = require(ReplicatedStorage.Packages.React)
local T = require(script.Parent.Parent.Tokens)
local e = React.createElement

export type Props = {
    caseId: string,
    phase: number,
    fast: boolean?,
    light: string?, -- key of Tokens.Light3D
    aspect: number?, -- box width / height (UIScale makes AbsoluteSize unreliable while popping in)
    dim: boolean?, -- locked: darkened, desaturated look
    Size: UDim2, -- may be wider than tall: wide cases use the extra width, height stays the anchor
    Position: any,
    AnchorPoint: Vector2?,
    ZIndex: number?,
}

local FOV = 12 -- narrow lens: near corners barely grow, so the fit stays exact (no top clipping)
local PITCH = math.rad(14) -- camera looks down a little
local FILL = 0.93 -- content fills 93% of the box height / width (never clipped at the edge)
local FLOOR = 0.95 -- lowest point of the model at 95% of the half-height below centre

return function(p: Props)
    local ref = React.useRef(nil :: ViewportFrame?)
    local fastRef = React.useRef(false)
    fastRef.current = p.fast == true
    local L = T.Light3D[p.light or "default"] or T.Light3D.default

    React.useEffect(function()
        local vf = ref.current
        if not vf then
            return
        end
        local alive = true
        local cleanup: (() -> ())? = nil
        task.spawn(function()
            local loaded = Models.case(p.caseId)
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

                -- Exact turning extents from the visible parts' corners: footprint radius `rho`
                -- (horizontal) and the projected top / bottom over a full turn (vertical).
                local cosP, sinP = math.cos(PITCH), math.sin(PITCH)
                local rMax, vTop, vBot = 0, -math.huge, math.huge
                for _, part in m:GetDescendants() do
                    if part:IsA("BasePart") and part.Transparency < 0.95 then
                        local pcf, h = part.CFrame, part.Size / 2
                        for _, sx in { -1, 1 } do
                            for _, sy in { -1, 1 } do
                                for _, sz in { -1, 1 } do
                                    local c = pcf:PointToWorldSpace(
                                        Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
                                    )
                                    local rho = math.sqrt(c.X * c.X + c.Z * c.Z)
                                    rMax = math.max(rMax, rho)
                                    vTop = math.max(vTop, c.Y * cosP + rho * sinP)
                                    vBot = math.min(vBot, c.Y * cosP - rho * sinP)
                                end
                            end
                        end
                    end
                end
                if rMax == 0 then -- no visible parts: fall back to the bounding box
                    rMax = math.sqrt(size.X * size.X + size.Z * size.Z) / 2
                    vTop, vBot = size.Y / 2, -size.Y / 2
                end
                local vHalf = (vTop - vBot) / 2
                local aspect = p.aspect or 1
                -- visible vertical half-extent at the target plane (FOV is vertical; the box may be wider)
                local half = math.max(rMax / aspect, vHalf) / FILL
                local dist = half / math.tan(math.rad(FOV / 2))
                local targetY = (vBot + FLOOR * half) / cosP -- model's lowest point on the shared floor line
                local target = Vector3.new(0, targetY, 0)
                local lightLocal = L.dir.Unit

                local angle = p.phase
                local conn = RunService.Heartbeat:Connect(function(dt)
                    angle += dt * (if fastRef.current then 1.8 else 0.55)
                    local dir = Vector3.new(
                        math.sin(angle) * math.cos(PITCH),
                        math.sin(PITCH),
                        math.cos(angle) * math.cos(PITCH)
                    )
                    cam.CFrame = CFrame.lookAt(target + dir * dist, target)
                    vf.LightDirection = cam.CFrame:VectorToWorldSpace(lightLocal)
                end)
                return function()
                    conn:Disconnect()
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
    end, { p.caseId })

    return e("ViewportFrame", {
        ref = ref,
        BackgroundTransparency = 1,
        Size = p.Size,
        Position = p.Position,
        AnchorPoint = p.AnchorPoint,
        ZIndex = p.ZIndex,
        Ambient = L.ambient,
        LightColor = L.color,
        ImageColor3 = if p.dim then Color3.fromRGB(70, 70, 92) else Color3.new(1, 1, 1),
    })
end
