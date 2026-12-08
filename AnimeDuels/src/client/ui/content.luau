--!strict
-- Тексты интерфейса (англ.), не относящиеся к данным игры. v0.1 — только English.

local Content = {}

Content.TechniqueDesc = {
	ShadowStep = "Instant dash forward. Can't attack mid-dash.",
	InkVeil = "Throw an ink orb through walls. Blinds whoever it hits.",
	WindLeap = "Leap 2.5x higher, then glide down slowly.",
}

Content.KillCause = {
	Shot = "GUN",
	Slash = "BLADE",
	Throw = "THROW",
	Ricochet = "DEFLECT",
	Void = "FALL",
}

Content.Errors = {
	no_gems = "Not enough gems!",
	not_owned = "You don't own this yet",
	in_match = "Can't do that in a match",
	owned = "Already owned",
}

function Content.error(code: string?): string
	return Content.Errors[code or ""] or "Something went wrong"
end

return Content
