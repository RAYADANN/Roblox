--!strict
-- Настройки рэгдолла: два режима (GDD 4.4, решение Даниила — сделать оба с переключателем).
-- Soft = «мягкий и смешной», Real = «тяжёлый и реалистичный».
-- Углы — градусы. Направления — в пространстве персонажа в позе покоя (X вправо, Y вверх, −Z вперёд),
-- для правой стороны; левая сторона зеркалится по X автоматически.

export type Mode = "Soft" | "Real"

export type BallDef = {
    kind: "Ball",
    limb: Vector3, -- куда смотрит конечность в покое
    center: Vector3, -- центр конуса допустимых направлений
    cone: number,
    twist: number, -- ± скручивание
}
export type HingeDef = {
    kind: "Hinge",
    lower: number, -- + = сгиб вперёд (локоть), − = сгиб назад (колено)
    upper: number,
}
export type JointDef = BallDef | HingeDef

export type Profile = {
    density: number,
    friction: number,
    elasticity: number,
    jointFrictionMult: number, -- множитель трения в суставах к базовому (больше = тело «тяжелее», меньше болтается)
    limitRestitution: number, -- упругость упора сустава в предел
    coneScale: number, -- множитель на пределы суставов (Soft шире)
    spinDamping: number, -- гашение вращения торса (момент)
    limbImpulseMult: number, -- доп. импульс конечности при ударе (1 = только физика)
    tuckImpulse: number, -- сила группировки (руки вперёд), studs/s
    slackTime: number, -- «обмякание» после сильного удара, с
    launchSpin: number, -- случайное вращение при вылете, рад/с
    -- Кувырки (баг Б4: тело скользило в углу пол/стена):
    tumbleMaxSpin: number, -- предел «перекатывания» при скольжении по поверхности, рад/с
    tumbleGrip: number, -- как быстро вращение догоняет скорость скольжения, 1/с
    wallKick: number, -- отскок от боковой стены к оси желоба, studs/s
    impactSpin: number, -- закрутка торса при ударе, рад/с на 100 studs/s удара
}

local DOWN = Vector3.new(0, -1, 0)
local UP = Vector3.new(0, 1, 0)

local RagdollProfiles = {}

-- Суставы по имени Motor6D — только для старых персонажей (R6 и R15 без новых суставов).
-- У новых суставов аватара (AnimationConstraint) пределы берутся из встроенных BallSocket Roblox.
RagdollProfiles.Joints = {
    -- R15
    Waist = { kind = "Ball", limb = UP, center = UP, cone = 22, twist = 25 },
    Neck = { kind = "Ball", limb = UP, center = UP, cone = 35, twist = 55 },
    RightShoulder = {
        kind = "Ball",
        limb = DOWN,
        center = Vector3.new(0.3, -0.5, -0.8),
        cone = 100,
        twist = 70,
    },
    RightElbow = { kind = "Hinge", lower = -2, upper = 140 },
    RightWrist = { kind = "Ball", limb = DOWN, center = DOWN, cone = 40, twist = 20 },
    RightHip = {
        kind = "Ball",
        limb = DOWN,
        center = Vector3.new(0.1, -0.7, -0.7),
        cone = 65,
        twist = 30,
    },
    RightKnee = { kind = "Hinge", lower = -140, upper = 2 },
    RightAnkle = { kind = "Ball", limb = DOWN, center = DOWN, cone = 30, twist = 12 },
    -- R6 (имена с пробелом)
    ["Right Shoulder"] = {
        kind = "Ball",
        limb = DOWN,
        center = Vector3.new(0.3, -0.5, -0.8),
        cone = 100,
        twist = 70,
    },
    ["Right Hip"] = {
        kind = "Ball",
        limb = DOWN,
        center = Vector3.new(0.1, -0.7, -0.7),
        cone = 65,
        twist = 30,
    },
} :: { [string]: JointDef }

RagdollProfiles.Profiles = {
    Soft = {
        density = 0.6,
        friction = 0.12,
        elasticity = 0.3,
        jointFrictionMult = 0.35,
        limitRestitution = 0.35,
        coneScale = 1.2,
        spinDamping = 5,
        limbImpulseMult = 1.7,
        tuckImpulse = 30,
        slackTime = 0.5,
        launchSpin = 6,
        tumbleMaxSpin = 12,
        tumbleGrip = 6,
        wallKick = 20,
        impactSpin = 6,
    },
    Real = {
        density = 1.2,
        friction = 0.18,
        elasticity = 0.2,
        jointFrictionMult = 1.6,
        limitRestitution = 0.05,
        coneScale = 1.0,
        spinDamping = 30,
        limbImpulseMult = 1.15,
        tuckImpulse = 22,
        slackTime = 0.25,
        launchSpin = 3,
        tumbleMaxSpin = 8,
        tumbleGrip = 4,
        wallKick = 13,
        impactSpin = 3,
    },
} :: { [Mode]: Profile }

RagdollProfiles.DefaultMode = "Soft" :: Mode

-- Имя сустава с левой стороны → определение правой стороны + зеркало.
function RagdollProfiles.resolve(motorName: string): (JointDef?, boolean)
    local direct = RagdollProfiles.Joints[motorName]
    if direct then
        return direct, false
    end
    local mirrored = string.gsub(motorName, "^Left", "Right")
    if mirrored ~= motorName then
        return RagdollProfiles.Joints[mirrored], true
    end
    return nil, false
end

return RagdollProfiles
