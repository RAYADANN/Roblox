local Loader = {}
Loader.__index = Loader

function Loader.new()
	return setmetatable({
		_map = {},
		_ordered = {},
		_started = false,
	}, Loader)
end

function Loader:_register(module: ModuleScript)
	local ok, result = pcall(require, module)
	if not ok then
		warn(`[Loader] failed to require {module:GetFullName()}: {result}`)
		return
	end
	if type(result) ~= "table" then
		return
	end

	local name = result.Name or module.Name
	if self._map[name] then
		warn(`[Loader] duplicate name "{name}" from {module:GetFullName()}`)
		return
	end
	self._map[name] = result
	table.insert(self._ordered, result)
end

function Loader:LoadFrom(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("ModuleScript") then
			self:_register(child)
		elseif child:IsA("Folder") then
			self:LoadFrom(child)
		end
	end
	return self
end

function Loader:Get(name: string): any
	return self._map[name]
end

function Loader:Start()
	if self._started then
		return self
	end
	self._started = true

	for _, module in self._ordered do
		if type(module.Init) == "function" then
			local ok, err = pcall(module.Init, module)
			if not ok then
				warn(`[Loader] {module.Name} Init error: {err}`)
			end
		end
	end

	for _, module in self._ordered do
		if type(module.Start) == "function" then
			task.spawn(function()
				module:Start()
			end)
		end
	end

	return self
end

return Loader
