--!strict
-- ReplayConfig (coder-replay, GDD «Объём недели и монетизация» → Replay): all tuning of the run replay.
-- Record: 30 Hz CFrames of the R15 parts + board (quantized, ~261 B/sample), events (tricks, landings, bones, Fx).
-- Buffer: MaxSamples; when full, every 2nd sample is dropped and the rate halves (the whole run is always kept).
local ReplayConfig = {
	Rate = 30, -- samples per second while recording
	MaxSamples = 5400, -- 3 min at 30 Hz ≈ 1.4 MB; longer runs are decimated (whole run kept)
	MaxEvents = 20000,
	MinDuration = 1, -- Replay.Available() needs at least this much

	Speeds = { 0.25, 0.5, 1, 2 },
	DefaultSpeed = 1,
	SeekStep = 2, -- s, ←/→ keys
	FovMin = 20,
	FovMax = 100,
	FovDefault = 70,
	FireEventsMaxJump = 0.5, -- s of replay time: bigger jumps (scrub/seek) do not re-fire Fx

	-- cameras
	Cameras = { "Chase", "Heli", "Orbit", "Free", "Static" },
	CameraNames = { Chase = "BEHIND", Heli = "HELI", Orbit = "ORBIT", Free = "FREE", Static = "STATIC" },
	DefaultCamera = "Chase",
	Chase = { Dist = 16, Height = 6, Lead = 6, Sharp = 6, DirSharp = 3 },
	Heli = { Dist = 34, Height = 16, Back = 6, Sharp = 2.2, LookSharp = 5 },
	Orbit = { Dist = 18, MinDist = 6, MaxDist = 80, Pitch = 0.3, AutoSpin = 0.25, Sens = 0.006, TouchSens = 0.009 },
	Free = { Speed = 40, FastMul = 3, Sens = 0.004, TouchSens = 0.007, StickRadius = 70, LookSharp = 14 },
	Static = { LookSharp = 4 },
	VelocityWindow = 0.2, -- s: rider direction from positions t-w..t

	ShowOwnButton = false, -- ui v4 (10.11): the results window has its own REPLAY button (windows/Results)
	DoubleTapShow = 0.35, -- s: double tap brings the hidden panel back on touch
	DisplayOrder = 40,
}
return ReplayConfig
