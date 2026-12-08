--!strict
-- Ult timing on the client (GDD 5.1): which ring is active, press handling, auto-fire after 2 s.
-- The server judges every press; the client only shows the ring and the grade it gets back.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BalanceConfig = require(ReplicatedStorage.shared.data.BalanceConfig)
local ClientStore = require(script.Parent.ClientStore)
local FightLogic = require(ReplicatedStorage.shared.util.FightLogic)
local GameNet = require(script.Parent.GameNet)
local HapticsManager = require(script.Parent.HapticsManager)
local SoundManager = require(script.Parent.SoundManager)

local FightController = {}

local ACTION = "TowerUltPress"
local _inFlight: { [number]: boolean } = {}

function FightController.elapsed(fight: ClientStore.Fight): number
    return os.clock() - fight.startedAt
end

--- The ring the player is aiming at: the earliest pending ult that is already charging.
function FightController.activeUlt(fight: ClientStore.Fight): ClientStore.UltState?
    local t = FightController.elapsed(fight)
    for _, u in fight.ults do
        if
            u.grade == nil
            and not _inFlight[u.slot]
            and t >= u.readyAt
            and t <= FightLogic.autoAt(u.readyAt)
        then
            return u
        end
    end
    return nil
end

local function setGrade(fightId: number, slot: number, grade: string)
    local fight = ClientStore.get().fight
    if fight == nil or fight.fightId ~= fightId then
        return
    end
    local copy = table.clone(fight)
    copy.ults = table.clone(fight.ults)
    local u = table.clone(copy.ults[slot])
    u.grade = grade
    u.firedAt = os.clock()
    copy.ults[slot] = u
    ClientStore.update({ fight = copy })
end

function FightController.press()
    local fight = ClientStore.get().fight
    if fight == nil then
        return
    end
    local u = FightController.activeUlt(fight)
    if u == nil then
        return
    end
    local p = (FightController.elapsed(fight) - u.readyAt) / BalanceConfig.ULT_RING_SEC
    if p < BalanceConfig.GOOD_FROM then
        -- Too early: the press is ignored, the ring keeps closing.
        return
    end
    local fightId, slot = fight.fightId, u.slot
    _inFlight[slot] = true
    task.spawn(function()
        local grade = GameNet.ultPress(fightId, slot)
        _inFlight[slot] = nil
        if grade == "perfect" then
            SoundManager.play("fight_perfect")
            HapticsManager.pulseProfile("Light")
        elseif grade == "good" then
            SoundManager.play("fight_good")
        end
        setGrade(fightId, slot, grade or "auto")
    end)
end

local function tick()
    local fight = ClientStore.get().fight
    if fight == nil then
        return
    end
    local t = FightController.elapsed(fight)
    for _, u in fight.ults do
        if u.grade == nil and not _inFlight[u.slot] and t > FightLogic.autoAt(u.readyAt) then
            setGrade(fight.fightId, u.slot, "auto")
        end
    end
end

function FightController.start()
    RunService.Heartbeat:Connect(tick)
    ClientStore.subscribe(function(state)
        if state.fight then
            ContextActionService:BindAction(ACTION, function(_, inputState)
                if inputState == Enum.UserInputState.Begin then
                    FightController.press()
                end
                return Enum.ContextActionResult.Sink
            end, false, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
        else
            ContextActionService:UnbindAction(ACTION)
            table.clear(_inFlight)
        end
    end)
end

return FightController
