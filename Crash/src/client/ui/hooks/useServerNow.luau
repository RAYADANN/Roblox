--!strict
-- Текущее серверное время (workspace:GetServerTimeNow), обновляется раз в 0.25 с — для таймеров кейсов.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

local function now(): number
    return workspace:GetServerTimeNow()
end

local function useServerNow(): number
    local value, setValue = React.useState(now)
    React.useEffect(function()
        local alive = true
        task.spawn(function()
            while alive do
                task.wait(0.25)
                if alive then
                    setValue(now())
                end
            end
        end)
        return function()
            alive = false
        end
    end, {})
    return value
end

return useServerNow
