--!strict
-- Открытие кейса в мире (contracts §25, из варианта A): у всех игроков на месте гаража владельца —
-- столб света + разлёт кейса у PillarFX (верх подъёмника мастерской). Сервер шлёт CutsceneNet.CaseOpenWorld
-- всем (и владельцу). Эффект — Feedback `case_open_world` (VFX/звук); пока VFX нет — плейсхолдер-столб.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Breakers = require(script.Parent.Breakers)
local Config = require(script.Parent.Config)
local Feedback = require(script.Parent.Parent.fx.Feedback)
local Stage = require(script.Parent.Stage)

local WorldOpen = {}

export type Msg = {
    userId: number,
    slot: number,
    rarity: string,
    mutation: string,
    caseId: string,
    position: Vector3,
}

local STRENGTH = {
    Common = 0.4,
    Uncommon = 0.5,
    Rare = 0.65,
    Epic = 0.8,
    Legendary = 1,
    Mythic = 1.3,
    Exclusive = 1.3,
    Secret = 1.5,
} :: { [string]: number }

function WorldOpen.play(msg: Msg)
    if typeof(msg) ~= "table" or typeof(msg.position) ~= "Vector3" then
        return
    end
    local rarity = if typeof(msg.rarity) == "string" then msg.rarity else "Common"
    local long = Config.Long[rarity] == true or msg.mutation == "Rainbow"
    local own = msg.userId == Players.LocalPlayer.UserId
    Feedback.play(
        "case_open_world",
        {
            strength = STRENGTH[rarity] or 0.5,
            position = msg.position,
            rarity = rarity,
            mutation = msg.mutation,
            caseId = msg.caseId,
            slot = msg.slot,
            userId = msg.userId,
            own = own,
            long = long,
        } :: any
    )
    local color = Config.Colors[rarity] or Config.Colors.Common
    local life = if long then Config.WorldPillarTime.long else Config.WorldPillarTime.default
    Breakers.pillar(nil, msg.position, color, life, if long then 8 else 5)
    local c = Stage.newCleanup()
    Breakers.puff(c, msg.position + Vector3.new(0, 2, 0), color, 6, 0.9)
    task.delay(1.2, Stage.flush, c)
end

function WorldOpen.start()
    task.spawn(function()
        local net = ReplicatedStorage:WaitForChild("CutsceneNet", 30)
        local r = net and net:FindFirstChild("CaseOpenWorld")
        if r and r:IsA("RemoteEvent") then
            r.OnClientEvent:Connect(function(msg)
                WorldOpen.play(msg)
            end)
        end
    end)
end

return WorldOpen
