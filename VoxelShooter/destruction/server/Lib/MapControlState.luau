local State = {}

function State.Normalize(value)
	local state = { Revision = 0, Enabled = {}, Operations = {} }
	if type(value) ~= "table" then return state end
	local revision = value.Revision
	if type(revision) ~= "number" or revision ~= revision or revision < 0 or revision == math.huge then return state end
	state.Revision = math.floor(revision)
	for name, enabled in if type(value.Enabled) == "table" then value.Enabled else {} do
		if type(name) == "string" and type(enabled) == "boolean" then state.Enabled[name] = enabled end
	end
	for _, id in if type(value.Operations) == "table" then value.Operations else {} do
		if type(id) == "string" and #state.Operations < 16 then table.insert(state.Operations, id) end
	end
	for _, key in { "Command", "Notice" } do
		local item = value[key]
		if type(item) == "table" and type(item.Id) == "string" and type(item.Map) == "string"
			and type(item.At) == "number" and item.At == item.At and math.abs(item.At) < 1e12
			and type(item.AdminId) == "number" and type(item.Sender) == "string" then
			state[key] = table.clone(item)
		end
	end
	return state
end

function State.Order(base, enabled, available)
	local order, seen, extra = {}, {}, {}
	for _, name in base do
		if available[name] and enabled[name] ~= false and not seen[name] then
			table.insert(order, name) seen[name] = true
		end
	end
	for name, active in enabled do
		if active and available[name] and not seen[name] then table.insert(extra, name) end
	end
	table.sort(extra)
	for _, name in extra do table.insert(order, name) end
	return order
end

function State.Change(value, action, name, actor, id, now, base, available, cooldown)
	local state = State.Normalize(value)
	if table.find(state.Operations, id) then return state end
	if not available[name] then return nil, "That map is not installed on this server." end
	if action == "MapShow" or action == "MapGolden" then
		if state.Command and now < state.Command.At + cooldown then
			return nil, "A global map change was just requested. Please wait before changing it again."
		end
		state.Command = { Id = id, Map = name, At = now, AdminId = actor.UserId, Sender = actor.Name, Golden = action == "MapGolden" }
	elseif action == "MapRelease" or action == "MapHide" then
		state.Enabled[name] = action == "MapRelease"
		if #State.Order(base, state.Enabled, available) == 0 then return nil, "Keep at least one installed map in rotation." end
		state.Notice = { Id = id, Map = name, At = now, AdminId = actor.UserId, Sender = actor.Name, Released = action == "MapRelease" }
	else
		return nil, "Unknown map action."
	end
	state.Revision += 1
	table.insert(state.Operations, 1, id)
	if #state.Operations > 16 then table.remove(state.Operations) end
	return state
end

return State
