--!strict
-- Pure helpers for client asset preload lists.

local AssetIdLogic = {}

function AssetIdLogic.isPreloadable(id: string): boolean
    if typeof(id) ~= "string" or id == "" or id == "rbxassetid://0" then
        return false
    end
    return string.sub(id, 1, 11) == "rbxassetid:"
        or string.sub(id, 1, 9) == "rbxthumb:"
        or string.sub(id, 1, 9) == "rbxasset:"
end

--- Flatten string values from tables; skip nested non-string values.
function AssetIdLogic.collectFromMaps(maps: { { [string]: any } }): { string }
    local seen: { [string]: boolean } = {}
    local out: { string } = {}
    for _, map in maps do
        for _, value in map do
            if
                typeof(value) == "string"
                and AssetIdLogic.isPreloadable(value)
                and not seen[value]
            then
                seen[value] = true
                table.insert(out, value)
            end
        end
    end
    return out
end

function AssetIdLogic.mergeUnique(lists: { { string } }): { string }
    local seen: { [string]: boolean } = {}
    local out: { string } = {}
    for _, list in lists do
        for _, id in list do
            if AssetIdLogic.isPreloadable(id) and not seen[id] then
                seen[id] = true
                table.insert(out, id)
            end
        end
    end
    return out
end

return AssetIdLogic
