--!strict
-- Finds the anchors of the Studio-built map (docs/MAP_BRIEF.md). The map is the source of truth for
-- positions: moving an anchor in Studio moves the gameplay with it. With streaming, client lookups may be nil.

local Workspace = game:GetService("Workspace")

local MapIndex = {}

MapIndex.GUARDIAN_SPOT = "Anchor_GuardianSpot"
MapIndex.TEAM_SPOT = "Anchor_TeamSpot"
MapIndex.FLOOR_SPAWN = "Anchor_FloorSpawn"
MapIndex.PLOT_SPAWN = "Anchor_PlotSpawn"

local function map(): Instance?
    return Workspace:FindFirstChild("Map")
end

function MapIndex.floor(floor: number): Model?
    local m = map()
    local tower = m and m:FindFirstChild("Tower")
    local f = tower and tower:FindFirstChild(`Floor_{floor}`)
    return if f and f:IsA("Model") then f else nil
end

function MapIndex.plot(index: number): Model?
    local m = map()
    local plots = m and m:FindFirstChild("Plots")
    local p = plots and plots:FindFirstChild(`Plot_{index}`)
    return if p and p:IsA("Model") then p else nil
end

local function anchorIn(parent: Instance?, name: string): BasePart?
    local a = parent and parent:FindFirstChild(name)
    return if a and a:IsA("BasePart") then a else nil
end

function MapIndex.floorAnchor(floor: number, name: string): CFrame?
    local a = anchorIn(MapIndex.floor(floor), name)
    return if a then a.CFrame else nil
end

function MapIndex.plotAnchor(index: number, name: string): CFrame?
    local a = anchorIn(MapIndex.plot(index), name)
    return if a then a.CFrame else nil
end

function MapIndex.pedestal(index: number, slot: number): BasePart?
    return anchorIn(MapIndex.plot(index), `Pedestal_{slot}`)
end

function MapIndex.dummy(index: number): Model?
    local plot = MapIndex.plot(index)
    local d = plot and plot:FindFirstChild("TrainingDummy")
    return if d and d:IsA("Model") then d else nil
end

function MapIndex.plotCount(): number
    local m = map()
    local plots = m and m:FindFirstChild("Plots")
    return if plots then #plots:GetChildren() else 0
end

return MapIndex
