--!strict
-- Кувырки вместо скольжения (баг Б4, GDD 4.5 «тело кувыркается, бьётся о стены»).
-- 1) Скольжение по поверхности → торс раскручивается «катиться» вдоль скорости (ось = нормаль × скорость),
--    как настоящее тело, которое цепляется и переворачивается. Сила — по профилю Soft/Real.
-- 2) Тело прижалось к боковой стене → отскок к оси желоба с небольшим подбросом (не залипает в углу).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RagdollProfiles = require(ReplicatedStorage.shared.config.RagdollProfiles)

local TumbleAssist = {}

local MIN_SPEED = 15 -- медленнее — не помогаем: тело должно спокойно остановиться (иначе «вечный» заход)
local WALL_MIN_SPEED = 25 -- отскок от стены только на хорошей скорости
local GROUND_RAY = 3.5 -- до поверхности под торсом
local WALL_RAY = 3.5 -- до боковой стены
local WALL_COOLDOWN = 0.6
local ROLL_RADIUS = 1.6 -- «радиус» тела: скорость вращения ≈ скорость / радиус

export type State = { lastWallKick: number }

function TumbleAssist.new(): State
    return { lastWallKick = 0 }
end

local function addVelocity(parts: { BasePart }, dv: Vector3)
    for _, p in parts do
        p.AssemblyLinearVelocity += dv
    end
end

function TumbleAssist.step(
    st: State,
    torso: BasePart,
    parts: { BasePart },
    params: RaycastParams,
    profile: RagdollProfiles.Profile,
    dt: number,
    now: number
): boolean
    local v = torso.AssemblyLinearVelocity
    if v.Magnitude < MIN_SPEED then
        return false
    end
    local changed = false

    -- 1. Перекат по поверхности под телом
    local ground = workspace:Raycast(torso.Position, Vector3.new(0, -GROUND_RAY, 0), params)
    if ground then
        local n = ground.Normal
        local tangent = v - n * v:Dot(n)
        if tangent.Magnitude > MIN_SPEED then
            local axis = n:Cross(tangent.Unit)
            local spin = math.min(tangent.Magnitude / ROLL_RADIUS, profile.tumbleMaxSpin)
            local target = axis * spin
            local w = torso.AssemblyAngularVelocity
            local a = 1 - math.exp(-profile.tumbleGrip * dt)
            torso.AssemblyAngularVelocity = w:Lerp(target, a)
        end
    end

    -- 2. Отскок от боковой стены к оси желоба
    -- Тело должно ехать ВНИЗ (иначе это уступ/подъём — не мешаем останавливаться)
    if now - st.lastWallKick >= WALL_COOLDOWN and v.Magnitude >= WALL_MIN_SPEED and v.Y < -5 then
        local flat = Vector3.new(v.X, 0, v.Z)
        local side = if flat.Magnitude > 1e-3 then flat.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
        for _, dir in { side, -side } do
            local hit = workspace:Raycast(torso.Position, dir * WALL_RAY, params)
            -- стена — почти вертикальная поверхность (нормаль горизонтальна)
            if hit and math.abs(hit.Normal.Y) < 0.5 then
                st.lastWallKick = now
                local away = Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
                addVelocity(
                    parts,
                    away * profile.wallKick + Vector3.yAxis * profile.wallKick * 0.25
                )
                -- закрутка вокруг оси движения — тело переворачивается, а не едет боком
                local fwd = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
                torso.AssemblyAngularVelocity += fwd * profile.tumbleMaxSpin * 0.5 * (if dir
                        == side
                    then 1
                    else -1)
                changed = true
                break
            end
        end
    end
    return changed
end

return TumbleAssist
