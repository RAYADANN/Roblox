--!strict
-- Pure plot claim: pick / release Base1..N by OwnerUserId.

local BaseClaimLogic = {}

export type PlotRow = {
    name: string,
    ownerUserId: number?,
}

--- Prefer already-owned plot; else first free by list order.
function BaseClaimLogic.pickPlot(plots: { PlotRow }, userId: number): string?
    if userId <= 0 or #plots == 0 then
        return nil
    end
    for _, row in plots do
        if row.ownerUserId == userId then
            return row.name
        end
    end
    for _, row in plots do
        if row.ownerUserId == nil or row.ownerUserId <= 0 then
            return row.name
        end
    end
    return nil
end

function BaseClaimLogic.releasePlot(plots: { PlotRow }, userId: number): string?
    for _, row in plots do
        if row.ownerUserId == userId then
            return row.name
        end
    end
    return nil
end

return BaseClaimLogic
