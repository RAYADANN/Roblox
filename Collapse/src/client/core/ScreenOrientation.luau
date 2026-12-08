--!strict
-- Force landscape on phones as soon as PlayerGui exists.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local ScreenOrientation = {}

local TARGET = Enum.ScreenOrientation.LandscapeSensor

local function isPhoneLike(): boolean
    -- Touch primary (phone/tablet). Mouse+touch (laptop hybrid) still OK to lock landscape.
    return UserInputService.TouchEnabled
end

local function applyTo(playerGui: PlayerGui)
    pcall(function()
        playerGui.ScreenOrientation = TARGET
    end)
end

function ScreenOrientation.apply()
    pcall(function()
        StarterGui.ScreenOrientation = TARGET
    end)

    if not isPhoneLike() then
        return
    end

    local player = Players.LocalPlayer
    local playerGui = player:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        applyTo(playerGui)
    else
        task.spawn(function()
            local gui = player:WaitForChild("PlayerGui", 10)
            if gui and gui:IsA("PlayerGui") then
                applyTo(gui)
            end
        end)
    end

    -- Re-assert once after character/gui settle (some devices ignore the first request).
    task.delay(0.5, function()
        local gui = player:FindFirstChildOfClass("PlayerGui")
        if gui then
            applyTo(gui)
        end
    end)
end

return ScreenOrientation
