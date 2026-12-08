local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameCache = require(Shared.Config.GameCache)
local Kit = require(Shared.Config.Kit)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)

-- which abilities a level has unlocked, asked the same way on both sides of the wire.
--
-- HOLDS NO NUMBERS OF ITS OWN. the levels live in GameCache.Progression.AbilityUnlocks;
-- this is only the question, asked once so the client and the server cannot answer it
-- differently. a gate the client enforces and the server does not is a suggestion, and
-- a gate they enforce with two copies of the rule is a suggestion the moment one copy
-- is edited.
local Abilities = {}

local Progression = GameCache.Progression

function Abilities.For(action: string?)
	local unlocks = Progression and Progression.AbilityUnlocks
	return unlocks and action and unlocks[action] or nil
end

-- the player's level, off the attribute StrengthService already publishes.
--
-- read from there rather than from the hud snapshot on the client and the hero table
-- on the server, which would have been two different sources answering one question.
-- a Player attribute is set server side and replicates to everyone, so both ends read
-- the same number and there is nothing to keep in step.
--
-- NIL until the hero loads, and that is passed through rather than defaulted to 1 --
-- the callers need to tell "not earned yet" from "not known yet" and they treat them
-- oppositely.
function Abilities.LevelOf(player: Player): number?
	local attribute = VoxelConfig.Power.PlayerLevel.Attribute
	local level = player:GetAttribute(attribute)
	return if type(level) == "number" then level else nil
end

-- the spec when the ability is LOCKED, nil when it is allowed.
--
-- returning the spec rather than a boolean is what lets the caller say WHICH level is
-- wanted without looking it up a second time -- "you need level 20" is the whole point
-- of the message, and a bare false cannot carry it.
function Abilities.Locked(level: number?, action: string?)
	local spec = Abilities.For(action)
	if not spec then
		return nil
	end
	return (level or 1) < (spec.Level or 0) and spec or nil
end

-- the action a WEAPON belongs to, for the server side.
--
-- the client refuses by action because that is what an input carries; the server only
-- ever hears a weapon name on the carve remotes, so it has to come at the same rule
-- from the other end. resolved out of Controls.Actions rather than from a second table
-- pairing the two, which would be one more thing to keep in step.
function Abilities.ActionForWeapon(weapon: string?): string?
	if not weapon then
		return nil
	end
	for action, entry in VoxelConfig.Controls.Actions do
		if entry.Weapon == weapon then
			return action
		end
	end
	return nil
end

-- the abilities a level change just OPENED, in unlock order.
--
-- a crossing, not a comparison: before must be under the requirement and after at or
-- past it, so this is true exactly once per unlock however many levels were gained in
-- one go. a single award that jumps 8 to 21 announces Flight and Laser Vision both,
-- and neither of them again.
--
-- SORTED, because AbilityUnlocks is a dictionary and its iteration order is not
-- stable -- two unlocks landing on one level would otherwise announce in whichever
-- order Lua felt like that run.
function Abilities.Unlocked(before: number, after: number)
	local hit = {}
	local unlocks = Progression and Progression.AbilityUnlocks

	for _, spec in unlocks or {} do
		local at = spec.Level or 0
		if before < at and after >= at then
			table.insert(hit, spec)
		end
	end

	table.sort(hit, function(a, b)
		return (a.Level or 0) < (b.Level or 0)
	end)
	return hit
end

-- WHAT TO CALL THE ABILITY, asked of the player's kit rather than of the action.
--
-- the action is one button for everyone; what sits behind it is not. these messages
-- named the action's own Name, so every hero was congratulated on Flight and refused
-- with "Laser Vision unlocks at Level 20" no matter what they were actually carrying.
--
-- the spec's Name survives as the fallback, for a slot whose ability names nothing and
-- for callers with no player to ask.
local function nameFor(spec, player: Player?): string
	if player and spec.Slot then
		local title = Kit.Title(player, spec.Slot)
		if title then
			return title
		end
	end
	return tostring(spec.Name or "an ability")
end

function Abilities.Unlock(spec, player: Player?): string
	local template = (Progression and Progression.UnlockedMessage) or "You've unlocked {name}!"
	return (string.gsub(template, "{name}", nameFor(spec, player)))
end

function Abilities.Message(spec, player: Player?): string
	local template = (Progression and Progression.LockedMessage) or "{name} unlocks at Level {level}!"
	local text = string.gsub(template, "{name}", nameFor(spec, player))
	text = string.gsub(text, "{level}", tostring(spec.Level or 0))
	return text
end

return Abilities
