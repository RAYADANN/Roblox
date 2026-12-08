local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Juice = {}

-- ui sound, flat.
--
-- this used to play positionally at the camera to fake 2D, and that is exactly
-- how a click ends up in one ear: a 3D source sitting on top of the listener has
-- its panning decided by sub stud differences, so it wanders between sides. Play2D
-- has no position to get wrong.
--
-- looked up through the loader rather than required, so juice degrades to silent
-- but working if audio has not started yet. a click that makes no sound is a much
-- smaller problem than a click that throws.
function Juice.sound(name: string?)
	if not name then
		return
	end

	local audio = ControllerLoader:Get("VoxelAudioController")
	if audio then
		audio:Play2D(name)
	end
end

return Juice
