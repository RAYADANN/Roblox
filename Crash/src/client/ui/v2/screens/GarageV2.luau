--!strict
-- Garage window (GDD-core-v3 §7, contracts §15/§24/§29), V2. Master-detail in one window:
--   left  : 14 slot cells (5 x 3): vehicle (rarity tile, live 3D model, LV, mutation, RIDING),
--           case (rarity of the case, live timer / READY!, unpack progress), empty, the next
--           slot to buy (price), later slots (padlock), VIP wing 13-14 (gold padlock -> Shop);
--           under the grid the cash register: live amount, +$X/s, COLLECT.
--   right : detail of the selected cell -
--     vehicle : rarity + mutation, name, 3D model, SPEED / $/S / LV chips, WEIGHT / BOUNCE /
--               PARTS pips, REACHES <ZONE>, ability, upgrade cap line; EQUIP (main when not
--               ridden), UPGRADE $ (main when ridden; red when short, MAX at the cap), SELL $
--               (two taps: SELL -> SURE?), Exclusive cannot be sold;
--     case    : case name + 3D case, big timer + progress, OPEN! when ready (main), else
--               OPEN NOW: FREE (VIP, <= 15 min left once a day) / USE CREDIT / Robux price by
--               the time left (9/19/39/69 R$), plus SPEED UP $ (cash);
--     empty   : GET A CASE (opens the Case Shop), PLACE CASE from storage, stored rides to
--               place here;
--     buy     : BUY SLOT $ (next one only), VIP: +2 GARAGE SLOTS -> Shop (Passes).
-- Opened from the HUD (GARAGE) or the vehicle prompt in the world (state.nearVehicle ->
-- focusUid). Only actions from ClientActions; everything else is read from the store.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BuyButton = require(script.Parent.Parent.components.BuyButton)
local CaseModelView = require(script.Parent.Parent.components.CaseModelView)
local Clock = require(script.Parent.Parent.Clock)
local Data = require(script.Parent.Parent.Data)
local InkPanel = require(script.Parent.Parent.components.InkPanel)
local Lock = require(script.Parent.Parent.components.Lock)
local Motion = require(script.Parent.Parent.Motion)
local Pill = require(script.Parent.Parent.components.Pill)
local PlateButton = require(script.Parent.Parent.components.PlateButton)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local VehicleView = require(script.Parent.Parent.components.VehicleView)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local useServerNow = require(script.Parent.Parent.Parent.hooks.useServerNow)
local e = React.createElement

export type Props = {
    slots: { any },
    vehicles: { any },
    selectedUid: string?,
    coins: number,
    slotPrice: number,
    bonusSlots: number,
    caseShop: { any },
    caseInventory: { any },
    catalog: { any },
    shop: any,
    zones: { any },
    cashRegister: number,
    incomePerSec: number,
    registerAt: number,
    focusUid: string?,
    unitsWidth: number,
    unitsHeight: number,
    actions: any,
    onOpenCases: () -> (),
    onOpenShopPasses: () -> (),
    onClose: () -> (),
}

local WELL = WindowFrame.WELL
local G = T.Garage
local TOTAL, PAID = 14, 12
local COLS, ROWS = 5, 3
local CELL = 96
local GRID_W = COLS * CELL + (COLS - 1) * G.gap
local GRID_H = ROWS * CELL + (ROWS - 1) * G.gap
local GX = WELL.l + G.pad
local GY = WELL.t + G.pad
local DX = GX + GRID_W + G.detailGap
local DW = WELL.r - G.pad - DX
local DH = WELL.h - 2 * G.pad

local function fmtTimer(sec: number): string
    sec = math.max(0, math.ceil(sec))
    local h = sec // 3600
    local m = (sec % 3600) // 60
    local s = sec % 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, s)
    end
    return string.format("%d:%02d", m, s)
end

local function findVehicle(list: { any }, uid: string?): any
    for _, v in list do
        if v.uid == uid then
            return v
        end
    end
    return nil
end

local function caseItem(shop: { any }, id: string?): any
    for _, it in shop do
        if (it.caseId or it.tier) == id then
            return it
        end
    end
    return nil
end

local function abilityName(id: string?): string?
    if not id then
        return nil
    end
    local A = Data.Balance and Data.Balance.Abilities and Data.Balance.Abilities[id]
    if A and A.displayName then
        return string.upper(A.displayName)
    end
    return string.upper((id:gsub("(%l)(%u)", "%1 %2")))
end

-- Open Now: VIP free (<= 15 min, once a day) -> credit -> Robux product by the time left.
local function openNowOffer(shop: any, catalog: { any }, remaining: number): (string, string)
    local vipMin = 15
    if shop and shop.vipFreeOpenNow and remaining <= vipMin * 60 then
        return "vip", "OPEN FREE (VIP)"
    end
    local best: number? = nil
    for k, n in (shop and shop.openNowCredits) or {} do
        local m = tonumber(k)
        if m and n > 0 and remaining <= m * 60 and (best == nil or m < best) then
            best = m
        end
    end
    if best then
        return "credit", "USE " .. tostring(best) .. "-MIN PASS"
    end
    local pick, largest = nil, nil
    for _, it in catalog do
        local m = tonumber(string.match(it.key or "", "^OpenNow(%d+)$"))
        if m then
            if largest == nil or m > largest.m then
                largest = { m = m, robux = it.robux }
            end
            if remaining <= m * 60 and (pick == nil or m < pick.m) then
                pick = { m = m, robux = it.robux }
            end
        end
    end
    local it = pick or largest
    return "robux", Util.commas(if it then it.robux else 19)
end

-- Cell model ---------------------------------------------------------------------------
type Cell = { kind: string, index: number, slot: any?, vehicle: any?, buyable: boolean? }

local function buildCells(p: Props): { Cell }
    local cells: { Cell } = {}
    local firstBuy = true
    for i = 1, TOTAL do
        local s = p.slots[i]
        local c: Cell
        if s == nil or (s.kind == "Empty" and s.locked) then
            if i <= PAID then
                c = { kind = "Buy", index = i, buyable = firstBuy }
                firstBuy = false
            else
                c = { kind = "Vip", index = i }
            end
        elseif s.kind == "Vehicle" then
            c = { kind = "Vehicle", index = i, slot = s, vehicle = findVehicle(p.vehicles, s.uid) }
        elseif s.kind == "Case" then
            c = { kind = "Case", index = i, slot = s }
        else
            c = { kind = "Empty", index = i, slot = s }
        end
        table.insert(cells, c)
    end
    return cells
end

-- Slot cell ------------------------------------------------------------------------------
local function CellView(p: {
    cell: Cell,
    selected: boolean,
    riding: boolean,
    now: number,
    caseShop: { any },
    price: number,
    delay: number,
    onClick: () -> (),
})
    local clock = Clock.use()
    local press = Motion.usePress({ onClick = p.onClick, hoverScale = 1.05 })
    local pop = Motion.useAppear(p.delay, T.Motion.seq.popIn)
    local c = p.cell
    local kids: { [string]: any } = {}
    local colors = { Color3.fromRGB(46, 46, 86), Color3.fromRGB(22, 22, 48) }
    local rim = T.Color.plateRim
    local alpha = 0.15
    if c.kind == "Vehicle" and c.vehicle then
        local v = c.vehicle
        local r = T.Rarity[v.rarity] or T.Rarity.Common
        colors = { r.main, r.dark }
        rim = r.light
        alpha = 0
        kids.Model = e(VehicleView, {
            vehicleId = v.vehicleId,
            caseId = v.caseId or "",
            aspect = 1.25,
            Size = UDim2.fromOffset(CELL - 10, 70),
            Position = UDim2.fromOffset(5, 6),
            ZIndex = 4,
        })
        local name = string.upper(v.displayNameEn or v.displayName or "")
        kids.Name = e(StrokeText, {
            text = name,
            size = Util.fitSize(name, { 16, 14, 12 }, T.FontEnum.title, CELL - 10),
            stroke = 2,
            depth = 1,
            optical = true,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -4),
            Size = UDim2.fromOffset(CELL - 6, 18),
            ZIndex = 6,
        })
        kids.Lv = e(Pill.Component, {
            text = "LV" .. tostring(v.level or 1),
            colors = { T.Color.plateTop, T.Color.plateBottom },
            height = 20,
            padX = 6,
            Position = UDim2.fromOffset(-2, -6),
            ZIndex = 7,
        })
        if v.mutation and v.mutation ~= "None" and T.Mutation[v.mutation] then
            local m = T.Mutation[v.mutation]
            kids.Mut = e(Pill.Component, {
                text = string.sub(m.label, 1, 1),
                colors = m.grad,
                rainbow = v.mutation == "Rainbow",
                height = 20,
                padX = 6,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, 2, 0, -6),
                ZIndex = 7,
            })
        end
        if p.riding then
            kids.Riding = e(Pill.Component, {
                text = "RIDING",
                colors = { T.Color.green, T.Color.greenDark },
                height = 20,
                padX = 6,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 1, -30),
                ZIndex = 7,
            })
        end
    elseif c.kind == "Case" and c.slot then
        local s = c.slot
        local rarity = Data.caseRarity(s.tier or "")
        local r = T.Rarity[rarity] or T.Rarity.Common
        colors = { r.main:Lerp(Color3.new(0, 0, 0), 0.25), r.dark:Lerp(Color3.new(0, 0, 0), 0.4) }
        rim = r.light
        alpha = 0
        local left = (s.readyAt or 0) - p.now
        local ready = left <= 0
        local item = caseItem(p.caseShop, s.tier)
        local total = item and item.unpackSeconds or 60
        kids.Name = e(StrokeText, {
            text = string.upper(Data.caseName(s.tier or "")),
            size = 14,
            stroke = 2,
            depth = 1,
            optical = true,
            gradient = r.grad,
            Position = UDim2.fromOffset(0, 8),
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 6,
        })
        kids.Timer = e(StrokeText, {
            text = if ready then "READY!" else fmtTimer(left),
            role = "cardName",
            optical = true,
            gradient = if ready then T.Grad.cash else T.Grad.white,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.55),
            Size = UDim2.new(1, 0, 0, 30),
            scale = if ready then Motion.heartbeat(clock) else nil,
            ZIndex = 6,
        })
        kids.Track = e("Frame", {
            BackgroundColor3 = T.Ink,
            Position = UDim2.new(0, 10, 1, -18),
            Size = UDim2.new(1, -20, 0, 8),
            ZIndex = 5,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            Fill = e("Frame", {
                BackgroundColor3 = if ready then T.Color.green else r.light,
                Size = UDim2.fromScale(math.clamp(1 - left / math.max(1, total), 0.04, 1), 1),
                ZIndex = 6,
            }, { C = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }),
        })
    elseif c.kind == "Empty" then
        kids.Plus = e(StrokeText, {
            text = "+",
            size = 54,
            optical = true,
            gradient = { Color3.fromRGB(150, 160, 220), Color3.fromRGB(90, 96, 160) },
            Size = UDim2.new(1, 0, 1, -16),
            ZIndex = 5,
        })
        kids.L = e(StrokeText, {
            text = "EMPTY",
            role = "tag",
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -8),
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 5,
        })
    elseif c.kind == "Buy" then
        local gold = c.buyable == true
        kids.Lock = e(Lock, {
            size = 40,
            color = if gold then Color3.fromRGB(150, 160, 200) else Color3.fromRGB(96, 100, 130),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.4),
            ZIndex = 5,
        })
        kids.L = e(StrokeText, {
            text = if gold then "$" .. Data.short(p.price) else "SLOT " .. tostring(c.index),
            role = "tag",
            gradient = if gold then T.Grad.cash else nil,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -8),
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 5,
        })
    elseif c.kind == "Vip" then
        rim = Color3.fromRGB(255, 206, 60)
        kids.Lock = e(Lock, {
            size = 40,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.4),
            ZIndex = 5,
        })
        kids.L = e(StrokeText, {
            text = "VIP",
            role = "tag",
            gradient = T.Grad.gold,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -8),
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 5,
        })
    end
    local col = (c.index - 1) % COLS
    local row = (c.index - 1) // COLS
    return e(
        "TextButton",
        Util.merge(press.events, {
            Text = "",
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = press.lift:map(function(y: number)
                return UDim2.fromOffset(
                    GX + col * (CELL + G.gap) + CELL / 2,
                    GY + row * (CELL + G.gap) + CELL / 2 + y
                )
            end),
            Size = UDim2.fromOffset(CELL, CELL),
            ZIndex = if p.selected then 6 else 4,
        }),
        {
            S = e("UIScale", {
                Scale = React.joinBindings({ press.scale, pop }):map(function(v: { number })
                    return v[1] * v[2] * (if p.selected then 1.04 else 1)
                end),
            }),
            Body = e(InkPanel, {
                Size = UDim2.fromScale(1, 1),
                radius = 16,
                colors = colors,
                rim = rim,
                rimTransparency = if c.kind == "Empty" or c.kind == "Buy" then 0.55 else 0.15,
                transparency = alpha,
                ZIndex = 3,
            }, kids),
            Sel = p.selected and e("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(-5, -5),
                Size = UDim2.new(1, 10, 1, 10),
                ZIndex = 9,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
                S = e("UIStroke", {
                    Thickness = 4,
                    Color = T.Color.plateRimHover,
                    Transparency = Motion.heartbeat(clock):map(function(v: number)
                        return math.clamp((v - 1) * 6, 0, 0.4)
                    end),
                }),
            }) or nil,
        }
    )
end

-- Detail panels ------------------------------------------------------------------------
local function Pips(p: {
    label: string,
    value: number,
    x: number,
    y: number,
    w: number,
    color: Color3,
})
    local kids: { [string]: any } = {
        L = e(StrokeText, {
            text = p.label,
            role = "tag",
            alignX = Enum.TextXAlignment.Left,
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 6,
        }),
    }
    local pw = (p.w - 4 * 4) / 5
    for i = 1, 5 do
        kids["P" .. i] = e("Frame", {
            BackgroundColor3 = if i <= p.value then p.color else Color3.fromRGB(40, 40, 70),
            Position = UDim2.fromOffset((i - 1) * (pw + 4), 22),
            Size = UDim2.fromOffset(pw, 10),
            ZIndex = 6,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            S = e("UIStroke", { Thickness = 1.5, Color = T.Ink }),
        })
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(p.x, p.y),
        Size = UDim2.fromOffset(p.w, 34),
        ZIndex = 6,
    }, kids)
end

local function chipRow(items: { any }, y: number, z: number, left: boolean?)
    local kids: { [string]: any } = {
        L = e("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = if left
                then Enum.HorizontalAlignment.Left
                else Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, T.Space.xs),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    }
    for i, it in items do
        kids["C" .. i] = e(Pill.Component, {
            text = it.text,
            colors = it.colors or { T.Color.plateTop, T.Color.plateBottom },
            textGradient = it.grad,
            rainbow = it.rainbow,
            height = 26,
            padX = T.Space.xs,
            LayoutOrder = i,
        })
    end
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, y),
        Size = UDim2.new(1, 0, 0, 28),
        ZIndex = z,
    }, kids)
end

local function VehicleDetail(p: {
    v: any,
    riding: boolean,
    coins: number,
    zones: { any },
    actions: any,
})
    local clock = Clock.use()
    local v = p.v
    local confirm, setConfirm = React.useState(false)
    React.useEffect(function()
        setConfirm(false)
    end, { v.uid })
    local r = T.Rarity[v.rarity] or T.Rarity.Common
    local name = string.upper(v.displayNameEn or v.displayName or "")
    local maxed = v.upgradeCost == nil or (v.level or 1) >= (v.maxLevel or 10)
    local cost = v.upgradeCost or 0
    local can = p.coins >= cost
    local per = (Data.Balance and Data.Balance.Upgrade and Data.Balance.Upgrade.SpeedPerLevel)
        or 0.022
    local reach = p.zones[v.reachZone or 1]
    local zc = T.ZoneColor[v.reachZone or 1] or T.Color.white
    local chips = {
        { text = "SPEED " .. tostring(math.floor(v.speed or 0)) },
        { text = "$" .. Util.commas(v.incomePerSec or 0) .. "/S", grad = T.Grad.cash },
    }
    local ab = abilityName(v.abilityId)
    if ab then
        table.insert(chips, { text = ab, colors = { T.Rarity.Epic.main, T.Rarity.Epic.dark } })
    end
    local top = { { text = r.label, colors = { r.main, r.dark }, grad = r.grad } }
    if v.mutation and v.mutation ~= "None" and T.Mutation[v.mutation] then
        local m = T.Mutation[v.mutation]
        table.insert(top, { text = m.label, colors = m.grad, rainbow = v.mutation == "Rainbow" })
    end
    local capText = if maxed
        then "MAX LEVEL " .. tostring(v.maxLevel or 10) .. " REACHED"
        else "LV "
            .. tostring(v.level)
            .. "/"
            .. tostring(v.maxLevel)
            .. "   UPGRADE = +"
            .. string.format("%.1f%%", per * 100)
            .. " SPEED"
    local by = DH - 40
    local pw = (DW - 64) / 3
    local sellText = if v.sellable == false
        then "NO SELL"
        elseif confirm then "SURE?"
        else "SELL $" .. Data.short(v.sellPrice or 0)
    local upText = if maxed then "MAXED" else "UPGRADE $" .. Data.short(cost)
    return e(React.Fragment, nil, {
        Top = e("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(T.Space.s, 12),
            Size = UDim2.fromOffset(DW - 170, 28),
            ZIndex = 6,
        }, {
            R = chipRow(top, 0, 6, true),
        }),
        Name = e(StrokeText, {
            text = name,
            size = Util.fitSize(name, { 34, 24, 20 }, T.FontEnum.title, DW - 170),
            stroke = 4,
            depth = 3,
            optical = true,
            gradient = if v.mutation and T.Mutation[v.mutation]
                then T.Mutation[v.mutation].grad
                else r.grad,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.s, 42),
            Size = UDim2.fromOffset(DW - 170, 34),
            ZIndex = 6,
        }),
        Sell = e(PlateButton, {
            text = sellText,
            width = 136,
            height = T.Hit,
            role = "subtitle",
            tone = if confirm then "red" else nil,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -T.Space.s, 0, 14),
            ZIndex = 8,
            onClick = function()
                if v.sellable == false then
                    return
                end
                if confirm then
                    setConfirm(false)
                    p.actions.sellVehicle(v.uid)
                else
                    setConfirm(true)
                end
            end,
        }),
        Model = e(VehicleView, {
            key = v.uid,
            vehicleId = v.vehicleId,
            caseId = v.caseId or "",
            spin = true,
            aspect = 2.6,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 78),
            Size = UDim2.fromOffset(DW - 40, 86),
            ZIndex = 5,
        }),
        Chips = chipRow(chips, 168, 6),
        W = e(
            Pips,
            { label = "WEIGHT", value = v.weight or 1, x = 16, y = 202, w = pw, color = r.main }
        ),
        B = e(Pips, {
            label = "BOUNCE",
            value = v.bounce or 1,
            x = 32 + pw,
            y = 202,
            w = pw,
            color = r.main,
        }),
        P = e(Pips, {
            label = "PARTS",
            value = v.parts or 1,
            x = 48 + 2 * pw,
            y = 202,
            w = pw,
            color = r.main,
        }),
        Reach = e(Pill.Component, {
            text = "REACHES " .. (if reach then string.upper(reach.name) else "?"),
            role = "tag",
            colors = { zc:Lerp(Color3.new(1, 1, 1), 0.2), zc:Lerp(Color3.new(0, 0, 0), 0.4) },
            height = 26,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 244),
            ZIndex = 6,
        }),
        Cap = e(StrokeText, {
            text = capText,
            role = "tag",
            gradient = if maxed then T.Grad.gold else T.Grad.white,
            Position = UDim2.fromOffset(0, 278),
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 6,
        }),
        -- main action: EQUIP until this is the ride, then UPGRADE
        Upgrade = e(PlateButton, {
            text = upText,
            role = "subtitle",
            tone = if maxed
                then "gold"
                elseif not can then "red"
                elseif p.riding then "green"
                else nil,
            width = 196,
            height = T.Hit,
            shine = p.riding and can and not maxed,
            pulse = if p.riding and can and not maxed then Motion.heartbeat(clock) else nil,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(T.Space.s, by),
            ZIndex = 8,
            onClick = function()
                if not maxed then
                    p.actions.upgradeVehicle(v.uid)
                end
            end,
        }),
        Equip = if not p.riding
            then e(PlateButton, {
                text = "EQUIP",
                tone = "green",
                width = DW - 196 - 2 * T.Space.s - T.Space.xs,
                height = T.Hit,
                shine = true,
                pulse = Motion.heartbeat(clock),
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -T.Space.s, 0, by),
                ZIndex = 8,
                onClick = function()
                    p.actions.selectVehicle(v.uid)
                end,
            })
            else e(Pill.Component, {
                text = "YOUR RIDE",
                role = "subtitle",
                colors = { T.Color.green, T.Color.greenDark },
                width = DW - 196 - 2 * T.Space.s - T.Space.xs,
                height = 40,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -T.Space.s, 0, by),
                ZIndex = 8,
            }),
    })
end

local function CaseDetail(p: {
    index: number,
    slot: any,
    now: number,
    caseShop: { any },
    shop: any,
    catalog: { any },
    actions: any,
})
    local clock = Clock.use()
    local s = p.slot
    local tier = s.tier or ""
    local rarity = Data.caseRarity(tier)
    local r = T.Rarity[rarity] or T.Rarity.Common
    local item = caseItem(p.caseShop, tier)
    local total = item and item.unpackSeconds or 60
    local left = (s.readyAt or 0) - p.now
    local ready = left <= 0
    local name = string.upper(Data.caseName(tier))
    local kind, label = openNowOffer(p.shop, p.catalog, math.max(0, left))
    local by = DH - 40
    local kids: { [string]: any } = {
        Tag = chipRow(
            { { text = r.label .. " CASE", colors = { r.main, r.dark }, grad = r.grad } },
            12,
            6
        ),
        Name = e(StrokeText, {
            text = name,
            role = "featureName",
            optical = true,
            gradient = r.grad,
            Position = UDim2.fromOffset(0, 44),
            Size = UDim2.new(1, 0, 0, 36),
            ZIndex = 6,
        }),
        Model = e(CaseModelView, {
            key = tier,
            caseId = tier,
            phase = 0,
            light = T.CaseLight[tier],
            aspect = 1.6,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 78),
            Size = UDim2.fromOffset(200, 110),
            ZIndex = 5,
        }),
        Timer = e(StrokeText, {
            text = if ready then "READY!" else fmtTimer(left),
            role = "windowTitle",
            optical = true,
            gradient = if ready then T.Grad.cash else T.Grad.white,
            Position = UDim2.fromOffset(0, 192),
            Size = UDim2.new(1, 0, 0, 54),
            scale = if ready then Motion.heartbeat(clock) else nil,
            ZIndex = 6,
        }),
        Track = e("Frame", {
            BackgroundColor3 = T.Ink,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 252),
            Size = UDim2.fromOffset(DW - 64, 14),
            ZIndex = 5,
        }, {
            C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
            Fill = e("Frame", {
                BackgroundColor3 = if ready then T.Color.green else r.main,
                Size = UDim2.fromScale(math.clamp(1 - left / math.max(1, total), 0.03, 1), 1),
                ZIndex = 6,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                G = e("UIGradient", {
                    Color = ColorSequence.new(T.Color.white, Color3.fromRGB(170, 170, 170)),
                    Rotation = 90,
                }),
            }),
        }),
    }
    if ready then
        kids.Open = e(BuyButton.Component, {
            art = "btn_green",
            text = "OPEN!",
            width = 240,
            faceCenter = Vector2.new(DW / 2, by),
            pulse = Motion.heartbeat(clock),
            shine = true,
            ZIndex = 8,
            onClick = function()
                p.actions.openCase(p.index)
            end,
        })
    else
        kids.Hint = e(StrokeText, {
            text = "OPEN NOW",
            role = "tag",
            gradient = T.Grad.gold,
            Position = UDim2.fromOffset(0, 274),
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 6,
        })
        local half = (DW - 2 * T.Space.s - T.Space.xs) / 2
        local hasSpeed = (s.speedUpCost or 0) > 0
        local onW = if hasSpeed then half else DW - 2 * T.Space.s
        local onX = if hasSpeed then T.Space.s + half / 2 else DW / 2
        local function openNow()
            local a = p.actions
            if a.openNow then
                a.openNow(p.index)
            elseif a.skipCaseRobux then
                a.skipCaseRobux(p.index)
            end
        end
        kids.OpenNow = if kind == "robux"
            then e(BuyButton.Component, {
                art = "btn_yellow",
                icon = "icon_robux",
                text = label,
                width = math.min(onW, 200),
                faceCenter = Vector2.new(onX, by),
                shine = true,
                ZIndex = 8,
                onClick = openNow,
            })
            else e(PlateButton, {
                text = label,
                role = "subtitle",
                tone = "green",
                width = onW,
                height = T.Hit,
                shine = true,
                pulse = Motion.heartbeat(clock),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(onX, by),
                ZIndex = 8,
                onClick = openNow,
            })
        if (s.speedUpCost or 0) > 0 then
            kids.Speed = e(PlateButton, {
                text = "SPEED UP $" .. Data.short(s.speedUpCost),
                role = "subtitle",
                width = half,
                height = T.Hit,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -T.Space.s, 0, by),
                ZIndex = 8,
                onClick = function()
                    p.actions.speedUpCase(p.index)
                end,
            })
        end
    end
    return e(React.Fragment, nil, kids)
end

local function EmptyDetail(p: {
    index: number,
    stored: { any },
    caseInventory: { any },
    actions: any,
    onOpenCases: () -> (),
})
    local clock = Clock.use()
    local kids: { [string]: any } = {
        Title = e(StrokeText, {
            text = "EMPTY SLOT",
            role = "featureName",
            optical = true,
            Position = UDim2.fromOffset(0, 18),
            Size = UDim2.new(1, 0, 0, 36),
            ZIndex = 6,
        }),
        Sub = e(StrokeText, {
            text = "Buy a case: it unpacks right here.\nEvery ride on a slot earns cash!",
            role = "subtitle",
            font = T.Font.body,
            wrapped = true,
            Position = UDim2.fromOffset(T.Space.s, 60),
            Size = UDim2.new(1, -2 * T.Space.s, 0, 52),
            ZIndex = 6,
        }),
    }
    local y = 124
    if #p.caseInventory > 0 then
        kids.PlaceCase = e(PlateButton, {
            text = "PLACE STORED CASE (" .. tostring(#p.caseInventory) .. ")",
            role = "subtitle",
            width = DW - 2 * T.Space.s,
            height = T.Hit,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, y),
            ZIndex = 8,
            onClick = function()
                p.actions.placeCase(1)
            end,
        })
        y += T.Hit + T.Space.xs
    end
    for i, v in p.stored do
        if y > DH - 140 then
            break
        end
        local uid = v.uid
        kids["V" .. i] = e(PlateButton, {
            text = "PLACE " .. string.upper(v.displayNameEn or v.displayName or ""),
            role = "subtitle",
            width = DW - 2 * T.Space.s,
            height = T.Hit,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, y),
            ZIndex = 8,
            onClick = function()
                if p.actions.placeVehicle then
                    p.actions.placeVehicle(uid, p.index)
                end
            end,
        })
        y += T.Hit + T.Space.xs
    end
    kids.Get = e(BuyButton.Component, {
        art = "btn_green",
        text = "GET A CASE",
        width = 240,
        faceCenter = Vector2.new(DW / 2, DH - 40),
        pulse = Motion.heartbeat(clock),
        shine = true,
        ZIndex = 8,
        onClick = p.onOpenCases,
    })
    return e(React.Fragment, nil, kids)
end

local function LockedDetail(p: {
    cell: Cell,
    price: number,
    coins: number,
    actions: any,
    onShop: () -> (),
})
    local clock = Clock.use()
    local vip = p.cell.kind == "Vip"
    local gold = Color3.fromRGB(255, 200, 40)
    return e(React.Fragment, nil, {
        Lock = e(Lock, {
            size = 110,
            color = if vip then gold else Color3.fromRGB(150, 160, 200),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0, 100),
            Rotation = Motion.wiggle(clock, T.Motion.wigglePeriod),
            ZIndex = 6,
        }),
        Title = e(StrokeText, {
            text = if vip then "VIP WING" else "SLOT " .. tostring(p.cell.index),
            role = "featureName",
            optical = true,
            gradient = if vip then T.Grad.gold else T.Grad.white,
            Position = UDim2.fromOffset(0, 170),
            Size = UDim2.new(1, 0, 0, 36),
            ZIndex = 6,
        }),
        Sub = e(StrokeText, {
            text = if vip
                then "+2 GARAGE SLOTS pass: two extra spots\nfor rides that earn cash all day."
                elseif p.cell.buyable then "One more spot for a ride or a case."
                else "Buy the slots before this one first.",
            role = "subtitle",
            font = T.Font.body,
            wrapped = true,
            Position = UDim2.fromOffset(T.Space.s, 212),
            Size = UDim2.new(1, -2 * T.Space.s, 0, 52),
            ZIndex = 6,
        }),
        Btn = if vip
            then e(BuyButton.Component, {
                art = "btn_yellow",
                text = "GET IN SHOP",
                width = 240,
                faceCenter = Vector2.new(DW / 2, DH - 40),
                shine = true,
                ZIndex = 8,
                onClick = p.onShop,
            })
            elseif p.cell.buyable then e(BuyButton.Component, {
                art = if p.coins >= p.price then "btn_green" else "btn_red",
                text = "BUY $" .. Data.short(p.price),
                width = 240,
                faceCenter = Vector2.new(DW / 2, DH - 40),
                pulse = if p.coins >= p.price then Motion.heartbeat(clock) else nil,
                ZIndex = 8,
                onClick = function()
                    p.actions.buySlot()
                end,
            })
            else nil,
    })
end

local function Register(p: { amount: number, perSec: number, actions: any })
    local w = GRID_W
    local h = WELL.h - 2 * G.pad - GRID_H - T.Space.s
    return e(InkPanel, {
        Position = UDim2.fromOffset(GX, GY + GRID_H + T.Space.s),
        Size = UDim2.fromOffset(w, h),
        radius = 18,
        rim = T.Color.green,
        rimTransparency = 0.4,
        ZIndex = 3,
    }, {
        L = e(StrokeText, {
            text = "REGISTER",
            role = "tag",
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.s, 8),
            Size = UDim2.fromOffset(120, 18),
            ZIndex = 6,
        }),
        A = e(StrokeText, {
            text = "$" .. Util.commas(p.amount),
            role = "cardName",
            optical = true,
            gradient = T.Grad.cash,
            alignX = Enum.TextXAlignment.Left,
            Position = UDim2.fromOffset(T.Space.s, 26),
            Size = UDim2.fromOffset(200, 28),
            ZIndex = 6,
        }),
        R = e(Pill.Component, {
            text = "+$" .. Util.commas(p.perSec) .. "/S",
            colors = { T.Color.green, T.Color.greenDark },
            height = 26,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            ZIndex = 6,
        }),
        C = e(PlateButton, {
            text = "COLLECT",
            tone = if p.amount >= 1 then "green" else nil,
            width = 150,
            height = 44,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -T.Space.xs, 0.5, 0),
            ZIndex = 7,
            onClick = function()
                p.actions.collectCash()
            end,
        }),
    })
end

return function(p: Props)
    local now = useServerNow()
    local cells = buildCells(p)
    local used, open = 0, 0
    local onSlot: { [string]: boolean } = {}
    for _, c in cells do
        if c.kind == "Vehicle" or c.kind == "Case" or c.kind == "Empty" then
            open += 1
        end
        if c.kind == "Vehicle" or c.kind == "Case" then
            used += 1
        end
        if c.kind == "Vehicle" and c.slot then
            onSlot[c.slot.uid] = true
        end
    end
    -- default selection: focused vehicle -> ready case -> ridden vehicle -> slot 1
    local initial = 1
    do
        local pick: number? = nil
        for _, c in cells do
            if p.focusUid and c.kind == "Vehicle" and c.slot and c.slot.uid == p.focusUid then
                pick = c.index
            end
        end
        if not pick then
            for _, c in cells do
                if not pick and c.kind == "Case" and c.slot and (c.slot.readyAt or 0) <= now then
                    pick = c.index
                end
            end
        end
        if not pick then
            for _, c in cells do
                if not pick and c.kind == "Vehicle" and c.slot and c.slot.uid == p.selectedUid then
                    pick = c.index
                end
            end
        end
        initial = pick or 1
    end
    local sel, setSel = React.useState(initial)
    React.useEffect(function()
        if p.focusUid then
            setSel(initial)
        end
    end, { p.focusUid or "" })
    local cur = cells[sel] or cells[1]

    local stored = {}
    for _, v in p.vehicles do
        if not onSlot[v.uid] then
            table.insert(stored, v)
        end
    end

    local kids: { [string]: any } = {}
    for _, c in cells do
        kids["Cell" .. c.index] = e(CellView, {
            cell = c,
            selected = c.index == sel,
            riding = c.kind == "Vehicle" and c.slot ~= nil and c.slot.uid == p.selectedUid,
            now = now,
            caseShop = p.caseShop,
            price = p.slotPrice,
            delay = T.Motion.childDelay + c.index * 0.02,
            onClick = function()
                setSel(c.index)
            end,
        })
    end
    kids.Register = e(Register, {
        amount = math.floor(Data.registerNow(p.cashRegister, p.incomePerSec, p.registerAt)),
        perSec = p.incomePerSec,
        actions = p.actions,
    })
    local detail: any = nil
    if cur.kind == "Vehicle" and cur.vehicle then
        detail = e(VehicleDetail, {
            v = cur.vehicle,
            riding = cur.vehicle.uid == p.selectedUid,
            coins = p.coins,
            zones = p.zones,
            actions = p.actions,
        })
    elseif cur.kind == "Case" then
        detail = e(CaseDetail, {
            index = cur.index,
            slot = cur.slot,
            now = now,
            caseShop = p.caseShop,
            shop = p.shop,
            catalog = p.catalog,
            actions = p.actions,
        })
    elseif cur.kind == "Empty" then
        detail = e(EmptyDetail, {
            index = cur.index,
            stored = stored,
            caseInventory = p.caseInventory,
            actions = p.actions,
            onOpenCases = p.onOpenCases,
        })
    else
        detail = e(LockedDetail, {
            cell = cur,
            price = p.slotPrice,
            coins = p.coins,
            actions = p.actions,
            onShop = p.onOpenShopPasses,
        })
    end
    kids.Detail = e(InkPanel, {
        Position = UDim2.fromOffset(DX, GY),
        Size = UDim2.fromOffset(DW, DH),
        radius = 20,
        transparency = 0.1,
        ZIndex = 3,
    }, { [cur.kind .. cur.index] = detail })

    return e(WindowFrame.Component, {
        icon = "icon_garage",
        title = "GARAGE",
        subtitle = tostring(used) .. "/" .. tostring(open) .. " SLOTS   +$" .. Util.commas(
            p.incomePerSec
        ) .. "/S",
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, kids)
end
