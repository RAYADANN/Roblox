--!strict
-- Короткое уведомление сервера (state.notice = { id, kind, key, value? }, contracts §10).
-- Текст — по ключу локализации notice.* (Б6). Новое уведомление (новый id) показывается 2.5 с
-- над нижней третью экрана, не в центре. Ввод не перехватывает.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Locale = require(script.Parent.Parent.i18n.Locale)
local Panel = require(script.Parent.Parent.components.Panel)
local React = require(ReplicatedStorage.Packages.React)
local StoreContext = require(script.Parent.Parent.store.StoreContext)
local Text = require(script.Parent.Parent.components.Text)
local Theme = require(script.Parent.Parent.theme.Theme)
local Types = require(script.Parent.Parent.Types)
local useMotor = require(script.Parent.Parent.hooks.useMotor)

local e = React.createElement

local SHOW_TIME = 2.5

local function NoticeToast(_props: {})
    local notice = StoreContext.useSelector(function(s: Types.State)
        return s.notice
    end)
    local shown: Types.Notice?, setShown = React.useState(nil :: Types.Notice?)
    local appear, motor = useMotor(0)
    local seenId = React.useRef(if notice then notice.id else 0)

    React.useEffect(function(): (() -> ())?
        if not notice or notice.id == seenId.current then
            return nil
        end
        seenId.current = notice.id
        setShown(notice)
        motor:instant(0.8)
        motor:spring(1, 6, 0.6)
        local th = task.delay(SHOW_TIME, function()
            setShown(nil)
        end)
        return function()
            task.cancel(th)
        end
    end, { if notice then notice.id else 0 })

    if not shown then
        return nil
    end
    return e(Panel, {
        anchor = Vector2.new(0.5, 1),
        position = UDim2.new(0.5, 0, 1, -(Theme.TouchMin * 2 + Theme.Space.l)),
        size = UDim2.fromOffset(0, 0),
        autoSize = Enum.AutomaticSize.XY,
        padding = Theme.Space.xs,
        color = if shown.kind == "error" then Theme.Color.bad else Theme.Color.panel,
    }, {
        Scale = e("UIScale", { Scale = appear }),
        Label = e(Text, {
            size = "body",
            boxSize = UDim2.fromOffset(0, Theme.Text.body + 8),
            autoSize = Enum.AutomaticSize.X,
            text = Locale.notice(shown.key, shown.value),
        }),
    })
end

return NoticeToast
