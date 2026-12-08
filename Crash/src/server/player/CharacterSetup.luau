--!strict
-- Подготовка персонажа: группа коллизий (тела игроков не сталкиваются, GDD 12), гуманоид не умирает
-- от выключенных суставов, рэгдолл-риг строится заранее, спавн у своего гаража.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(ReplicatedStorage.shared.world.CollisionGroups)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)

export type Deps = { spawnCFrame: (player: Player) -> CFrame? }

local CharacterSetup = {}

local APPEARANCE_TIMEOUT = 6

local function waitAppearance(player: Player, character: Model)
    local t0 = os.clock()
    while
        not player:HasAppearanceLoaded()
        and character.Parent
        and os.clock() - t0 < APPEARANCE_TIMEOUT
    do
        task.wait(0.1)
    end
end

local function onCharacter(player: Player, character: Model, deps: Deps)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if not humanoid or not humanoid:IsA("Humanoid") then
        Logger.warn("Character", `{player.Name}: нет Humanoid`)
        return
    end
    humanoid.BreakJointsOnDeath = false
    humanoid.RequiresNeck = false

    CollisionGroups.assign(character, CollisionGroups.Players)
    character.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then
            d.CollisionGroup = CollisionGroups.Players
        end
    end)

    local cf = deps.spawnCFrame(player)
    if cf then
        task.defer(function()
            if character.Parent then
                character:PivotTo(cf)
            end
        end)
    end

    -- Внешность меняет части тела и моторы, поэтому риг строим после её загрузки.
    waitAppearance(player, character)
    if character.Parent then
        RagdollRig.build(character)
    end
end

function CharacterSetup.watch(player: Player, deps: Deps)
    player.CharacterAdded:Connect(function(character)
        onCharacter(player, character, deps)
    end)
    if player.Character then
        task.spawn(onCharacter, player, player.Character, deps)
    end
end

return CharacterSetup
