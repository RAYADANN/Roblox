--!strict
-- Warm UI images + sounds via ContentProvider; keep textures pinned in a cache gui.
-- Also warms GameAssets / streamed zone MeshParts after server RequestStreamAroundAsync.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AssetIdLogic = require(ReplicatedStorage.shared.util.AssetIdLogic)
local BaseLayout = require(ReplicatedStorage.shared.util.BaseLayout)
local CollapseConfig = require(ReplicatedStorage.shared.data.CollapseConfig)
local ContentRoots = require(ReplicatedStorage.shared.util.ContentRoots)
local SoundDatabase = require(ReplicatedStorage.shared.data.SoundDatabase)

local UiScreen = require(script.Parent.Parent.ui.util.UiScreen)

local dailyAssets = require(script.Parent.Parent.ui.dailyRewards.assets)
local hudAssets = require(script.Parent.Parent.ui.hud.assets)
local indexAssets = require(script.Parent.Parent.ui.index.assets)
local inventoryAssets = require(script.Parent.Parent.ui.inventory.assets)
local offlineAssets = require(script.Parent.Parent.ui.offlineEarnings.assets)
local rewardsAssets = require(script.Parent.Parent.ui.rewards.assets)
local shopAssets = require(script.Parent.Parent.ui.shop.assets)
local upgradesAssets = require(script.Parent.Parent.ui.upgrades.assets)

local REVEAL_SPIN = "rbxassetid://101824724626288"
local NOTIFY_BG = "rbxassetid://124189080578296"
local RUN_ANIM = "rbxassetid://913376220"

local AssetPreload = {}

local function listImageIds(): { string }
    return AssetIdLogic.collectFromMaps({
        hudAssets,
        indexAssets,
        inventoryAssets,
        shopAssets,
        rewardsAssets,
        dailyAssets,
        upgradesAssets,
        offlineAssets,
        {
            revealSpin = REVEAL_SPIN,
            notifyBg = NOTIFY_BG,
        },
    })
end

local function listSoundIds(): { string }
    local raw: { string } = {}
    for _, entry in SoundDatabase do
        table.insert(raw, entry.id)
    end
    table.insert(raw, CollapseConfig.SoundCrack)
    table.insert(raw, CollapseConfig.SoundWhoosh)
    table.insert(raw, CollapseConfig.SoundDebris)
    return AssetIdLogic.mergeUnique({ raw })
end

function AssetPreload.listIds(): { string }
    return AssetIdLogic.mergeUnique({ listImageIds(), listSoundIds(), { RUN_ANIM } })
end

local function ensureCache(playerGui: PlayerGui): (Folder, Folder)
    local gui = UiScreen.ensure(playerGui, "AssetCache", "hud")
    gui.DisplayOrder = -50
    gui.Enabled = true

    local canvas = gui:FindFirstChild("Pin")
    if canvas == nil or not canvas:IsA("CanvasGroup") then
        if canvas then
            canvas:Destroy()
        end
        local pin = Instance.new("CanvasGroup")
        pin.Name = "Pin"
        pin.BackgroundTransparency = 1
        pin.GroupTransparency = 0.999
        pin.Size = UDim2.fromScale(1, 1)
        pin.Position = UDim2.new(1, -1, 1, -1)
        pin.Parent = gui
        canvas = pin
    end

    local images = canvas:FindFirstChild("Images")
    if images == nil or not images:IsA("Folder") then
        if images then
            images:Destroy()
        end
        local folder = Instance.new("Folder")
        folder.Name = "Images"
        folder.Parent = canvas
        images = folder
    end

    local sounds = gui:FindFirstChild("Sounds")
    if sounds == nil or not sounds:IsA("Folder") then
        if sounds then
            sounds:Destroy()
        end
        local folder = Instance.new("Folder")
        folder.Name = "Sounds"
        folder.Parent = gui
        sounds = folder
    end

    return images :: Folder, sounds :: Folder
end

local function buildInstances(playerGui: PlayerGui): { Instance }
    local imagesFolder, soundsFolder = ensureCache(playerGui)
    imagesFolder:ClearAllChildren()
    soundsFolder:ClearAllChildren()

    local instances: { Instance } = {}

    for _, id in listImageIds() do
        local img = Instance.new("ImageLabel")
        img.Name = "PreImg"
        img.BackgroundTransparency = 1
        img.ImageTransparency = 0.99
        img.Size = UDim2.fromScale(1, 1)
        img.Image = id
        img.ScaleType = Enum.ScaleType.Fit
        img.Parent = imagesFolder
        table.insert(instances, img)
    end

    for _, id in listSoundIds() do
        local sound = Instance.new("Sound")
        sound.Name = "PreSnd"
        sound.SoundId = id
        sound.Volume = 0
        sound.Parent = soundsFolder
        table.insert(instances, sound)
    end

    local anim = Instance.new("Animation")
    anim.Name = "Pre_Run"
    anim.AnimationId = RUN_ANIM
    anim.Parent = soundsFolder
    table.insert(instances, anim)

    return instances
end

export type ProgressFn = (progress: number, loaded: number, total: number) -> ()

local function preloadList(instances: { Instance }, onProgress: ProgressFn?, progressFrom: number, progressTo: number)
    local total = math.max(#instances, 1)
    local loaded = 0
    if onProgress then
        onProgress(progressFrom, 0, total)
    end
    for i, inst in instances do
        pcall(function()
            ContentProvider:PreloadAsync({ inst })
        end)
        loaded += 1
        if onProgress then
            local t = progressFrom + (progressTo - progressFrom) * (loaded / total)
            onProgress(t, loaded, total)
        end
        if i % 6 == 0 then
            task.wait()
        end
    end
    if onProgress then
        onProgress(progressTo, total, total)
    end
end

local function collectMeshLike(root: Instance?, budget: number, into: { Instance }, seen: { [Instance]: boolean })
    if root == nil or budget <= 0 then
        return budget
    end
    for _, d in root:GetDescendants() do
        if budget <= 0 then
            break
        end
        if seen[d] then
            continue
        end
        if
            d:IsA("MeshPart")
            or d:IsA("Decal")
            or d:IsA("Texture")
            or d:IsA("SpecialMesh")
            or d:IsA("SurfaceAppearance")
        then
            seen[d] = true
            table.insert(into, d)
            budget -= 1
        end
    end
    return budget
end

--- Yields until critical UI/SFX assets are fetched (best-effort).
function AssetPreload.run(playerGui: PlayerGui, onProgress: ProgressFn?)
    preloadList(buildInstances(playerGui), onProgress, 0, 1)
end

--- Prefetch mesh/textures from ReplicatedStorage templates (always replicated).
function AssetPreload.warmTemplates(onProgress: ProgressFn?)
    local instances: { Instance } = {}
    local seen: { [Instance]: boolean } = {}
    local budget = 220
    budget = collectMeshLike(ContentRoots.assets(), budget, instances, seen)
    budget = collectMeshLike(ReplicatedStorage:FindFirstChild("BrainrotPack"), budget, instances, seen)
    budget = collectMeshLike(ReplicatedStorage:FindFirstChild("BrainrotGroups"), budget, instances, seen)
    preloadList(instances, onProgress, 0, 1)
end

--- After server stream prefetch: warm MeshParts that are now on the client under Zones.
function AssetPreload.warmStreamedZones(player: Player, onProgress: ProgressFn?)
    local instances: { Instance } = {}
    local seen: { [Instance]: boolean } = {}
    local budget = 280
    local zones = BaseLayout.getZonesForPlayer(player) or BaseLayout.getZones()
    budget = collectMeshLike(zones, budget, instances, seen)
    local base = BaseLayout.getForUserId(player.UserId) or BaseLayout.getLocal()
    budget = collectMeshLike(base, budget, instances, seen)
    -- Shared Workspace.Zones if distinct from lane folder.
    local shared = Workspace:FindFirstChild("Zones")
    if shared and shared:IsA("Folder") and shared ~= zones then
        collectMeshLike(shared, budget, instances, seen)
    end
    preloadList(instances, onProgress, 0, 1)
end

return AssetPreload
