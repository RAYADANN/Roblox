--!strict
-- Client network glue: Zap events → ClientStore, and player intents → Zap calls.
-- Every intent gives feedback at once (Bible 3: < 100 ms), the server answer confirms it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientStore = require(script.Parent.ClientStore)
local Notification = require(script.Parent.Notification)
local SoundManager = require(script.Parent.SoundManager)
local Zap = require(script.Parent.Parent.net.NetClient)
local theme = require(ReplicatedStorage.UI.theme)

local GameNet = {}

-- Short player-facing copy for server error codes (Bible 2.1: minimum words).
local ERROR_TEXT: { [string]: string } = {
    no_coins = "Not enough coins",
    too_far = "Get closer",
    too_weak = "Need more Power",
    locked = "Locked",
    in_fight = "Already fighting",
    cooldown = "Wait a moment",
    rate_limited = "Wait a moment",
    no_fighter = "No free fighter",
    max_pedestals = "Dojo is full",
    wrong_slot = "Buy the next one first",
}

local function showError(code: string?)
    SoundManager.play("ui_error")
    Notification.show({
        text = if code then (ERROR_TEXT[code] or code) else "Try again",
        color = theme.Colors.error,
    })
end

local function call(fn: () -> { success: boolean, error: string? }): boolean
    local ok, result = pcall(fn)
    if not ok then
        showError(nil)
        return false
    end
    if not result.success then
        showError(result.error)
        return false
    end
    return true
end

function GameNet.start()
    Zap.PlayerDataSync.On(function(value)
        ClientStore.update({ loaded = true, hud = value })
    end)

    Zap.CoinsSync.On(function(value)
        local s = ClientStore.get()
        local hud = table.clone(s.hud)
        hud.coins = value.coins
        ClientStore.update({ hud = hud })
    end)

    Zap.FightStart.On(function(value)
        local ults = {}
        for i, u in value.ults do
            ults[i] = { slot = i, uid = u.uid, fighterId = u.fighterId, readyAt = u.readyAt }
        end
        ClientStore.clear("result")
        ClientStore.update({
            fight = {
                fightId = value.fightId,
                floor = value.floor,
                guardianId = value.guardianId,
                requirement = value.requirement,
                teamPower = value.teamPower,
                duration = value.duration,
                startedAt = os.clock(),
                ults = ults,
            },
        })
    end)

    Zap.FightResult.On(function(value)
        -- Result first, then drop the fight: listeners never see "no fight, no result" mid-handoff.
        ClientStore.update({ result = value })
        ClientStore.clear("fight")
    end)

    Players.LocalPlayer:GetAttributeChangedSignal("CurrentFloor"):Connect(function()
        ClientStore.update({ currentFloor = Players.LocalPlayer:GetAttribute("CurrentFloor") or 0 })
    end)
end

function GameNet.pickStarter(fighterId: string): boolean
    SoundManager.play("ui_confirm")
    return call(function()
        return Zap.PickStarter.Call(fighterId)
    end)
end

function GameNet.useElevator(floor: number): boolean
    SoundManager.play("ui_click")
    return call(function()
        return Zap.UseElevator.Call(floor)
    end)
end

function GameNet.challenge(floor: number): boolean
    SoundManager.play("ui_confirm")
    return call(function()
        return Zap.ChallengeFloor.Call(floor)
    end)
end

--- Returns the server's grade, or nil when the press did not count.
function GameNet.ultPress(fightId: number, slot: number): string?
    local ok, result = pcall(function()
        return Zap.UltPress.Call(fightId, slot)
    end)
    return if ok then result.grade else nil
end

function GameNet.train(source: number): boolean
    SoundManager.play("ui_click")
    return call(function()
        return Zap.Train.Call(source)
    end)
end

function GameNet.placeFighter(slot: number): boolean
    SoundManager.play("ui_click")
    return call(function()
        return Zap.PlaceFighter.Call(slot)
    end)
end

function GameNet.buyPedestal(slot: number): boolean
    SoundManager.play("ui_click")
    return call(function()
        return Zap.BuyPedestal.Call(slot)
    end)
end

return GameNet
