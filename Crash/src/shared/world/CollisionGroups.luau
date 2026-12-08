--!strict
-- Группы коллизий (GDD 12: тела игроков друг с другом не сталкиваются; contracts 3: машина ↔ игрок нет).

local PhysicsService = game:GetService("PhysicsService")

local CollisionGroups = {
    Players = "Players",
    Vehicles = "Vehicles",
}

-- Вызывается один раз на сервере при старте.
function CollisionGroups.setup()
    for _, name in { CollisionGroups.Players, CollisionGroups.Vehicles } do
        if not PhysicsService:IsCollisionGroupRegistered(name) then
            PhysicsService:RegisterCollisionGroup(name)
        end
    end
    PhysicsService:CollisionGroupSetCollidable(
        CollisionGroups.Players,
        CollisionGroups.Players,
        false
    )
    PhysicsService:CollisionGroupSetCollidable(
        CollisionGroups.Players,
        CollisionGroups.Vehicles,
        false
    )
    -- машины соседних полос и обломки друг с другом не сталкиваются
    PhysicsService:CollisionGroupSetCollidable(
        CollisionGroups.Vehicles,
        CollisionGroups.Vehicles,
        false
    )
end

function CollisionGroups.assign(root: Instance, group: string)
    if root:IsA("BasePart") then
        root.CollisionGroup = group
    end
    for _, d in root:GetDescendants() do
        if d:IsA("BasePart") then
            d.CollisionGroup = group
        end
    end
end

return CollisionGroups
