--!strict
-- Всплывающие суммы у тела в полёте (contracts §14, state.breakEvents): иконка «что сломалось»
-- (💀 череп, 🦴 рёбра/позвоночник/таз, 💪 рука, 🦵 нога, ⚙️ деталь машины — эмодзи-прототип,
-- data/BreakIcons) + «+$86». Точка — место удара в мире, проецируется на экран каждый кадр, всплывает вверх
-- и гаснет за ~1 с.
-- Чтобы не засорять экран: не больше MAX_ACTIVE сразу; удары одного вида рядом по месту и времени
-- сливаются в одну всплывашку (сумма складывается, «×N»); при переполнении гаснет самая старая.
-- Рисуется императивно (пул TextLabel, RenderStepped), без перерисовки React на каждом кадре.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BreakIcons = require(script.Parent.Parent.data.BreakIcons)
local Format = require(script.Parent.Parent.util.Format)
local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)

local e = React.createElement

local LIFE = 1.0 -- с
local LIFE_CRIT = 1.5
local CRIT_SHAKE = 0.3
local FADE = 0.35 -- последние секунды — затухание
local RISE = 70 -- ед. макета вверх за жизнь
local MAX_ACTIVE = 5
local MERGE_TIME = 0.4 -- с — удары одного вида ближе по времени сливаются…
local MERGE_DIST = 10 -- studs — …и по месту
local POP_TIME = 0.15

type Popup = {
    frame: Frame,
    tag: TextLabel,
    amount: TextLabel,
    tagStroke: UIStroke,
    amountStroke: UIStroke,
    scale: UIScale,
    kind: string,
    world: Vector3,
    born: number,
    total: number,
    count: number,
    name: string,
    jitter: number,
    crit: boolean,
    life: number,
}

local function makeLabel(parent: Instance, size: number, order: number): (TextLabel, UIStroke)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.AutomaticSize = Enum.AutomaticSize.X
    l.Size = UDim2.fromOffset(0, size + 6)
    l.TextSize = size
    l.FontFace = Theme.FontBold
    l.TextColor3 = Theme.Color.text
    l.LayoutOrder = order
    local st = Instance.new("UIStroke")
    st.Thickness = Theme.TextStroke
    st.Color = Theme.Color.textStroke
    st.Parent = l
    l.Parent = parent
    return l, st
end

local function newPopup(container: Instance): Popup
    local f = Instance.new("Frame")
    f.BackgroundTransparency = 1
    f.AnchorPoint = Vector2.new(0.5, 1)
    f.AutomaticSize = Enum.AutomaticSize.X
    f.Size = UDim2.fromOffset(0, Theme.Text.h1 + 8)
    local list = Instance.new("UIListLayout")
    list.FillDirection = Enum.FillDirection.Horizontal
    list.VerticalAlignment = Enum.VerticalAlignment.Center
    list.Padding = UDim.new(0, 6)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Parent = f
    local scale = Instance.new("UIScale")
    scale.Parent = f
    local tag, tagStroke = makeLabel(f, Theme.Text.h1, 1)
    tag.TextColor3 = Theme.Color.text
    local amount, amountStroke = makeLabel(f, Theme.Text.h1, 2)
    f.Parent = container
    return {
        frame = f,
        tag = tag,
        amount = amount,
        tagStroke = tagStroke,
        amountStroke = amountStroke,
        scale = scale,
        kind = "",
        world = Vector3.zero,
        born = 0,
        total = 0,
        count = 0,
        name = "",
        jitter = 0,
        crit = false,
        life = LIFE,
    }
end

local function label(p: Popup)
    -- Иконка (эмодзи, прототип) вместо подписи — решение Даниила; при слиянии — «×N»
    local icon = BreakIcons.get(p.kind, p.name)
    p.tag.Text = if p.count > 1 then `{icon}×{p.count}` else icon
    local money = Locale.t("money_plus", { n = Format.int(p.total, Locale.get()) })
    if p.crit then
        -- CRIT (§16): отдельная крупная всплывашка, не сливается, живёт дольше
        p.amount.Text = Locale.t("crit_word") .. " " .. money
        p.amount.TextColor3 = Theme.Color.bad
        p.amount.TextSize = Theme.Text.hero
        p.tag.TextSize = Theme.Text.hero
        p.amountStroke.Thickness = 3
    else
        p.amount.Text = money
        p.amount.TextColor3 = if p.kind == "bone" then Theme.Color.text else Theme.Color.ok
        p.amount.TextSize = Theme.Text.h1
        p.tag.TextSize = Theme.Text.h1
        p.amountStroke.Thickness = Theme.TextStroke
    end
end

local function BreakPopups(props: { scale: number })
    local ctx = StoreContext.useCtx()
    local containerRef = React.useRef(nil :: Frame?)
    local scaleRef = React.useRef(props.scale)
    scaleRef.current = props.scale

    React.useEffect(function(): (() -> ())?
        local container = containerRef.current
        if not container then
            return nil
        end
        local active: { Popup } = {}
        local free: { Popup } = {}
        local seenId = 0
        local initial: { Types.BreakEvent } = ctx.store.get().breakEvents or {}
        for _, ev in initial do
            seenId = math.max(seenId, ev.id) -- старые события не показываем
        end

        local function release(p: Popup)
            p.frame.Visible = false
            table.insert(free, p)
        end

        local function spawn(ev: Types.BreakEvent)
            local now = os.clock()
            -- слить с похожей свежей всплывашкой
            local isCrit = (ev :: any).crit == true
            for _, p in active do
                if
                    not isCrit
                    and not p.crit
                    and p.kind == ev.kind
                    and now - p.born < MERGE_TIME
                    and (p.world - ev.position).Magnitude < MERGE_DIST
                then
                    p.total += ev.amount
                    p.count += 1
                    p.born = now
                    if ev.kind == "bone" and p.name ~= ev.name then
                        p.name = ev.name -- последняя кость в серии
                    end
                    label(p)
                    return
                end
            end
            if #active >= MAX_ACTIVE then
                -- при переполнении гасим самую старую обычную; крит вытесняется последним
                local victim = 1
                for k, q in active do
                    if not q.crit then
                        victim = k
                        break
                    end
                end
                release(table.remove(active, victim) :: Popup)
            end
            local p = table.remove(free) or newPopup(container)
            p.kind = ev.kind
            p.name = ev.name
            p.world = ev.position
            p.born = now
            p.total = ev.amount
            p.count = 1
            p.jitter = (math.random() - 0.5) * 60
            p.crit = isCrit
            p.life = if isCrit then LIFE_CRIT else LIFE
            p.frame.ZIndex = if isCrit then 2 else 1
            p.frame.Visible = true
            label(p)
            table.insert(active, p)
        end

        local function onState(s: Types.State)
            local events: { Types.BreakEvent } = s.breakEvents or {}
            if s.phase ~= "Flying" and s.phase ~= "Stopped" then
                -- вне полёта всплывашки не нужны; запоминаем последний id
                for _, ev in events do
                    seenId = math.max(seenId, ev.id)
                end
                return
            end
            for _, ev in events do
                if ev.id > seenId then
                    seenId = ev.id
                    spawn(ev)
                end
            end
        end
        local unsub = ctx.store.subscribe(onState)

        local conn = RunService.RenderStepped:Connect(function()
            local cam = Workspace.CurrentCamera
            if not cam then
                return
            end
            local now = os.clock()
            local s = scaleRef.current :: number
            local i = 1
            while i <= #active do
                local p = active[i]
                local age = now - p.born
                local life = p.life
                if age >= life then
                    release(table.remove(active, i) :: Popup)
                    continue
                end
                local vp, onScreen = cam:WorldToViewportPoint(p.world)
                if not onScreen then
                    p.frame.Visible = false
                else
                    p.frame.Visible = true
                    local t = age / life
                    local rise = RISE * (1 - (1 - t) ^ 2)
                    local shakeX, shakeY = 0, 0
                    if p.crit and age < CRIT_SHAKE then
                        -- CRIT: сильнее «пружина» и короткая тряска
                        local a = (1 - age / CRIT_SHAKE) * 8
                        shakeX = math.sin(age * 70) * a
                        shakeY = math.cos(age * 55) * a * 0.6
                    end
                    p.frame.Position = UDim2.fromOffset(
                        vp.X / s + p.jitter + shakeX,
                        vp.Y / s - 20 - rise + shakeY
                    )
                    local popFrom = if p.crit then 1.9 else 1.35
                    local popT = if p.crit then POP_TIME * 1.6 else POP_TIME
                    p.scale.Scale = if age < popT then popFrom - (popFrom - 1) * (age / popT) else 1
                    local alpha = if age > life - FADE then (age - (life - FADE)) / FADE else 0
                    p.tag.TextTransparency = alpha
                    p.amount.TextTransparency = alpha
                    p.tagStroke.Transparency = alpha
                    p.amountStroke.Transparency = alpha
                end
                i += 1
            end
        end)

        return function()
            unsub()
            conn:Disconnect()
            for _, p in active do
                p.frame:Destroy()
            end
            for _, p in free do
                p.frame:Destroy()
            end
        end
    end, { ctx.store })

    return e("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ref = containerRef,
    })
end

return BreakPopups
