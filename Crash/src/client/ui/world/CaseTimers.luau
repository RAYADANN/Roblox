--!strict
-- Таймер распаковки над местом с кейсом (contracts §11, «Мини-мастерская»): серый BillboardGui
-- на Attachment `TimerAnchor` (деталь Lift мастерской, 8.5 studs над полом места).
-- Данные — атрибуты модели в Workspace.GarageContent (зона кодера, только чтение):
-- Kind = "Case", ReadyAt (секунды, сравниваем с workspace:GetServerTimeNow()).
-- Пока мастерской нет (кодер ставит только кейс) — таймер над самим кейсом.
-- Видны таймеры всех гаражей (чужие тоже), ближе MAX_DISTANCE.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local Theme = require(script.Parent.Parent.theme.Theme)
local useServerNow = require(script.Parent.Parent.hooks.useServerNow)

local e = React.createElement

local MAX_DISTANCE = 70
local FALLBACK_OFFSET = Vector3.new(0, 3, 0) -- над кейсом, если нет TimerAnchor

type Entry = { key: string, adornee: Instance, offset: Vector3, readyAt: number }

local function collect(): { Entry }
    local list: { Entry } = {}
    local folder = Workspace:FindFirstChild("GarageContent")
    if not folder then
        return list
    end
    for _, inst in folder:GetDescendants() do
        if inst:IsA("Model") and inst:GetAttribute("Kind") == "Case" then
            local readyAt = inst:GetAttribute("ReadyAt")
            local anchor = inst:FindFirstChild("TimerAnchor", true)
            local adornee: Instance? = nil
            local offset = Vector3.zero
            if anchor and anchor:IsA("Attachment") then
                adornee = anchor
            else
                adornee = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
                offset = FALLBACK_OFFSET
            end
            if adornee and type(readyAt) == "number" then
                table.insert(list, {
                    key = inst:GetFullName(),
                    adornee = adornee,
                    offset = offset,
                    readyAt = readyAt,
                })
            end
        end
    end
    return list
end

-- Перечитываем список при любых изменениях в GarageContent (с задержкой — модели собираются по частям).
local function useCaseEntries(): { Entry }
    local entries, setEntries = React.useState(collect)
    React.useEffect(function()
        local conns: { RBXScriptConnection } = {}
        local folderConns: { RBXScriptConnection } = {}
        local pending = false
        local function refresh()
            if pending then
                return
            end
            pending = true
            task.delay(0.2, function()
                pending = false
                setEntries(collect())
            end)
        end
        local function hook(folder: Instance?)
            for _, c in folderConns do
                c:Disconnect()
            end
            table.clear(folderConns)
            if not folder then
                return
            end
            table.insert(folderConns, folder.DescendantAdded:Connect(refresh))
            table.insert(folderConns, folder.DescendantRemoving:Connect(refresh))
            -- атрибут ReadyAt меняется при ускорении: модель перестраивается, но на всякий случай слушаем и его
            for _, inst in folder:GetDescendants() do
                if inst:IsA("Model") then
                    table.insert(
                        folderConns,
                        inst:GetAttributeChangedSignal("ReadyAt"):Connect(refresh)
                    )
                end
            end
            refresh()
        end
        hook(Workspace:FindFirstChild("GarageContent"))
        table.insert(
            conns,
            Workspace.ChildAdded:Connect(function(c)
                if c.Name == "GarageContent" then
                    hook(c)
                end
            end)
        )
        return function()
            for _, c in conns do
                c:Disconnect()
            end
            for _, c in folderConns do
                c:Disconnect()
            end
        end
    end, {})
    return entries
end

local function CaseTimers(props: { playerGui: Instance })
    local entries = useCaseEntries()
    local now = useServerNow()
    local kids: { [string]: any } = {}
    for i, it in entries do
        local left = it.readyAt - now
        local ready = left <= 0
        kids["CaseTimer" .. i] = e("BillboardGui", {
            Adornee = it.adornee,
            StudsOffsetWorldSpace = it.offset,
            Size = UDim2.fromScale(5, 1.5), -- в studs
            MaxDistance = MAX_DISTANCE,
            LightInfluence = 0,
            AlwaysOnTop = false,
            ResetOnSpawn = false,
        }, {
            Bg = e("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Theme.Color.panel,
                BackgroundTransparency = 0.15,
            }, {
                Corner = e("UICorner", { CornerRadius = UDim.new(0.2, 0) }),
                Label = e("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1),
                    TextScaled = true,
                    FontFace = Theme.FontBold,
                    TextColor3 = if ready then Theme.Color.good else Theme.Color.text,
                    Text = if ready then Locale.t("gar_case_ready") else Format.timer(left),
                }, {
                    Stroke = e(
                        "UIStroke",
                        { Thickness = Theme.TextStroke, Color = Theme.Color.textStroke }
                    ),
                    Pad = e("UIPadding", {
                        PaddingLeft = UDim.new(0.06, 0),
                        PaddingRight = UDim.new(0.06, 0),
                        PaddingTop = UDim.new(0.1, 0),
                        PaddingBottom = UDim.new(0.1, 0),
                    }),
                }),
            }),
        })
    end
    return ReactRoblox.createPortal(kids, props.playerGui)
end

return CaseTimers
