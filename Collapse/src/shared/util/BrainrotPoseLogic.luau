--!strict
-- Shared mesh-box pose helpers (zone animals + hatch viewport).
-- Alignment part: PrimaryPart → child "Mesh" → largest BasePart.

local BrainrotPoseLogic = {}

function BrainrotPoseLogic.getMeshBox(model: Model): BasePart?
    if model.PrimaryPart then
        return model.PrimaryPart
    end
    local named = model:FindFirstChild("Mesh")
    if named and named:IsA("BasePart") then
        return named
    end
    local best: BasePart? = nil
    local bestVol = -1
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            local v = d.Size.X * d.Size.Y * d.Size.Z
            if v > bestVol then
                bestVol = v
                best = d
            end
        end
    end
    return best
end

function BrainrotPoseLogic.meshBoxBottomY(box: BasePart): number
    local cf = box.CFrame
    local half = box.Size * 0.5
    local lowest = math.huge
    for _, sx in { -1, 1 } do
        for _, sy in { -1, 1 } do
            for _, sz in { -1, 1 } do
                local p = cf:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
                if p.Y < lowest then
                    lowest = p.Y
                end
            end
        end
    end
    return lowest
end

function BrainrotPoseLogic.measurePivotBottomOffset(model: Model, box: BasePart): number
    return model:GetPivot().Position.Y - BrainrotPoseLogic.meshBoxBottomY(box)
end

--[[
	World AABB of the mesh box (8 OBB corners). Used for viewport framing
	so arms/accessories outside the box do not shift the shot.
]]
function BrainrotPoseLogic.meshBoxWorldAabb(box: BasePart): (Vector3, Vector3)
    local cf = box.CFrame
    local half = box.Size * 0.5
    local minV = Vector3.new(math.huge, math.huge, math.huge)
    local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
    for _, sx in { -1, 1 } do
        for _, sy in { -1, 1 } do
            for _, sz in { -1, 1 } do
                local p = cf:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
                minV =
                    Vector3.new(math.min(minV.X, p.X), math.min(minV.Y, p.Y), math.min(minV.Z, p.Z))
                maxV =
                    Vector3.new(math.max(maxV.X, p.X), math.max(maxV.Y, p.Y), math.max(maxV.Z, p.Z))
            end
        end
    end
    return minV, maxV
end

function BrainrotPoseLogic.baseForwardFlat(baseRot: CFrame): Vector3
    local target = Vector3.new(0, 0, -1)
    local axes = {
        baseRot.LookVector,
        -baseRot.LookVector,
        baseRot.UpVector,
        -baseRot.UpVector,
        baseRot.RightVector,
        -baseRot.RightVector,
    }
    local best = target
    local bestDot = -2
    for _, axis in axes do
        local flat = Vector3.new(axis.X, 0, axis.Z)
        if flat.Magnitude > 0.05 then
            flat = flat.Unit
            local dot = flat:Dot(target)
            if dot > bestDot then
                bestDot = dot
                best = flat
            end
        end
    end
    return best
end

function BrainrotPoseLogic.pivotYForGround(groundY: number, pivotBottomOffset: number): number
    return groundY + 0.02 + pivotBottomOffset
end

return BrainrotPoseLogic
