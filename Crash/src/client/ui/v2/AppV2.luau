--!strict
-- Root of UI Style V2 on the real state (ClientStore via StoreContext). Measures its frame,
-- applies the 720-unit UIScale, provides the shared clock and renders:
--   hub      : HUD (menu grid with live badges, x2 offer, RAREST PULL board), top bar
--              (cash / bones / best depth), cash register sign in the world;
--   windows  : one at a time, chosen by App (props.window): CaseShop, Index, Rebirth,
--              NeedRide (blocked run), Reveal (case reveal card: RevealCard);
--   cutscene : case-opening chrome (CutsceneOverlay) while state.cutscene is set; the HUD,
--              top bar, grant popups and rare-pull banners wait until it ends;
--   windows  : + Results (run over), ZoneUnlocked (full-screen celebration), Garage (slots,
--              vehicle / case menu, Open Now, register), Weekly (3 Exclusive rides);
--   timing   : launch timing bar + result stamp (TimingV2);
--   flight   : flight HUD (run cash / bones, combo, CRIT!, zone entry banner, skip hint),
--              ability button / Auto ability badge (AbilityHud);
--   runs     : depth bar + live depth meter (pre-launch while riding / timing, compact in flight);
--   hub      : first-session onboarding (TutorialV2);
--   always   : server notices (NoticeToastV2), RarePull banner, grant popups.
-- Every screen is V2 now; the prototype App only hosts this layer (and the world popups /
-- garage signs), its old screens are used only with ReplicatedStorage.UIStyleV2 = false.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local AbilityHud = require(script.Parent.screens.AbilityHud)
local BoostPopup = require(script.Parent.screens.BoostPopup)
local CaseShopV2 = require(script.Parent.screens.CaseShopV2)
local CashRegisterSign = require(script.Parent.world.CashRegisterSign)
local Clock = require(script.Parent.Clock)
local CutsceneOverlay = require(script.Parent.screens.CutsceneOverlay)
local DailyV2 = require(script.Parent.screens.DailyV2)
local Data = require(script.Parent.Data)
local DepthBarV2 = require(script.Parent.screens.DepthBarV2)
local FlightHudV2 = require(script.Parent.screens.FlightHudV2)
local GarageV2 = require(script.Parent.screens.GarageV2)
local GrantPopup = require(script.Parent.screens.GrantPopup)
local HudV2 = require(script.Parent.screens.HudV2)
local IndexV2 = require(script.Parent.screens.IndexV2)
local LocalSettings = require(script.Parent.LocalSettings)
local Motion = require(script.Parent.Motion)
local NeedRideV2 = require(script.Parent.screens.NeedRideV2)
local NoticeToastV2 = require(script.Parent.screens.NoticeToastV2)
local RarePullBanner = require(script.Parent.screens.RarePullBanner)
local React = require(ReplicatedStorage.Packages.React)
local RebirthV2 = require(script.Parent.screens.RebirthV2)
local ResultsV2 = require(script.Parent.screens.ResultsV2)
local RevealCard = require(script.Parent.screens.RevealCard)
local RewardsV2 = require(script.Parent.screens.RewardsV2)
local SettingsV2 = require(script.Parent.screens.SettingsV2)
local ShopV2 = require(script.Parent.screens.ShopV2)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local T = require(script.Parent.Tokens)
local TimingV2 = require(script.Parent.screens.TimingV2)
local TopBarV2 = require(script.Parent.screens.TopBarV2)
local TutorialV2 = require(script.Parent.screens.TutorialV2)
local WeeklyV2 = require(script.Parent.screens.WeeklyV2)
local ZoneUnlockedV2 = require(script.Parent.screens.ZoneUnlockedV2)
local e = React.createElement

export type Props = {
    window: string?, -- "CaseShop" | "Index" | "Rebirth" | "NeedRide" | "Reveal" | "Shop"
    -- | "Daily" | "Rewards" | "Settings" | "Boost" | "Results" | "ZoneUnlocked" | "Garage" | "Weekly"
    shopTab: string?, -- Shop window tab to open on (cash "+" -> "Cash")
    focusCase: string?,
    hudHidden: boolean?, -- a prototype window (garage, weekly, results...) is open
    onOpen: (id: string) -> (), -- HUD menu ids: Shop, Cases, Garage, Index, Rebirth, Daily, Rewards, Weekly, Settings, Boost
    onClose: () -> (),
    onRevealClose: () -> (),
    -- case reveal card (window "Reveal"): what to show and how (App decides, contracts §33)
    revealOpened: any?, -- CaseOpened payload (state.cutscene.payload or state.lastOpened)
    revealMode: string?, -- "cutscene" (over Cam_Hero) | "fast" (Fast Open) | "fallback"
    onRevealEquip: (() -> ())?,
    onRevealMount: (() -> ())?,
    cutscene: any?, -- state.cutscene while active: chrome on, HUD / top bar / popups wait
    onCutsceneSkip: (() -> ())?,
    onNeedRideGet: (caseId: string) -> (),
    onAgain: () -> (),
    onAckZone: (() -> ())?, -- ZoneUnlocked window: AWESOME! -> ackZoneUnlocked
    focusUid: string?, -- Garage window: vehicle to select (world vehicle prompt)
    playerGui: Instance?,
    -- preview only
    forceHover: number?,
    aspect: number?,
}

-- Cutscene ids whose Mutation beat already played (the card keeps the mutation shown).
local mutationSeen: { [number]: boolean } = {}

-- Session-only "seen" markers for badges (Index new finds, Weekly NEW).
local seenIndexCount: number? = nil
local seenWeekly: number? = nil

local function computeScale(size: Vector2): number
    if size.X <= 0 or size.Y <= 0 then
        return 1
    end
    return math.clamp(
        math.min(size.Y / T.BaseHeight, size.X / T.DesignWidth),
        T.MinScale,
        T.MaxScale
    )
end

local function findVehicle(list: { any }, uid: string?): any
    if not uid then
        return nil
    end
    for _, v in list do
        if v.uid == uid then
            return v
        end
    end
    return nil
end

-- Depth bar subscribes to flight on its own, so 60 Hz depth updates do not re-render the HUD.
local function DepthBarConnected(_p: {})
    local s = StoreContext.useSelector(function(st: any)
        local phase = st.phase
        local fl = st.flight
        local sel = findVehicle(st.vehicles or {}, st.selectedUid)
        return {
            phase = phase,
            depth = if fl then math.floor(fl.depth) else 0,
            reach = (fl and fl.reachZone) or (sel and sel.reachZone) or 1,
            best = st.bestDepth or 0,
            zones = st.zones,
        }
    end)
    local mode: any = nil
    if s.phase == "Riding" or s.phase == "Timing" then
        mode = "prelaunch"
    elseif s.phase == "Flying" or s.phase == "Stopped" then
        mode = "run"
    end
    if mode == nil or s.zones == nil or #s.zones == 0 then
        return nil
    end
    return e(DepthBarV2, {
        key = mode, -- re-mount (slide in) when switching from pre-launch to the run
        mode = mode,
        zones = s.zones,
        reachZone = s.reach,
        depth = s.depth,
        bestDepth = s.best,
    })
end

-- 1 Hz server clock while in the hub (ready-case badge).
local function useSecond(active: boolean): number
    local now, setNow = React.useState(function()
        return workspace:GetServerTimeNow()
    end)
    React.useEffect(function()
        if not active then
            return
        end
        local alive = true
        task.spawn(function()
            while alive do
                task.wait(1)
                if alive then
                    setNow(workspace:GetServerTimeNow())
                end
            end
        end)
        return function()
            alive = false
        end
    end, { active })
    return now
end

-- Onboarding: while the tutorial says "buy a Toolbox", the Case Shop opens focused on it.
local function tutorialFocus(state: any): string?
    local lp = game:GetService("Players").LocalPlayer
    if
        state == nil
        or state.tutorialDone == true
        or (lp and lp:GetAttribute("TutorialSkipped") == true)
    then
        return nil
    end
    local ok, step = pcall(TutorialV2.compute, state, false, workspace:GetServerTimeNow(), "kbm")
    return if ok and step and step.step == 3 then "Toolbox" else nil
end

-- Launch timing bar (phase Riding / Timing while state.timing is visible).
local function TimingConnected(p: { unitsWidth: number, unitsHeight: number })
    local s = StoreContext.useSelector(function(st: any)
        return {
            phase = st.phase,
            visible = st.timing ~= nil and st.timing.visible ~= false,
            first = (st.runsCompleted or 0) == 0,
        }
    end)
    if not ((s.phase == "Riding" or s.phase == "Timing") and s.visible) then
        return nil
    end
    return e(TimingV2.Bar, {
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        tutorial = s.first,
    })
end

-- Result stamp (PERFECT! / GOOD! / MISSED!) once per press, lives into the launch.
local function TimingFeedback(p: { unitsWidth: number, unitsHeight: number })
    local s = StoreContext.useSelector(function(st: any)
        return { phase = st.phase, result = st.timingResult }
    end)
    local shown, setShown = React.useState({ id = 0, result = "" })
    React.useEffect(function()
        if s.result ~= nil then
            setShown(function(o: any)
                return { id = o.id + 1, result = s.result }
            end)
        end
    end, { s.result or "" })
    local live = s.phase == "Riding" or s.phase == "Timing" or s.phase == "Flying"
    if not live or shown.id == 0 or s.result == nil then
        return nil
    end
    return e(TimingV2.Feedback, {
        key = shown.id,
        result = shown.result,
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
    })
end

-- Keeps a closing window mounted for Tokens.Motion.dur.close with ClosingContext = true, so
-- every window plays its exit (wind-up + ease-in shrink, dim/blur out) instead of vanishing.
-- B16: when one window replaces another (Rebirth -> "+" -> Shop) the old one plays its exit
-- FIRST and the new one mounts right after it (a heavy window mount would otherwise stall the
-- frame and swallow the exit). Reopening a window that is still closing shows it at once.
local function WindowPresence(p: { id: string?, child: any })
    local _, setTick = React.useState(0)
    local closingRef = React.useRef({} :: { [string]: { el: any, untilT: number } })
    local shownRef = React.useRef(nil :: { id: string, el: any }?)
    local now = os.clock()
    local life = T.Motion.dur.close + 0.03
    local function rerenderLater()
        task.delay(life + 0.01, function()
            setTick(function(n: number)
                return n + 1
            end)
        end)
    end
    local cur = shownRef.current
    if cur and cur.id ~= p.id then
        closingRef.current[cur.id] = { el = cur.el, untilT = now + life }
        shownRef.current = nil
        rerenderLater()
    end
    local kids: { [string]: any } = {}
    local anyClosing = false
    for id, c in closingRef.current do
        if c.untilT <= now or id == p.id then
            closingRef.current[id] = nil
        else
            anyClosing = true
            kids[id] = e( -- same key open or closing: no remount, it just plays its exit
                Motion.ClosingContext.Provider,
                { value = true },
                { [id] = c.el }
            )
        end
    end
    if p.child ~= nil and p.id ~= nil and not anyClosing then
        shownRef.current = { id = p.id, el = p.child }
        kids[p.id] = e(Motion.ClosingContext.Provider, { value = false }, { [p.id] = p.child })
    end
    return e(React.Fragment, nil, kids)
end

return function(p: Props)
    local ctx = StoreContext.useCtx()
    local actions = ctx.actions
    local st = StoreContext.useSelector(function(s: any)
        return {
            phase = s.phase,
            coins = s.coins or 0,
            bones = s.bonesTotal,
            bestDepth = s.bestDepth or 0,
            caseShop = s.caseShop,
            rebirths = s.rebirths or 0,
            luckyCounters = s.luckyCounters,
            rebirthCost = s.rebirthCost,
            rebirthZoneReached = s.rebirthZoneReached == true,
            rebirthMult = s.rebirthMult or 1,
            zones = s.zones,
            discovered = s.discovered,
            indexCount = s.indexCount or 0,
            indexTotal = s.indexTotal or 42,
            indexMult = s.indexMult or 1,
            rarePulls = s.rarePulls,
            rarestPull = s.rarestPull,
            lastOpened = s.lastOpened,
            result = s.result,
            cashRegister = s.cashRegister or 0,
            incomePerSec = s.incomePerSec or 0,
            registerAt = s.registerAt or 0,
            weekly = s.weeklyShop,
            slots = s.slots,
            -- monetization (coder-monetization.md §4)
            catalog = s.shopCatalog,
            shop = s.shop,
            daily = s.daily,
            gifts = s.gifts,
            group = s.group,
            settings = s.settings,
            lastGrant = s.lastGrant,
            serverBoost = s.serverBoost,
            vehicles = s.vehicles,
            selectedUid = s.selectedUid,
            slotPrice = s.slotPrice or 0,
            bonusSlots = s.bonusSlots or 0,
            caseInventory = s.caseInventory,
            zoneUnlocked = s.zoneUnlocked,
        }
    end)

    local clock, setClock = React.useBinding(os.clock())
    local size, setSize = React.useState(Vector2.new(1280, 720))
    local ref = React.useRef(nil :: Frame?)

    React.useEffect(function()
        local c = RunService.Heartbeat:Connect(function()
            setClock(os.clock())
        end)
        local f = ref.current
        local c2
        if f then
            setSize(f.AbsoluteSize)
            c2 = f:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                setSize(f.AbsoluteSize)
            end)
        end
        return function()
            c:Disconnect()
            if c2 then
                c2:Disconnect()
            end
        end
    end, {})

    local inHub = st.phase == "Hub"
    local now = useSecond(inHub)
    local settings = st.settings or {}
    local s = computeScale(size) * ((settings.UIScale or 100) / 100)
    local uw, uh = size.X / s, size.Y / s
    local zones = st.zones or {}

    -- badges from real data --------------------------------------------------------------
    if seenIndexCount == nil then
        seenIndexCount = st.indexCount
    end
    if p.window == "Index" then
        seenIndexCount = st.indexCount
    end
    local weekNo = st.weekly and st.weekly.week or 0
    if p.window == "Weekly" then
        seenWeekly = weekNo
    end
    local badges: { [string]: HudV2.Badge } = {}
    local affordable = 0
    for _, item in st.caseShop or {} do
        if
            (item.price or 0) > 0
            and st.coins >= item.price
            and (item.rebirthRequired or 0) <= st.rebirths
        then
            affordable += 1
        end
    end
    if affordable > 0 then
        badges.Cases = { text = tostring(affordable) }
    end
    local ready = 0
    for _, slot in st.slots or {} do
        if slot.kind == "Case" and (slot.readyAt or 0) <= now then
            ready += 1
        end
    end
    if ready > 0 then
        badges.Garage = { text = tostring(ready) }
    end
    local newFinds = st.indexCount - (seenIndexCount or st.indexCount)
    if newFinds > 0 then
        badges.Index = { text = tostring(newFinds) }
    end
    if st.rebirthZoneReached and st.rebirthCost and st.coins >= st.rebirthCost then
        badges.Rebirth = { text = "!" }
    end
    if st.daily and st.daily.claimable then
        badges.Daily = { text = "!" }
    end
    if st.gifts and st.gifts.list then
        local played = (st.gifts.seconds or 0) + math.max(0, now - (st.gifts.at or now))
        local giftsReady = 0
        for i, g in st.gifts.list do
            if not (st.gifts.claimed or {})[i] and played >= g.minutes * 60 then
                giftsReady += 1
            end
        end
        if giftsReady > 0 then
            badges.Rewards = { text = tostring(giftsReady) }
        end
    end
    if st.weekly and #(st.weekly.offers or {}) > 0 and seenWeekly ~= weekNo then
        badges.Weekly = { text = "NEW", new = true }
    end

    local function onOpen(id: string)
        if id == "Weekly" then
            seenWeekly = weekNo
        end
        p.onOpen(id)
    end

    -- the one V2 window -----------------------------------------------------------------
    local window: any = nil
    if p.window == "CaseShop" then
        window = e(CaseShopV2, {
            shop = st.caseShop or {},
            coins = st.coins,
            rebirths = st.rebirths,
            luckyCounters = st.luckyCounters or {},
            focusCase = p.focusCase or tutorialFocus(ctx.store.get()),
            unitsWidth = uw,
            unitsHeight = uh,
            forceHover = p.forceHover,
            onClose = p.onClose,
            onBuy = function(caseId: string)
                actions.buyCase(caseId)
            end,
            onLocked = function()
                p.onOpen("Rebirth")
            end,
        })
    elseif p.window == "Index" then
        window = e(IndexV2, {
            discovered = st.discovered or {},
            indexCount = st.indexCount,
            indexTotal = st.indexTotal,
            indexMult = st.indexMult,
            unitsWidth = uw,
            unitsHeight = uh,
            onClose = p.onClose,
        })
    elseif p.window == "Rebirth" then
        local rz = zones[Data.rebirthRequireZone()]
        window = e(RebirthV2, {
            rebirths = st.rebirths,
            rebirthCost = st.rebirthCost,
            zoneReached = st.rebirthZoneReached,
            rebirthMult = st.rebirthMult,
            coins = st.coins,
            zoneName = if rz then rz.name else "Crystal Caves",
            unitsWidth = uw,
            unitsHeight = uh,
            onRebirth = function()
                (actions :: any).rebirth()
            end,
            onClose = p.onClose,
        })
    elseif p.window == "NeedRide" and st.result and st.result.blockedGate then
        local r = st.result
        local z = zones[r.blockedGate]
        local need = r.needRarity or (z and z.needRarity) or "Uncommon"
        window = e(NeedRideV2, {
            needRarity = need,
            zoneIndex = r.blockedGate,
            zoneName = if z then z.name else ("Zone " .. tostring(r.blockedGate)),
            moneyMult = if z then z.moneyMult else nil,
            depth = r.depth or 0,
            coins = r.coins or 0,
            compact = r.firstBlockAtGate ~= true, -- full screen only the first time per gate
            unitsWidth = uw,
            unitsHeight = uh,
            onGet = function()
                p.onNeedRideGet(Data.caseOfRarity(need) or "Toolbox")
            end,
            onAgain = p.onAgain,
        })
    elseif p.window == "Reveal" and p.revealOpened then
        local o = p.revealOpened
        local cs = p.cutscene
        local csId = cs and cs.id
        if csId ~= nil and cs.phase == "Mutation" then
            mutationSeen[csId] = true -- the second beat stays on after the phase goes back to Card
        end
        local mode = p.revealMode or "fallback"
        window = e(RevealCard, {
            opened = o,
            owned = findVehicle(st.vehicles or {}, o.uid),
            -- second beat: the cutscene's Mutation phase; without the 3D beat (Fast / fallback)
            -- the card plays it itself after a short delay
            mutationShown = mode == "cutscene" and csId ~= nil and mutationSeen[csId] == true,
            mutationDelay = if mode ~= "cutscene" then 0.9 else nil,
            showModel = mode ~= "cutscene",
            unitsWidth = uw,
            unitsHeight = uh,
            onEquip = p.onRevealEquip,
            onClose = p.onRevealClose,
            onMount = p.onRevealMount,
        })
    end

    -- run results / zone celebration / garage / weekly ---------------------------------
    if p.window == "Results" and st.result then
        window = e(ResultsV2, {
            result = st.result,
            bestDepth = st.bestDepth,
            zones = zones,
            zoneUnlocked = st.zoneUnlocked,
            boostMult = (st.shop or {}).boostMult,
            unitsWidth = uw,
            unitsHeight = uh,
            onAgain = p.onAgain,
        })
    elseif p.window == "ZoneUnlocked" and st.zoneUnlocked then
        window = e(ZoneUnlockedV2, {
            zone = st.zoneUnlocked,
            zones = zones,
            unitsWidth = uw,
            unitsHeight = uh,
            onClose = function()
                if p.onAckZone then
                    p.onAckZone()
                end
            end,
        })
    elseif p.window == "Garage" then
        window = e(GarageV2, {
            slots = st.slots or {},
            vehicles = st.vehicles or {},
            selectedUid = st.selectedUid,
            coins = st.coins,
            slotPrice = st.slotPrice,
            bonusSlots = st.bonusSlots,
            caseShop = st.caseShop or {},
            caseInventory = st.caseInventory or {},
            catalog = st.catalog or {},
            shop = st.shop or {},
            zones = zones,
            cashRegister = st.cashRegister,
            incomePerSec = st.incomePerSec,
            registerAt = st.registerAt,
            focusUid = p.focusUid,
            unitsWidth = uw,
            unitsHeight = uh,
            actions = actions,
            onOpenCases = function()
                p.onOpen("Cases")
            end,
            onOpenShopPasses = function()
                p.onOpen("ShopPasses")
            end,
            onClose = p.onClose,
        })
    elseif p.window == "Weekly" then
        window = e(WeeklyV2, {
            weekly = st.weekly,
            zones = zones,
            unitsWidth = uw,
            unitsHeight = uh,
            onBuy = function(i: number)
                actions.buyWeekly(i)
            end,
            onClose = p.onClose,
        })
    end

    -- Robux windows (real state + actions, coder-monetization.md §4) -----------------
    local acts = actions :: any
    local shop = st.shop or {}
    local function buy(key: string)
        if acts.buy then
            acts.buy(key)
        end
    end
    if p.window == "Shop" then
        local gt = nil
        for _, it in st.caseShop or {} do
            if (it.caseId or it.tier) == "GoldenTrophy" then
                gt = it
            end
        end
        window = e(ShopV2, {
            tab = p.shopTab,
            unitsWidth = uw,
            unitsHeight = uh,
            catalog = st.catalog or {},
            shop = shop,
            goldenOdds = gt and gt.mutationOdds or nil,
            goldenLucky = (st.luckyCounters or {}).GoldenTrophy,
            goldenLuckyN = gt and gt.luckyN or nil,
            onBuy = buy,
            onEquip = function(key: string)
                if acts.equipCosmetic then
                    acts.equipCosmetic(key)
                end
            end,
            onClose = p.onClose,
        })
    elseif p.window == "Boost" then
        window = e(BoostPopup, {
            endsAt = shop.x2EndsAt,
            passOwned = (shop.passes or {}).Pass2xCash == true,
            mult = shop.boostMult,
            catalog = st.catalog or {},
            onBuy = buy,
            onClose = p.onClose,
        })
    elseif p.window == "Daily" and st.daily then
        window = e(DailyV2, {
            daily = st.daily,
            catalog = st.catalog,
            unitsWidth = uw,
            unitsHeight = uh,
            onClaim = function()
                if acts.claimDaily then
                    acts.claimDaily()
                end
            end,
            onClose = p.onClose,
        })
    elseif p.window == "Rewards" and st.gifts then
        window = e(RewardsV2, {
            gifts = st.gifts,
            group = st.group or {},
            catalog = st.catalog,
            unitsWidth = uw,
            unitsHeight = uh,
            onClaimGift = function(i: number)
                if acts.claimGift then
                    acts.claimGift(i)
                end
            end,
            onClaimGroup = function()
                if acts.claimGroup then
                    acts.claimGroup()
                end
            end,
            onClose = p.onClose,
        })
    elseif p.window == "Settings" then
        local shown = table.clone(settings)
        shown.FastOpen = LocalSettings.fastOpen(settings)
        window = e(SettingsV2, {
            settings = shown,
            unitsWidth = uw,
            unitsHeight = uh,
            onSet = function(key: string, value: any)
                if acts.setSetting then
                    acts.setSetting(key, value)
                end
            end,
            onRestore = function()
                if acts.restorePurchases then
                    acts.restorePurchases()
                end
            end,
            onClose = p.onClose,
        })
    end

    local boostItem = nil
    for _, it in st.catalog or {} do
        if it.key == "Boost2xCash15" then
            boostItem = it
        end
    end
    local boostPrice = if boostItem then boostItem.robux else 3
    local csActive = p.cutscene ~= nil
    local hudHidden = window ~= nil or p.hudHidden == true or csActive
    local showTop = (inHub or window ~= nil) and not csActive

    return e(Clock.Context.Provider, { value = clock }, {
        UserScale = e(Clock.UserScale.Provider, { value = (settings.UIScale or 100) / 100 }, {
            Letterbox = e("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = if p.aspect then 0 else 1,
                Size = UDim2.fromScale(1, 1),
            }, {
                View = e("Frame", {
                    ref = ref,
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromScale(1, 1),
                    ClipsDescendants = p.aspect ~= nil,
                }, {
                    Aspect = p.aspect and e("UIAspectRatioConstraint", { AspectRatio = p.aspect })
                        or nil,
                    Units = e("Frame", {
                        BackgroundTransparency = 1,
                        Size = UDim2.fromScale(1 / s, 1 / s),
                    }, {
                        S = e("UIScale", { Scale = s }),
                        Hud = inHub and e(HudV2, {
                            hidden = hudHidden,
                            boost = if (shop.x2EndsAt or 0) > 0
                                then { endsAt = shop.x2EndsAt }
                                else nil,
                            boostPrice = boostPrice,
                            onOpen = onOpen,
                            badges = badges,
                            rarestPull = st.rarestPull,
                        }) or nil,
                        Depth = e(DepthBarConnected, {}),
                        Window = e(WindowPresence, {
                            -- one reveal card per opened case (a new uid mounts a new card)
                            id = if window
                                then (if p.window == "Reveal" and p.revealOpened
                                    then "Reveal:" .. tostring(p.revealOpened.uid)
                                    else p.window)
                                else nil,
                            child = window,
                        }),
                        Ability = not inHub and e(AbilityHud, {
                            unitsWidth = uw,
                            unitsHeight = uh,
                        }) or nil,
                        Timing = e(TimingConnected, { unitsWidth = uw, unitsHeight = uh }),
                        TimingFx = e(TimingFeedback, { unitsWidth = uw, unitsHeight = uh }),
                        Flight = (st.phase == "Flying" or st.phase == "Stopped")
                                and e(FlightHudV2, { unitsWidth = uw, unitsHeight = uh })
                            or nil,
                        Tutorial = inHub and e(TutorialV2.Component, {
                            unitsWidth = uw,
                            unitsHeight = uh,
                            hidden = hudHidden,
                            onSkip = function()
                                local a = actions :: any
                                if a.setTutorialDone then
                                    a.setTutorialDone()
                                end
                            end,
                        }) or nil,
                        Cutscene = e(CutsceneOverlay, {
                            cutscene = p.cutscene,
                            unitsWidth = uw,
                            unitsHeight = uh,
                            onSkip = function()
                                if p.onCutsceneSkip then
                                    p.onCutsceneSkip()
                                end
                            end,
                        }),
                        Top = showTop
                                and e("Frame", {
                                    BackgroundTransparency = 1,
                                    Size = UDim2.fromScale(1, 1),
                                    ZIndex = 50,
                                }, {
                                    Bar = e(TopBarV2, {
                                        cash = st.coins,
                                        bones = st.bones,
                                        depth = math.floor(st.bestDepth),
                                        onPlus = function()
                                            p.onOpen("ShopCash")
                                        end,
                                    }),
                                })
                            or nil,
                        Banner = e("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.fromScale(1, 1),
                            ZIndex = 60,
                        }, {
                            -- own pull: the banner would spoil the reveal, so banners queue
                            -- until the cutscene ends
                            Notices = e(NoticeToastV2, {}),
                            B = e(
                                RarePullBanner,
                                { pulls = st.rarePulls or {}, paused = csActive }
                            ),
                            Grant = e("Frame", {
                                BackgroundTransparency = 1,
                                Size = UDim2.fromScale(1, 1),
                                Visible = not csActive,
                            }, {
                                G = e(GrantPopup, {
                                    grant = st.lastGrant,
                                    boost = st.serverBoost,
                                    catalog = st.catalog,
                                }),
                            }),
                        }),
                    }),
                }),
            }),
        }),
        Register = p.playerGui and e(CashRegisterSign, {
            playerGui = p.playerGui,
            cashRegister = st.cashRegister,
            incomePerSec = st.incomePerSec,
            registerAt = st.registerAt,
        }) or nil,
    })
end
