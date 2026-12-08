--!strict
-- Докрутка числа от 0 (или прошлого значения) до target за duration с ease-out.
-- Возвращает binding с текущим значением. delay — задержка старта (для поочерёдного появления).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local React = require(ReplicatedStorage.Packages.React)

local function useCountUp(target: number, duration: number, delay: number?, fromZero: boolean?): any
    local binding, setBinding = React.useBinding(if fromZero == false then target else 0)
    local fromRef = React.useRef(if fromZero == false then target else 0)

    React.useEffect(function()
        local from = fromRef.current :: number
        local startAt = os.clock() + (delay or 0)
        local conn: RBXScriptConnection? = nil
        conn = RunService.Heartbeat:Connect(function()
            local t = (os.clock() - startAt) / math.max(duration, 0.01)
            if t < 0 then
                return
            end
            if t >= 1 then
                setBinding(target)
                fromRef.current = target
                if conn then
                    conn:Disconnect()
                end
                return
            end
            local e = 1 - (1 - t) ^ 3
            local v = from + (target - from) * e
            fromRef.current = v
            setBinding(v)
        end)
        return function()
            if conn then
                conn:Disconnect()
            end
        end
    end, { target })

    return binding
end

return useCountUp
