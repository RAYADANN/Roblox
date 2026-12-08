--!strict
-- Тряска элемента: binding смещения (Vector2, ед. макета) и поворота (градусы), затухает за duration.
-- kick(strength) — новый толчок (сила складывается с остатком, не больше 1.5).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local React = require(ReplicatedStorage.Packages.React)

export type Shake = { offset: any, rotation: any, kick: (strength: number) -> () }

local AMP_PX = 10
local AMP_DEG = 9
local FREQ = 38 -- рад/с

local function useShake(duration: number): Shake
    local offset, setOffset = React.useBinding(Vector2.zero)
    local rotation, setRotation = React.useBinding(0)
    local energy = React.useRef(0)
    local conn = React.useRef(nil :: RBXScriptConnection?)

    React.useEffect(function()
        return function()
            if conn.current then
                (conn.current :: RBXScriptConnection):Disconnect()
            end
        end
    end, {})

    local kick = React.useCallback(function(strength: number)
        energy.current = math.min(1.5, (energy.current :: number) + strength)
        if conn.current then
            return
        end
        local t = 0
        conn.current = RunService.Heartbeat:Connect(function(dt)
            t += dt
            local en = energy.current :: number
            en = math.max(0, en - dt / duration)
            energy.current = en
            if en <= 0 then
                setOffset(Vector2.zero)
                setRotation(0)
                if conn.current then
                    (conn.current :: RBXScriptConnection):Disconnect()
                    conn.current = nil
                end
                return
            end
            local a = en * en
            setOffset(
                Vector2.new(
                    math.sin(t * FREQ) * AMP_PX * a,
                    math.cos(t * FREQ * 1.3) * AMP_PX * 0.6 * a
                )
            )
            setRotation(math.sin(t * FREQ * 0.8) * AMP_DEG * a)
        end)
    end, {})

    return { offset = offset, rotation = rotation, kick = kick }
end

return useShake
