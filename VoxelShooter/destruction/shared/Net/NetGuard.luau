local Players = game:GetService("Players")

local NetGuard = {}

function NetGuard.RateLimiter(maxRequests: number, windowSeconds: number)
	local buckets: { [Player]: { count: number, resetAt: number } } = {}

	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)

	return function(player: Player): boolean
		local now = os.clock()
		local bucket = buckets[player]
		if not bucket or now >= bucket.resetAt then
			buckets[player] = { count = 1, resetAt = now + windowSeconds }
			return true
		end
		if bucket.count >= maxRequests then
			return false
		end
		bucket.count += 1
		return true
	end
end

local function argsMatch(argTypes: { string }, packed): boolean
	for index, expected in argTypes do
		if typeof(packed[index]) ~= expected then
			return false
		end
	end
	return true
end

function NetGuard.ConnectEvent(remote: RemoteEvent, opts, handler)
	local limiter = opts.rate and NetGuard.RateLimiter(opts.rate[1], opts.rate[2]) or nil
	local argTypes = opts.args

	remote.OnServerEvent:Connect(function(player, ...)
		if limiter and not limiter(player) then
			return
		end
		if argTypes then
			local packed = table.pack(...)
			if not argsMatch(argTypes, packed) then
				return
			end
		end
		handler(player, ...)
	end)
end

function NetGuard.SetCallback(remote: RemoteFunction, opts, handler)
	local limiter = opts.rate and NetGuard.RateLimiter(opts.rate[1], opts.rate[2]) or nil
	local argTypes = opts.args
	local rejection = opts.rejection

	remote.OnServerInvoke = function(player, ...)
		if limiter and not limiter(player) then
			return rejection
		end
		if argTypes then
			local packed = table.pack(...)
			if not argsMatch(argTypes, packed) then
				return rejection
			end
		end
		return handler(player, ...)
	end
end

return NetGuard
