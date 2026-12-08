--!strict
-- Обёртка для stories экранов матча: перезапускает mock-состояние каждые `loop` секунд (анимации видны снова).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaHud = require(script.Parent.Parent.arena.ArenaHud)
local MockArena = require(script.Parent.Parent.arena.MockArena)
local mount = require(script.Parent.mount)

local function Loop(props: { make: () -> any, loop: number?, forceTouch: boolean? }): React.Node
	local state, setState = React.useState(props.make())
	React.useEffect(function()
		local loop = props.loop
		if not loop then
			return nil
		end
		local acc = 0
		local conn = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= loop then
				acc = 0
				setState(props.make())
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, {})
	return React.createElement(ArenaHud, {
		state = state,
		actions = MockArena.actions(),
		forceTouch = props.forceTouch,
	})
end

return function(make: () -> any, loop: number?, forceTouch: boolean?)
	return mount.screen(React.createElement(Loop, { make = make, loop = loop, forceTouch = forceTouch }))
end
