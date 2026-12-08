--!strict
-- Template id helpers for authored Base.Limited stand meshes (visual clone path only).

local MUTATION_ALIASES: { [string]: string } = {
    prysmatic = "prismatic",
    prism = "prismatic",
    gold = "golden",
}

local LimitedLogic = {}

function LimitedLogic.templateIdForStand(standId: string): string
    return "limited_" .. standId
end

function LimitedLogic.standIdFromTemplateId(templateId: string?): string?
    if typeof(templateId) ~= "string" or templateId == "" then
        return nil
    end
    return string.match(templateId, "^limited_(.+)$")
end

function LimitedLogic.normalizeMutationId(raw: string): string?
    if typeof(raw) ~= "string" or raw == "" then
        return nil
    end
    local lower = string.lower(raw)
    local aliased = MUTATION_ALIASES[lower] or lower
    local MutationDatabase
    if script and script.Parent then
        MutationDatabase = require(script.Parent.Parent.data.MutationDatabase)
    else
        MutationDatabase = require("../data/MutationDatabase")
    end
    if MutationDatabase.get(aliased) then
        return aliased
    end
    return nil
end

return LimitedLogic
