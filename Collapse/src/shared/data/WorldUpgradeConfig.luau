--!strict
-- World SurfaceGui upgrade boards (Base.Upgrade / Base.UpgradePen).

export type BoardDef = {
    modelName: string,
    --- Board kind: treadmill | pen | UpgradeDatabase id.
    --- Model attribute UpgradeId may set treadmill/pen; legacy cash/base attrs are ignored.
    upgradeId: string,
}

local WorldUpgradeConfig = {
    Boards = {
        -- Base.UpgradePen = pen active-slot ladder (PenUpgradeDatabase).
        { modelName = "UpgradePen", upgradeId = "pen" },
        -- Base.Upgrade = treadmill tier ladder (TreadmillDatabase).
        { modelName = "Upgrade", upgradeId = "treadmill" },
    } :: { BoardDef },
}

return WorldUpgradeConfig
