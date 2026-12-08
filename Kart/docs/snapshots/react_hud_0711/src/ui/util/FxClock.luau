--!strict
-- FxClock (ui-react 07.11): ONE RunService.Heartbeat for every idle animation of the React UI (shines, crawling dots,
-- the turning preview model, Mythic rainbow, equipped pulse). A job lives while its component is mounted; windows
-- unmount when closed, so only visible windows cost anything. No jobs → the connection is dropped.
--   local stop = FxClock.add(function(now: number, dt: number) ... end)   -- call stop() in the effect cleanup
local RunService = game:GetService("RunService")

local FxClock = {}

local jobs: { [any]: (number, number) -> () } = {}
local conn: RBXScriptConnection? = nil

local function step(dt: number)
	local now = os.clock()
	for _, fn in jobs do
		fn(now, dt)
	end
end

function FxClock.add(fn: (number, number) -> ()): () -> ()
	local key = {}
	jobs[key] = fn
	if not conn then
		conn = RunService.Heartbeat:Connect(step)
	end
	return function()
		jobs[key] = nil
		if next(jobs) == nil and conn then
			conn:Disconnect()
			conn = nil
		end
	end
end

function FxClock.count(): number
	local n = 0
	for _ in jobs do
		n += 1
	end
	return n
end

return FxClock
