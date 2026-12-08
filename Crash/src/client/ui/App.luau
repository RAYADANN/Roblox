--!strict
-- Корень UI. Выбирает экраны по state.phase и порядку оверлеев (одно окно за раз):
-- Итоги > Открытие кейса > Новая зона > Гараж. Три ScreenGui:
--   CrashHUD   (безопасная зона Roblox UI) — HUD, тайминг, обучение, метка «прототип»;
--   CrashDim   (весь экран, под вырезами)  — затемнение под окном;
--   CrashModal (безопасная зона)           — окна.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AppV2 = require(script.Parent.v2.AppV2)
local BreakPopups = require(script.Parent.world.BreakPopups)
local CaseOpenOverlay = require(script.Parent.screens.CaseOpenOverlay)
local CaseShop = require(script.Parent.screens.CaseShop)
local CaseTimers = require(script.Parent.world.CaseTimers)
local FlightHud = require(script.Parent.screens.FlightHud)
local Garage = require(script.Parent.screens.Garage)
local GarageSigns = require(script.Parent.world.GarageSigns)
local HubHud = require(script.Parent.screens.HubHud)
local LocalSettings = require(script.Parent.v2.LocalSettings)
local Locale = require(script.Parent.i18n.Locale)
local Modal = require(script.Parent.components.Modal)
local NearVehiclePanel = require(script.Parent.screens.NearVehiclePanel)
local NoticeToast = require(script.Parent.screens.NoticeToast)
local ProtoTag = require(script.Parent.components.ProtoTag)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local Results = require(script.Parent.screens.Results)
local ScaledRoot = require(script.Parent.components.ScaledRoot)
local StoreContext = require(script.Parent.store.StoreContext)
local Theme = require(script.Parent.theme.Theme)
local TimingBar = require(script.Parent.screens.TimingBar)
local TimingFlash = require(script.Parent.screens.TimingFlash)
local Tutorial = require(script.Parent.screens.Tutorial)
local Types = require(script.Parent.Types)
local VehicleCard = require(script.Parent.screens.VehicleCard)
local WeeklyShop = require(script.Parent.screens.WeeklyShop)
local ZoneUnlocked = require(script.Parent.screens.ZoneUnlocked)
local useMotor = require(script.Parent.hooks.useMotor)
local useNear = require(script.Parent.hooks.useNear)
local useUiScale = require(script.Parent.hooks.useUiScale)

local e = React.createElement

export type Props = {
    store: Types.Store,
    actions: Types.Actions,
    playerGui: Instance,
    showSigns: boolean?,
    asFrames: boolean?, -- для stories: слои как Frame внутри цели вместо ScreenGui
    v2: boolean?, -- UI Style V2: HUD, Case Shop, Index, Rebirth, Need-a-ride, reveal, depth bar (v2/AppV2)
}

-- Слой интерфейса: ScreenGui в игре или Frame в story.
local function layer(
    asFrames: boolean?,
    p: { order: number, insets: Enum.ScreenInsets, enabled: boolean },
    kids: any
)
    if asFrames then
        return e("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = p.order,
            Visible = p.enabled,
        }, kids)
    end
    return e("ScreenGui", {
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        ScreenInsets = p.insets,
        DisplayOrder = p.order,
        Enabled = p.enabled,
    }, kids)
end

-- uid -> true for every case reveal already shown (closed card, or a cutscene that ended):
-- kept outside the component (language / mock switches rebuild the tree) and a set, because
-- Studio debug cutscenes carry their own uids next to the real lastOpened.
local dismissedOpened: { [string]: boolean } = {}
-- Fallback reveal (no cutscene came for a lastOpened) waits this long for state.cutscene.
local FALLBACK_WAIT = 0.6

local NEAR_SHOP = 14 -- studs от края модели магазина

-- Workspace.Map.Hub.<name> (contracts §13, строитель) — только чтение
local function mapTargets(name: string): { Instance }
    local map = workspace:FindFirstChild("Map")
    local hub = map and map:FindFirstChild("Hub")
    local m = hub and hub:FindFirstChild(name)
    return if m then { m } else {}
end

local function findVehicle(s: Types.State, uid: string): Types.OwnedVehicle?
    for _, v in s.vehicles do
        if v.uid == uid then
            return v
        end
    end
    return nil
end

-- Окна V2 (v2/AppV2), остальные панели — прототип.
local V2_PANELS = {
    Garage = true,
    Weekly = true,
    CaseShop = true,
    Index = true,
    Rebirth = true,
    Shop = true,
    Daily = true,
    Rewards = true,
    Settings = true,
    Boost = true,
}

local function Screens(props: {
    playerGui: Instance,
    showSigns: boolean?,
    asFrames: boolean?,
    v2: boolean?,
})
    local s = StoreContext.useSelector(function(st: Types.State)
        local r = (st :: any).result
        return {
            phase = st.phase,
            opened = st.lastOpened,
            zone = st.zoneUnlocked,
            vehicles = st.vehicles,
            hasTiming = st.timing ~= nil and st.timing.visible ~= false,
            blocked = r ~= nil and r.blockedGate ~= nil,
            firstBlock = r ~= nil and r.firstBlockAtGate == true,
            cutscene = (st :: any).cutscene,
            settings = (st :: any).settings,
            near = st.nearVehicle,
        }
    end)
    local v2 = props.v2 == true
    local focusCase: string?, setFocusCase = React.useState(nil :: string?)
    local shopTab: string?, setShopTab = React.useState("Featured" :: string?)
    local actions = StoreContext.useActions()
    local scale = useUiScale()
    -- Открытая панель хаба: гараж / магазин кейсов / машины недели (одна за раз)
    local panel: string?, setPanel = React.useState(nil :: string?)
    local sellUid: string?, setSellUid = React.useState(nil :: string?)
    local inHubNow = s.phase == "Hub"
    local nearCaseShop = useNear(function()
        return mapTargets("CaseShop")
    end, NEAR_SHOP, inHubNow)
    local nearWeekly = useNear(function()
        return mapTargets("WeeklyShop")
    end, NEAR_SHOP, inHubNow)
    -- показанные раскрытия кейсов хранятся вне компонента (см. dismissedOpened)
    local _, setDismissTick = React.useState(0)
    local function setDismissedOpened(uid: string)
        if not dismissedOpened[uid] then
            dismissedOpened[uid] = true
            setDismissTick(function(n: number)
                return n + 1
            end)
        end
    end
    local dim, dimMotor = useMotor(1)

    -- Гараж открыт только в хабе.
    React.useEffect(function()
        if s.phase ~= "Hub" and panel ~= nil then
            setPanel(nil)
        end
    end, { s.phase })

    local phase = s.phase
    local inHub = phase == "Hub"

    -- Катсцена открытия кейса (contracts §33). Карточка — только когда cutscene == nil
    -- (запасной путь) или revealReady с тем же uid. Пока катсцена идёт, остальные окна ждут.
    local cs = if v2 then s.cutscene else nil
    local csActive = cs ~= nil and cs.active == true
    local csPayload = cs and cs.payload
    local csCard = csActive
        and cs.revealReady == true
        and csPayload ~= nil
        and not dismissedOpened[csPayload.uid]
    -- катсцена закончилась (Exit или страховка) — её uid показан, lastOpened не всплывёт снова
    local csUidRef = React.useRef(nil :: string?)
    if csPayload and csPayload.uid then
        csUidRef.current = csPayload.uid
    end
    React.useEffect(function()
        if cs == nil and csUidRef.current then
            setDismissedOpened(csUidRef.current :: string)
            csUidRef.current = nil
        end
    end, { cs == nil })
    -- lastOpened без катсцены (модуль катсцены отсутствует / не успел): запасная карточка
    -- через FALLBACK_WAIT, чтобы не мигнуть до того, как катсцена опубликует состояние
    local pendingUid = if s.opened and not dismissedOpened[s.opened.uid] then s.opened.uid else nil
    local fallbackUid: string?, setFallbackUid = (React.useState :: any)(nil)
    React.useEffect(function()
        if pendingUid == nil or cs ~= nil then
            setFallbackUid(nil)
            return
        end
        local th = task.delay(FALLBACK_WAIT, function()
            setFallbackUid(pendingUid)
        end)
        return function()
            task.cancel(th)
        end
    end, { pendingUid or "", cs == nil } :: { any })
    -- Fast Open (Settings) → катсцена; «SKIP CASE CUTSCENE» = сразу к раскрытию, когда можно
    local fastOpen = LocalSettings.fastOpen(s.settings)
    React.useEffect(function()
        local a = actions :: any
        if a.cutsceneSetFastOpen then
            a.cutsceneSetFastOpen(fastOpen)
        end
    end, { fastOpen })
    local autoSkip = cs ~= nil
        and cs.skippable == true
        and s.settings ~= nil
        and s.settings.SkipCaseCutscene == true
    React.useEffect(function()
        local a = actions :: any
        if autoSkip and a.cutsceneSkip then
            a.cutsceneSkip()
        end
    end, { autoSkip })

    -- Какое окно сверху (одно за раз).
    local modal: any = nil
    local modalKey = "Modal"
    local v2Window: string? = nil
    local revealOpened: any = nil
    local revealMode: string? = nil
    local revealPending = pendingUid ~= nil
        and (not v2 or (cs == nil and fallbackUid == pendingUid))
    -- B17: компактная полоска «Need a ride» не держит раскрытие кейса — сначала раскрытие,
    -- после него полоска возвращается (полноэкранный первый раз по-прежнему главнее)
    local stripYields = phase == "Results" and s.blocked and not s.firstBlock
    if csActive then
        -- катсцена владеет экраном: итоги / Need-a-ride / окна вернутся после неё
        if csCard then
            v2Window = "Reveal"
            revealOpened = csPayload
            revealMode = if cs.fast then "fast" else "cutscene"
        end
    elseif phase == "Results" and v2 and s.blocked and not (stripYields and revealPending) then
        v2Window = "NeedRide" -- v3: отскок от ворот → «Need a <RARITY> ride» вместо итогов
    elseif phase == "Results" and v2 and not (stripYields and revealPending) then
        v2Window = "Results" -- V2 results window (ResultsV2)
    elseif phase == "Results" and not v2 then
        modal = e(Results, {})
    elseif v2 and (inHub or stripYields) and revealPending then
        v2Window = "Reveal" -- запасной путь: lastOpened без катсцены
        revealOpened = s.opened
        revealMode = "fallback"
    elseif not v2 and inHub and revealPending and s.opened then
        -- только в хабе: если кейс открыли и сразу ушли на старт, оверлей дождётся возврата
        local v = findVehicle(s :: any, s.opened.uid)
        if v then
            local uid = s.opened.uid
            modal = e(CaseOpenOverlay, {
                vehicle = v,
                onClose = function()
                    setDismissedOpened(uid)
                end,
            })
        end
    end
    -- Б1: «Открыта зона» — в хабе, после закрытия итогов (не поверх итогов и не в полёте).
    -- После показа — ackZoneUnlocked(); следующая зона из очереди придёт новым состоянием.
    if v2 and v2Window == nil and inHub and s.zone and not csActive then
        v2Window = "ZoneUnlocked" -- full-screen celebration (ZoneUnlockedV2)
    elseif not v2 and modal == nil and v2Window == nil and inHub and s.zone and not csActive then
        modalKey = "Modal_Zone" .. s.zone.zoneIndex
        modal = e(ZoneUnlocked, {
            zone = s.zone,
            onClose = function()
                actions.ackZoneUnlocked()
            end,
        })
    end
    local function closePanel()
        setPanel(nil)
    end
    -- окна хаба подождут конца катсцены (панель не сбрасывается)
    local hubFree = modal == nil and inHub and not csActive
    -- world vehicle prompt (state.nearVehicle) opens the V2 garage on that vehicle
    local focusUid: string? = nil
    if hubFree and v2Window == nil and v2 and panel and V2_PANELS[panel] then
        v2Window = panel
        if panel == "Garage" then
            focusUid = s.near
        end
    elseif hubFree and v2Window == nil and v2 and s.near then
        v2Window = "Garage"
        focusUid = s.near
    elseif hubFree and v2Window == nil and panel == "CaseShop" then
        modal = e(CaseShop, { onClose = closePanel })
    elseif hubFree and not v2 and panel == "Weekly" then
        modal = e(WeeklyShop, { onClose = closePanel })
    end
    -- Подтверждение продажи у машины (NearVehiclePanel)
    if modal == nil and not v2 and inHub and sellUid and not csActive then
        local v = findVehicle(s :: any, sellUid)
        if v then
            local uid = sellUid
            modal = e(Modal, {
                title = Locale.vehicleName(v),
                width = 640,
                height = 400,
                onClose = function()
                    setSellUid(nil)
                end,
                footer = VehicleCard.sellFooter(function()
                    actions.sellVehicle(uid)
                    setSellUid(nil)
                end, function()
                    setSellUid(nil)
                end),
            }, { Body = VehicleCard.sellBody(v) })
        end
    end
    if modal == nil and not v2 and inHub and panel == "Garage" and not csActive then
        modal = e(Garage, {
            onClose = function()
                setPanel(nil)
            end,
        })
    end

    local hasModal = modal ~= nil
    React.useEffect(function()
        dimMotor:spring(if hasModal then Theme.DimTransparency else 1, 6, 1)
    end, { hasModal })

    -- V2 draws every HUD piece itself (timing, flight HUD, tutorial, vehicle menu, notices);
    -- the prototype ones only run with UIStyleV2 = false.
    local hud: { [string]: any } = {}
    if not v2 then
        hud.Proto = not csActive and e(ProtoTag, {}) or nil
        hud.Tutorial = e(Tutorial, { hidden = hasModal or v2Window ~= nil or csActive })
        hud.TimingFlash = e(TimingFlash, {})
    end
    if inHub and not v2 then
        hud.Hub = e(HubHud, {
            onOpenGarage = function()
                setPanel("Garage")
            end,
            nearCaseShop = nearCaseShop,
            nearWeekly = nearWeekly,
            onOpenCaseShop = function()
                setPanel("CaseShop")
            end,
            onOpenWeekly = function()
                setPanel("Weekly")
            end,
        })
    end
    -- (V2: AppV2 renders timing / flight / tutorial / vehicle menu)
    if not v2 and inHub then
        hud.NearVehicle = e(NearVehiclePanel, {
            hidden = hasModal or v2Window ~= nil or csActive,
            onSell = function(uid: string)
                setSellUid(uid)
            end,
        })
    elseif not v2 and (phase == "Timing" or phase == "Riding") and s.hasTiming then
        -- Б7: полоска только когда timing не пустой (≈1,25 с до барьера).
        hud.Timing = e(TimingBar, {})
    elseif not v2 and (phase == "Flying" or phase == "Stopped") then
        hud.Flight = e(FlightHud, {})
    end

    local af = props.asFrames
    local guis = {
        -- Всплывающие суммы у тела: весь экран (проекция мира в пиксели вьюпорта), под HUD
        CrashFx = layer(af, { order = 5, insets = Enum.ScreenInsets.None, enabled = true }, {
            Root = e(ScaledRoot, { scale = scale }, { Popups = e(BreakPopups, { scale = scale }) }),
        }),
        CrashHUD = layer(
            af,
            { order = 10, insets = Enum.ScreenInsets.CoreUISafeInsets, enabled = true },
            {
                Root = e(ScaledRoot, { scale = scale }, hud),
            }
        ),
        CrashDim = layer(af, { order = 19, insets = Enum.ScreenInsets.None, enabled = hasModal }, {
            Dim = e("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Theme.Color.dim,
                BackgroundTransparency = dim,
                Active = true,
            }),
        }),
        -- Уведомления сервера — над окнами (ответ на действие в гараже виден сразу).
        CrashToast = layer(
            af,
            { order = 25, insets = Enum.ScreenInsets.CoreUISafeInsets, enabled = true },
            {
                Root = e(ScaledRoot, { scale = scale }, {
                    Notice = (not v2) and e(NoticeToast, {}) or nil, -- V2: NoticeToastV2
                }),
            }
        ),
        CrashModal = layer(
            af,
            { order = 20, insets = Enum.ScreenInsets.CoreUISafeInsets, enabled = hasModal },
            {
                Root = e(ScaledRoot, { scale = scale }, {
                    [modalKey] = modal,
                }),
            }
        ),
    }

    if v2 then
        -- над окнами прототипа (20) и затемнением (19), под уведомлениями (25)
        guis.CrashV2 = af
                and layer(
                    af,
                    { order = 21, insets = Enum.ScreenInsets.CoreUISafeInsets, enabled = true },
                    {
                        Root = e(AppV2, {}),
                    }
                )
            or e("ScreenGui", {
                ResetOnSpawn = false,
                -- B6: CoreUISafeInsets ONLY. Setting IgnoreGuiInset = true as well silently
                -- switches ScreenInsets to DeviceSafeInsets (the two properties are coupled and
                -- the last one written wins), which put the top bar under the Roblox buttons.
                -- Full-screen backdrops bleed past the safe area (Tokens.Window.bleed).
                ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
                DisplayOrder = 21,
            }, {
                Root = e(AppV2, {
                    window = v2Window,
                    focusCase = if v2Window == "CaseShop" then focusCase else nil,
                    hudHidden = hasModal,
                    playerGui = props.playerGui,
                    shopTab = shopTab,
                    onOpen = function(id: string)
                        setFocusCase(nil)
                        if id == "Cases" then
                            setPanel("CaseShop")
                        elseif id == "ShopCash" then -- top-bar cash "+"
                            setShopTab("Cash")
                            setPanel("Shop")
                        elseif id == "Shop" then
                            setShopTab("Featured")
                            setPanel("Shop")
                        elseif id == "ShopPasses" then -- garage VIP wing -> +2 Garage Slots pass
                            setShopTab("Passes")
                            setPanel("Shop")
                        elseif
                            id == "Garage"
                            or id == "Index"
                            or id == "Rebirth"
                            or id == "Weekly"
                            or id == "Daily"
                            or id == "Rewards"
                            or id == "Settings"
                            or id == "Boost"
                        then
                            setPanel(id)
                        end
                    end,
                    onClose = function()
                        setFocusCase(nil)
                        setPanel(nil)
                        if s.near then
                            actions.closeVehicleMenu() -- the world vehicle prompt opened it
                        end
                    end,
                    focusUid = focusUid,
                    onAckZone = function()
                        actions.ackZoneUnlocked()
                    end,
                    revealOpened = revealOpened,
                    revealMode = revealMode,
                    cutscene = if csActive then cs else nil,
                    onCutsceneSkip = function()
                        local a = actions :: any
                        if a.cutsceneSkip then
                            a.cutsceneSkip()
                        end
                    end,
                    onRevealMount = function()
                        local a = actions :: any
                        if revealMode ~= "fallback" and a.cutsceneHoldCard then
                            a.cutsceneHoldCard() -- камера держит Cam_Hero, пока карточка открыта
                        end
                    end,
                    onRevealClose = function()
                        local a = actions :: any
                        if revealOpened then
                            setDismissedOpened(revealOpened.uid)
                        end
                        if revealMode ~= "fallback" and a.cutsceneClose then
                            a.cutsceneClose() -- белая вспышка обратно в гараж
                        end
                    end,
                    onRevealEquip = function()
                        local a = actions :: any
                        if revealOpened and a.selectVehicle then
                            a.selectVehicle(revealOpened.uid)
                        end
                        if revealOpened then
                            setDismissedOpened(revealOpened.uid)
                        end
                        if revealMode ~= "fallback" and a.cutsceneClose then
                            a.cutsceneClose()
                        end
                    end,
                    onNeedRideGet = function(caseId: string)
                        -- магазин откроется в хабе, когда закроются итоги (эффект фазы его не сбросит)
                        setFocusCase(caseId)
                        setPanel("CaseShop")
                        actions.closeResults()
                    end,
                    onAgain = function()
                        actions.closeResults()
                    end,
                }),
            })
    end

    return e(React.Fragment, nil, {
        Guis = ReactRoblox.createPortal(guis, props.playerGui),
        Signs = props.showSigns ~= false and e(GarageSigns, { playerGui = props.playerGui }) or nil,
        CaseTimers = props.showSigns ~= false and e(CaseTimers, { playerGui = props.playerGui })
            or nil,
    })
end

local function App(props: Props)
    return e(StoreContext.Context.Provider, {
        value = { store = props.store, actions = props.actions },
    }, {
        Screens = e(Screens, {
            playerGui = props.playerGui,
            showSigns = props.showSigns,
            asFrames = props.asFrames,
            v2 = props.v2,
        }),
    })
end

return App
