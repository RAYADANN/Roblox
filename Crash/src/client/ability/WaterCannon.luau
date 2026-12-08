--!strict
-- Fire Truck — Water Cannon (TAP, GDD-core-v3 §6): струя из машины толкает тело вперёд по желобу,
-- +PushSpeed studs/s за duration (плавно, не удар), минимум до MinSpeedAfter. Во время слоумо струя ждёт
-- его конца (иначе SlowMo при выходе умножит добавку). Feedback: _start (нажатие, струя пошла),
-- _hit (струя достала тело — первый кадр толчка), _end (струя кончилась). Визуал струи — VFX.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityLogic = require(ReplicatedStorage.shared.logic.AbilityLogic)
local BodyControl = require(script.Parent.Parent.flight.BodyControl)
local Chute = require(script.Parent.Chute)
local SlowMo = require(script.Parent.Parent.fx.SlowMo)

local WaterCannon = {}

local function vehicleOf(r: any): Instance?
    local v = r.ctx.vehicle
    return if v and v.Parent then v else nil
end

function WaterCannon.onUse(r: any, _now: number)
    r.data.phase = "wait" -- ждём конца слоумо (обычно сразу)
    local torso = BodyControl.torso(r.ctx.character)
    r:fx("start", {
        position = if torso then torso.Position else nil,
        source = vehicleOf(r),
        target = torso,
        duration = r.def.duration,
    })
end

function WaterCannon.step(r: any, dt: number, now: number, f: any)
    local d = r.data
    if d.phase == "wait" then
        if SlowMo.isActive() then
            return
        end
        local v = f.torso.AssemblyLinearVelocity
        local dir = Chute.forward(f.torso.Position, v, r.ctx.launchDir, r.params)
        local along = math.max(v:Dot(dir), 0)
        d.phase = "push"
        d.t0 = now
        d.total = AbilityLogic.pushTarget(r.def, along) - along
        d.done = 0
        r:fx("hit", {
            position = f.torso.Position,
            direction = dir,
            velocity = v,
            speed = v.Magnitude,
            source = vehicleOf(r),
            target = f.torso,
            duration = r.def.duration,
        })
    end
    if d.phase == "push" then
        local v = f.torso.AssemblyLinearVelocity
        local dir = Chute.forward(f.torso.Position, v, r.ctx.launchDir, r.params)
        -- равномерно за duration; за кадр добавка мала (< порога удара ImpactMinDeltaV) — не кость
        local dv = math.min(d.total * dt / r.def.duration, d.total - d.done)
        if dv > 0 then
            d.done += dv
            BodyControl.addVelocity(f.character, dir * dv)
        end
        if d.done >= d.total - 1e-3 or now - d.t0 >= r.def.duration + 0.1 then
            d.phase = "done"
            r:fx("end", { position = f.torso.Position, target = f.torso, source = vehicleOf(r) })
        end
    end
end

function WaterCannon.blocksStop(r: any, _now: number): boolean
    local p = r.data.phase
    return p == "wait" or p == "push"
end

return WaterCannon
