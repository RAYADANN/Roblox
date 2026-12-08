local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER = "Balance"
local SWITCH = "Variant"
local STUDIO = "Studio"
local FOLDER_WAIT = 5

local Variant = {}

-- a second dev tunes numbers directly in studio, and anything under the paths argon
-- owns is overwritten by the next file push. so their values live outside those
-- paths, in ReplicatedStorage.Balance, which is part of the place file and never in
-- the repo.
--
-- a variant is a PATCH, not a copy. it lists only the numbers being tuned and
-- everything else comes from the base table, so adding a field to a config reaches
-- every variant for free and a variant can never be missing one.
--
-- dictionaries merge key by key; lists are replaced whole, because half of an old
-- curve blended into a new one is never what was meant.
--
-- both configs share this module so there is one implementation of the merge rules
-- rather than two that can drift.

local function isList(value: { [any]: any }): boolean
	return rawget(value, 1) ~= nil
end

-- a patch key with no matching key in the base is REFUSED and named.
--
-- the old behaviour was to create it, which meant a typo set a key nothing reads:
-- no error, no warning, and the symptom is "I changed it and nothing happened" --
-- the most confusing failure available for the least obvious mistake.
--
-- adding a genuinely new number still works. the base is edited first and the patch
-- follows; only keys that exist NOWHERE are refused.
local function merge(base: { [any]: any }, patch: { [any]: any }, path: string, label: string)
	for key, value in patch do
		local here = if path == "" then tostring(key) else `{path}.{tostring(key)}`
		local current = base[key]

		if current == nil then
			warn(`[{label}] "{here}" is not a key in the base config, so it was ignored. check the spelling.`)
			continue
		end

		if type(value) == "table" and type(current) == "table" and not isList(value) and not isList(current) then
			merge(current, value, here, label)
		else
			base[key] = value
		end
	end
end

function Variant.Selected(): string
	local balance = ReplicatedStorage:FindFirstChild(FOLDER)
	local module = balance and balance:FindFirstChild(SWITCH)
	if not (module and module:IsA("ModuleScript")) then
		return STUDIO
	end

	local ok, value = pcall(require, module)
	if ok and type(value) == "string" and value ~= "" then
		return value
	end

	warn(`[Variant] {SWITCH} could not be read, falling back to {STUDIO} numbers: {value}`)
	return STUDIO
end

-- apply Balance.<prefix><Variant> onto base.
--
-- `allowed` is an optional set of top level block names. when given, a patch key
-- outside it is refused and named -- which is what lets an ENGINE config expose its
-- balance blocks for tuning while keeping the numbers that can break the game out of
-- reach. not by discipline: the loader will not apply them.
--
-- anything missing or malformed falls back to the base numbers, so a broken variant
-- is never live.
function Variant.Apply(base: { [any]: any }, prefix: string, allowed: { [string]: boolean }?)
	local variant = Variant.Selected()
	if variant == STUDIO then
		return variant
	end

	local balance = ReplicatedStorage:FindFirstChild(FOLDER)
		or ReplicatedStorage:WaitForChild(FOLDER, FOLDER_WAIT)

	local name = prefix .. variant
	local module = balance and balance:FindFirstChild(name)
	if not (module and module:IsA("ModuleScript")) then
		warn(`[{prefix}] variant "{variant}" has no {name} under ReplicatedStorage.{FOLDER}, using the base numbers`)
		return STUDIO
	end

	local ok, patch = pcall(require, module)
	if not ok or type(patch) ~= "table" then
		warn(`[{prefix}] variant "{variant}" failed to load, using the base numbers: {patch}`)
		return STUDIO
	end

	if allowed then
		for key in patch do
			if not allowed[key] then
				warn(
					`[{prefix}] "{tostring(key)}" is not tunable and was ignored.`
						.. ` this block decides how the game runs rather than how it plays.`
				)
				patch[key] = nil
			end
		end
	end

	merge(base, patch, "", prefix)
	warn(`[{prefix}] balance variant "{variant}" is active -- this place is NOT using the base numbers`)
	return variant
end

return Variant
