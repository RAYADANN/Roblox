--!strict
-- ВРЕМЕННО, только в Studio: клавиши для Даниила.
-- R — переключить рэгдолл Soft/Real; G — выдать все машины; C — +10000 монет; 1–6 — выбрать машину по номеру;
-- K — ранг ворот по кругу: свой → 1 → … → 8 → свой (проверка ворот каждой зоны).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ClientActions = require(script.Parent.Parent.state.ClientActions)
local ClientStore = require(script.Parent.Parent.state.ClientStore)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Net = require(script.Parent.Parent.net.NetClient)
local RagdollProfiles = require(ReplicatedStorage.shared.config.RagdollProfiles)

local DevKeys = {}

local MAX_RANK = 8
local devRank = 0 -- 0 — свой ранг машины

local NUMBER_KEYS: { [Enum.KeyCode]: number } = {
    [Enum.KeyCode.One] = 1,
    [Enum.KeyCode.Two] = 2,
    [Enum.KeyCode.Three] = 3,
    [Enum.KeyCode.Four] = 4,
    [Enum.KeyCode.Five] = 5,
    [Enum.KeyCode.Six] = 6,
}

function DevKeys.start()
    if not RunService:IsStudio() then
        return
    end
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then
            return
        end
        if input.KeyCode == Enum.KeyCode.R then
            local mode: RagdollProfiles.Mode = if ClientStore.get().ragdollMode == "Soft"
                then "Real"
                else "Soft"
            ClientActions.setRagdollMode(mode)
        elseif input.KeyCode == Enum.KeyCode.G then
            Net.EconomyAction.Fire({ action = "devGrantAll", uid = nil, slot = nil })
        elseif input.KeyCode == Enum.KeyCode.K then
            devRank = (devRank + 1) % (MAX_RANK + 1)
            Net.EconomyAction.Fire({ action = "devRank", uid = nil, slot = devRank })
            Logger.info(
                "Dev",
                `ранг ворот: {if devRank == 0 then "свой" else tostring(devRank)}`
            )
        elseif input.KeyCode == Enum.KeyCode.C then
            Net.EconomyAction.Fire({ action = "devCoins", uid = nil, slot = nil })
        else
            local n = NUMBER_KEYS[input.KeyCode]
            local list = ClientStore.get().vehicles
            if n and list[n] and ClientStore.get().phase == "Hub" then
                ClientActions.selectVehicle(list[n].uid)
                Logger.info("Dev", `выбрана машина {n}: {list[n].vehicleId}`)
            end
        end
    end)
    Logger.info(
        "Dev",
        "Studio: R — рэгдолл Soft/Real, G — все машины, C — +$10000, 1–6 — выбрать машину, K — ранг ворот"
    )
end

return DevKeys
