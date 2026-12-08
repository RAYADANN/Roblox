--!strict
-- Пружина/твин на Flipper → React-binding (без перерисовки компонента на каждом кадре).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flipper = require(ReplicatedStorage.Packages.Flipper) :: any
local React = require(ReplicatedStorage.Packages.React)

export type Motor = {
    spring: (self: Motor, target: number, frequency: number?, damping: number?) -> (),
    linear: (self: Motor, target: number, velocity: number) -> (),
    instant: (self: Motor, value: number) -> (),
}

local function useMotor(initial: number): (any, Motor)
    local binding, setBinding = React.useBinding(initial)
    local motorRef = React.useRef(nil :: any)
    if motorRef.current == nil then
        motorRef.current = Flipper.SingleMotor.new(initial)
    end
    local raw = motorRef.current

    React.useEffect(function()
        local conn = raw:onStep(setBinding)
        return function()
            conn:disconnect()
            raw:destroy()
        end
    end, {})

    local api = React.useMemo(function(): Motor
        local m = {}
        function m.spring(_: Motor, target: number, frequency: number?, damping: number?)
            raw:setGoal(Flipper.Spring.new(target, {
                frequency = frequency or 5,
                dampingRatio = damping or 0.75,
            }))
        end
        function m.linear(_: Motor, target: number, velocity: number)
            raw:setGoal(Flipper.Linear.new(target, { velocity = velocity }))
        end
        function m.instant(_: Motor, value: number)
            raw:setGoal(Flipper.Instant.new(value))
        end
        return (m :: any) :: Motor
    end, {})

    return binding, api
end

return useMotor
