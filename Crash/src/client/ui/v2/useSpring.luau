--!strict
-- Compatibility shim (ui-motion-spec): the old spring API, now driven by Motion's keyframed
-- tweens, so no screen has floaty free springs any more.
--   spring(target, freq, damp): duration = clamp(1.1 / freq, 0.12, 0.4) s;
--   damp < 0.7 -> outBack (small overshoot, crisp landing), else outCubic; going to 0
--   (leaving) -> inCubic and 40 % faster.
-- New code uses Motion.useValue / usePress / useAppear directly.
local Motion = require(script.Parent.Motion)

local function useSpring(initial: number): (any, (target: number, freq: number?, damp: number?) -> (), (
    v: number
) -> ())
    local binding, anim = Motion.useValue(initial)
    local spring = function(target: number, freq: number?, damp: number?)
        local f = freq or 5
        local d = damp or 0.7
        local dur = math.clamp(1.1 / f, 0.12, 0.4)
        if target == 0 and anim.get() > 0 then
            anim.to(0, dur * 0.6, "inCubic")
        elseif d < 0.7 then
            anim.to(target, dur, "outBack")
        else
            anim.to(target, dur, "outCubic")
        end
    end
    return binding, spring, anim.set
end

return useSpring
