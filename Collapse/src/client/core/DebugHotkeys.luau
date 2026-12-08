--!strict
-- Studio-only debug hotkeys.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Packages = ReplicatedStorage:WaitForChild("Packages", 10)
assert(Packages, "[Collapse] ReplicatedStorage.Packages missing — wally install + reconnect Rojo")
local Trove = require(Packages.Trove)

local EggHatchReveal = require(script.Parent.Parent.ui.fx.EggHatchReveal)
local Zap = require(script.Parent.Parent.net.NetClient)

local DebugHotkeys = {}

local _trove: any = nil

function DebugHotkeys.start()
    if not RunService:IsStudio() then
        return
    end
    if _trove then
        _trove:Destroy()
    end
    _trove = Trove.new()
    _trove:Connect(UserInputService.InputBegan, function(input: InputObject, gameProcessed: boolean)
        if gameProcessed then
            return
        end
        if input.KeyCode == Enum.KeyCode.R then
            Zap.DebugRestoreZones.Fire({
                _pad = 0,
            })
        elseif input.KeyCode == Enum.KeyCode.Q then
            Zap.DebugGrantCoins.Fire({
                amount = 1_000_000_000,
            })
        elseif input.KeyCode == Enum.KeyCode.B then
            local payload = EggHatchReveal.pickRandomPayload()
            if payload then
                EggHatchReveal.show(payload)
            else
                warn("[Debug] No BrainrotGroups templates in ReplicatedStorage.GameAssets yet")
            end
        end
    end)
end

function DebugHotkeys.stop()
    if _trove then
        _trove:Destroy()
        _trove = nil
    end
end

return DebugHotkeys
