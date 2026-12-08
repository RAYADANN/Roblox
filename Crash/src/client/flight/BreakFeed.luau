--!strict
-- Поток событий «что сломалось» для UI (всплывающие суммы у тела): ClientStore.breakEvents —
-- последние 20 событий { id, kind = "bone" | "car", name, amount, position, crit, mult }. UI показывает
-- новые по id. crit — CRIT (кость ×2), mult — множитель серии костей (×1/×2/×3/×5), у деталей машины 1.
-- Суммы — прогноз клиента по той же таблице Balance; итог в result считает сервер.

local ClientStore = require(script.Parent.Parent.state.ClientStore)

local BreakFeed = {}

local MAX = 20
local nextId = 0

function BreakFeed.clear()
    ClientStore.set({ breakEvents = {} })
end

function BreakFeed.push(
    kind: string,
    name: string,
    amount: number,
    position: Vector3,
    crit: boolean?,
    mult: number?
)
    nextId += 1
    local list = table.clone(ClientStore.get().breakEvents or {})
    table.insert(list, {
        id = nextId,
        kind = kind,
        name = name,
        amount = amount,
        position = position,
        crit = crit == true,
        mult = mult or 1,
    })
    while #list > MAX do
        table.remove(list, 1)
    end
    ClientStore.set({ breakEvents = list })
end

return BreakFeed
