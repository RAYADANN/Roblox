local GameCache = require(script.Parent.GameCache)
local VoxelConfig = require(script.Parent.Parent.Voxel.VoxelConfig)

local Heroes = GameCache.Heroes

-- WHICH ABILITY FILLS WHICH SLOT, for one player, right now.
--
-- this replaces MovementAbility.IsLeap, which was a BOOLEAN -- and a boolean is the
-- wrong shape for this the moment a third hero exists. it was asked inline in seven
-- places (flight, input routing, leap activation, the pc prompt label, the touch
-- button's hold-vs-toggle, the touch label, and the leap service's cancel-on-change)
-- and every one of them read "if leap then A else B". a third movement ability would
-- not have errored in any of them; it would have silently fallen through to Flight,
-- seven times, in seven different subsystems.
--
-- KIT, NOT HERO, and the name is doing real work. "Hero" already means the PROGRESSION
-- RECORD in this codebase -- DataService:Hero returns Strength, Level and Rebirth, and
-- twenty five call sites read it that way. a kit is the loadout; the two travel
-- together and are not the same thing.
--
-- THE ABILITIES ASK THIS ABOUT THEMSELVES rather than being told. Flight asks whether
-- it is the Movement ability before it acts, so the input layer can fire the Movement
-- action unconditionally and stay ignorant of what is bound to it. that is what makes
-- a new ability a new file plus a row in Heroes.Catalogue, with nothing else edited.
local Kit = {}

-- the equipped hero id.
--
-- read off the ATTRIBUTE, not the profile, because this runs on both sides -- the
-- client has no profile to read and attributes replicate server to client on their own.
-- HeroService is the only writer.
function Kit.Id(player: Player): string
	local id = player:GetAttribute(Heroes.Attribute)
	return if type(id) == "string" and Heroes.Catalogue[id] then id else Heroes.Default
end

function Kit.Spec(player: Player)
	return Heroes.Catalogue[Kit.Id(player)] or Heroes.Catalogue[Heroes.Default]
end

-- what fills a slot: "Basic", "Movement" or "Ability".
--
-- THE ADMIN OVERRIDE SITS ON TOP OF THE HERO, not instead of it. VoxelLeapService
-- :SetMovement writes a session-only attribute so movement can be swapped in place for
-- testing without touching the profile, and it says so to the player -- "this session
-- only". folding it into the hero would have quietly made that tool permanent.
function Kit.Slot(player: Player, slot: string): string?
	if slot == "Movement" then
		local override = player:GetAttribute(VoxelConfig.Leap.MovementAttribute)
		if type(override) == "string" and override ~= "" then
			return override
		end
	end

	local spec = Kit.Spec(player)
	return spec and spec[slot]
end

function Kit.Watch(player: Player, slot: string, changed)
	local previous = Kit.Slot(player, slot)
	local function refresh()
		local current = Kit.Slot(player, slot)
		if current == previous then return end
		local before = previous
		previous = current
		changed(current, before)
	end
	local hero = player:GetAttributeChangedSignal(Heroes.Attribute):Connect(refresh)
	local movement = if slot == "Movement" then player:GetAttributeChangedSignal(VoxelConfig.Leap.MovementAttribute):Connect(refresh) else nil
	return function()
		hero:Disconnect()
		if movement then movement:Disconnect() end
	end
end

function Kit.Is(player: Player, slot: string, ability: string): boolean
	return Kit.Slot(player, slot) == ability
end

-- what the button for this slot should say, and whether it is a hold.
--
-- asked of the ABILITY rather than the action, because the action is the same button
-- whichever hero is on it -- the laser and the grab share one trigger and must not
-- share one label. nil means the ability named nothing, and the caller keeps whatever
-- the action itself says.
function Kit.Label(player: Player, slot: string): string?
	local entry = Heroes.Abilities[Kit.Slot(player, slot) or ""]
	return entry and entry.Label
end

-- the ability's name in PROSE rather than on a button. see Heroes.Abilities for why
-- those are two different words.
function Kit.Title(player: Player, slot: string): string?
	local entry = Heroes.Abilities[Kit.Slot(player, slot) or ""]
	return entry and (entry.Title or entry.Label)
end

-- the ability's picture, or nil when it does not name one -- in which case the caller
-- keeps whatever art the button was authored with.
function Kit.Icon(player: Player, slot: string): string?
	local entry = Heroes.Abilities[Kit.Slot(player, slot) or ""]
	return entry and entry.Icon
end

function Kit.Hold(player: Player, slot: string): boolean
	local entry = Heroes.Abilities[Kit.Slot(player, slot) or ""]
	return entry ~= nil and entry.Hold == true
end

-- THE SAME QUESTIONS, ASKED OF A HERO ID rather than of a player.
--
-- the panel draws every hero's kit at once, including the ones nobody is wearing and
-- the ones nobody owns, so it cannot go through the player at all.
function Kit.SlotOf(id: string, slot: string): string?
	local spec = Heroes.Catalogue[id]
	return spec and spec[slot]
end

function Kit.LabelOf(id: string, slot: string): string?
	local entry = Heroes.Abilities[Kit.SlotOf(id, slot) or ""]
	return entry and entry.Label
end

-- THE WHOLE CAPTION, in one place, so the desktop row and the touch button cannot
-- drift apart about what a button is called.
--
-- they already had: the leap case was written twice, once in each file, and the second
-- copy said "(hold)" where the first said "(Hold)". two copies of a branch is how the
-- ability button went on saying Laser for a hero carrying the grab.
--
-- nil when the ability names nothing, so the caller keeps whatever the action itself
-- says -- an action with no kit slot behind it is unaffected by any of this.
function Kit.Caption(player: Player, slot: string, on: boolean?): string?
	local entry = Heroes.Abilities[Kit.Slot(player, slot) or ""]
	if not entry then
		return nil
	end

	if entry.Hold then
		return `{entry.Label} (Hold)`
	end
	if entry.Toggle then
		return `{entry.Label} ({on and "On" or "Off"})`
	end
	return entry.Label
end

return Kit
