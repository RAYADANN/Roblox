--!strict
-- Kraken Car — Second Chance (AUTO, GDD-core-v3 §6): один раз за заход, когда тело почти остановилось
-- (скорость < TriggerSpeed дольше TriggerTime), щупальце хватает его (WindUp: тело держится на месте) и
-- швыряет вперёд по желобу с подъёмом (FlingSpeed). Не срабатывает у запертых ворот/в ловушке — ворота всё
-- равно отбивают тело (ObstacleReactor). Feedback: _start (схватило), _hit (бросок), _end. Щупальце — VFX.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityLogic = require(ReplicatedStorage.shared.logic.AbilityLogic)
local BodyControl = require(script.Parent.Parent.flight.BodyControl)
local Chute = require(script.Parent.Chute)

local SecondChance = {}

local function vehicleOf(r: any): Instance?
    local v = r.ctx.vehicle
    return if v and v.Parent then v else nil
end

function SecondChance.step(r: any, dt: number, now: number, f: any)
    local d = r.data
    local p = r.def.params
    if d.phase == nil then
        if f.blocked then
            d.slowFor = 0
            return
        end
        local speed = f.torso.AssemblyLinearVelocity.Magnitude
        d.slowFor = if speed < p.TriggerSpeed then (d.slowFor or 0) + dt else 0
        if d.slowFor >= p.TriggerTime and r:tryUse("auto") then
            d.phase = "hold"
            d.flingAt = now + p.WindUp
            r:fx("start", {
                position = f.torso.Position,
                target = f.torso,
                source = vehicleOf(r),
                duration = p.WindUp,
            })
        end
    elseif d.phase == "hold" then
        -- щупальце держит: тело не падает и не катится, пока идёт замах
        BodyControl.setVelocity(f.character, Vector3.zero)
        f.onVelocityChanged()
        if now >= d.flingAt then
            local fwd = Chute.forward(
                f.torso.Position,
                f.torso.AssemblyLinearVelocity,
                r.ctx.launchDir,
                r.params
            )
            local x, y, z = AbilityLogic.flingDir(fwd.X, fwd.Y, fwd.Z, p.FlingUp)
            local dir = Vector3.new(x, y, z)
            BodyControl.setVelocity(f.character, dir * math.min(p.FlingSpeed, r.def.maxSpeed))
            f.onVelocityChanged()
            d.phase = "fling"
            d.endAt = now + math.max(r.def.duration - p.WindUp, 0.2)
            r:fx("hit", {
                position = f.torso.Position,
                direction = dir,
                speed = p.FlingSpeed,
                target = f.torso,
                source = vehicleOf(r),
            })
        end
    elseif d.phase == "fling" and now >= d.endAt then
        d.phase = "done"
        r:fx("end", { position = f.torso.Position, target = f.torso })
    end
end

function SecondChance.blocksStop(r: any, _now: number): boolean
    local ph = r.data.phase
    return ph == "hold" or ph == "fling"
end

return SecondChance
