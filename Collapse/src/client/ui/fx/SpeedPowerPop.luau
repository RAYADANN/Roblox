--!strict
-- Deprecated path: use SpeedPowerGainFx (icon + label, Tycoon ScorePop motion).

local SpeedPowerGainFx = require(script.Parent.SpeedPowerGainFx)

export type Options = {
    amount: number,
    position: Vector2?,
    textSize: number?,
}

local SpeedPowerPop = {}

function SpeedPowerPop.play(opts: Options)
    SpeedPowerGainFx.play({
        amount = opts.amount,
        position = opts.position,
    })
end

return SpeedPowerPop
