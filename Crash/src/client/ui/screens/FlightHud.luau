--!strict
-- HUD полёта (GDD 3, 9.3, 14.2): глубина, комбо ×N (появление пружиной), номер и название зоны,
-- деньги за заход (кости + машина). Смещения в полёте больше нет (§12). Центр экрана свободен.
-- В фазе Stopped добавляется подсказка «пропустить облёт».

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local RunMoney = require(script.Parent.Parent.store.RunMoney)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useCountUp = require(script.Parent.Parent.hooks.useCountUp)
local useInputKind = require(script.Parent.Parent.hooks.useInputKind)
local useMotor = require(script.Parent.Parent.hooks.useMotor)
local useShake = require(script.Parent.Parent.hooks.useShake)

local e = React.createElement

-- Название зоны: из атрибута ZoneName карты (contracts §2), только чтение.
local function zoneName(index: number): string
    local map = Workspace:FindFirstChild("Map")
    local tunnel = map and map:FindFirstChild("Tunnel")
    local zone = tunnel and tunnel:FindFirstChild("Zone_" .. index)
    local ru = zone and zone:GetAttribute("ZoneName")
    local en = zone and zone:GetAttribute("ZoneNameEn")
    return Locale.zoneName(
        if type(ru) == "string" then ru else "?",
        if type(en) == "string" then en else nil
    )
end

-- Комбо (§16, сочность): крупно «×N» + «COMBO!» справа сверху (центр кадра свободен).
-- Каждая ступень: пружина масштаба (1.6 → 1) и тряска текста, сила растёт с комбо;
-- цвет ступенями: белый → жёлтый (×5+) → красный (×10+). Под ним — множитель денег.
-- Обрыв серии (combo < 2): быстро уходит.
local function comboColor(n: number): Color3
    if n >= 10 then
        return Theme.Color.bad
    elseif n >= 5 then
        return Theme.Color.ok
    end
    return Theme.Color.text
end

local function Combo(props: { combo: number, mult: number })
    local pop, motor = useMotor(0)
    local shake = useShake(0.35)
    local prev = React.useRef(0)
    React.useEffect(function()
        local before = prev.current :: number
        prev.current = props.combo
        if props.combo >= 2 then
            if props.combo > before then
                motor:instant(1.6 + math.min(props.combo, 10) * 0.03)
                motor:spring(1, 7, 0.35)
                shake.kick(0.6 + math.min(props.combo, 10) * 0.06)
            end
        else
            motor:spring(0, 9, 1)
        end
    end, { props.combo })

    local color = comboColor(props.combo)
    return e("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0),
        Position = shake.offset:map(function(o: Vector2)
            return UDim2.new(1, -Theme.Space.l + o.X, 0, Theme.Space.xl + Theme.Space.s + o.Y)
        end),
        Rotation = shake.rotation,
        Size = UDim2.fromOffset(300, Theme.Text.hero + Theme.Text.h2 + Theme.Text.small + 24),
    }, {
        Scale = e("UIScale", { Scale = pop }),
        Pad = e("UIPadding", { PaddingRight = UDim.new(0, 4) }),
        Count = e(Text, {
            size = "hero",
            color = color,
            xAlign = Enum.TextXAlignment.Right,
            boxSize = UDim2.new(1, 0, 0, Theme.Text.hero + 8),
            text = Locale.t("unit_x", { n = props.combo }),
        }),
        Word = e(Text, {
            size = "h2",
            color = color,
            xAlign = Enum.TextXAlignment.Right,
            position = UDim2.fromOffset(0, Theme.Text.hero + 2),
            boxSize = UDim2.new(1, 0, 0, Theme.Text.h2 + 8),
            text = Locale.t("flight_combo_word"),
        }),
        Mult = props.mult > 1 and e(Text, {
            size = "small",
            color = Theme.Color.textDim,
            xAlign = Enum.TextXAlignment.Right,
            position = UDim2.fromOffset(0, Theme.Text.hero + Theme.Text.h2 + 10),
            boxSize = UDim2.new(1, 0, 0, Theme.Text.small + 8),
            text = Locale.t("flight_combo_mult", { m = string.format("%.1f", props.mult) }),
        }) or nil,
    })
end

-- Деньги за заход (кости + машина) крупно слева сверху: докрутка + пульс при каждом прибавлении.
local function RunMoneyCounter(_props: {})
    local total = StoreContext.useSelector(RunMoney.update)
    local shown = useCountUp(total, 0.35, 0, false)
    local pulse, motor = useMotor(1)
    React.useEffect(function()
        if total > 0 then
            motor:instant(1.18)
            motor:spring(1, 6, 0.5)
        end
    end, { total })
    local lang = Locale.get()
    return e("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(Theme.Space.l, Theme.Space.s),
        Size = UDim2.fromOffset(320, Theme.Text.small + Theme.Text.hero + 16),
    }, {
        Scale = e("UIScale", { Scale = pulse }),
        Caption = e(Text, {
            size = "small",
            color = Theme.Color.textDim,
            xAlign = Enum.TextXAlignment.Left,
            boxSize = UDim2.new(1, 0, 0, Theme.Text.small + 8),
            text = Locale.t("flight_run_money"),
        }),
        Value = e(Text, {
            size = "hero",
            color = Theme.Color.ok,
            xAlign = Enum.TextXAlignment.Left,
            position = UDim2.fromOffset(0, Theme.Text.small + 6),
            boxSize = UDim2.new(1, 0, 0, Theme.Text.hero + 8),
            text = shown:map(function(v: number)
                return Locale.t("money", { n = Format.int(v, lang) })
            end),
        }),
    })
end

local function FlightHud(_props: {})
    local f = StoreContext.useSelector(function(s: Types.State)
        local fl = s.flight
        return {
            phase = s.phase,
            depth = if fl then fl.depth else 0,
            combo = if fl then fl.combo else 0,
            mult = if fl then fl.comboMult else 1,
            zone = if fl then fl.zoneIndex else 0,
        }
    end)
    local kind = useInputKind()
    local lang = Locale.get()
    local zonePulse, zoneMotor = useMotor(1)
    React.useEffect(function()
        if f.zone > 0 then
            zoneMotor:instant(1.3)
            zoneMotor:spring(1, 5, 0.5)
        end
    end, { f.zone })

    local skipKey = if kind == "touch"
        then "stopped_skip_touch"
        elseif kind == "pad" then "stopped_skip_pad"
        else "stopped_skip_kbm"

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
    }, {
        Depth = e(Text, {
            size = "hero",
            anchor = Vector2.new(0.5, 0),
            position = UDim2.new(0.5, 0, 0, Theme.Space.xs),
            boxSize = UDim2.fromOffset(420, Theme.Text.hero + 8),
            text = Locale.t("flight_depth", { depth = Format.int(f.depth, lang) }),
        }),
        Zone = f.zone > 0 and e("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, Theme.Space.xs + Theme.Text.hero + 8),
            Size = UDim2.fromOffset(520, Theme.Text.body + 8),
        }, {
            Scale = e("UIScale", { Scale = zonePulse }),
            Label = e(Text, {
                size = "body",
                color = Theme.Color.textDim,
                text = Locale.t("flight_zone", { n = f.zone, name = zoneName(f.zone) }),
            }),
        }) or nil,
        Combo = e(Combo, { combo = f.combo, mult = f.mult }),
        Money = e(RunMoneyCounter, {}),
        Skip = f.phase == "Stopped" and e(Text, {
            size = "body",
            anchor = Vector2.new(0.5, 1),
            position = UDim2.new(0.5, 0, 1, -Theme.Space.l),
            boxSize = UDim2.fromOffset(480, Theme.Text.body + 8),
            text = Locale.t(skipKey),
        }) or nil,
    })
end

return FlightHud
