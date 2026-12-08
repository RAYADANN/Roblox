--!strict
-- Режиссёр полной версии «Crash-test» (docs/case-opening-variants.md §3 B, раскадровка утверждена):
-- prep → [hold: тент, сирена — длинная версия] → разгон + лесенка цвета (+ UPGRADE!) → удар в слоумо →
-- [таран ломает стену — длинная версия]. Раскрытие, Cam_Hero и мутация — Reveal.luau.
-- Всё, что меняет мир, регистрируется в run.c (Stage.Cleanup) — уборка в CaseCutscene.

local TweenService = game:GetService("TweenService")

local Breakers = require(script.Parent.Breakers)
local Config = require(script.Parent.Config)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Kit = require(script.Parent.Kit)
local Shot = require(script.Parent.Shot)
local SlowMo = require(script.Parent.Parent.fx.SlowMo)
local Stage = require(script.Parent.Stage)

local Director = {}

export type Run = Kit.Run

-- ===== биты =====
local function prep(run: Run): boolean
    local r = run.r
    run.setPhase("Prep")
    Shot.letterbox(true, 0.3)
    Kit.whiteOut(run, "prep_in", Config.FlashIn)
    task.wait(Config.FlashIn)
    if not Kit.alive(run) then
        return false
    end
    -- сцена собирается под белым экраном
    Stage.saveBoxLook(run.c, r)
    Stage.lampsOff(r)
    for i = 1, run.caseStep do
        Stage.setLamp(r, i, Kit.stepColor(run, i))
    end
    local n = math.max(1, (run.info.casesOpened or 0) :: number)
    Stage.scoreboard(r, n, false)
    run.case = Stage.placeCase(run.c, r, run.info.caseTier)
    local sled = Stage.cloneProp(run.c, r, Config.SledFor(run.info.rarity))
    run.sled = sled
    if sled then
        local boosters = sled:FindFirstChild("UpgradeBoosters")
        if boosters then
            Stage.setVisible(boosters, false)
        end
        Stage.tint(sled, Kit.stepColor(run, run.caseStep))
        local tarp = sled:FindFirstChild("Tarp")
        if tarp then
            Stage.tint(tarp, Kit.color(run.info.rarity)) -- свет «течёт» из-под тента: цвет итога (честно)
        end
    end
    local dummy = Stage.cloneProp(run.c, r, "CrashDummy")
    run.dummy = dummy
    Director.placeSled(run, 0)
    local wide = r.cams.Cam_Wide
    if wide then
        local cf, fov = Shot.fromPart(wide)
        Shot.move(
            cf,
            fov - 4,
            run.beats.prep + run.beats.hold,
            Enum.EasingStyle.Sine,
            cf * CFrame.new(0, 0, 2),
            fov
        )
    end
    Kit.flash(run, "prep_out", Config.FlashIn * 1.5)
    Kit.fb(run, "cs_prep", {
        position = if Kit.att(run, "SledStart")
            then (Kit.att(run, "SledStart") :: Attachment).WorldPosition
            else nil,
    })
    return Kit.waitSim(run, run.beats.prep)
end

-- Длина разгона: из бита, но не дальше SledStart (длинные сани/таран не уезжают за камеру Cam_Wide).
function Director.runDistance(run: Kit.Run): number
    local start = Kit.att(run, "SledStart")
    local impact = Kit.att(run, "ImpactPoint")
    local sled = run.sled
    if not start or not impact or not sled then
        return run.beats.runStart
    end
    local room = (start.WorldPosition - impact.WorldPosition).Magnitude - Stage.frontReach(sled) + 1
    return math.min(run.beats.runStart, room)
end

-- Позиция саней: dist — сколько studs пройдено от старта (вдоль −Z).
function Director.placeSled(run: Run, dist: number)
    local sled = run.sled
    local impact = Kit.att(run, "ImpactPoint")
    if not sled or not impact then
        return
    end
    local front = Stage.frontReach(sled)
    local atImpact = impact.WorldCFrame * CFrame.new(0, 0, front)
    local start = atImpact * CFrame.new(0, 0, Director.runDistance(run))
    local bottom = start * CFrame.new(0, 0, -dist)
    local pivot = Stage.pivotForBottom(sled, bottom)
    sled:PivotTo(pivot)
    run.sledPos = bottom
    local dummy = run.dummy
    if dummy and dummy.PrimaryPart and dummy.PrimaryPart.Anchored and sled.PrimaryPart then
        Stage.seatDummy(dummy, sled.PrimaryPart)
    end
end

local function hold(run: Run): boolean
    if run.beats.hold <= 0 then
        return true
    end
    run.setPhase("Hold")
    local r = run.r
    -- кадр на таран под тентом: спереди-сбоку, низко (тент, «!» и свет из-под тента)
    if run.sledPos and run.sled then
        local c = Stage.center(run.sled)
        local from = CFrame.lookAt(c + Vector3.new(-13, 4, -20), c + Vector3.new(0, 0.5, 0))
        local to = CFrame.lookAt(c + Vector3.new(-11, 3.5, -17), c + Vector3.new(0, 1, 0))
        Shot.move(to, 50, run.beats.hold, Enum.EasingStyle.Sine, from, 56)
    end
    Kit.fb(run, "cs_siren")
    local blinks = 4
    local each = run.beats.hold * 0.6 / blinks
    for _ = 1, blinks do
        Stage.setUpgradeLamp(r, Kit.color(run.info.rarity))
        if not Kit.waitSim(run, each / 2) then
            return false
        end
        Stage.setUpgradeLamp(r, nil)
        if not Kit.waitSim(run, each / 2) then
            return false
        end
    end
    -- сдёрнуть тент: вверх-назад и растаять
    local sled = run.sled
    local tarp = sled and sled:FindFirstChild("Tarp")
    if tarp and tarp:IsA("Model") and tarp.PrimaryPart then
        local weld = tarp.PrimaryPart:FindFirstChild("TarpWeld")
        if weld and weld:IsA("WeldConstraint") then
            weld.Enabled = false
        end
        tarp.PrimaryPart.Anchored = true
        local from = tarp:GetPivot()
        local t0 = run.sim
        local dur = run.beats.hold * 0.4
        local parts = Stage.partsOf(tarp)
        run.tick = function()
            local a = math.clamp((run.sim - t0) / dur, 0, 1)
            local e = TweenService:GetValue(a, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            tarp:PivotTo(
                from * CFrame.new(0, 10 * e, 12 * e) * CFrame.Angles(math.rad(-50 * e), 0, 0)
            )
            for _, p in parts do
                p.LocalTransparencyModifier = e
            end
        end
        Kit.fb(run, "cs_tarp_pull", { position = from.Position })
        Kit.flash(run, "tarp", 0.25, Kit.color(run.info.rarity), 0.35)
        Feedback.addTrauma(0.25)
        if sled then
            Stage.tint(sled, Kit.color(run.info.rarity))
        end
    end
    return Kit.waitSim(run, run.beats.hold * 0.4)
end

local function upgradeBeat(run: Run, step: number)
    local r = run.r
    run.setPhase("Upgrade", { step = step })
    Stage.setUpgradeLamp(r, Kit.stepColor(run, run.resultStep))
    Stage.scoreboard(r, math.max(1, (run.info.casesOpened or 0) :: number), true)
    local sled = run.sled
    local boosters = sled and sled:FindFirstChild("UpgradeBoosters")
    if boosters then
        Stage.setVisible(boosters, true)
        Stage.tint(boosters, Kit.stepColor(run, step))
    end
    Kit.flash(run, "upgrade", 0.2, Kit.stepColor(run, step), 0.45)
    Feedback.addTrauma(0.35)
    Feedback.kickFov(6)
    Kit.fb(
        run,
        "cs_upgrade",
        { step = step, position = if run.sledPos then run.sledPos.Position else nil }
    )
end

local function ladderStep(run: Run, step: number)
    local c = Kit.stepColor(run, step)
    Stage.setLamp(run.r, step, c)
    if run.sled then
        Stage.tint(run.sled, c)
    end
    Feedback.addTrauma(0.12)
    Feedback.kickFov(3)
    Kit.fb(run, "cs_ladder_step", {
        step = step,
        stepRarity = Config.StepRarity[step],
        position = run.r.lamps[step] and run.r.lamps[step].Position or nil,
    })
    run.setPhase(
        if step > run.caseStep and run.info.upgraded then "Upgrade" else "Runup",
        { step = step }
    )
end

-- Длительность разгона: не меньше бита и не меньше лесенки (+ пауза UPGRADE, + 0,3 с запаса до удара).
local function runupTime(run: Run): number
    local steps = run.resultStep - run.caseStep
    local need = 0.3
        + steps * Config.LadderStep
        + (if steps > 0 then Config.UpgradeBreath else 0)
        + 0.3
    return math.max(run.beats.runup, need)
end

local function runup(run: Run): boolean
    run.setPhase("Runup", { step = run.caseStep })
    local T = runupTime(run)
    local D = Director.runDistance(run)
    local t0 = run.sim
    run.speed = 0
    local side = run.r.cams.Cam_Side
    local start = Kit.att(run, "SledStart")
    local camOffset = if side and start
        then side.Position - start.WorldPosition
        else Vector3.new(-13, 3, -2)
    local lookOffset = if side and start
        then ((side:GetAttribute("LookAt") :: Vector3?) or side.Position + Vector3.xAxis)
            - start.WorldPosition
        else Vector3.new(0, 4.7, -2)
    local baseFov = if side and typeof(side:GetAttribute("FOV")) == "number"
        then side:GetAttribute("FOV") :: number
        else 60
    run.tick = function()
        local u = math.clamp((run.sim - t0) / T, 0, 1)
        Director.placeSled(run, D * u * u) -- разгон с ускорением
        run.speed = 2 * D * u / T
    end
    Kit.fb(run, "cs_launch", { position = start and start.WorldPosition or nil })
    Feedback.addTrauma(0.2)
    Shot.follow(function()
        local p = if run.sledPos then run.sledPos.Position else Vector3.zero
        local u = math.clamp((run.sim - t0) / T, 0, 1)
        -- камера едет рядом с санями, чуть отстаёт и приподнимается, FOV растёт со скоростью
        local pos = p + camOffset + Vector3.new(0, 1.5 * u, 3 * u)
        local look = p + lookOffset + Vector3.new(0, 1.2 * u, -4 * u)
        return CFrame.lookAt(pos, look), baseFov + Config.FovRunupBoost * u * u
    end)
    -- лесенка
    local t = 0.3
    if not Kit.waitSim(run, t) then
        return false
    end
    for step = run.caseStep + 1, run.resultStep do
        if step == run.caseStep + 1 and run.info.upgraded then
            if not Kit.waitSim(run, Config.UpgradeBreath) then -- «задержка дыхания»
                return false
            end
            t += Config.UpgradeBreath
            ladderStep(run, step)
            upgradeBeat(run, step)
        else
            ladderStep(run, step)
        end
        if not Kit.waitSim(run, Config.LadderStep) then
            return false
        end
        t += Config.LadderStep
    end
    return Kit.waitSim(run, math.max(0, T - t))
end

local function impact(run: Run): boolean
    run.setPhase("Impact")
    run.tick = nil
    local r = run.r
    local v = math.max(run.speed, 20)
    local dir = Vector3.new(0, 0, -1)
    local cam = r.cams.Cam_Impact
    if cam then
        local cf, fov = Shot.fromPart(cam)
        Shot.move(
            cf * CFrame.new(0, 0, -1.5),
            fov - 6,
            run.beats.impact * 1.4,
            Enum.EasingStyle.Quad,
            cf,
            fov
        )
    end
    local moving: { BasePart } = {}
    if run.case then
        for _, p in Breakers.breakCase(run.case, dir * v * 0.55, 22) do
            table.insert(moving, p)
        end
    end
    local hit = Kit.att(run, "SparkFX")
    local at = if hit
        then hit.WorldPosition
        else (if run.sledPos then run.sledPos.Position else Vector3.zero)
    for _, p in Breakers.debris(run.c, r, at, Kit.color(run.info.rarity), dir * v * 0.4) do
        table.insert(moving, p)
    end
    if run.dummy then
        for _, p in Breakers.ragdoll(run.dummy, dir * v * 0.85 + Vector3.new(0, 26, 0)) do
            table.insert(moving, p)
        end
    end
    local smoke = Kit.att(run, "SmokeFX")
    Breakers.puff(
        run.c,
        if smoke then smoke.WorldPosition else at,
        Kit.color(run.info.rarity),
        9,
        1.8
    )
    Kit.flash(run, "impact", 0.12, Color3.new(1, 1, 1), 0.85)
    Feedback.addTrauma(Config.ShakeImpact)
    Feedback.kickFov(8)
    Kit.fb(run, "cs_impact", { position = at, speed = v, velocity = dir * v, direction = dir })
    SlowMo.trigger(
        moving,
        nil,
        { force = true, scale = Config.SlowMoScale, duration = Config.SlowMoReal }
    )
    run.timeScale = Config.SlowMoScale
    if not run.long and run.sled then
        -- сани отскакивают назад после удара
        local back = run.sledPos
        local t0 = run.sim
        run.tick = function()
            if back and run.sled then
                local a = math.clamp((run.sim - t0) / 0.4, 0, 1)
                local e = TweenService:GetValue(a, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                run.sled:PivotTo(Stage.pivotForBottom(run.sled, back * CFrame.new(0, 0, 2.5 * e)))
            end
        end
    else
        -- таран не останавливается: кейс разлетается, а он едет дальше к стене
        local d0 = Director.runDistance(run)
        run.tick = function(dt)
            d0 += run.speed * dt
            Director.placeSled(run, d0)
        end
    end
    task.delay(Config.SlowMoReal, function()
        if not run.dead then
            run.timeScale = 1
        end
    end)
    return Kit.waitReal(run, math.max(run.beats.impact, Config.SlowMoReal * 0.8))
end

local function wall(run: Run): boolean
    if not run.long or run.beats.wall <= 0 then
        return true
    end
    run.setPhase("Wall")
    local r = run.r
    local cam = r.cams.Cam_Reveal
    if cam then
        local cf, fov = Shot.fromPart(cam)
        Shot.move(
            cf * CFrame.new(0, 1, 4),
            fov + 8,
            run.beats.wall,
            Enum.EasingStyle.Sine,
            cf * CFrame.new(0, 1, 6),
            fov + 12
        )
    end
    local wb = Kit.att(run, "WallBreakFX")
    local wallZ = if wb then wb.WorldPosition.Z + 1.5 else -math.huge
    local broke = false
    local function breakNow()
        broke = true
        local parts =
            Breakers.breakWall(run.c, r, Vector3.new(0, 0, -math.max(run.speed, 25) * 0.9))
        Feedback.addTrauma(0.8)
        Kit.flash(run, "wall", 0.2, Kit.color(run.info.rarity), 0.5)
        Kit.fb(
            run,
            "cs_wall_break",
            { position = if wb then wb.WorldPosition else nil, count = #parts }
        )
        local pillar = Kit.att(run, "LightPillarFX")
        if pillar then
            Breakers.pillar(run.c, pillar.WorldPosition, Kit.color(run.info.rarity), 30, 9)
            Kit.fb(run, "cs_pillar", { position = pillar.WorldPosition })
        end
    end
    local base = run.tick
    run.tick = function(dt)
        if base then
            base(dt)
        end
        local front = if run.sledPos and run.sled
            then run.sledPos.Position.Z - Stage.frontReach(run.sled)
            else 0
        if not broke and front <= wallZ then
            breakNow()
        end
        if broke then
            run.speed = math.max(6, run.speed - 30 * dt) -- таран тормозит на площадке
        end
    end
    local ok = Kit.waitSim(run, run.beats.wall)
    if ok and not broke then
        breakNow() -- страховка: стена ломается в любом случае
    end
    return ok
end

-- Полная сборка до удара. false — пропуск (или прерывание).
function Director.build(run: Run): boolean
    return prep(run) and hold(run) and runup(run) and impact(run) and wall(run)
end

return Director
