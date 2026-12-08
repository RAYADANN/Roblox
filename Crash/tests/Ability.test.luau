--!strict
--# selene: allow(incorrect_standard_library_use) -- Lune: require по строке
-- Способности (GDD-core-v3 §6), ворота §31, лёд зоны 6.
local AbilityLogic = require("../src/shared/logic/AbilityLogic")
local Balance = require("../src/shared/config/Balance")
local BumperLogic = require("../src/shared/logic/BumperLogic")
local GateLogic = require("../src/shared/logic/GateLogic")

local B = Balance :: any
local A = Balance.Abilities

local function state(id: string): AbilityLogic.State
    return AbilityLogic.new(A[id] :: any)
end

local function srv(claim: string, flightTime: number, separated: boolean, speed: number)
    return {
        claimId = claim,
        flightTime = flightTime,
        separated = separated,
        recentMaxSpeed = speed,
    }
end

return {
    ["config: first three abilities wired to their vehicles"] = function(expect)
        expect(Balance.Vehicles.RocketCouch.ability).toEqual("CouchRocket")
        expect(Balance.Vehicles.KrakenCar.ability).toEqual("SecondChance")
        expect(Balance.Vehicles.FireTruck.ability).toEqual("WaterCannon")
        expect(A.CouchRocket.trigger).toEqual("Auto")
        expect(A.SecondChance.trigger).toEqual("Auto")
        expect(A.WaterCannon.trigger).toEqual("Tap")
        expect(A.WaterCannon.params.PushSpeed).toEqual(40) -- GDD: +40 studs/s
        expect(A.CouchRocket.duration).toEqual(3) -- GDD: 3 с на диване
        for id, def in A do
            expect(def.id).toEqual(id)
            expect(def.uses >= 1).toBeTruthy()
        end
    end,
    ["anti-cheat bounds: ability speeds never exceed body max / vertical limit"] = function(expect)
        for _, def in A do
            expect(def.maxSpeed <= Balance.Body.MaxSpeed).toBeTruthy()
        end
        expect(Balance.Body.MaxSpeed <= Balance.Validation.MaxVerticalSpeed).toBeTruthy()
        expect(A.SecondChance.params.FlingSpeed <= A.SecondChance.maxSpeed).toBeTruthy()
        -- Second Chance срабатывает раньше, чем остановка закончит заход
        expect(A.SecondChance.params.TriggerSpeed > Balance.Stop.SpeedThreshold).toBeTruthy()
        expect(A.SecondChance.params.TriggerTime < Balance.Stop.SlowTime).toBeTruthy()
    end,
    ["forVehicle: no ability / not implemented yet -> nil"] = function(expect)
        expect(AbilityLogic.forVehicle(B, "ShoppingCart")).toEqual(nil)
        expect(AbilityLogic.forVehicle(B, "HotRod")).toEqual(nil) -- FlameStart ещё не сделана
        expect((AbilityLogic.forVehicle(B, "KrakenCar") :: any).id).toEqual("SecondChance")
    end,
    ["tap: not armed, ready delay, once per run, no reuse"] = function(expect)
        local s = state("WaterCannon")
        local ok, why = AbilityLogic.use(s, 10)
        expect(ok).toBeFalsy()
        expect(why).toEqual("not_armed")
        AbilityLogic.arm(s, 10)
        ok, why = AbilityLogic.use(s, 10.2)
        expect(why).toEqual("not_ready") -- readyDelay 0.6
        expect(AbilityLogic.ui(s, 10.2).ready).toBeFalsy()
        expect(AbilityLogic.ui(s, 10.7).ready).toBeTruthy()
        ok = AbilityLogic.use(s, 10.7)
        expect(ok).toBeTruthy()
        expect(AbilityLogic.isActive(s, 11.0)).toBeTruthy()
        expect(AbilityLogic.isActive(s, 11.6)).toBeFalsy()
        ok, why = AbilityLogic.use(s, 20)
        expect(ok).toBeFalsy()
        expect(why).toEqual("no_uses")
        local ui = AbilityLogic.ui(s, 20)
        expect(ui.usesLeft).toEqual(0)
        expect(ui.usedAt).toEqual(10.7)
        expect(ui.trigger).toEqual("Tap")
        expect(ui.name).toEqual("Water Cannon")
    end,
    ["multi-use ability: cooldown and effect duration gate the next use"] = function(expect)
        local def = table.clone(A.WaterCannon :: any)
        def.uses = 2
        def.cooldown = 1.5
        def.readyDelay = 0
        local s = AbilityLogic.new(def)
        AbilityLogic.arm(s, 0)
        expect((AbilityLogic.use(s, 1))).toBeTruthy()
        local ok, why = AbilityLogic.use(s, 2)
        expect(ok).toBeFalsy()
        expect(why).toEqual("cooldown")
        expect((AbilityLogic.use(s, 2.6))).toBeTruthy()
        expect(AbilityLogic.usesLeft(s)).toEqual(0)
    end,
    ["passive never 'used'"] = function(expect)
        local def = table.clone(A.WaterCannon :: any)
        def.trigger = "Passive"
        local s = AbilityLogic.new(def)
        AbilityLogic.arm(s, 0)
        expect((AbilityLogic.use(s, 5))).toBeFalsy()
    end,
    ["server: wrong ability, no ability, too early, not separated"] = function(expect)
        local ok, why = AbilityLogic.serverValidate(nil, srv("WaterCannon", 5, true, 100), 5)
        expect(why).toEqual("no_ability")
        local s = state("WaterCannon")
        ok, why = AbilityLogic.serverValidate(s, srv("CouchRocket", 5, true, 100), 5)
        expect(why).toEqual("wrong_ability")
        ok, why = AbilityLogic.serverValidate(s, srv("WaterCannon", 0.2, true, 100), 5)
        expect(why).toEqual("too_early")
        ok, why = AbilityLogic.serverValidate(s, srv("WaterCannon", 3, false, 100), 5)
        expect(why).toEqual("not_armed")
        ok = AbilityLogic.serverValidate(s, srv("WaterCannon", 3, true, 100), 5)
        expect(ok).toBeTruthy()
        ok, why = AbilityLogic.serverValidate(s, srv("WaterCannon", 9, true, 100), 9)
        expect(ok).toBeFalsy()
        expect(why).toEqual("no_uses") -- повтор заявки = ложная
    end,
    ["server: couch rocket only before separation"] = function(expect)
        local s = state("CouchRocket")
        local ok, why = AbilityLogic.serverValidate(s, srv("CouchRocket", 1, true, 150), 1)
        expect(ok).toBeFalsy()
        expect(why).toEqual("condition")
        ok = AbilityLogic.serverValidate(s, srv("CouchRocket", 1, false, 150), 1)
        expect(ok).toBeTruthy()
        expect(AbilityLogic.separationDelay(A.CouchRocket :: any)).toEqual(4)
        expect(AbilityLogic.separationDelay(A.WaterCannon :: any)).toEqual(0)
        expect(AbilityLogic.separationDelay(nil)).toEqual(0)
    end,
    ["server: second chance only when the body nearly stopped"] = function(expect)
        local s = state("SecondChance")
        local ok, why = AbilityLogic.serverValidate(s, srv("SecondChance", 6, true, 120), 6)
        expect(ok).toBeFalsy()
        expect(why).toEqual("condition")
        ok = AbilityLogic.serverValidate(s, srv("SecondChance", 6, true, 9), 6)
        expect(ok).toBeTruthy()
    end,
    ["effects math: fling dir, push target, rocket target"] = function(expect)
        local x, y, z = AbilityLogic.flingDir(0, -0.17, -0.98, 0.35)
        expect(math.sqrt(x * x + y * y + z * z)).toBeCloseTo(1, 1e-6)
        expect(y > 0).toBeTruthy() -- дуга вверх даже на склоне
        expect(z < -0.9).toBeTruthy()
        local wc = A.WaterCannon :: any
        expect(AbilityLogic.pushTarget(wc, 100)).toEqual(140)
        expect(AbilityLogic.pushTarget(wc, 0)).toEqual(60) -- почти стоит → минимум
        expect(AbilityLogic.pushTarget(wc, 290)).toEqual(300) -- потолок
        local cr = A.CouchRocket :: any
        expect(AbilityLogic.rocketTarget(cr, 204, 300)).toBeCloseTo(255)
        expect(AbilityLogic.rocketTarget(cr, 280, 300)).toEqual(280)
    end,
    ["gate launch §31: k scaling, never slower, capped"] = function(expect)
        local k = Balance.Gates.LaunchSpeedK
        expect(k >= 0.9 and k <= 1.0).toBeTruthy()
        -- базовая машина редкости ворот (Lv1, Miss) ≈ GateLaunchSpeed этих ворот (±6 %)
        for _, r in { "Epic", "Legendary", "Mythic" } do
            local rank = Balance.Rarity[r].rank
            local gate = Balance.Zones[rank].gateLaunchSpeed :: number
            local v = Balance.Rarity[r].baseSpeed * k
            expect(math.abs(v - gate) / gate <= 0.06).toBeTruthy()
        end
        -- быстрее/прокачаннее → сильнее выстрел
        local slow = GateLogic.launchSpeed(80, 115, 121, k, 300)
        local fast = GateLogic.launchSpeed(80, 115, 167, k, 300)
        expect(slow).toBeCloseTo(115)
        expect(fast > slow).toBeTruthy()
        expect(GateLogic.launchSpeed(250, 115, 121, k, 300)).toEqual(250) -- не тормозит
        expect(GateLogic.launchSpeed(80, 200, 400, k, 300)).toEqual(300) -- потолок
        expect(GateLogic.launchSpeed(310, 200, 400, k, 300)).toEqual(310) -- уже быстрее потолка — не трогаем
    end,
    -- калибровка 02.11: лёд 0.02 → 0.06 (тело не останавливалось до таймаута); скользче зон 3–8, кроме себя
    ["ice caves: slipperier than every zone from Old Mine down"] = function(expect)
        local f = Balance.Slide.ZoneFriction
        for i = 3, #f do
            if i ~= 6 then
                expect(f[6] < f[i]).toBeTruthy()
            end
        end
        expect(f[6] >= 0.05).toBeTruthy() -- не катится до таймаута
        expect(Balance.Zones[6].name).toEqual("Ice Caves")
    end,
    ["bumper: armor keeps part of the lost speed (calibration 02.11)"] = function(expect)
        local force = Balance.Obstacles.BumperForce
        -- Mythic (armor .52) лобовой удар на 303 → ≈ 180+, а не ≈ BumperForce
        local mythic = BumperLogic.exitSpeed(303, force, Balance.Armor.Mythic)
        expect(mythic >= 170 and mythic <= 200).toBeTruthy()
        -- Common (armor 0) — как раньше: только отскок
        expect(BumperLogic.exitSpeed(303, force, Balance.Armor.Common)).toEqual(force)
        -- редкость выше → скорость выше
        local epic = BumperLogic.exitSpeed(200, force, Balance.Armor.Epic)
        local legendary = BumperLogic.exitSpeed(200, force, Balance.Armor.Legendary)
        expect(legendary > epic).toBeTruthy()
        -- скользящий удар, отбойник разогнал — броня не добавляет и не тормозит
        expect(BumperLogic.exitSpeed(60, 90, 0.52)).toEqual(90)
        -- никогда не быстрее, чем до удара
        expect(BumperLogic.exitSpeed(300, 70, 1) <= 300).toBeTruthy()
    end,
    ["bumper: slow bodies get a soft push, fast ones the full force (pinball fix 02.11)"] = function(
        expect
    )
        local O = Balance.Obstacles
        local force = O.BumperForce
        local function push(incoming: number): number
            return BumperLogic.pushSpeed(force, incoming, O.BumperMinPush, O.BumperPushGain)
        end
        -- медленное тело (5–10 studs/s в поверхность) → минимальный толчок, а не 70: оседает между CrashPad
        expect(push(5)).toEqual(O.BumperMinPush)
        expect(push(10)).toEqual(O.BumperMinPush)
        expect(push(10) < force * 0.5).toBeTruthy()
        -- средняя скорость → пропорционально
        expect(math.abs(push(40) - 40 * O.BumperPushGain) < 1e-6).toBeTruthy()
        -- быстрое тело → полный BumperForce, как в §34
        expect(push(100)).toEqual(force)
        expect(push(300)).toEqual(force)
        -- отрицательная (уже отражённая) скорость не даёт меньше минимума
        expect(push(-30)).toEqual(O.BumperMinPush)
        -- никогда не больше BumperForce
        expect(BumperLogic.pushSpeed(10, 300, 20, 1.2)).toEqual(10)
    end,
    ["booster: speed floor by vehicle keeps speed bands (speed bands 02.11)"] = function(expect)
        local O = Balance.Obstacles
        local max = Balance.Body.MaxSpeed
        -- по умолчанию полов нет: старый бустер = просто + BoostSpeed
        expect(O.BoostLaunchFrac).toEqual(0)
        expect(O.BoostPassSpeed).toEqual(0)
        expect(BumperLogic.boostDelta(50, 127, O.BoostLaunchFrac, 0, 40, max)).toEqual(40)
        -- пол: медленное тело поднимается до launch × frac, быстрое не трогается (ряды не складываются)
        expect(
            math.abs(BumperLogic.boostDelta(20, 127, 0.75, 0, 0, max) - (127 * 0.75 - 20)) < 1e-6
        ).toBeTruthy()
        expect(BumperLogic.boostDelta(200, 127, 0.75, 0, 0, max)).toEqual(0)
        -- Lv10 / Perfect / мутация (выше launch) → выше пол → глубже остановка
        local lv1 = BumperLogic.boostDelta(0, 127, 0.75, 0, 0, max)
        local lv10 = BumperLogic.boostDelta(0, 127 * 1.198, 0.75, 0, 0, max)
        expect(lv10 > lv1).toBeTruthy()
        -- тело с рангом выше зоны: не меньше pass
        expect(BumperLogic.boostDelta(10, 127, 0.75, 160, 0, max)).toEqual(150)
        -- никогда не выше MaxSpeed и не отрицательно
        expect(BumperLogic.boostDelta(0, 500, 1, 400, 0, max)).toEqual(max)
        expect(BumperLogic.boostDelta(-50, -10, -1, -5, -5, max)).toEqual(0)
    end,
    ["booster: touch that adds no speed is silent (§34b, 02.11)"] = function(expect)
        local O = Balance.Obstacles
        local max = Balance.Body.MaxSpeed
        local silent = O.BoostSilentBelow
        expect(silent > 0).toBeTruthy()
        -- pass-only ряд (BoostSpeed 0, Frac 0, Pass 200): тело своей зоны (pass не применяется) → 0 → немо
        local own = BumperLogic.boostDelta(60, 127, 0, 0, 0, max)
        expect(own).toEqual(0)
        expect(BumperLogic.boostFires(own, silent)).toEqual(false)
        -- то же тело с рангом выше зоны (pass 200) → прибавка → эффект и комбо
        expect(BumperLogic.boostFires(BumperLogic.boostDelta(60, 127, 0, 200, 0, max), silent)).toEqual(
            true
        )
        -- тело уже быстрее пола → немо; медленнее → срабатывает
        expect(BumperLogic.boostFires(BumperLogic.boostDelta(220, 127, 0.75, 200, 0, max), silent)).toEqual(
            false
        )
        expect(BumperLogic.boostFires(BumperLogic.boostDelta(20, 127, 0.75, 0, 0, max), silent)).toEqual(
            true
        )
        -- старый бустер (+BoostSpeed) всегда срабатывает
        expect(
            BumperLogic.boostFires(
                BumperLogic.boostDelta(250, 127, 0, 0, O.BoostSpeed, max),
                silent
            )
        ).toEqual(true)
        -- шум у самого пола (меньше порога) — немо; минимальный порог не нулевой
        expect(BumperLogic.boostFires(silent * 0.5, silent)).toEqual(false)
        expect(BumperLogic.boostFires(0, 0)).toEqual(false)
    end,
    ["bumper: armor does not open gates (rank check is separate)"] = function(expect)
        -- ворота смотрят только на ранг: Rare (rank 3) не проходит в зону 4 при любой скорости
        local zones = Balance.Zones :: any
        local list = {}
        for i, z in zones do
            table.insert(list, { index = i, gateRank = z.gateRank })
        end
        expect(GateLogic.reachZone(list, Balance.Rarity.Rare.rank)).toEqual(3)
        expect(GateLogic.isBlocked(4, GateLogic.reachZone(list, Balance.Rarity.Rare.rank))).toBeTruthy()
    end,
}
