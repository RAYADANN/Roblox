--!strict
-- Collapse App: HudShell wired to Zap claims + Marketplace offline double.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local HudContext = require(script.Parent.context.HudContext)
local HudShell = require(script.Parent.HudShell)
local ShopPrompt = require(script.Parent.Parent.core.ShopPrompt)
local Zap = require(script.Parent.Parent.net.NetClient)

local function App(): React.Node
    local ctx = React.useContext(HudContext)

    return React.createElement(HudShell, {
        coins = ctx.hud.coins,
        speedPower = ctx.hud.speedPower,
        indexFoundJson = ctx.hud.indexFoundJson,
        rewardTrackStartedAt = ctx.hud.rewardTrackStartedAt,
        rewardClaimedJson = ctx.hud.rewardClaimedJson,
        pendingOfflineCoins = ctx.hud.pendingOfflineCoins,
        onClaimReward = function(rewardId: string)
            local result = Zap.ClaimTimedReward.Call(rewardId)
            if not result.ok then
                return -1
            end
            return result.coinsGranted
        end,
        onClaimOffline = function()
            task.spawn(function()
                Zap.ClaimOffline.Call(0)
            end)
        end,
        onDoubleOffline = function()
            ShopPrompt.offlineDouble()
        end,
        onRebirth = function() end,
    })
end

return App
