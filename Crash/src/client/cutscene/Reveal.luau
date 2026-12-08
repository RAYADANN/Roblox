--!strict
-- Раскрытие «Crash-test»: машина силуэтом выезжает из дыма к RevealSpot и заливается цветом,
-- Cam_Hero под карточку UI, бит мутации (Mutations.apply из src/client/vfx), пропуск (fastForward).

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Breakers = require(script.Parent.Breakers)
local Config = require(script.Parent.Config)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Kit = require(script.Parent.Kit)
local Shot = require(script.Parent.Shot)
local Stage = require(script.Parent.Stage)

local Reveal = {}

type Run = Kit.Run

-- Мутация (2-й удар, после карточки): перекрас + эффекты Mutations (VFX) и наезд камеры.
function Reveal.mutation(run: Run, Mutations: any)
    local v = run.vehicle
    if not v or run.info.mutation == "None" then
        return
    end
    run.setPhase("Mutation")
    local ok, err = pcall(function()
        Mutations.apply(v, run.info.mutation, { animate = true, label = false })
    end)
    if not ok then
        warn(`[Cutscene] Mutations.apply: {err}`)
    end
    Kit.flash(run, "mutation", 0.25, Color3.new(1, 1, 1), 0.5)
    Feedback.addTrauma(0.2)
    Kit.fb(run, "cs_mutation", { position = Stage.center(v), source = v })
    local hero = run.r.cams.Cam_Hero
    if hero then
        local cf, fov = Shot.fromPart(hero)
        fov = Reveal.heroFov(run, fov)
        Shot.move(cf * CFrame.new(0, 0, -1), fov - 2, Config.MutationBeat, Enum.EasingStyle.Sine)
    end
end

-- Раскрытие: под вспышкой убрать сани/манекена, машина силуэтом выезжает из дыма к RevealSpot.
function Reveal.reveal(run: Run)
    run.tick = nil
    run.timeScale = 1
    run.setPhase("Reveal")
    local r = run.r
    Kit.flash(run, "reveal", 0.2, Color3.new(1, 1, 1), 0.9)
    if not run.long then
        if run.sled then
            run.sled:Destroy()
            run.sled = nil
        end
    end
    if run.dummy and run.dummy.PrimaryPart and run.dummy.PrimaryPart.Anchored then
        run.dummy:Destroy() -- пропуск: манекен ещё сидел
        run.dummy = nil
    end
    if r.caseStand then
        Stage.hideLocal(run.c, r.caseStand)
    end
    local cam = r.cams.Cam_Reveal
    if cam then
        local cf, fov = Shot.fromPart(cam)
        -- отъезд назад и шире: машина едет на камеру и должна целиком остаться в кадре
        Shot.move(
            cf * CFrame.new(0, 1, 9),
            fov + 10,
            run.beats.reveal,
            Enum.EasingStyle.Sine,
            cf * CFrame.new(0, 0, 4),
            fov + 4
        )
    end
    local v = Stage.vehicle(run.c, run.info.vehicleId)
    run.vehicle = v
    local spot = Kit.att(run, "RevealSpot")
    local anchor = Kit.att(run, "CaseAnchor")
    if not v or not spot or not anchor then
        Kit.waitFor(run, run.beats.reveal)
        return
    end
    local goal = spot.WorldCFrame
    -- RevealSpot смотрит туда, куда должен смотреть нос машины (LookVector пивота = перёд модели);
    -- старт — из облака на месте кейса (на диске сцены), тот же поворот
    local startPos =
        Vector3.new(anchor.WorldPosition.X, spot.WorldPosition.Y + 1, anchor.WorldPosition.Z)
    local goalCf = goal * CFrame.Angles(0, math.rad(Config.VehicleYaw), 0)
    local from = CFrame.new(startPos) * goalCf.Rotation
    local h = Stage.silhouette(v, Kit.color(run.info.rarity))
    local drive = run.beats.reveal * 0.75
    local elapsed = 0
    local conn: RBXScriptConnection
    conn = RunService.Heartbeat:Connect(function(dt)
        if run.dead or not v.Parent then
            conn:Disconnect()
            return
        end
        if not Kit.paused then
            elapsed += dt
        end
        local a = math.clamp(elapsed / drive, 0, 1)
        local e = TweenService:GetValue(a, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        local yaw = math.rad(18) * math.sin(a * math.pi) -- занос при торможении
        local cf = from:Lerp(goalCf, e) * CFrame.Angles(0, yaw, 0)
        Stage.placeBottom(v, cf)
        if a >= 1 then
            conn:Disconnect()
        end
    end)
    Stage.defer(run.c, function()
        conn:Disconnect()
    end)
    Kit.fb(run, "cs_drive_out", { position = startPos })
    if not Kit.waitFor(run, drive) then
        return
    end
    Stage.fill(h, 0.3)
    Kit.flash(run, "fill", 0.18, Kit.color(run.info.rarity), 0.4)
    Feedback.kickFov(4)
    Kit.fb(run, "cs_reveal", { position = goal.Position, source = v })
    local confetti = Kit.att(run, "ConfettiFX")
    if confetti and (Config.Step[run.info.rarity] or 1) >= 5 then
        Kit.fb(run, "cs_confetti", { position = confetti.WorldPosition })
    end
    Kit.waitFor(run, run.beats.reveal - drive)
end

-- Cam_Hero: машина на месте, UI показывает карточку.
-- Длинные машины (Dragon Truck, Diamond Limo — до 17 studs) не влезают в Cam_Hero FOV 45: шире на габарит.
function Reveal.heroFov(run: Run, fov: number): number
    local v = run.vehicle
    if not v then
        return fov
    end
    local _, size = v:GetBoundingBox()
    local long = math.max(size.X, size.Z)
    return fov + math.clamp((long - 9) * Config.HeroFovPerStud, 0, Config.HeroFovMaxExtra)
end

function Reveal.hero(run: Run)
    local hero = run.r.cams.Cam_Hero
    if hero then
        local cf, fov = Shot.fromPart(hero)
        fov = Reveal.heroFov(run, fov)
        Shot.move(cf, fov, 0.45, Enum.EasingStyle.Quad)
        task.delay(0.45, function()
            if not run.dead and run.info.mutation == "None" then
                Shot.move(cf * CFrame.new(0, 0, -1), fov - 2, 6, Enum.EasingStyle.Sine)
            end
        end)
    end
end

-- Пропуск: честно довести лесенку до итога и убрать то, что не успело разбиться.
function Reveal.fastForward(run: Run)
    run.tick = nil
    run.timeScale = 1
    for i = 1, run.resultStep do
        Stage.setLamp(run.r, i, Kit.stepColor(run, i))
    end
    if run.info.upgraded then
        Stage.setUpgradeLamp(run.r, Kit.stepColor(run, run.resultStep))
        Stage.scoreboard(run.r, math.max(1, (run.info.casesOpened or 0) :: number), true)
    end
    if run.case and run.case.Parent then
        run.case:Destroy()
        run.case = nil
    end
    if run.sled then
        run.sled:Destroy()
        run.sled = nil
    end
    local smoke = Kit.att(run, "SmokeFX")
    if smoke then
        Breakers.puff(run.c, smoke.WorldPosition, Kit.color(run.info.rarity), 9, 1.4)
    end
    Kit.fb(run, "cs_skip")
end

return Reveal
