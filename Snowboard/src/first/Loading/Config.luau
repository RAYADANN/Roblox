--!strict
-- Loading.Config (loading-screen v2 11.11, v3 12.11): every number / text of the loading screen in one place.
-- v2 = light 2D screen (sky gradient + aurora, parallax mountains, snow, a rider hopping bumps), no 3D flyover;
-- the screen closes BY ITSELF when loading is done (no PLAY / SKIP). v1 (flyover) → docs/snapshots/loading_v1.
-- Title is NOT final (Daniil): change GAME_TITLE only here.
local V = Vector3.new

local C = {}

C.GAME_TITLE = "SNOWBOARD UNIVERSE" -- Daniil 12.11: название игры

-- v3 (12.11): look of the screen — "A" poster (board + aura + sunburst) · "B" universe (planet + orbit rider) ·
-- "C" extreme rock (diagonal neon panels, beat hits). Screen = base, Loading/Variants/<X> = the art. v2 → docs/snapshots/loading_v2
-- v4 (17.11, Daniil: «A — полная хрень», нужно другое): "D" board showcase (our board icons ride a conveyor, sticker logo,
-- thick bar) · "E" minimal premium (dark, extruded logo, thin slope line with a tiny rider) · "F" snow comic (white,
-- diagonal colour plates with our FX icons, tilted logo, pulsing bar). Icons = images already in Roblox (products / fx).
C.VARIANT = "D"
-- cutscene (18.11, Daniil): "Cutscene" = the 2D screen VARIANT only until the lobby has streamed in, then the camera
-- circles the lobby under a minimal overlay (logo + thin bar) and flies down to the player at the end.
-- "Screen" = the old 2D screen for the whole load (VARIANT above). One line to switch.
C.MODE = "Cutscene"
C.BeatBPM = 128 -- variant C: title punch / flash / shake / equalizer tempo

-- timings ---------------------------------------------------------------------------------------------------------
C.MinTime = 2.5 -- s: the screen never closes faster
C.Timeout = 20 -- s: after this we let the player in even if some assets are still loading
C.FullHold = 0.25 -- s the bar stays at 100 % before the fade
-- loading-dataready (19.11): the screen also waits for the player's profile (server attribute DataReady). No timeout
-- lets the player in without it (PLAY would answer NotLoaded) — after DataSlow s the status says so and keeps waiting.
C.DataSlow = 30 -- s from the start: profile still not here → ProfileSlow text
C.DataCap = 0.95 -- the bar never shows more than this until the profile is here
C.CharWait = 10 -- s (2D screen path): wait for the character after everything is ready, then enter anyway
C.Text = {
	Profile = "LOADING YOUR PROFILE",
	ProfileSlow = "STILL LOADING YOUR PROFILE...",
	ProfileFailed = "COULD NOT LOAD YOUR PROFILE - PLEASE REJOIN",
}
C.FadeTime = 0.5 -- s fade of the whole screen into the lobby
C.SoftCap, C.SoftTime = 0.85, 6 -- bar floor = SoftCap·(1 − e^(−t/SoftTime)) while big packs load in bursts
C.Workers = 6 -- parallel PreloadAsync calls
C.ImageBatch = 8 -- image ids per PreloadAsync call
C.SoundBatch = 4
C.StreamTimeout = 6 -- s per RequestStreamAroundAsync point
-- the map is streamed only around the lobby (where the player appears); the run streams in on its own
C.StreamPoints = { V(0, 4890, 12150) }

-- cutscene (MODE = "Cutscene") ---------------------------------------------------------------------------------------
-- Points in the place override Center / Radius / Height / StartAngle / Period (move them by hand in Studio):
--   workspace.Lobby.CutscenePoints.Center — invisible Part: orbit centre and the point the camera looks at;
--     attribute Period (s per lap) optional;
--   workspace.Lobby.CutscenePoints.Orbit  — invisible Part: where the orbit starts (horizontal distance to Center =
--     radius, height above Center = height, its side of Center = start angle).
C.Cut = {
	Center = V(0, 4885, 12160), -- look point (fallback when the points are missing)
	Radius = 140, -- studs, horizontal
	Height = 55, -- studs above Center
	StartAngle = 35, -- degrees (0 = +X, 90 = +Z)
	Period = 32, -- s per lap
	Direction = 1, -- 1 / -1: orbit direction
	FOV = 55,
	Bob = 4, BobPeriod = 13, -- studs / s: slow up-down drift
	Breath = 10, BreathPeriod = 19, -- studs / s: radius in-out drift
	Roll = 1.5, RollPeriod = 15, -- degrees / s: slight bank
	LookDrift = 6, -- studs: look point wanders a little
	LobbyWait = 15, -- s max to wait for the lobby to stream in (else the 2D screen stays for the whole load)
	Settle = 0.6, -- s the lobby part count must stay unchanged = "streamed in"
	MinParts = 300, -- lobby BaseParts on the client before we trust it (≈940 in the full lobby, 18.11)
	FadeIn = 0.8, -- s: 2D screen fades into the flyover
	OrbitMin = 5, -- s: the flyover is always at least this long
	StartAt = 0.9, -- real progress at which the camera flies to the player
	Approach = 2.6, -- s: flight to the player
	ApproachLift = 15, ApproachBack = 20, ApproachHigh = 40, -- studs: the flight stays high over the huts, drops in from behind
	Reveal = 0.6, -- fraction of the approach when the character appears (snow puff)
	RevealTime = 0.35, -- s fade-in of the character
	PuffImpact = 40, -- Fx.Land impact (studs/s) for the puff
	ArrivalDist = 12.5, -- studs: Custom camera distance (PlayerModule default zoom)
	ArrivalPitch = 18, -- degrees down at the end
	NoCharacter = 8, -- s after loading with no character → enter anyway
	OverlayFade = 0.4, -- s
}

-- tips (one at a time under the bar) --------------------------------------------------------------------------------
C.TipTime = 4
C.BarSlider = false -- ui-phone v2 (Daniil 12.11): no board riding on the progress bar
-- ui-phone v2 (Daniil 12.11): tips rewritten for the current game (tricks, Hype / Uber, cases, ghost, starts, crashes)
C.Tips = {
	"In the air: A / D to spin, W / S to flip. Press both for off-axis tricks!",
	"Hold SPACE to charge your jump, release to pop off the ramp.",
	"Tricks fill the HYPE meter. Full meter? Press E in the air for an UBER trick!",
	"Hold SHIFT in the air to grab your board - hold longer for more points.",
	"Land straight for a CLEAN landing and keep your combo going.",
	"Wiped out? Every broken bone, flip and tumble pays Cash!",
	"Race your ghost - it replays your best run. Beat it for a new record!",
	"Open cases for new boards. Secret Case: a SECRET board guaranteed within 10 opens!",
	"Unlock new start zones with Cash in the PLAY menu - higher starts, bigger jumps.",
	"Rare boards glow with their own aura on the slope.",
}

-- music -------------------------------------------------------------------------------------------------------------
C.MusicFadeIn = 1.5 -- s up to full volume
C.MusicVolume = 0.4
C.MusicFadeOut = 1.2 -- on entering: lobby music (Audio) takes over

-- screen ------------------------------------------------------------------------------------------------------------
C.DesignHeight = 720 -- UIScale = viewport height / this, clamped
C.ScaleMin, C.ScaleMax = 0.6, 1.4
C.Snowflakes = 40
C.Stars = 16
C.Horizon = 0.84 -- screen fraction: top of the snow ground (rider line)
-- parallax mountain layers, far → near: screen widths per second, peak size range (screen heights), count per screen
C.Layers = {
	{ speed = 0.008, size = { 0.46, 0.64 }, count = 5, base = 0.79, cap = true },
	{ speed = 0.02, size = { 0.30, 0.44 }, count = 6, base = 0.815, cap = true },
	{ speed = 0.045, size = { 0.17, 0.27 }, count = 8, base = 0.84, cap = false },
}
C.GroundSpeed = 0.16 -- screen widths per second (bumps)
C.RiderX = 0.24
C.JumpTime, C.JumpHeight = 0.62, 72 -- s, design px

return C
