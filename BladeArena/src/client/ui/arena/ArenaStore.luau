--!strict
-- Маленький стор: состояние + редьюсер + подписчики. Без зависимостей от клиента (работает в stories).

local ArenaReducer = require(script.Parent.ArenaReducer)
local ArenaTypes = require(script.Parent.ArenaTypes)

type State = ArenaTypes.State

export type Store = {
	getState: () -> State,
	dispatch: (action: any) -> (),
	subscribe: (listener: (State) -> ()) -> () -> (),
}

local ArenaStore = {}

function ArenaStore.new(initial: State?): Store
	local state = initial or ArenaReducer.initial()
	local listeners: { (State) -> () } = {}

	local store = {} :: Store
	function store.getState(): State
		return state
	end
	function store.dispatch(action: any)
		local nextState = ArenaReducer.reduce(state, action)
		if nextState == state then
			return
		end
		state = nextState
		for _, listener in table.clone(listeners) do
			listener(state)
		end
	end
	function store.subscribe(listener: (State) -> ()): () -> ()
		table.insert(listeners, listener)
		return function()
			local i = table.find(listeners, listener)
			if i then
				table.remove(listeners, i)
			end
		end
	end
	return store
end

return ArenaStore
