--!strict
-- Общее для битов катсцены: тип прогона, ожидания (время катсцены / реальное, с паузой для теста),
-- цвета лесенки, отклик Feedback с полями катсцены.

local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Shot = require(script.Parent.Shot)
local Stage = require(script.Parent.Stage)

local Kit = {}

-- Только для теста (DbgCaseCutscene "freeze"): стоп-кадр — время катсцены и биты стоят.
Kit.paused = false

export type Run = {
    id: number,
    info: any, -- ClientStore.CaseOpenedInfo
    r: Stage.Refs,
    c: Stage.Cleanup,
    beats: Config.Beats,
    long: boolean,
    caseStep: number,
    resultStep: number,
    sim: number, -- время катсцены (идёт ×timeScale)
    timeScale: number,
    skip: boolean,
    dead: boolean,
    tick: ((number) -> ())?,
    setPhase: (string, { [string]: any }?) -> (),
    setFlash: (Flash) -> (),
    -- реквизит
    sled: Model?,
    dummy: Model?,
    case: Model?,
    vehicle: Model?,
    sledPos: CFrame?,
    speed: number,
}

-- Точная вспышка бита для UI (state.cutscene.flash): UI рисует свою вспышку в тот же кадр.
-- kind: "prep_in" | "prep_out" | "tarp" | "upgrade" | "impact" | "wall" | "reveal" | "fill" | "mutation"
--       | "exit_in" | "exit_out". mode "in" = затемнение до цвета за duration, "out" = вспышка, гаснет за duration.
export type Flash = {
    kind: string,
    n: number, -- счётчик в пределах катсцены (растёт с каждой вспышкой)
    t: number, -- os.clock() момента вспышки
    duration: number,
    color: Color3,
    alpha: number, -- начальная непрозрачность (mode "out") / конечная (mode "in")
    mode: string,
}

function Kit.flash(run: Run, kind: string, duration: number, color: Color3?, alpha: number?)
    Shot.flash(duration, color, alpha)
    run.setFlash({
        kind = kind,
        n = 0,
        t = os.clock(),
        duration = duration,
        color = color or Color3.new(1, 1, 1),
        alpha = alpha or 1,
        mode = "out",
    })
end

function Kit.whiteOut(run: Run, kind: string, duration: number)
    Shot.whiteOut(duration)
    run.setFlash({
        kind = kind,
        n = 0,
        t = os.clock(),
        duration = duration,
        color = Color3.new(1, 1, 1),
        alpha = 1,
        mode = "in",
    })
end

function Kit.alive(run: Run): boolean
    return not run.dead
end

-- Ждать N секунд времени катсцены. false — прервали или пропустили.
function Kit.waitSim(run: Run, secs: number): boolean
    local target = run.sim + secs
    while run.sim < target do
        if run.dead or run.skip then
            return false
        end
        task.wait()
    end
    return not run.dead and not run.skip
end

-- То же в реальном времени (удар в слоумо длится столько секунд на экране).
function Kit.waitReal(run: Run, secs: number): boolean
    local left = secs
    while left > 0 do
        if run.dead or run.skip then
            return false
        end
        local dt = task.wait()
        if not Kit.paused then
            left -= dt
        end
    end
    return not run.dead and not run.skip
end

-- Пауза без пропуска (раскрытие пропустить нельзя). false — прервали.
function Kit.waitFor(run: Run, secs: number): boolean
    local left = secs
    while left > 0 do
        if run.dead then
            return false
        end
        local dt = task.wait()
        if not Kit.paused then
            left -= dt
        end
    end
    return not run.dead
end

function Kit.color(rarity: string): Color3
    return Config.Colors[rarity] or Config.Colors.Common
end

function Kit.stepColor(run: Run, step: number): Color3
    -- верхняя ступень — цвет итоговой редкости (Exclusive — изумруд), остальные — цвета лесенки
    if step == run.resultStep then
        return Kit.color(run.info.rarity)
    end
    return Kit.color(Config.StepRarity[step] or "Common")
end

-- Часы катсцены: один Heartbeat на прогон.
function Kit.clock(run: Run): RBXScriptConnection
    return RunService.Heartbeat:Connect(function(dt: number)
        if run.dead or Kit.paused then
            return
        end
        local d = dt * run.timeScale
        run.sim += d
        local t = run.tick
        if t then
            t(d)
        end
    end)
end

function Kit.strength(run: Run): number
    return 0.6 + 0.15 * run.resultStep
end

function Kit.fb(run: Run, id: string, extra: { [string]: any }?)
    local d: { [string]: any } = {
        strength = Kit.strength(run),
        rarity = run.info.rarity,
        mutation = run.info.mutation,
        caseId = run.info.caseTier,
        upgraded = run.info.upgraded,
        long = run.long,
    }
    if extra then
        for k, v in extra do
            d[k] = v
        end
    end
    Feedback.play(id, d :: any)
end

function Kit.att(run: Run, name: string): Attachment?
    return run.r.att[name]
end

return Kit
