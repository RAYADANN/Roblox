--!strict
-- Глубина и зона (GDD 4.6, contracts 2: depth = CliffEdge.Y − bodyY).

export type ZoneInfo = { index: number, name: string, top: number, bottom: number }

local DepthLogic = {}

function DepthLogic.depth(cliffY: number, bodyY: number): number
    return math.max(0, cliffY - bodyY)
end

function DepthLogic.toMeters(depthStuds: number, metersPerStud: number): number
    return math.floor(depthStuds * metersPerStud + 0.5)
end

-- Индекс зоны на глубине: зона, чей диапазон [top, bottom) содержит depth.
-- Выше первой зоны → первая; ниже последней → последняя. Пустой список → 0.
function DepthLogic.zoneAt(depth: number, zones: { ZoneInfo }): number
    local best = 0
    local bestTop = -math.huge
    for _, z in zones do
        if depth >= z.top and z.top >= bestTop then
            best = z.index
            bestTop = z.top
        end
    end
    if best == 0 and #zones > 0 then
        local first = zones[1]
        for _, z in zones do
            if z.top < first.top then
                first = z
            end
        end
        best = first.index
    end
    return best
end

return DepthLogic
