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
C.VARIANT = "A"
C.BeatBPM = 128 -- variant C: title punch / flash / shake / equalizer tempo

-- timings ---------------------------------------------------------------------------------------------------------
C.MinTime = 2.5 -- s: the screen never closes faster
C.Timeout = 20 -- s: after this we let the player in even if some assets are still loading
C.FullHold = 0.25 -- s the bar stays at 100 % before the fade
C.FadeTime = 0.5 -- s fade of the whole screen into the lobby
C.SoftCap, C.SoftTime = 0.85, 6 -- bar floor = SoftCap·(1 − e^(−t/SoftTime)) while big packs load in bursts
C.Workers = 6 -- parallel PreloadAsync calls
C.ImageBatch = 8 -- image ids per PreloadAsync call
C.SoundBatch = 4
C.StreamTimeout = 6 -- s per RequestStreamAroundAsync point
-- the map is streamed only around the lobby (where the player appears); the run streams in on its own
C.StreamPoints = { V(0, 4890, 12150) }

-- tips (one at a time under the bar) --------------------------------------------------------------------------------
C.TipTime = 4
C.Tips = {
	"Lean forward to go faster - lean too far and you wipe out!",
	"Keep the balance needle in the green zone to stay on your board.",
	"Tricks fill the HYPE meter. Full meter = UBER trick!",
	"Chain two UBER tricks in one jump for a x1.5 bonus.",
	"Hold TUCK on long straights for more speed.",
	"Wiping out is not the end: every broken bone pays Cash!",
	"Beat your ghost - it is your own best run.",
	"Secret Case: every 10th opening guarantees a SECRET board.",
	"Rare boards glow with their own aura on the slope.",
	"Grab a pickup BOOST before a big ramp for huge air.",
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
