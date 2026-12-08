--!strict
-- AnimeTycoon HeroReveal-style hatch for Collapse brainrot heroes.

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local BrainrotConfig = require(ReplicatedStorage.shared.data.BrainrotConfig)
local BrainrotDatabase = require(ReplicatedStorage.shared.data.BrainrotDatabase)
local BrainrotLogic = require(ReplicatedStorage.shared.util.BrainrotLogic)
local BrainrotPoseLogic = require(ReplicatedStorage.shared.util.BrainrotPoseLogic)
local HatchMutationDatabase = require(ReplicatedStorage.shared.data.HatchMutationDatabase)
local HatchMutationLogic = require(ReplicatedStorage.shared.util.HatchMutationLogic)
local IndexFoundStore = require(script.Parent.Parent.Parent.core.IndexFoundStore)
local SoundManager = require(script.Parent.Parent.Parent.core.SoundManager)
local ViewportLayout = require(script.Parent.Parent.util.ViewportLayout)
local WorldBillboard = require(script.Parent.Parent.Parent.core.WorldBillboard)
local Zap = require(script.Parent.Parent.Parent.net.NetClient)

export type RevealPayload = {
    heroName: string,
    displayName: string,
    zoneIndex: number,
    groupIndex: number,
    rarity: string,
    mutation: string,
}

type HeroShot = {
    hero: Model,
    baseRot: CFrame,
    baseForward: Vector3,
    feetY: number,
    faceYaw: number,
}

local EggHatchReveal = {}

local _busy = false
local AUTO_CLOSE_SEC = 5.0
local SPIN_SEC = 0.75
local ZOOM_SEC = 0.65
local IDLE_SWAY_DEG = 10
local IDLE_SWAY_SPEED = 1.1
local BACKDROP_IMAGE = "rbxassetid://101824724626288"
local BACKDROP_SPIN_DEG_PER_SEC = 28
local BLUR_NAME = "EggHatchBlur"
local BLUR_SIZE = 22
local _troveConn: RBXScriptConnection? = nil

local function smoothstep(t: number): number
    local x = math.clamp(t, 0, 1)
    return x * x * (3 - 2 * x)
end

local function findHeroTemplate(heroName: string, mutation: string): Model?
    local def = HatchMutationDatabase.Mutations[mutation] or HatchMutationDatabase.Mutations.Normal
    local modelName = HatchMutationLogic.modelName(heroName, def)
    local pack = ReplicatedStorage:FindFirstChild(HatchMutationDatabase.PackFolderName)
    if not (pack and pack:IsA("Folder")) then
        return nil
    end
    local folder = pack:FindFirstChild(def.folder)
    if folder and folder:IsA("Folder") then
        local named = folder:FindFirstChild(modelName)
        if named and named:IsA("Model") then
            return named
        end
    end
    local normal = pack:FindFirstChild("Normal")
    if normal and normal:IsA("Folder") then
        local fallback = normal:FindFirstChild(heroName)
        if fallback and fallback:IsA("Model") then
            return fallback
        end
    end
    return nil
end

local function prepareHero(template: Model): (Model?, CFrame)
    local baseRot = template:GetPivot().Rotation
    local clone = template:Clone()
    for _, d in clone:GetDescendants() do
        if d:IsA("BasePart") then
            d.Anchored = true
            d.CanCollide = false
            d.Massless = true
        elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") then
            d:Destroy()
        end
    end
    local box = BrainrotPoseLogic.getMeshBox(clone)
    if box then
        clone.PrimaryPart = box
    end
    return clone, baseRot
end

--[[
	Same ground pose as zone brainrots (mesh box bottom → groundY), then
	frame the camera from the box AABB — not Model:GetBoundingBox().
]]
local function frameInViewport(hero: Model, viewport: ViewportFrame, baseRot: CFrame): HeroShot?
    local box = BrainrotPoseLogic.getMeshBox(hero)
    if not box then
        return nil
    end
    hero.PrimaryPart = box

    local world = Instance.new("WorldModel")
    world.Parent = viewport
    hero.Parent = world

    local cam = Instance.new("Camera")
    cam.Parent = viewport
    viewport.CurrentCamera = cam

    -- Offset measured in template pose (same as BrainrotSpawn).
    local pivotBottomOffset = BrainrotPoseLogic.measurePivotBottomOffset(hero, box)
    local baseForward = BrainrotPoseLogic.baseForwardFlat(baseRot)
    local faceYaw = BrainrotLogic.yawToFace(baseForward.X, baseForward.Z, 0, 0, 0, 1)

    local groundY = 0
    local feetY = BrainrotPoseLogic.pivotYForGround(groundY, pivotBottomOffset)
    hero:PivotTo(CFrame.new(0, feetY, 0) * CFrame.Angles(0, faceYaw, 0) * baseRot)

    local minV, maxV = BrainrotPoseLogic.meshBoxWorldAabb(box)
    local size = maxV - minV
    local height = math.max(size.Y, 0.5)
    local extent = math.max(size.X, size.Y, size.Z, 0.5)
    local lookAt = Vector3.new(0, (minV.Y + maxV.Y) * 0.5, 0)
    local dist = math.max(5.0, extent * 2.25)
    local camPos = lookAt + Vector3.new(0, height * 0.02, dist)
    cam.CFrame = CFrame.lookAt(camPos, lookAt)
    cam.FieldOfView = 30

    return {
        hero = hero,
        baseRot = baseRot,
        baseForward = baseForward,
        feetY = feetY,
        faceYaw = faceYaw,
    }
end

local function setHeroYaw(shot: HeroShot, yaw: number)
    shot.hero:PivotTo(CFrame.new(0, shot.feetY, 0) * CFrame.Angles(0, yaw, 0) * shot.baseRot)
end

function EggHatchReveal.pickRandomPayload(): RevealPayload?
    local zoneIndex = math.random(1, 5)
    local roster = BrainrotLogic.rosterForZone(BrainrotDatabase.ZoneRoster, zoneIndex)
    local entry = BrainrotLogic.pickFromRoster(roster, math.random)
    if not entry then
        return nil
    end
    local groupIndex = BrainrotLogic.groupForZone(BrainrotConfig.ZoneGroup, zoneIndex) or 3
    local mutation = HatchMutationLogic.roll(
        HatchMutationDatabase.Mutations,
        HatchMutationDatabase.Order,
        math.random
    )
    return {
        heroName = entry.name,
        displayName = entry.name,
        zoneIndex = zoneIndex,
        groupIndex = groupIndex,
        rarity = entry.rarity,
        mutation = mutation,
    }
end

local function ensureBlur(): BlurEffect
    local found = Lighting:FindFirstChild(BLUR_NAME)
    if found and found:IsA("BlurEffect") then
        return found
    end
    local created = Instance.new("BlurEffect")
    created.Name = BLUR_NAME
    created.Size = 0
    created.Enabled = false
    created.Parent = Lighting
    return created
end

local function tweenBlur(size: number, info: TweenInfo, disableWhenZero: boolean?)
    local blur = ensureBlur()
    blur.Enabled = true
    local tw = TweenService:Create(blur, info, { Size = size })
    tw:Play()
    if disableWhenZero and size <= 0 then
        tw.Completed:Connect(function()
            if blur.Parent and blur.Size <= 0.05 then
                blur.Enabled = false
            end
        end)
    end
end

local function overlayParent(): Instance
    local player = Players.LocalPlayer
    local gui = player:FindFirstChildOfClass("PlayerGui")
    if not gui then
        gui = Instance.new("ScreenGui")
        gui.Name = "EggHatchGui"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.Parent = player:WaitForChild("PlayerGui")
    end
    local layer = gui:FindFirstChild("EggHatchLayer")
    if not (layer and layer:IsA("ScreenGui")) then
        local screen = Instance.new("ScreenGui")
        screen.Name = "EggHatchLayer"
        screen.ResetOnSpawn = false
        screen.IgnoreGuiInset = true
        screen.DisplayOrder = 80
        screen.Parent = gui
        return screen
    end
    return layer
end

function EggHatchReveal.show(payload: RevealPayload)
    -- Mutated hatch still unlocks the Normal Index card.
    IndexFoundStore.noteHero(payload.heroName)
    if _busy then
        return
    end
    _busy = true
    SoundManager.play("egg_open")

    local layer = overlayParent()
    local root = Instance.new("Frame")
    root.Name = "EggHatchReveal"
    root.BackgroundTransparency = 1
    root.Size = UDim2.fromScale(1, 1)
    root.BorderSizePixel = 0
    root.ZIndex = 50
    root.Parent = layer

    local dim = Instance.new("TextButton")
    dim.Name = "Dim"
    dim.Text = ""
    dim.AutoButtonColor = false
    dim.BackgroundColor3 = Color3.fromRGB(8, 6, 18)
    dim.BackgroundTransparency = 1
    dim.Size = UDim2.fromScale(1, 1)
    dim.BorderSizePixel = 0
    dim.ZIndex = 50
    dim.Parent = root

    local backdrop = Instance.new("ImageLabel")
    backdrop.Name = "Backdrop"
    backdrop.AnchorPoint = Vector2.new(0.5, 0.5)
    backdrop.Position = UDim2.fromScale(0.5, 0.48)
    backdrop.Size = ViewportLayout.revealSpinSize("start")
    backdrop.BackgroundTransparency = 1
    backdrop.BorderSizePixel = 0
    backdrop.Image = BACKDROP_IMAGE
    backdrop.ImageTransparency = 1
    backdrop.ScaleType = Enum.ScaleType.Fit
    backdrop.ZIndex = 51
    backdrop.Parent = root

    local viewport = Instance.new("ViewportFrame")
    viewport.Name = "HeroViewport"
    viewport.AnchorPoint = Vector2.new(0.5, 0.5)
    viewport.Position = UDim2.fromScale(0.5, 0.48)
    viewport.Size = UDim2.fromScale(0.28, 0.34)
    viewport.BackgroundTransparency = 1
    viewport.BorderSizePixel = 0
    viewport.Ambient = Color3.fromRGB(180, 180, 200)
    viewport.LightColor = Color3.fromRGB(255, 255, 255)
    viewport.LightDirection = Vector3.new(-0.35, -1, -0.45)
    viewport.ZIndex = 52
    viewport.Parent = root

    local template = findHeroTemplate(payload.heroName, payload.mutation)
    local shot: HeroShot? = nil
    if template then
        local hero, baseRot = prepareHero(template)
        if hero then
            shot = frameInViewport(hero, viewport, baseRot)
            if not shot then
                hero:Destroy()
            end
        end
    end
    local faceYaw = if shot then shot.faceYaw else 0

    local panel = WorldBillboard.clonePanel(root, "RevealPanel")
    local panelLabels: { TextLabel } = {}
    if panel then
        panel.AnchorPoint = Vector2.new(0.5, 0)
        panel.Position = UDim2.fromScale(0.5, 0.66)
        panel.Size = UDim2.fromScale(0.42, 0.22)
        panel.BackgroundTransparency = 1
        panel.ZIndex = 53
        local entry = BrainrotLogic.findHero(BrainrotDatabase.ZoneRoster, payload.heroName)
        local base = if entry then BrainrotLogic.baseIncomeOf(entry) else 0
        local perSec = HatchMutationLogic.incomePerSec(base, payload.mutation)
        WorldBillboard.set(panel, {
            displayName = payload.displayName,
            rarity = payload.rarity,
            mutationText = if payload.mutation ~= "Normal" and payload.mutation ~= ""
                then payload.mutation
                else "",
            priceText = `{WorldBillboard.shortMoney(perSec)}/s`,
        })
        for _, d in panel:GetDescendants() do
            if d:IsA("GuiObject") then
                d.ZIndex = math.max(d.ZIndex, 54)
            end
        end
        for _, name in { "NameLabel", "Rare", "Mutation", "PerToy", "Price" } do
            local label = WorldBillboard.findLabel(panel, name)
            if label then
                label.TextTransparency = 1
                local stroke = label:FindFirstChildWhichIsA("UIStroke")
                if stroke then
                    stroke.Transparency = 1
                end
                table.insert(panelLabels, label)
            end
        end
    end

    local hint = Instance.new("TextLabel")
    hint.Name = "Hint"
    hint.AnchorPoint = Vector2.new(0.5, 1)
    hint.Position = UDim2.new(0.5, 0, 1, -28)
    hint.Size = UDim2.new(0.6, 0, 0, 22)
    hint.BackgroundTransparency = 1
    hint.Font = Enum.Font.Gotham
    hint.TextSize = 16
    hint.TextColor3 = Color3.fromRGB(200, 200, 220)
    hint.Text = "Tap to continue"
    hint.TextTransparency = 1
    hint.ZIndex = 53
    hint.Parent = root

    local closed = false
    local function close()
        if closed then
            return
        end
        closed = true
        tweenBlur(0, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), true)
        TweenService:Create(dim, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(viewport, TweenInfo.new(0.22), {
            Size = UDim2.fromScale(0.16, 0.2),
        }):Play()
        TweenService:Create(backdrop, TweenInfo.new(0.22), {
            Size = ViewportLayout.revealSpinSize("end"),
            ImageTransparency = 1,
        }):Play()
        task.delay(0.25, function()
            if root.Parent then
                root:Destroy()
            end
            _busy = false
        end)
    end

    dim.MouseButton1Click:Connect(close)
    local inputConn = UserInputService.InputBegan:Connect(function(input, gp)
        if gp then
            return
        end
        if
            input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
            or input.KeyCode == Enum.KeyCode.Space
            or input.KeyCode == Enum.KeyCode.Return
        then
            close()
        end
    end)
    local spinConn = RunService.RenderStepped:Connect(function(dt)
        if closed or not backdrop.Parent then
            return
        end
        backdrop.Rotation += BACKDROP_SPIN_DEG_PER_SEC * dt
    end)
    root.Destroying:Connect(function()
        inputConn:Disconnect()
        spinConn:Disconnect()
        if not closed then
            tweenBlur(0, TweenInfo.new(0.15), true)
        end
    end)

    tweenBlur(
        BLUR_SIZE,
        TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        false
    )
    TweenService
        :Create(dim, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.35,
        })
        :Play()
    TweenService
        :Create(backdrop, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = ViewportLayout.revealSpinSize("peak"),
            ImageTransparency = 0,
        })
        :Play()

    if shot then
        local active = shot
        task.spawn(function()
            local t0 = os.clock()
            while root.Parent and not closed and os.clock() - t0 < SPIN_SEC do
                local a = (os.clock() - t0) / SPIN_SEC
                setHeroYaw(active, faceYaw + math.rad(360 * 3.0 * a))
                task.wait()
            end
            if not root.Parent or closed then
                return
            end
            local zoomTween = TweenService:Create(
                viewport,
                TweenInfo.new(ZOOM_SEC, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Size = UDim2.fromScale(0.52, 0.62) }
            )
            zoomTween:Play()
            local tZoom = os.clock()
            local startYaw = faceYaw + math.rad(360 * 3)
            while root.Parent and not closed and os.clock() - tZoom < ZOOM_SEC do
                local a = smoothstep((os.clock() - tZoom) / ZOOM_SEC)
                setHeroYaw(active, startYaw + (faceYaw - startYaw) * a)
                task.wait()
            end
            if not root.Parent or closed then
                return
            end
            setHeroYaw(active, faceYaw)
            local textInfo = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            for _, label in panelLabels do
                TweenService:Create(label, textInfo, { TextTransparency = 0 }):Play()
                local stroke = label:FindFirstChildWhichIsA("UIStroke")
                if stroke then
                    TweenService:Create(stroke, textInfo, { Transparency = 0 }):Play()
                end
            end
            TweenService
                :Create(
                    hint,
                    TweenInfo.new(
                        0.4,
                        Enum.EasingStyle.Quad,
                        Enum.EasingDirection.Out,
                        0,
                        false,
                        0.35
                    ),
                    {
                        TextTransparency = 0.25,
                    }
                )
                :Play()
            local tIdle = os.clock()
            while root.Parent and not closed do
                local sway = math.sin((os.clock() - tIdle) * IDLE_SWAY_SPEED)
                    * math.rad(IDLE_SWAY_DEG)
                setHeroYaw(active, faceYaw + sway)
                task.wait()
            end
        end)
    end

    Debris:AddItem(root, AUTO_CLOSE_SEC + 1)
    task.delay(AUTO_CLOSE_SEC, close)
end

function EggHatchReveal.start()
    if _troveConn then
        _troveConn:Disconnect()
    end
    _troveConn = Zap.EggHatchReveal.On(function(payload)
        EggHatchReveal.show({
            heroName = payload.heroName,
            displayName = payload.displayName,
            zoneIndex = payload.zoneIndex,
            groupIndex = payload.groupIndex,
            rarity = payload.rarity,
            mutation = payload.mutation,
        })
    end)
end

return EggHatchReveal
