--!strict
-- Index window (GDD-core-v3 §10.3): 42 vehicles grouped by case. A row of 7 case tabs
-- (rarity colours, found n/6, gold ring when the set is complete) over a 3 x 2 grid of the
-- selected case's vehicles. Found vehicles: live 3D model on the rarity card + name +
-- profile; unknown ones: ink silhouette + "???". Subtitle: found / total and the cash
-- bonus (state.indexMult). Opens on the first case that is not complete.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(script.Parent.Parent.Data)
local Img = require(script.Parent.Parent.components.Img)
local Pill = require(script.Parent.Parent.components.Pill)
local React = require(ReplicatedStorage.Packages.React)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local VehicleView = require(script.Parent.Parent.components.VehicleView)
local WindowFrame = require(script.Parent.Parent.components.WindowFrame)
local useSpring = require(script.Parent.Parent.useSpring)
local e = React.createElement

export type Props = {
    discovered: { string },
    indexCount: number,
    indexTotal: number,
    indexMult: number,
    unitsWidth: number,
    unitsHeight: number,
    onClose: () -> (),
}

local WELL = WindowFrame.WELL

local SHORT = {
    JunkCrate = "JUNK",
    Toolbox = "TOOLBOX",
    GarageVault = "VAULT",
    NitroEngine = "NITRO",
    CrystalCore = "CRYSTAL",
    DragonEgg = "DRAGON",
    GoldenTrophy = "TROPHY",
}

local PAD = T.Space.s
local TAB_H = 52 -- >= 44 pt even when the window shrinks to fit 4:3
local TAB_GAP = T.Space.s -- the selected tab grows 1.06: neighbours stay >= 5 apart (B9)
local GRID_GAP = T.Space.s
local COLS, ROWS = 3, 2

local function Tab(p: {
    caseId: string,
    found: number,
    total: number,
    selected: boolean,
    x: number,
    y: number,
    w: number,
    onClick: () -> (),
})
    local r = T.Rarity[Data.caseRarity(p.caseId)] or T.Rarity.Common
    local scale, spring = useSpring(1)
    React.useEffect(function()
        spring(if p.selected then 1.06 else 1, 6, 0.55)
    end, { p.selected })
    local complete = p.total > 0 and p.found >= p.total
    return e("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = T.Color.white,
        Position = UDim2.fromOffset(p.x, p.y),
        Size = UDim2.fromOffset(p.w, TAB_H),
        ZIndex = if p.selected then 8 else 6,
        [React.Event.Activated] = p.onClick,
        [React.Event.MouseButton1Down] = function()
            spring(T.Motion.press, 10, 0.6)
        end,
        [React.Event.MouseButton1Up] = function()
            spring(if p.selected then 1.06 else 1, 6, 0.45)
        end,
    }, {
        S = e("UIScale", { Scale = scale }),
        C = e("UICorner", { CornerRadius = UDim.new(0, 14) }),
        Ink = e("UIStroke", {
            Thickness = if p.selected then T.Stroke.card else T.Stroke.ui,
            Color = if complete then Color3.fromRGB(255, 214, 64) else T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        G = e("UIGradient", {
            Color = if p.selected
                then ColorSequence.new(r.main, r.dark)
                else ColorSequence.new(
                    r.dark:Lerp(T.Color.plateTop, 0.55),
                    T.Color.plateBottom
                ),
            Rotation = 90,
        }),
        Name = e(StrokeText, {
            text = SHORT[p.caseId] or string.upper(p.caseId),
            role = "tag",
            optical = true,
            Position = UDim2.fromOffset(0, 4),
            Size = UDim2.new(1, 0, 0, 20),
            ZIndex = 2,
        }),
        Count = e(StrokeText, {
            text = tostring(p.found) .. "/" .. tostring(p.total),
            role = "tag",
            optical = true,
            gradient = if complete then T.Grad.gold else { r.light, r.light },
            Position = UDim2.fromOffset(0, 24),
            Size = UDim2.new(1, 0, 0, 20),
            ZIndex = 2,
        }),
    })
end

local function VehicleCard(p: {
    id: string,
    caseId: string,
    found: boolean,
    x: number,
    y: number,
    w: number,
    h: number,
    delay: number,
})
    local info = Data.vehicle(p.id)
    local rarity = if info then info.rarity else "Common"
    local r = T.Rarity[rarity] or T.Rarity.Common
    local appear, springAppear, setAppear = useSpring(0)
    React.useEffect(function()
        setAppear(0.6)
        local th = task.delay(p.delay, function()
            springAppear(1, 4, 0.55)
        end)
        return function()
            task.cancel(th)
        end
    end, { p.id })
    local nameH = 26
    local name = if p.found and info then string.upper(info.name) else "???"
    local nameSize = Util.fitSize(
        name,
        { T.Text.h2, T.Text.body, T.Text.small },
        T.FontEnum.title,
        p.w - 2 * PAD
    )
    local profile = if p.found and info then string.upper(info.profile) else nil
    return e("Frame", {
        BackgroundColor3 = if p.found then r.dark else T.Color.plateBottom,
        Position = UDim2.fromOffset(p.x, p.y),
        Size = UDim2.fromOffset(p.w, p.h),
        ZIndex = 6,
    }, {
        S = e("UIScale", { Scale = appear }),
        C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius) }),
        Ink = e("UIStroke", {
            Thickness = T.Stroke.card,
            Color = T.Ink,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }),
        Art = p.found
                and e(Img, {
                    image = r.card,
                    ScaleType = Enum.ScaleType.Crop,
                    Position = UDim2.fromOffset(4, 4),
                    Size = UDim2.new(1, -8, 1, -8),
                    ZIndex = 1,
                }, {
                    C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 4) }),
                    Shade = e("Frame", {
                        BackgroundColor3 = r.dark,
                        BorderSizePixel = 0,
                        Size = UDim2.fromScale(1, 1),
                        ZIndex = 2,
                    }, {
                        C = e("UICorner", { CornerRadius = UDim.new(0, T.Card.radius - 4) }),
                        G = e("UIGradient", {
                            Rotation = 90,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 1),
                                NumberSequenceKeypoint.new(0.6, 0.6),
                                NumberSequenceKeypoint.new(1, 0.1),
                            }),
                        }),
                    }),
                })
            or nil,
        Glow = p.found and e(Img, {
            image = "fx_glow",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.45, 0),
            Size = UDim2.fromOffset(p.h * 1.1, p.h * 0.9),
            ImageColor3 = r.light,
            ImageTransparency = 0.35,
            ZIndex = 2,
        }) or nil,
        Model = e(VehicleView, {
            vehicleId = p.id,
            caseId = p.caseId,
            silhouette = not p.found,
            aspect = (p.w - 2 * PAD) / (p.h - nameH - PAD),
            Position = UDim2.fromOffset(PAD, PAD / 2),
            Size = UDim2.fromOffset(p.w - 2 * PAD, p.h - nameH - PAD),
            ZIndex = 3,
        }),
        Question = not p.found and e(StrokeText, {
            text = "?",
            role = "windowTitle",
            optical = true,
            gradient = { Color3.fromRGB(180, 190, 255), Color3.fromRGB(110, 120, 220) },
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.42, 0),
            Size = UDim2.fromOffset(60, 60),
            ZIndex = 4,
        }) or nil,
        Profile = profile and e(Pill.Component, {
            text = profile,
            colors = { r.main, r.dark },
            height = 22,
            padX = T.Space.xs,
            Position = UDim2.fromOffset(-6, -6),
            ZIndex = 5,
        }) or nil,
        Name = e(StrokeText, {
            text = name,
            size = nameSize,
            stroke = T.TextRole.cardName.stroke,
            depth = T.TextRole.cardName.depth,
            gradient = if p.found
                then T.Grad.white
                else { Color3.fromRGB(160, 168, 220), Color3.fromRGB(110, 118, 180) },
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -PAD / 2),
            Size = UDim2.new(1, -2 * PAD, 0, nameH),
            ZIndex = 5,
        }),
    })
end

local function IndexV2(p: Props)
    local order = Data.caseOrder()
    local found: { [string]: boolean } = {}
    for _, id in p.discovered do
        found[id] = true
    end
    local function countFound(caseId: string): (number, number)
        local list = Data.caseVehicles(caseId)
        local n = 0
        for _, id in list do
            if found[id] then
                n += 1
            end
        end
        return n, #list
    end
    local firstOpen = order[1] or "JunkCrate"
    for _, c in order do
        local n, total = countFound(c)
        if n < total then
            firstOpen = c
            break
        end
    end
    local sel, setSel = React.useState(firstOpen)

    local kids: { [string]: any } = {}
    local tabsW = WELL.w - 2 * PAD
    local tabW = math.floor((tabsW - TAB_GAP * (#order - 1)) / math.max(1, #order))
    local tabsX = WELL.l + (WELL.w - (tabW * #order + TAB_GAP * (#order - 1))) / 2
    local tabY = WELL.t + PAD
    for i, c in order do
        local n, total = countFound(c)
        kids["Tab" .. c] = e(Tab, {
            caseId = c,
            found = n,
            total = total,
            selected = c == sel,
            x = tabsX + (i - 1) * (tabW + TAB_GAP),
            y = tabY,
            w = tabW,
            onClick = function()
                setSel(c)
            end,
        })
    end
    local gridTop = tabY + TAB_H + PAD
    local gridH = WELL.b - PAD - gridTop
    local cardW = math.floor((tabsW - GRID_GAP * (COLS - 1)) / COLS)
    local cardH = math.floor((gridH - GRID_GAP * (ROWS - 1)) / ROWS)
    local gridX = WELL.l + (WELL.w - (cardW * COLS + GRID_GAP * (COLS - 1))) / 2
    for i, id in Data.caseVehicles(sel) do
        local col = (i - 1) % COLS
        local row = (i - 1) // COLS
        kids[sel .. "_" .. id] = e(VehicleCard, {
            id = id,
            caseId = sel,
            found = found[id] == true,
            x = gridX + col * (cardW + GRID_GAP),
            y = gridTop + row * (cardH + GRID_GAP),
            w = cardW,
            h = cardH,
            delay = (i - 1) * T.Motion.stagger,
        })
    end

    local bonus = math.floor((p.indexMult - 1) * 100 + 0.5)
    local per, perSet = Data.indexBonus()
    local sub = tostring(p.indexCount)
        .. "/"
        .. tostring(p.indexTotal)
        .. " FOUND  +"
        .. tostring(bonus)
        .. "% CASH"
    if bonus <= 0 then
        sub = tostring(p.indexCount)
            .. "/"
            .. tostring(p.indexTotal)
            .. "  +"
            .. tostring(math.floor(per * 100))
            .. "% CASH EACH, +"
            .. tostring(math.floor(perSet * 100))
            .. "% PER SET"
    end

    return e(WindowFrame.Component, {
        icon = "icon_index",
        title = "INDEX",
        subtitle = sub,
        decor = { "icon_garage", "icon_cases" },
        unitsWidth = p.unitsWidth,
        unitsHeight = p.unitsHeight,
        onClose = p.onClose,
    }, kids)
end

return IndexV2
