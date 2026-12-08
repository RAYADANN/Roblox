--!strict
-- Общая локальная папка эффектов: Workspace.VfxLocal (создаётся клиентом, не реплицируется).
-- Все детали эффектов — CanCollide/CanQuery/CanTouch = false, без теней: не мешают физике и лучам кодера.

local Host = {}

local folder: Folder? = nil
local anchor: Part? = nil

function Host.folder(): Folder
    if folder and folder.Parent then
        return folder
    end
    local f = workspace:FindFirstChild("VfxLocal")
    if not (f and f:IsA("Folder")) then
        local nf = Instance.new("Folder")
        nf.Name = "VfxLocal"
        nf.Parent = workspace
        f = nf
    end
    folder = f :: Folder
    return f :: Folder
end

function Host.part(name: string): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored = true
    p.CanCollide = false
    p.CanQuery = false
    p.CanTouch = false
    p.CastShadow = false
    p.Transparency = 1
    p.Size = Vector3.new(0.2, 0.2, 0.2)
    p.Locked = true
    return p
end

-- Неподвижная невидимая деталь в начале координат: на ней висят Attachment всех эмиттеров-всплесков.
function Host.anchor(): Part
    if anchor and anchor.Parent then
        return anchor
    end
    local p = Host.part("VfxAnchor")
    p.CFrame = CFrame.new()
    p.Parent = Host.folder()
    anchor = p
    return p
end

-- CFrame в точке pos, у которого ось Y (направление выброса частиц) смотрит вдоль dir.
function Host.alignY(pos: Vector3, dir: Vector3): CFrame
    local up = if dir.Magnitude > 1e-4 then dir.Unit else Vector3.yAxis
    local ref = if math.abs(up.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
    local right = ref:Cross(up).Unit
    local back = right:Cross(up).Unit
    return CFrame.fromMatrix(pos, right, up, back)
end

return Host
