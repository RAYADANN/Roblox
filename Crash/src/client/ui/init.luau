--!strict
-- Точка входа UI (contracts §7): ReplicatedStorage.UI → { start = function(store, actions) }.
-- Вызывается клиентским boot кодера. UI использует только store.get/subscribe и actions.*.
-- В Studio дополнительно — панель DEV UI (мок, язык, пресеты экранов).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local App = require(script.App)
local DevPanel = require(script.dev.DevPanel)
local Locale = require(script.i18n.Locale)
local MockStore = require(script.mock.MockStore)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local ScaledRoot = require(script.components.ScaledRoot)
local Types = require(script.Types)

local e = React.createElement

local UI = {}

local started = false

function UI.start(store: Types.Store, actions: Types.Actions)
    if started then
        return
    end
    started = true

    local player = Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")

    -- UI Style V2 (docs/reports/ui-core-v3.md) is the real UI and ON by default: App mounts
    -- the V2 layer (HUD, Case Shop, Index, Rebirth, Need-a-ride, reveal, depth bar) on the
    -- real store; gameplay screens not redone yet stay from the prototype.
    -- ReplicatedStorage attribute UIStyleV2 = false brings back the old prototype HUD/shop.
    local useV2 = ReplicatedStorage:GetAttribute("UIStyleV2") ~= false
        and script:FindFirstChild("v2") ~= nil
    if useV2 then
        task.spawn(function()
            (require :: any)(script.v2.Images).preload() -- dev images (EditableImage) until the ids are uploaded
        end)
    end
    -- Case cutscene (contracts §33): the V2 layer draws the letterbox, SKIP and flashes itself
    -- (v2/screens/CutsceneOverlay), so the coder's placeholder chrome is switched off.
    if useV2 then
        pcall(function()
            local ps = player:WaitForChild("PlayerScripts", 10)
            local client = ps and ps:FindFirstChild("client")
            local cut = client and client:FindFirstChild("cutscene")
            local shot = cut and cut:FindFirstChild("Shot")
            if shot and shot:IsA("ModuleScript") then
                (require :: any)(shot).setChromeVisible(false)
            end
        end)
    end
    local root = ReactRoblox.createRoot(Instance.new("Folder"))

    local isStudio = RunService:IsStudio()
    local mock: MockStore.Mock? = nil
    local useMock = false
    local devHidden = false

    local render: () -> ()

    local function devLayer()
        if not isStudio or devHidden then
            return nil
        end
        return ReactRoblox.createPortal({
            CrashDev = e("ScreenGui", {
                ResetOnSpawn = false,
                DisplayOrder = 30,
                ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
            }, {
                Root = e(ScaledRoot, { scale = 0.75 }, {
                    Panel = e(DevPanel, {
                        useMock = useMock,
                        onToggleMock = function()
                            useMock = not useMock
                            if useMock and not mock then
                                mock = MockStore.new()
                            end
                            render()
                        end,
                        onPreset = function(name: string)
                            if mock then
                                mock.preset(name)
                            end
                        end,
                        onDemo = function()
                            if mock then
                                mock.runDemo()
                            end
                        end,
                    }),
                }),
            }),
        }, playerGui)
    end

    render = function()
        local s = store
        local a = actions
        if useMock and mock then
            s = mock.store
            a = mock.actions
        end
        -- key = язык + источник: смена пересоздаёт дерево (все тексты берутся заново).
        local key = Locale.get() .. (if useMock then "_mock" else "_real")
        root:render(e(React.Fragment, nil, {
            [key] = e(App, { store = s, actions = a, playerGui = playerGui, v2 = useV2 }),
            Dev = devLayer(),
        }))
    end

    render()

    -- Studio: команды отладки для агентов/тестера (execute_luau в Client):
    -- LocalPlayer.CrashUIDev:Invoke("mock", true|false) / ("preset", name) / ("demo")
    -- / ("devpanel", false) — спрятать панель DEV UI (для чистых скриншотов)
    if isStudio then
        local cmd = Instance.new("BindableFunction")
        cmd.Name = "CrashUIDev"
        cmd.OnInvoke = function(command: string, arg: any): string
            if command == "mock" then
                useMock = arg == true
                if useMock and not mock then
                    mock = MockStore.new()
                end
            elseif command == "preset" and mock then
                mock.preset(tostring(arg))
            elseif command == "devpanel" then
                devHidden = arg == false
            elseif command == "demo" and mock then
                mock.runDemo()
            else
                return "unknown or mock is off: " .. tostring(command)
            end
            render()
            return "ok"
        end
        -- В Player, а не в PlayerGui: прочие объекты PlayerGui пропадают при пересоздании персонажа.
        cmd.Parent = player
    end
end

return UI
