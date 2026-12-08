--!strict
-- Кости (contracts §12): сильный удар ломает кость по месту удара (Skull, Ribs, Spine, Pelvis, Arm, Leg).
-- У каждой кости цена и лимит за заход (Balance.Bones). Клиент сразу показывает сумму, сервер
-- считает и проверяет итог (BoneBroken).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.shared.config.Balance)
local BoneLogic = require(ReplicatedStorage.shared.logic.BoneLogic)
local BreakFeed = require(script.Parent.BreakFeed)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Net = require(script.Parent.Parent.net.NetClient)

local BoneTracker = {}
BoneTracker.__index = BoneTracker

export type Tracker = typeof(setmetatable(
    {} :: {
        runId: number,
        counts: { [string]: number },
        last: { [string]: number },
        total: number,
        chain: number, -- серия костей (3а): длина, время последней, лучшая, CRIT, множитель
        chainAt: number,
        best: number,
        crits: number,
        mult: number,
        launchMult: number, -- 3а: множитель скорости вылета на все кости захода
    },
    BoneTracker
))

-- moneyMult (v3) — перерождение × Index: только для показа (деньги считает сервер так же).
function BoneTracker.new(runId: number, launchSpeed: number, moneyMult: number?): Tracker
    return setmetatable({
        runId = runId,
        counts = {},
        last = {},
        total = 0,
        chain = 0,
        chainAt = -math.huge,
        best = 0,
        crits = 0,
        mult = 1,
        launchMult = BoneLogic.impactMult(launchSpeed, Balance.Bones.Launch) * (moneyMult or 1),
    }, BoneTracker)
end

-- part — часть тела, по которой пришёлся удар; deltaV — сила удара; zoneIndex — где (глубже дороже);
-- impactSpeed — скорость удара для цены (по умолчанию deltaV): чем сильнее, тем дороже кость (2в);
-- material — материал того, обо что ударились (для звука/VFX).
function BoneTracker.hit(
    self: Tracker,
    part: BasePart,
    deltaV: number,
    now: number,
    zoneIndex: number,
    impactSpeed: number?,
    material: string?
)
    local B = Balance.Bones
    if deltaV < B.MinImpactDv then
        return
    end
    local bone = BoneLogic.boneOf(part.Name, deltaV, B.SpineDv)
    if not bone or now - (self.last[bone] or -math.huge) < B.Cooldown then
        return
    end
    self.last[bone] = now
    local count = self.counts[bone] or 0
    local impact = math.max(impactSpeed or deltaV, deltaV)
    local amount = BoneLogic.price(
        bone,
        count,
        B.Types,
        BoneLogic.zoneMult(zoneIndex, B.ZoneMult),
        BoneLogic.impactMult(impact, B.Impact) * self.launchMult
    )
    self.counts[bone] = count + 1
    self.total += 1
    -- серия и CRIT (3а): показ; деньги считает сервер по тем же правилам Balance.BoneCombo
    local C = Balance.BoneCombo
    local prevMult = self.mult
    self.chain = BoneLogic.chainNext(self.chain, self.chainAt, now, C.Window)
    self.chainAt = now
    self.best = math.max(self.best, self.chain)
    self.mult = BoneLogic.comboMult(self.chain, C.Steps)
    local crit = BoneLogic.isCrit(impact, C.CritImpact)
    if crit then
        self.crits += 1
    end
    amount = math.floor(amount * self.mult * (if crit then C.CritMult else 1) + 0.5)
    Net.BoneBroken.Fire({ runId = self.runId, bone = bone, impact = impact })
    BreakFeed.push("bone", bone, amount, part.Position, crit, self.mult)
    local data = {
        strength = math.clamp(deltaV / 100, 0.5, 1.5),
        position = part.Position,
        bone = bone,
        amount = amount,
        impact = impact,
        crit = crit,
        combo = self.chain,
        mult = self.mult,
        material = material,
        velocity = part.AssemblyLinearVelocity,
    }
    Feedback.play("bone_break", data)
    if crit then
        Feedback.play("crit", data)
    end
    if self.mult > prevMult then
        Feedback.play("combo_step", data)
    end
end

-- Серия оборвалась, если давно не было костей (для показа в flight.combo).
function BoneTracker.update(self: Tracker, now: number)
    if self.chain > 0 and now - self.chainAt > Balance.BoneCombo.Window then
        self.chain = 0
        self.mult = 1
    end
end

return BoneTracker
