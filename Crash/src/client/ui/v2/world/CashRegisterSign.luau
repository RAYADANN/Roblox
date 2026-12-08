--!strict
-- Garage cash register sign (BillboardGui, UI-owned like GarageSigns): the live amount
-- waiting in the player's own register (cashRegister + incomePerSec x (now - registerAt)),
-- the income rate, and Collect feedback: when the register is emptied the amount flies
-- up as "+$X" and the sign punches. Adornee: Garage_<GarageIndex>.CashRegister (builder,
-- contracts §27) or, until it exists, Showcase (where the coder's Collect prompt is).
-- Lives in PlayerGui; the map is never modified.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Data = require(script.Parent.Parent.Data)
local Icon = require(script.Parent.Parent.components.Icon)
local Motion = require(script.Parent.Parent.Motion)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local StrokeText = require(script.Parent.Parent.components.StrokeText)
local T = require(script.Parent.Parent.Tokens)
local Util = require(script.Parent.Parent.Util)
local e = React.createElement

export type Props = {
    playerGui: Instance,
    cashRegister: number,
    incomePerSec: number,
    registerAt: number,
}

local W, H = 300, 120

local function findAnchor(index: number): BasePart?
    local map = Workspace:FindFirstChild("Map")
    local garages = map and map:FindFirstChild("Garages")
    if not garages then
        return nil
    end
    for _, g in garages:GetChildren() do
        if g:GetAttribute("GarageIndex") == index then
            local reg = g:FindFirstChild("CashRegister") or g:FindFirstChild("Showcase")
            if reg and reg:IsA("Model") then
                reg = reg.PrimaryPart or reg:FindFirstChildWhichIsA("BasePart", true)
            end
            if reg and reg:IsA("BasePart") then
                return reg
            end
        end
    end
    return nil
end

local function useGarageIndex(): number?
    local player = Players.LocalPlayer
    local idx, setIdx = React.useState(function()
        local v = player and player:GetAttribute("GarageIndex")
        return if type(v) == "number" then v else nil
    end)
    React.useEffect(function()
        if not player then
            return
        end
        local c = player:GetAttributeChangedSignal("GarageIndex"):Connect(function()
            local v = player:GetAttribute("GarageIndex")
            setIdx(if type(v) == "number" then v else nil)
        end)
        return function()
            c:Disconnect()
        end
    end, {})
    return idx
end

local function Sign(p: Props & { anchor: BasePart })
    local amount, setAmount = React.useState(0)
    local fly, setFly = React.useState(nil :: { id: number, text: string }?)
    local punch, punchAnim = Motion.useValue(1)
    local flyT, flyAnim = Motion.useValue(0)
    local last = React.useRef(0)
    local flyId = React.useRef(0)

    React.useEffect(function()
        local alive = true
        local function tick()
            local now = math.floor(Data.registerNow(p.cashRegister, p.incomePerSec, p.registerAt))
            local prev = last.current :: number
            if prev > 0 and now < prev * 0.5 then
                -- emptied: Collect feedback
                flyId.current += 1
                setFly({ id = flyId.current, text = "+$" .. Util.commas(prev) })
                -- "+$X" pops and rises (0.9 s outCubic), the sign punches 1 -> 1.16 -> 1
                flyAnim.set(0)
                flyAnim.to(1, 0.9, "outCubic")
                punchAnim.play(T.Motion.seq.punch)
            end
            last.current = now
            setAmount(now)
        end
        tick()
        task.spawn(function()
            while alive do
                task.wait(0.25)
                if alive then
                    tick()
                end
            end
        end)
        return function()
            alive = false
        end
    end, { p.cashRegister, p.incomePerSec, p.registerAt } :: { any })

    local text = "$" .. Util.commas(amount)
    local role = T.TextRole.stat
    local textW = Util.textWidth(text, role.size, T.FontEnum.title) + role.stroke * 2
    local pillW = math.max(200, textW + 64 + T.Space.m)
    local rate = "+$" .. Data.short(p.incomePerSec) .. "/s"
    local size = p.anchor.Size
    return e("BillboardGui", {
        Adornee = p.anchor,
        Size = UDim2.fromOffset(W, H),
        StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 3.2, 0),
        MaxDistance = 90,
        LightInfluence = 0,
        AlwaysOnTop = false,
        ResetOnSpawn = false,
        ClipsDescendants = false,
    }, {
        Body = e("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
        }, {
            S = e("UIScale", { Scale = punch }),
            Head = e("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 2),
                Size = UDim2.fromOffset(150, 26),
                BackgroundColor3 = T.Color.white,
                ZIndex = 3,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.ui,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                G = e("UIGradient", {
                    Color = ColorSequence.new(T.Color.chipTop, T.Color.chipBottom),
                    Rotation = 90,
                }),
                L = e(
                    StrokeText,
                    { text = "CASH REGISTER", role = "tag", optical = true, ZIndex = 2 }
                ),
            }),
            Pill = e("Frame", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 12, 0, 22),
                Size = UDim2.fromOffset(pillW, 52),
                BackgroundColor3 = T.Color.pill,
                BackgroundTransparency = 0.08,
                ZIndex = 1,
            }, {
                C = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
                S = e("UIStroke", {
                    Thickness = T.Stroke.ui,
                    Color = T.Ink,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }),
                V = e(StrokeText, {
                    text = text,
                    role = "stat",
                    optical = true,
                    gradient = T.Grad.cash,
                    Position = UDim2.fromOffset(40, 0),
                    Size = UDim2.new(1, -52, 1, 0),
                    ZIndex = 2,
                }),
                I = e(Icon, {
                    image = "icon_cash",
                    size = 70,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0, 6, 0.5, 0),
                    ZIndex = 3,
                }),
            }),
            Rate = e(StrokeText, {
                text = rate,
                role = "tag",
                optical = true,
                gradient = T.Grad.cash,
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 80),
                Size = UDim2.fromOffset(W, 20),
                ZIndex = 3,
            }),
        }),
        Fly = fly and e(StrokeText, {
            key = fly.id,
            text = fly.text,
            role = "stat",
            optical = true,
            gradient = T.Grad.cash,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = flyT:map(function(v: number)
                return UDim2.new(0.5, 0, 0, 40 - 90 * v)
            end),
            Size = UDim2.fromOffset(W, 40),
            Visible = flyT:map(function(v: number)
                return v < 0.98
            end),
            ZIndex = 5,
        }) or nil,
    })
end

return function(p: Props)
    local idx = useGarageIndex()
    local anchor = React.useMemo(function()
        return if idx then findAnchor(idx) else nil
    end, { idx })
    if not anchor then
        return nil
    end
    return ReactRoblox.createPortal({
        CrashCashRegister = e(
            Sign,
            {
                playerGui = p.playerGui,
                cashRegister = p.cashRegister,
                incomePerSec = p.incomePerSec,
                registerAt = p.registerAt,
                anchor = anchor,
            } :: any
        ),
    }, p.playerGui)
end
