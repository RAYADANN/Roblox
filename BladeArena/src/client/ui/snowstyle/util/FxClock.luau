--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/util/FxClock.luau, unchanged.
-- FxClock (ui-react 07.11): ONE RunService.Heartbeat for every animation of the React UI (shines, crawling dots,
-- the turning preview model, Mythic rainbow, equipped pulse, useTween tweens, HUD polling / countdowns). A job lives
-- while its component is mounted; closed windows / hidden screens are unmounted, so only what is visible costs
-- anything. No jobs → the connection is dropped.
--   local stop = FxClock.add(function(now: number, dt: number) ... end)   -- call stop() in the effect cleanup
-- ui-hud 07.11: jobs added from inside a job (a tween's done() starting another tween) wait until the end of the
-- frame (adding keys while iterating is undefined in Luau); a job that errors is dropped with one warning.
local RunService = game:GetService("RunService")

local FxClock = {}

local jobs: { [any]: (number, number) -> () } = {}
local pending: { [any]: (number, number) -> () }? = nil
local stepping = false
local conn: RBXScriptConnection? = nil

local function step(dt: number)
	local now = os.clock()
	stepping = true
	for key, fn in jobs do
		local ok, err = pcall(fn, now, dt)
		if not ok then
			jobs[key] = nil
			warn("[FxClock] job dropped: " .. tostring(err))
		end
	end
	stepping = false
	local p = pending
	if p then
		pending = nil
		for key, fn in p do
			jobs[key] = fn
		end
	end
end

local function idle(): boolean
	return next(jobs) == nil and (pending == nil or next(pending :: any) == nil)
end

function FxClock.add(fn: (number, number) -> ()): () -> ()
	local key = {}
	if stepping then
		local p = pending or {}
		p[key] = fn
		pending = p
	else
		jobs[key] = fn
	end
	if not conn then
		conn = RunService.Heartbeat:Connect(step)
	end
	return function()
		jobs[key] = nil
		if pending then
			pending[key] = nil
		end
		if idle() and conn then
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
