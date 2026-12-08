--!strict
-- Доступ к ClientStore/ClientActions из компонентов. Каждый компонент подписывается
-- только на свой кусок состояния (useSelector), чтобы частые обновления (timing.pos, depth)
-- не перерисовывали весь интерфейс.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Types = require(script.Parent.Parent.Types)

type Store = Types.Store
type Actions = Types.Actions
type State = Types.State

export type Ctx = { store: Store, actions: Actions }

local StoreContext = {}

StoreContext.Context = React.createContext((nil :: any) :: Ctx)

local function shallowEqual(a: any, b: any): boolean
    if a == b then
        return true
    end
    if type(a) ~= "table" or type(b) ~= "table" then
        return false
    end
    for k, v in a do
        if b[k] ~= v then
            return false
        end
    end
    for k in b do
        if a[k] == nil then
            return false
        end
    end
    return true
end

function StoreContext.useCtx(): Ctx
    return React.useContext(StoreContext.Context)
end

function StoreContext.useActions(): Actions
    return StoreContext.useCtx().actions
end

-- Выбор куска состояния. Перерисовка — только если результат изменился (поверхностное сравнение).
function StoreContext.useSelector<T>(selector: (State) -> T): T
    local ctx = StoreContext.useCtx()
    local value, setValue = React.useState(function()
        return selector(ctx.store.get())
    end)
    local selectorRef = React.useRef(selector)
    selectorRef.current = selector
    local lastRef = React.useRef(value)
    lastRef.current = value

    React.useEffect(function()
        local function update(s: State)
            local nextValue = (selectorRef.current :: (State) -> T)(s)
            if not shallowEqual(nextValue, lastRef.current) then
                lastRef.current = nextValue
                setValue(function()
                    return nextValue
                end)
            end
        end
        update(ctx.store.get())
        return ctx.store.subscribe(update)
    end, { ctx.store })

    return value
end

StoreContext.shallowEqual = shallowEqual

return StoreContext
