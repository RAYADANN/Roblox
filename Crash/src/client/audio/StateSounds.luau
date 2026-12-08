--!strict
-- Звуки интерфейса и состояния, которые UI-агент не вызывает руками:
--   * клик / наведение на любую кнопку в PlayerGui, открытие и закрытие окон (WindowFrame → потомок "Dim");
--   * покупка, награда, серверный буст, ошибки и успехи (notice), траты и поступления монет;
--   * громкость музыки и эффектов из настроек игрока (settings.Music / settings.SoundEffects).
-- Всё через Audio.play, поэтому лимиты частоты и вариации общие с остальным звуком.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Mixer = require(script.Parent.Mixer)

local StateSounds = {}

type PlayFn = (string, { [string]: any }?) -> ()

local playFn: PlayFn? = nil

local function play(id: string, data: { [string]: any }?)
    if playFn then
        playFn(id, data)
    end
end

-- ===== Кнопки и окна =====
local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- Dim и Close закрывают окно — у них свой звук (ui_close), клик поверх был бы лишним.
local SILENT_BUTTONS: { [string]: boolean } = { Dim = true, Close = true }
local hasMouse = UserInputService.MouseEnabled

local initialScan = false -- окна, открытые на момент старта, не озвучиваем

local function hookWindow(dim: GuiButton)
    if not initialScan then
        play("ui_open")
    end
    local closed = false
    local function closeOnce()
        if not closed then
            closed = true
            play("ui_close")
        end
    end
    -- WindowFrame ставит Active = false в начале анимации закрытия — звук совпадает с жестом
    dim:GetPropertyChangedSignal("Active"):Connect(function()
        if not dim.Active then
            closeOnce()
        end
    end)
    dim.Destroying:Connect(closeOnce)
end

local function hookButton(b: GuiButton)
    if hooked[b] then
        return
    end
    hooked[b] = true
    if b.Name == "Dim" then
        hookWindow(b)
        return
    end
    if SILENT_BUTTONS[b.Name] then
        return
    end
    b.Activated:Connect(function()
        play("ui_click")
    end)
    if hasMouse then
        b.MouseEnter:Connect(function()
            play("ui_hover")
        end)
    end
end

local function watchGui(gui: Instance)
    initialScan = true
    for _, d in gui:GetDescendants() do
        if d:IsA("GuiButton") then
            hookButton(d)
        end
    end
    initialScan = false
    gui.DescendantAdded:Connect(function(d)
        if d:IsA("GuiButton") then
            hookButton(d)
        end
    end)
end

-- ===== Состояние =====
local lastCoins: number? = nil
local lastNoticeId = 0
local lastGrantId = 0
local lastBoostId = 0
local lastSpendAt = -math.huge
local lastIncomeAt = -math.huge

local function onState(state: any)
    -- настройки громкости
    local st = state.settings
    if type(st) == "table" then
        if type(st.Music) == "number" then
            Mixer.setUserVolume("Music", st.Music)
        end
        if type(st.SoundEffects) == "number" then
            Mixer.setUserVolume("SFX", st.SoundEffects)
        end
    end

    -- монеты: трата — «покупка», поступление в хабе — тихий «дзынь» (не чаще 0.08 с).
    -- В заходе и в итогах деньги звучат сами (Director: дзынь по breakEvents, тики подсчёта и касса).
    local coins = state.coins
    if type(coins) == "number" then
        local prev = lastCoins
        lastCoins = coins
        if prev and state.phase == "Hub" then
            local now = os.clock()
            if coins < prev and now - lastSpendAt > 0.3 then
                lastSpendAt = now
                play("ui_buy")
            elseif coins > prev and now - lastIncomeAt > 0.08 then
                lastIncomeAt = now
                play("coin_ding", { pitch = 1 + math.clamp((coins - prev) / 5000, 0, 0.4) })
            end
        end
    end

    local n = state.notice
    if n and n.id ~= lastNoticeId then
        lastNoticeId = n.id
        local now = os.clock()
        if n.kind == "error" then
            play("ui_error")
        elseif n.kind == "warn" then
            play("ui_error", { volume = 0.6, pitch = 1.15 })
        elseif
            n.kind == "success"
            and n.key ~= "notice.cash_collected"
            and now - lastSpendAt > 0.5
        then
            -- успех без траты (купили за R$, продали, перерождение…) — мягкий «подтверждающий» звук
            play("notice_success")
        end
        -- kind == "info": намеренно без звука (подсказки не должны пищать)
    end

    local g = state.lastGrant
    if g and g.id ~= lastGrantId then
        lastGrantId = g.id
        play(if g.source == "Purchase" then "purchase_success" else "claim_reward")
    end

    local b = state.serverBoost
    if b and b.id ~= lastBoostId then
        lastBoostId = b.id
        play("server_boost")
    end
end

function StateSounds.start(audioPlay: PlayFn)
    playFn = audioPlay

    local player = Players.LocalPlayer
    local gui = player:FindFirstChildOfClass("PlayerGui")
    if gui then
        watchGui(gui)
    end

    local client = script.Parent.Parent
    local stateFolder = client and client:FindFirstChild("state")
    local storeModule = stateFolder and stateFolder:FindFirstChild("ClientStore")
    if storeModule and storeModule:IsA("ModuleScript") then
        local store = (require :: any)(storeModule)
        local first = store.get()
        -- базовая линия: уже существующие уведомления/награды при загрузке не озвучиваем
        lastNoticeId = if first.notice then first.notice.id else 0
        lastGrantId = if first.lastGrant then first.lastGrant.id else 0
        lastBoostId = if first.serverBoost then first.serverBoost.id else 0
        lastCoins = first.coins
        onState(first)
        store.subscribe(onState)
    end
end

return StateSounds
