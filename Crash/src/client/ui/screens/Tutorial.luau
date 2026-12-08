--!strict
-- Обучение первого захода (GDD 14.2), по одной подсказке за раз, шаги (Б8):
--   хаб, далеко от площадки → «Подойди к стартовой площадке»;
--   хаб, у площадки (≤ 12 studs до StartPad) → «Нажми E / кнопку «Старт» / A»;
--   разгон → «Жми, когда бегунок в зелёной зоне» (в самом тайминге то же говорит заголовок полосы);
--   полёт → подсказку смещения рисует FlightHud по flight.firstRun (снизу, вне центра).
-- Первый заход = runsCompleted == 0 (contracts §8), поэтому заход на 0 м подсказку не возвращает.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Locale = require(script.Parent.Parent.i18n.Locale)
local Panel = require(script.Parent.Parent.components.Panel)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useInputKind = require(script.Parent.Parent.hooks.useInputKind)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local NEAR_PAD = 12 -- studs от корня персонажа до центра StartPad

local function startPads(): { BasePart }
    local list: { BasePart } = {}
    local map = Workspace:FindFirstChild("Map")
    local lanes = map and map:FindFirstChild("LaunchLanes")
    if lanes then
        for _, lane in lanes:GetChildren() do
            local pad = lane:FindFirstChild("StartPad")
            if pad and pad:IsA("BasePart") then
                table.insert(list, pad)
            end
        end
    end
    return list
end

-- Стоит ли игрок у стартовой площадки (опрос 4 раза в секунду, только пока active).
local function useNearPad(active: boolean): boolean
    local near, setNear = React.useState(false)
    React.useEffect(function(): (() -> ())?
        if not active then
            setNear(false)
            return nil
        end
        local alive = true
        local pads = startPads()
        task.spawn(function()
            while alive do
                local char = Players.LocalPlayer and Players.LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local isNear = false
                if root and root:IsA("BasePart") then
                    for _, pad in pads do
                        local d = (root.Position - pad.Position) * Vector3.new(1, 0, 1)
                        if d.Magnitude <= NEAR_PAD + math.max(pad.Size.X, pad.Size.Z) / 2 then
                            isNear = true
                            break
                        end
                    end
                end
                setNear(isNear)
                task.wait(0.25)
            end
        end)
        return function()
            alive = false
        end
    end, { active })
    return near
end

local function Tutorial(props: { hidden: boolean? })
    local st = StoreContext.useSelector(function(s: Types.State)
        local runs = s.runsCompleted
        local first = if runs ~= nil then runs == 0 else s.bestDepth <= 0
        return { first = first, phase = s.phase }
    end)
    local kind = useInputKind()
    local near = useNearPad(st.first and st.phase == "Hub")

    local step: string? = nil
    if st.first then
        if st.phase == "Hub" then
            if near then
                step = if kind == "touch"
                    then "tut_press_start_touch"
                    elseif kind == "pad" then "tut_press_start_pad"
                    else "tut_press_start_kbm"
            else
                step = "tut_start"
            end
        elseif st.phase == "Riding" then
            step = "tut_timing"
        end
    end

    local appear, motor = useMotor(0)
    React.useEffect(function()
        if step then
            motor:instant(0.6)
            motor:spring(1, 5, 0.6)
        end
    end, { step })

    if not step or props.hidden then
        return nil
    end
    return e(Panel, {
        anchor = Vector2.new(0.5, 0),
        position = UDim2.new(0.5, 0, 0, Theme.Text.h2 + 40),
        size = UDim2.fromOffset(0, 0),
        autoSize = Enum.AutomaticSize.XY,
        padding = Theme.Space.xs,
    }, {
        Scale = e("UIScale", { Scale = appear }),
        Label = e(Text, {
            size = "body",
            boxSize = UDim2.fromOffset(0, Theme.Text.body + 8),
            autoSize = Enum.AutomaticSize.X,
            text = Locale.t(step),
        }),
    })
end

return Tutorial
