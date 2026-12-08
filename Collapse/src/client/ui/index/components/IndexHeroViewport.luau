--!strict
-- Index card 3D preview. Lazy HeroModel require + Heartbeat retry (AbsoluteSize race).
-- Hoarcekat: UI may live under ReplicatedStorage.UI (no sibling core) — resolve like RewardCaseViewport.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local BrainrotPoseLogic = require(ReplicatedStorage.shared.util.BrainrotPoseLogic)
local HeroScaleLogic = require(ReplicatedStorage.shared.util.HeroScaleLogic)

local INDEX_FILL = 0.624 -- 0.78 * 0.8 (−20% on-card size)
local INDEX_SCALE = 1.55
local YAW_BIAS = math.rad(28)
local FOV = 28

local function tryRequireHeroModel(mod: Instance?): any?
    if mod == nil or not mod:IsA("ModuleScript") then
        return nil
    end
    local ok, result = pcall(require, mod)
    if ok then
        return result
    end
    return nil
end

local function resolveHeroModel(): any?
    local client = script:FindFirstAncestor("client")
    if client then
        local core = client:FindFirstChild("core")
        local hit = tryRequireHeroModel(core and core:FindFirstChild("HeroModel"))
        if hit then
            return hit
        end
    end
    -- Hoarcekat: stories under ReplicatedStorage.UI — core lives in StarterPlayerScripts.
    local sps = StarterPlayer:FindFirstChild("StarterPlayerScripts")
    local spsClient = sps and sps:FindFirstChild("client")
    local spsCore = spsClient and spsClient:FindFirstChild("core")
    local fromSps = tryRequireHeroModel(spsCore and spsCore:FindFirstChild("HeroModel"))
    if fromSps then
        return fromSps
    end
    local player = Players.LocalPlayer
    if player then
        local ps = player:FindFirstChild("PlayerScripts")
        local c = ps and ps:FindFirstChild("client")
        local core = c and c:FindFirstChild("core")
        local hit = tryRequireHeroModel(core and core:FindFirstChild("HeroModel"))
        if hit then
            return hit
        end
    end
    return nil
end

local function fitDist(viewport: ViewportFrame, size: Vector3, fill: number): number
    local fovV = math.rad(FOV)
    local ax = math.max(viewport.AbsoluteSize.X, 1)
    local ay = math.max(viewport.AbsoluteSize.Y, 1)
    local aspect = ax / ay
    local halfH = math.max(size.Y, 0.5) * 0.5
    local halfW = math.max(size.X, size.Z, 0.5) * 0.5
    local distH = (halfH / fill) / math.tan(fovV * 0.5)
    local fovH = 2 * math.atan(math.tan(fovV * 0.5) * aspect)
    local distW = (halfW / fill) / math.tan(fovH * 0.5)
    return math.max(distH, distW, 1)
end

local function frameHero(hero: Model, viewport: ViewportFrame, fill: number)
    local world = Instance.new("WorldModel")
    world.Parent = viewport
    hero.Parent = world

    local cam = Instance.new("Camera")
    cam.Parent = viewport
    viewport.CurrentCamera = cam

    local baseRot = hero:GetPivot().Rotation
    local box = BrainrotPoseLogic.getMeshBox(hero)
    if box then
        hero.PrimaryPart = box
        local offset = BrainrotPoseLogic.measurePivotBottomOffset(hero, box)
        local forward = BrainrotPoseLogic.baseForwardFlat(baseRot)
        local faceYaw = BrainrotLogic.yawToFace(forward.X, forward.Z, 0, 0, 0, 1) + YAW_BIAS
        local feetY = BrainrotPoseLogic.pivotYForGround(0, offset)
        hero:PivotTo(CFrame.new(0, feetY, 0) * CFrame.Angles(0, faceYaw, 0) * baseRot)
    else
        hero:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, YAW_BIAS, 0) * baseRot)
    end

    -- Full model AABB (not Mesh-only) → consistent centering / scale across heroes.
    local bbCf, bbSize = hero:GetBoundingBox()
    local center = bbCf.Position
    hero:PivotTo(hero:GetPivot() + Vector3.new(-center.X, 0, -center.Z))
    bbCf, bbSize = hero:GetBoundingBox()
    center = bbCf.Position

    local dist = fitDist(viewport, bbSize, fill)
    local lookAt = center
    cam.FieldOfView = FOV
    cam.CFrame = CFrame.lookAt(lookAt + Vector3.new(0, bbSize.Y * 0.02, dist), lookAt)
end

export type Props = {
    heroId: string,
    rarity: string,
    mutations: { string }?,
    dimmed: boolean?,
    --- Inventory rows: no gray viewport tint.
    fullColor: boolean?,
    --- Camera fill (higher = larger model). Default INDEX_FILL.
    fill: number?,
    size: UDim2,
    position: UDim2,
    anchorPoint: Vector2,
    zIndex: number?,
}

local function IndexHeroViewport(props: Props): React.Node
    local host, setHost = React.useState(nil :: ViewportFrame?)
    local mutKey = if props.mutations and #props.mutations > 0 then props.mutations[1] else ""
    local dimmed = props.dimmed == true
    local fullColor = props.fullColor == true
    local fill = if typeof(props.fill) == "number" then props.fill :: number else INDEX_FILL

    React.useEffect(function()
        if host == nil then
            return nil
        end

        local alive = true
        local mounted = false
        local conn: RBXScriptConnection? = nil

        local function clear()
            for _, child in host:GetChildren() do
                child:Destroy()
            end
        end

        local function tryMount()
            if not alive or mounted or host == nil then
                return
            end
            if host.AbsoluteSize.X < 2 or host.AbsoluteSize.Y < 2 then
                return
            end

            local HeroModel = resolveHeroModel()
            if HeroModel == nil then
                warn("[IndexHeroViewport] HeroModel missing")
                return
            end

            local ok, hero = pcall(function()
                return HeroModel.clone(props.heroId, nil, {
                    rarity = props.rarity,
                    mutations = props.mutations,
                    viewportSafe = true,
                    targetHeight = HeroScaleLogic.INDEX_HEIGHT * INDEX_SCALE,
                    maxExtent = nil,
                })
            end)
            if not ok then
                warn(`[IndexHeroViewport] clone error {props.heroId}: {hero}`)
                return
            end
            if hero == nil then
                warn(`[IndexHeroViewport] clone nil {props.heroId}`)
                return
            end

            clear()

            local frameOk, frameErr = pcall(frameHero, hero, host, fill)
            if not frameOk then
                warn(`[IndexHeroViewport] frame error {props.heroId}: {frameErr}`)
                hero:Destroy()
                return
            end

            -- Only stop Heartbeat after a successful frame.
            mounted = true
            if conn then
                conn:Disconnect()
                conn = nil
            end
        end

        tryMount()
        if not mounted then
            local frames = 0
            conn = RunService.Heartbeat:Connect(function()
                frames += 1
                tryMount()
                if mounted or frames > 120 then
                    if conn then
                        conn:Disconnect()
                        conn = nil
                    end
                end
            end)
        end

        return function()
            alive = false
            if conn then
                conn:Disconnect()
            end
            clear()
        end
    end, { host, props.heroId, props.rarity, mutKey, fill } :: { unknown })

    return React.createElement("ViewportFrame", {
        Size = props.size,
        Position = props.position,
        AnchorPoint = props.anchorPoint,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        -- Darker silhouettes (unlocked still readable; locked clearly muted).
        ImageColor3 = if fullColor
            then Color3.new(1, 1, 1)
            elseif dimmed then Color3.fromRGB(38, 38, 48)
            else Color3.fromRGB(175, 175, 190),
        ImageTransparency = 0,
        LightColor = if fullColor
            then Color3.fromRGB(255, 255, 255)
            elseif dimmed then Color3.fromRGB(70, 70, 85)
            else Color3.fromRGB(200, 200, 215),
        Ambient = if fullColor
            then Color3.fromRGB(200, 200, 210)
            elseif dimmed then Color3.fromRGB(40, 40, 55)
            else Color3.fromRGB(140, 140, 155),
        LightDirection = Vector3.new(-0.5, -1, -0.4),
        ZIndex = props.zIndex or 1,
        ref = function(rbx: ViewportFrame?)
            setHost(rbx)
        end,
    })
end

return IndexHeroViewport
