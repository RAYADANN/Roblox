--!strict
-- Способность машины в одном заходе (GDD-core-v3 §6): состояние (AbilityLogic), ввод TAP (ПК Space/E,
-- геймпад Y, телефон — большая кнопка UI → ClientActions.useAbility), заявка серверу (Net.AbilityUse),
-- отклик ability_<fx>_start/_hit/_end и состояние для UI (flight.ability). Эффекты — модули рядом.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityLogic = require(ReplicatedStorage.shared.logic.AbilityLogic)
local Balance = require(ReplicatedStorage.shared.config.Balance)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Net = require(script.Parent.Parent.net.NetClient)

local AbilityRunner = {}
AbilityRunner.__index = AbilityRunner

local ACTION = "CrashAbility"

-- Что нужно эффекту каждый кадр полёта (даёт FlightController).
export type FlightInfo = {
    character: Model,
    torso: BasePart,
    blocked: boolean, -- тело у запертых ворот / в ловушке — авто-способности не срабатывают
    onVelocityChanged: () -> (), -- скорость поменял скрипт — не считать ударом
}

export type Impl = {
    onUse: ((r: Runner, now: number) -> ())?,
    step: ((r: Runner, dt: number, now: number, f: FlightInfo) -> ())?,
    blocksStop: ((r: Runner, now: number) -> boolean)?,
}

export type Runner = typeof(setmetatable(
    {} :: {
        ctx: any, -- RunTypes.RunCtx (без цикла require)
        def: AbilityLogic.Def,
        state: AbilityLogic.State,
        impl: Impl,
        data: { [string]: any }, -- состояние эффекта
        params: RaycastParams,
        readyShown: boolean,
        bound: boolean,
        restores: { () -> () },
        destroyed: boolean,
    },
    AbilityRunner
))

local IMPLS: { [string]: ModuleScript } = {}
for _, m in script.Parent:GetChildren() do
    if m:IsA("ModuleScript") and m ~= script and m.Name ~= "Chute" then
        IMPLS[m.Name] = m
    end
end

local function rayParams(ctx: any): RaycastParams
    local p = RaycastParams.new()
    p.FilterType = Enum.RaycastFilterType.Exclude
    local ignore: { Instance } = { ctx.character }
    local runs = workspace:FindFirstChild("Runs")
    if runs then
        table.insert(ignore, runs)
    end
    p.FilterDescendantsInstances = ignore
    p.RespectCanCollide = true
    return p
end

-- nil — у машины нет способности (или она ещё не реализована: GDD §6, первые три).
function AbilityRunner.new(ctx: any): Runner?
    local def = AbilityLogic.forVehicle(Balance, ctx.vehicleId)
    if not def then
        return nil
    end
    local module = IMPLS[def.id]
    if not module then
        Logger.debug("Ability", `{def.id}: ещё не реализована`)
        return nil
    end
    local impl = (require :: any)(module) :: Impl
    return setmetatable({
        ctx = ctx,
        def = def,
        state = AbilityLogic.new(def :: any),
        impl = impl,
        data = {},
        params = rayParams(ctx),
        readyShown = false,
        bound = false,
        restores = {},
        destroyed = false,
    }, AbilityRunner)
end

function AbilityRunner.fx(self: Runner, phase: string, data: Feedback.Data?)
    local d: Feedback.Data = if data then table.clone(data) else {}
    d.ability = self.def.id
    d.rarity = d.rarity or self.ctx.rarity
    Feedback.play(`ability_{self.def.fx}_{phase}`, d)
end

local function onAction(self: Runner, state: Enum.UserInputState): Enum.ContextActionResult
    if state == Enum.UserInputState.Begin then
        self:tryUse("tap")
    end
    return Enum.ContextActionResult.Sink
end

-- «Взвод»: разделение (Couch Rocket — вход в SeparationZone). TAP — с этого момента слушаем кнопку.
function AbilityRunner.arm(self: Runner)
    AbilityLogic.arm(self.state, os.clock())
    if self.def.trigger == "Tap" and not self.bound then
        self.bound = true
        ContextActionService:BindActionAtPriority(
            ACTION,
            function(_, state)
                return onAction(self, state)
            end,
            false,
            Enum.ContextActionPriority.High.Value,
            Enum.KeyCode.Space,
            Enum.KeyCode.E,
            Enum.KeyCode.ButtonY
        )
    end
end

-- source: "tap" (кнопка игрока) или "auto" (условие эффекта). true — способность пошла.
function AbilityRunner.tryUse(self: Runner, source: string): boolean
    if self.destroyed or (source == "tap" and self.def.trigger ~= "Tap") then
        return false
    end
    local now = os.clock()
    local ok, why = AbilityLogic.use(self.state, now)
    if not ok then
        Logger.debug("Ability", `{self.def.id}: отказ ({why})`)
        return false
    end
    Net.AbilityUse.Fire({ runId = self.ctx.runId, ability = self.def.id })
    Logger.info("Ability", `{self.def.id} ({source})`)
    if self.impl.onUse then
        self.impl.onUse(self, now)
    end
    return true
end

function AbilityRunner.step(self: Runner, dt: number, now: number, f: FlightInfo)
    if self.destroyed then
        return
    end
    if
        not self.readyShown
        and self.def.trigger == "Tap"
        and (AbilityLogic.check(self.state, now))
    then
        self.readyShown = true
        Feedback.play("ability_ready", { ability = self.def.id, strength = 1 })
    end
    if self.impl.step then
        self.impl.step(self, dt, now, f)
    end
end

-- Пока эффект идёт, условие остановки не проверяется (тело держит щупальце / толкает струя).
function AbilityRunner.blocksStop(self: Runner, now: number): boolean
    if self.impl.blocksStop then
        return self.impl.blocksStop(self, now)
    end
    return AbilityLogic.isActive(self.state, now)
end

function AbilityRunner.ui(self: Runner, now: number): AbilityLogic.Ui
    return AbilityLogic.ui(self.state, now)
end

-- Вернуть мир (сломанное эффектом) — вызывается вместе с restore препятствий после итогов.
function AbilityRunner.addRestore(self: Runner, fn: () -> ())
    table.insert(self.restores, fn)
end

function AbilityRunner.restore(self: Runner)
    for _, fn in self.restores do
        local ok, err = pcall(fn :: any)
        if not ok then
            Logger.warn("Ability", `restore: {tostring(err)}`)
        end
    end
    table.clear(self.restores)
end

-- Конец полёта: кнопка больше не слушается (мир восстанавливает restore()).
function AbilityRunner.destroy(self: Runner)
    if self.destroyed then
        return
    end
    self.destroyed = true
    if self.bound then
        ContextActionService:UnbindAction(ACTION)
        self.bound = false
    end
    local cleanup = self.data.cleanup
    if type(cleanup) == "function" then
        cleanup()
    end
end

return AbilityRunner
