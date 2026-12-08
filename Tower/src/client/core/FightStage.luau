--!strict
-- 3D staging of the fight (GDD 5.1, 9): the team lunges at the guardian, ults hit hard, the loser falls.
-- Local only: other players see the guardian standing (their dome view comes in stage 3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CapsuleFactory = require(ReplicatedStorage.shared.world.CapsuleFactory)
local ClientStore = require(script.Parent.ClientStore)
local MapIndex = require(ReplicatedStorage.shared.world.MapIndex)
local SoundManager = require(script.Parent.SoundManager)
local VfxController = require(script.Parent.VfxController)

local FightStage = {}

-- Rhythm from GDD 9: hits every 0.6–1.0 s.
local HIT_MIN, HIT_MAX = 0.6, 1.0
local LUNGE = 4
local LUNGE_TIME = 0.12
local ULT_LUNGE = 9
local TEAM_SPACING = 6
local RESULT_HOLD_SEC = 3.5
local FALL = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.In)
local MOVE = TweenInfo.new(LUNGE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type Stage = {
    fightId: number,
    floor: number,
    target: Vector3,
    folder: Folder,
    team: { Model },
    homes: { CFrame },
    guardian: Model?,
    guardianHome: CFrame?,
    nextHit: number,
    staged: { [number]: boolean },
}

local _stage: Stage? = nil
local _rng = Random.new()

local function guardianModel(floor: number): Model?
    local f = MapIndex.floor(floor)
    local g = f and f:FindFirstChild("Guardian")
    return if g and g:IsA("Model") then g else nil
end

local function lunge(model: Model, home: CFrame, toward: Vector3, dist: number)
    local dir = (toward - home.Position) * Vector3.new(1, 0, 1)
    if dir.Magnitude < 0.01 then
        return
    end
    local target = home + dir.Unit * dist
    local value = Instance.new("CFrameValue")
    value.Value = home
    value.Changed:Connect(function(cf)
        if model.Parent then
            model:PivotTo(cf)
        end
    end)
    local out = TweenService:Create(value, MOVE, { Value = target })
    out.Completed:Once(function()
        local back = TweenService:Create(value, MOVE, { Value = home })
        back.Completed:Once(function()
            value:Destroy()
        end)
        back:Play()
    end)
    out:Play()
end

local function flash(model: Model?, color: Color3)
    if model == nil then
        return
    end
    local h = model:FindFirstChildOfClass("Highlight")
    if h == nil then
        return
    end
    h.FillColor = color
    h.FillTransparency = 0.35
    TweenService:Create(h, TweenInfo.new(0.18), { FillTransparency = 1 }):Play()
end

local function fall(model: Model, home: CFrame)
    local value = Instance.new("CFrameValue")
    value.Value = home
    value.Changed:Connect(function(cf)
        if model.Parent then
            model:PivotTo(cf)
        end
    end)
    TweenService:Create(value, FALL, { Value = home * CFrame.Angles(math.rad(-80), 0, 0) }):Play()
    task.delay(RESULT_HOLD_SEC, function()
        value:Destroy()
        if model.Parent then
            model:PivotTo(home)
        end
    end)
end

local function clear()
    local stage = _stage
    _stage = nil
    if stage == nil then
        return
    end
    stage.folder:Destroy()
    if stage.guardian and stage.guardianHome then
        stage.guardian:PivotTo(stage.guardianHome)
    end
end

local function begin(fight: ClientStore.Fight)
    clear()
    local guardian = guardianModel(fight.floor)
    local spot = MapIndex.floorAnchor(fight.floor, MapIndex.GUARDIAN_SPOT)
    local teamSpot = MapIndex.floorAnchor(fight.floor, MapIndex.TEAM_SPOT)
    if spot == nil or teamSpot == nil then
        return
    end
    local folder = Instance.new("Folder")
    folder.Name = "LocalFight"
    folder.Parent = Workspace
    local target = spot.Position
    local team, homes = {}, {}
    for i, u in fight.ults do
        local x = (i - (#fight.ults + 1) / 2) * TEAM_SPACING
        local pos = (teamSpot * CFrame.new(x, 0, 0)).Position
        local home = CFrame.lookAt(pos, Vector3.new(target.X, pos.Y, target.Z))
        local model = CapsuleFactory.build(u.fighterId)
        model:PivotTo(home)
        model.Parent = folder
        team[i], homes[i] = model, home
    end
    _stage = {
        fightId = fight.fightId,
        floor = fight.floor,
        target = target,
        folder = folder,
        team = team,
        homes = homes,
        guardian = guardian,
        guardianHome = if guardian then guardian:GetPivot() else nil,
        nextHit = os.clock() + HIT_MIN,
        staged = {},
    }
end

local function stageUlt(stage: Stage, u: ClientStore.UltState)
    local model, home = stage.team[u.slot], stage.homes[u.slot]
    if model == nil then
        return
    end
    local target = stage.target
    lunge(model, home, target, ULT_LUNGE)
    local color = CapsuleFactory.fighterColor(u.fighterId)
    flash(stage.guardian, color)
    pcall(function()
        VfxController.play(if u.grade == "perfect" then "CritImpact" else "ImpactBurst", {
            cframe = CFrame.new(target + Vector3.new(0, 4, 0)),
            color = color,
            intensity = if u.grade == "perfect" then 1.3 else 1,
        })
    end)
end

local function heartbeat()
    local stage = _stage
    local fight = ClientStore.get().fight
    if stage == nil or fight == nil or fight.fightId ~= stage.fightId then
        return
    end
    local now = os.clock()
    if now >= stage.nextHit and #stage.team > 0 then
        stage.nextHit = now + _rng:NextNumber(HIT_MIN, HIT_MAX)
        local i = _rng:NextInteger(1, #stage.team)
        lunge(stage.team[i], stage.homes[i], stage.target, LUNGE)
        flash(stage.guardian, Color3.new(1, 1, 1))
        SoundManager.playWithPitch("vfx_impact", _rng:NextNumber(0.95, 1.05))
    end
end

local function onState(state: ClientStore.State)
    local fight = state.fight
    if fight and (_stage == nil or _stage.fightId ~= fight.fightId) then
        begin(fight)
    end
    local stage = _stage
    if fight and stage then
        for _, u in fight.ults do
            if u.grade and not stage.staged[u.slot] then
                stage.staged[u.slot] = true
                stageUlt(stage, u)
            end
        end
    end
    local result = state.result
    if result and stage and result.fightId == stage.fightId and not stage.staged[0] then
        stage.staged[0] = true
        if result.win then
            if stage.guardian and stage.guardianHome then
                fall(stage.guardian, stage.guardianHome)
            end
            SoundManager.play("fight_victory")
        else
            for i, model in stage.team do
                fall(model, stage.homes[i])
            end
            SoundManager.play("fight_defeat")
        end
        local id = stage.fightId
        task.delay(RESULT_HOLD_SEC + 0.1, function()
            if _stage and _stage.fightId == id then
                clear()
            end
        end)
    end
    if fight == nil and result == nil and stage then
        clear()
    end
end

function FightStage.start()
    RunService.Heartbeat:Connect(heartbeat)
    ClientStore.subscribe(onState)
end

return FightStage
