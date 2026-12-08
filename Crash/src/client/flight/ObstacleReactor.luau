--!strict
-- Реакции на препятствия по тегам (contracts §12, ядро 2а): Bumper, Bouncer, Booster, Breakable, StopCatch;
-- v3: RarityGate — ворота зоны (GDD-core-v3 §4.1): ранг машины хватает → тело выстреливает в зону
-- (не медленнее GateLaunchSpeed), не хватает → мягкий отскок назад, заход кончится в ловушке перед воротами.
-- Срабатывает по касанию любой части своего тела (касания своих деталей приходят на клиент-владелец).
-- Ломаемое ломается только у этого игрока (локально): чужие полёты оно не меняет.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BodyControl = require(script.Parent.BodyControl)
local BumperLogic = require(ReplicatedStorage.shared.logic.BumperLogic)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local GateLogic = require(ReplicatedStorage.shared.logic.GateLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local RagdollRig = require(ReplicatedStorage.shared.world.RagdollRig)

export type Hooks = {
    armor: number?, -- 3а: «броня» машины (0..1) — ломаемое тормозит тело меньше
    onCombo: (points: number) -> (),
    onCatch: () -> (),
    onHelper: () -> (), -- батут/бустер: удар о него не считается травмой
    onBone: (bodyPart: BasePart, deltaV: number?, impactSpeed: number, material: string?) -> (), -- отбойник/ломаемое: кость по месту касания; impactSpeed — скорость тела до касания
    onVelocityChanged: () -> (), -- скорость изменена скриптом: не считать это ударом
    bounceMult: number?, -- v3 BOUNCE: множитель силы отбойников и батутов
    reachZone: number?, -- v3: самая глубокая разрешённая зона (решил сервер)
    onGate: ((gateRank: number, passed: boolean) -> ())?,
    launchSpeed: number?, -- §31: скорость вылета машины захода (entrySpeed для ворот)
}

local O = Balance.Obstacles
local TAGS =
    { "RarityGate", "StopCatch", "Bumper", "Bouncer", "Booster", "Breakable", "StopSurface" }
local MAX_DEPTH = 4

local ObstacleReactor = {}
ObstacleReactor.__index = ObstacleReactor

export type Reactor = typeof(setmetatable(
    {} :: {
        character: Model,
        hooks: Hooks,
        cooldown: { [Instance]: number },
        broken: {
            {
                part: BasePart,
                transparency: number,
                canCollide: boolean,
                canTouch: boolean,
            }
        },
        conns: { RBXScriptConnection },
        lastMaterial: string?,
    },
    ObstacleReactor
))

local function findTagged(hit: BasePart): (Instance?, string?)
    local inst: Instance? = hit
    for _ = 1, MAX_DEPTH do
        if not inst or inst == workspace then
            break
        end
        -- ворота: по тегу или по имени RarityGate (контракт строителя, тег можно забыть)
        if inst.Name == "RarityGate" then
            return inst, "RarityGate"
        end
        for _, tag in TAGS do
            if inst:HasTag(tag) then
                return inst, tag
            end
        end
        inst = inst.Parent
    end
    return nil, nil
end

local function num(inst: Instance, name: string, default: number): number
    local v = inst:GetAttribute(name)
    return if typeof(v) == "number" then v else default
end

-- Числовой атрибут ближайшего предка (сама деталь — тоже), не выше depth уровней, или nil.
local function attrAbove(inst: Instance, name: string, depth: number?): number?
    local cur: Instance? = inst
    for _ = 1, depth or MAX_DEPTH do
        if not cur or cur == workspace then
            break
        end
        local r = cur:GetAttribute(name)
        if typeof(r) == "number" then
            return r
        end
        cur = cur.Parent
    end
    return nil
end

-- Ранг ворот, внутри которых лежит деталь (атрибут GateRank у предка), или nil.
local function rankAbove(inst: Instance): number?
    return attrAbove(inst, "GateRank")
end

local function surfaceNormal(body: BasePart, hit: BasePart): Vector3
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { hit }
    local toHit = hit.Position - body.Position
    local v = body.AssemblyLinearVelocity
    local dir = if v.Magnitude > 1 then v.Unit else toHit.Unit
    local result = workspace:Raycast(body.Position - dir * 3, dir * 8, params)
    if result then
        return result.Normal
    end
    return if toHit.Magnitude > 0 then -toHit.Unit else Vector3.yAxis
end

function ObstacleReactor.new(character: Model, hooks: Hooks): Reactor
    local self = setmetatable({
        character = character,
        hooks = hooks,
        cooldown = {},
        broken = {},
        conns = {},
        lastMaterial = nil,
    }, ObstacleReactor)
    for _, part in RagdollRig.bodyParts(character) do
        table.insert(
            self.conns,
            part.Touched:Connect(function(hit)
                self:_onTouch(part, hit)
            end)
        )
    end
    return self
end

function ObstacleReactor._breakLocal(self: Reactor, obstacle: Instance)
    local parts: { BasePart } = {}
    if obstacle:IsA("BasePart") then
        table.insert(parts, obstacle)
    end
    for _, d in obstacle:GetDescendants() do
        if d:IsA("BasePart") then
            table.insert(parts, d)
        end
    end
    for _, p in parts do
        table.insert(self.broken, {
            part = p,
            transparency = p.Transparency,
            canCollide = p.CanCollide,
            canTouch = p.CanTouch,
        })
        p.Transparency = 1
        p.CanCollide = false
        p.CanTouch = false
    end
end

-- Скорость после отбойника: отскок по нормали + броня возвращает долю потерянной скорости
-- (BumperLogic). Добавку ведём вдоль поверхности: по касательной полёта, а при лобовом ударе —
-- вниз по склону купола (тоннель идёт вниз), чтобы тело перекатывалось через отбойник, а не летело назад.
function ObstacleReactor._bumperExit(
    self: Reactor,
    v: Vector3,
    n: Vector3,
    obstacle: Instance
): Vector3
    local tangent = v - n * v:Dot(n)
    local force = num(obstacle, "BumperForce", O.BumperForce) * (self.hooks.bounceMult or 1)
    -- «пинбол»: толчок не сильнее скорости тела × gain (медленное тело оседает), но не слабее BumperMinPush.
    -- Берём полную скорость, а не нормальную составляющую: с нормальной быстрые тела на скользящих ударах
    -- теряли толчок и вставали в Old Mine (калибровка v2: Epic 0 из 4 в своей зоне против 2 из 3).
    local push = BumperLogic.pushSpeed(force, v.Magnitude, O.BumperMinPush, O.BumperPushGain)
    local bounced = tangent + n * push
    local speed = BumperLogic.exitSpeed(v.Magnitude, bounced.Magnitude, self.hooks.armor or 0)
    if speed <= bounced.Magnitude + 0.5 then
        return bounced
    end
    local along = tangent
    if along.Magnitude < O.BumperSlideMin then
        local down = -Vector3.yAxis
        along = down - n * down:Dot(n) -- вниз по поверхности купола
    end
    if along.Magnitude < 1e-3 then
        return bounced.Unit * speed -- плоская крыша/пол: просто сохраняем модуль
    end
    local dir = bounced + along.Unit * (speed - bounced.Magnitude)
    return dir.Unit * math.min(speed, math.max(Balance.Body.MaxSpeed, v.Magnitude))
end

function ObstacleReactor._onTouch(self: Reactor, bodyPart: BasePart, hit: BasePart)
    if hit:IsDescendantOf(self.character) then
        return
    end
    local obstacle, tag = findTagged(hit)
    if not obstacle or not tag then
        return
    end
    -- ловушка и мягкий отбойник ворот (Zone_N.RarityGate.CatchNet/SoftBumper) — только для отбитых: тело, которому
    -- ранг открывает эти ворота, их не замечает (касание в одном кадре с воротами кончало заход — Couch Rocket)
    if tag ~= "RarityGate" then
        local gateRank = rankAbove(obstacle)
        if gateRank and gateRank <= (self.hooks.reachZone or 1) then
            return
        end
    end
    local now = os.clock()
    if (self.cooldown[obstacle] or 0) > now then
        return
    end
    self.cooldown[obstacle] = now + O.Cooldown
    Logger.debug("Obstacle", `{tag} {obstacle.Name}`) -- для серий заходов (видно только в Studio)
    local char = self.character
    local torso = BodyControl.torso(char) or bodyPart
    local speedBefore = torso.AssemblyLinearVelocity.Magnitude -- сила удара о препятствие (цена кости)
    -- 3а: данные для звука/VFX — материал препятствия (атрибут Material или материал детали)
    local matAttr = hit:GetAttribute("Material") or obstacle:GetAttribute("Material")
    local fx = {
        strength = math.clamp(speedBefore / 120, 0.5, 1.5),
        position = bodyPart.Position,
        material = if typeof(matAttr) == "string" then matAttr else hit.Material.Name,
        obstacle = obstacle.Name,
        tag = tag,
        speed = speedBefore,
        impact = speedBefore,
        normal = surfaceNormal(bodyPart, hit),
        velocity = torso.AssemblyLinearVelocity,
        center = if obstacle:IsA("Model")
            then obstacle:GetPivot().Position
            elseif obstacle:IsA("BasePart") then obstacle.Position
            else hit.Position,
    }
    self.lastMaterial = fx.material

    if tag == "RarityGate" then
        if obstacle:GetAttribute("CrashGateBlocked") == true then
            return -- уже отскочили от этих ворот: дальше это просто твёрдая стена (без повторных толчков)
        end
        local rank = num(obstacle, "GateRank", 0)
        local passed = rank <= (self.hooks.reachZone or 1)
        local v = torso.AssemblyLinearVelocity
        if passed then
            -- ворота разлетаются локально и выстреливают тело дальше по направлению полёта
            self:_breakLocal(obstacle)
            -- §31: max(GateLaunchSpeed, скорость вылета машины × k), тело не тормозим
            local speed = GateLogic.launchSpeed(
                v.Magnitude,
                num(obstacle, "GateLaunchSpeed", 0),
                self.hooks.launchSpeed or 0,
                Balance.Gates.LaunchSpeedK,
                Balance.Body.MaxSpeed
            )
            if v.Magnitude > 1 and speed > v.Magnitude then
                BodyControl.setVelocity(char, v.Unit * speed)
            end
            Feedback.play("gate_break", fx)
        else
            -- мягкий отбойник: гасим скорость в ворота и отталкиваем назад по нормали
            local n = surfaceNormal(bodyPart, hit)
            local tangent = v - n * v:Dot(n)
            BodyControl.setVelocity(char, tangent * 0.3 + n * Balance.Gates.BounceSpeed)
            -- у себя делаем ворота твёрдыми (тело ложится на них), после итогов — как было
            obstacle:SetAttribute("CrashGateBlocked", true) -- локально; снимается в restore()
            local gp = if obstacle:IsA("BasePart") then obstacle :: BasePart else nil
            if gp and not gp.CanCollide then
                table.insert(
                    self.broken,
                    {
                        part = gp,
                        transparency = gp.Transparency,
                        canCollide = false,
                        canTouch = gp.CanTouch,
                    } :: any
                )
                gp.CanCollide = true
            end
            Feedback.play("gate_block", fx)
        end
        if self.hooks.onGate then
            self.hooks.onGate(rank, passed)
        end
    elseif tag == "StopCatch" then
        Feedback.play("stop_catch", fx)
        self.hooks.onCatch()
    elseif tag == "Bumper" then
        -- Мягкий купол/отбойник (contracts §12): отталкивает по нормали, скорость вдоль склона сохраняется,
        -- ломает кость там, куда пришёлся удар.
        local n = surfaceNormal(bodyPart, hit)
        local v = torso.AssemblyLinearVelocity
        BodyControl.setVelocity(char, self:_bumperExit(v, n, obstacle))
        Feedback.play("bumper", fx)
        -- Шипы (атрибут Spiky): удар как очень сильный — по торсу ломается позвоночник, а не рёбра.
        local spiky = obstacle:GetAttribute("Spiky") == true
        self.hooks.onBone(
            bodyPart,
            if spiky then Balance.Bones.SpineDv else nil,
            speedBefore,
            fx.material
        )
        self.hooks.onCombo(Balance.Combo.BumperPoints + (if spiky then 1 else 0))
    elseif tag == "Bouncer" then
        -- Батут подбрасывает ВВЕРХ и сохраняет скорость вдоль поверхности — не тормозит.
        local n = surfaceNormal(bodyPart, hit)
        local v = torso.AssemblyLinearVelocity
        local tangent = v - n * v:Dot(n)
        local up = (n + Vector3.yAxis).Unit
        BodyControl.setVelocity(
            char,
            tangent
                + up
                    * num(obstacle, "BounceForce", O.BounceForce)
                    * (self.hooks.bounceMult or 1)
        )
        Feedback.play("bounce", fx)
        self.hooks.onHelper()
        self.hooks.onCombo(Balance.Combo.HelperPoints)
    elseif tag == "Booster" then
        local src = if obstacle:IsA("BasePart") then obstacle else hit
        local dir = src.CFrame.LookVector
        -- ряды у ворот (speed bands 02.11): «пол» = скорость вылета машины × BoostLaunchFrac; телу, которому
        -- ранг открывает ворота за этой зоной, — не меньше BoostPassSpeed (доезжает до ворот)
        local zone = attrAbove(obstacle, "ZoneIndex")
        local passes = zone ~= nil and (self.hooks.reachZone or 1) > zone
        local delta = BumperLogic.boostDelta(
            torso.AssemblyLinearVelocity:Dot(dir),
            self.hooks.launchSpeed or 0,
            num(obstacle, "BoostLaunchFrac", O.BoostLaunchFrac),
            if passes then num(obstacle, "BoostPassSpeed", O.BoostPassSpeed) else 0,
            num(obstacle, "BoostSpeed", O.BoostSpeed),
            Balance.Body.MaxSpeed
        )
        self.hooks.onHelper() -- касание пада — не травма, даже немое
        if not BumperLogic.boostFires(delta, O.BoostSilentBelow) then
            return -- §34b: 0 прибавки (Epic на pass-only ряду, тело уже быстрее) — без эффекта и комбо
        end
        BodyControl.addVelocity(char, dir * delta)
        Feedback.play("boost", fx)
        self.hooks.onCombo(Balance.Combo.HelperPoints)
    elseif tag == "Breakable" then
        self:_breakLocal(obstacle)
        BodyControl.scaleVelocity(
            RagdollRig.bodyParts(char),
            1
                - math.clamp(num(obstacle, "EnergyLoss", O.EnergyLoss), 0, 1)
                    * (1 - (self.hooks.armor or 0))
        )
        Feedback.play("break", fx)
        self.hooks.onBone(bodyPart, nil, speedBefore, fx.material)
        self.hooks.onCombo(num(obstacle, "ComboPoints", O.ComboPoints))
    else
        return -- StopSurface: только подсказка для остановки, без реакции
    end
    self.hooks.onVelocityChanged()
end

-- Перестать реагировать (тело остановилось).
function ObstacleReactor.stop(self: Reactor)
    for _, c in self.conns do
        c:Disconnect()
    end
    table.clear(self.conns)
end

-- Вернуть сломанное (после закрытия итогов).
function ObstacleReactor.restore(self: Reactor)
    for _, b in self.broken do
        b.part:SetAttribute("CrashGateBlocked", nil)
        if b.part.Parent then
            b.part.Transparency = b.transparency
            b.part.CanCollide = b.canCollide
            b.part.CanTouch = b.canTouch
        end
    end
    table.clear(self.broken)
end

return ObstacleReactor
