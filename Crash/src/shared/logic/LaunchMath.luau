--!strict
-- Скорость машины, масштаб по уровню, скорость вылета (GDD 4.1, 4.2, 6.4). Чистые функции.

local LaunchMath = {}

-- Скорость = база × множитель уровня × множитель мутации (GDD 4.1).
function LaunchMath.vehicleSpeed(
    baseSpeed: number,
    level: number,
    speedPerLevel: number,
    mutationSpeedMult: number
): number
    local levelMult = 1 + speedPerLevel * (math.max(level, 1) - 1)
    return baseSpeed * levelMult * mutationSpeedMult
end

-- Размер машины: 1 на уровне 1, maxScale на максимальном (GDD 6.4).
function LaunchMath.levelScale(level: number, maxLevel: number, maxScale: number): number
    if maxLevel <= 1 then
        return 1
    end
    local t = math.clamp((level - 1) / (maxLevel - 1), 0, 1)
    return 1 + (maxScale - 1) * t
end

-- Цена перехода с level на level+1.
function LaunchMath.upgradeCost(
    level: number,
    baseCost: number,
    growth: number,
    rarityMult: number
): number
    return math.floor(baseCost * rarityMult * growth ^ (math.max(level, 1) - 1) + 0.5)
end

function LaunchMath.launchSpeed(carSpeed: number, timingBonus: number): number
    return carSpeed * (1 + timingBonus)
end

return LaunchMath
