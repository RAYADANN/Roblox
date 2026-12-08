--!strict
-- Текущий тип ввода: "touch" | "kbm" | "pad" — для подсказок управления (GDD 3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local React = require(ReplicatedStorage.Packages.React)

export type InputKind = "touch" | "kbm" | "pad"

local function classify(t: Enum.UserInputType): InputKind?
    if t == Enum.UserInputType.Touch then
        return "touch" :: InputKind
    elseif
        t == Enum.UserInputType.Keyboard
        or t == Enum.UserInputType.MouseButton1
        or t == Enum.UserInputType.MouseMovement
    then
        return "kbm" :: InputKind
    elseif string.sub(t.Name, 1, 7) == "Gamepad" then
        return "pad" :: InputKind
    end
    return nil
end

local function initial(): InputKind
    local k = classify(UserInputService:GetLastInputType())
    if k then
        return k :: InputKind
    end
    if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        return "touch" :: InputKind
    end
    return "kbm" :: InputKind
end

local function useInputKind(): InputKind
    local kind: InputKind, setKind = (React.useState :: any)(initial)
    React.useEffect(function()
        local conn = UserInputService.LastInputTypeChanged:Connect(function(t)
            local k = classify(t)
            if k then
                setKind(k)
            end
        end)
        return function()
            conn:Disconnect()
        end
    end, {})
    return kind :: InputKind
end

return useInputKind
