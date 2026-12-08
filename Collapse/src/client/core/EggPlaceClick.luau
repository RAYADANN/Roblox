--!strict
-- Click EggPlace while carrying an egg → PlaceEgg intent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local Zap = require(script.Parent.Parent.net.NetClient)

local EggPlaceClick = {}

local _trove: any = nil
local _lastFireAt = 0
local FIRE_COOLDOWN = 0.25

local function isBagEggTool(tool: Instance): boolean
    return tool:IsA("Tool") and tool:GetAttribute("CollapseEgg") == true
end

local function hasPlantableEgg(): boolean
    local player = Players.LocalPlayer
    local character = player.Character
    if character then
        for _, child in character:GetChildren() do
            if
                child:GetAttribute("Carried") == true
                and (child:IsA("Model") or child:IsA("BasePart"))
            then
                return true
            end
            if isBagEggTool(child) then
                return true
            end
        end
    end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, child in backpack:GetChildren() do
            if isBagEggTool(child) then
                return true
            end
        end
    end
    return false
end

local function isEggPlace(inst: Instance?): boolean
    local current = inst
    while current do
        if current.Name == "EggPlace" and current:IsA("BasePart") then
            return true
        end
        current = current.Parent
    end
    return false
end

local function tryPlace()
    if not hasPlantableEgg() then
        return
    end
    local now = os.clock()
    if now - _lastFireAt < FIRE_COOLDOWN then
        return
    end

    local camera = Workspace.CurrentCamera
    if not camera then
        return
    end
    local mouseLoc = UserInputService:GetMouseLocation()
    local ray = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local character = Players.LocalPlayer.Character
    if character then
        params.FilterDescendantsInstances = { character }
    end

    local result = Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
    if not result or not isEggPlace(result.Instance) then
        return
    end

    _lastFireAt = now
    Zap.PlaceEgg.Fire({
        position = result.Position,
    })
end

function EggPlaceClick.start()
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    _trove:Connect(UserInputService.InputBegan, function(input: InputObject, gameProcessed: boolean)
        if gameProcessed then
            return
        end
        if
            input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            tryPlace()
        end
    end)
end

function EggPlaceClick.stop()
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
end

return EggPlaceClick
