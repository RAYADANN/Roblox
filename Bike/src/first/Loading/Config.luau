--!strict
-- Loading.Config (loading-screen v2 11.11, v3 12.11): every number / text of the loading screen in one place.
-- v2 = light 2D screen (sky gradient + aurora, parallax mountains, snow, a rider hopping bumps), no 3D flyover;
-- the screen closes BY ITSELF when loading is done (no PLAY / SKIP). v1 (flyover) → docs/snapshots/loading_v1.
-- Title is NOT final (Daniil): change GAME_TITLE only here.
local V = Vector3.new

local C = {}

C.GAME_TITLE = "SNOWBOARD UNIVERSE" -- Daniil 12.11: название игры

-- v3 (12.11): look of the screen — "A" poster (bike + aura + sunburst) · "B" universe (planet + orbit rider) ·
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
C.LobbyWait = 5 -- s: Bike этап 0 — сколько ждать workspace.Lobby при StreamingEnabled (лобби может не быть)
-- the map is streamed only around the lobby (where the player appears); the run streams in on its own
C.StreamPoints = { V(0, 4890, 12150) }

-- tips (one at a time under the bar) --------------------------------------------------------------------------------
C.TipTime = 4
C.BarSlider = false -- ui-phone v2 (Daniil 12.11): no bike riding on the progress bar
-- ui-phone v2 (Daniil 12.11): tips rewritten for the current game (tricks, Hype / Uber, cases, ghost, starts, crashes)
C.Tips = {
	"In the air: A / D to spin, W / S to flip. Press both for off-axis tricks!",
	"Hold SPACE to charge your jump, release to pop off the ramp.",
	"Tricks fill the HYPE meter. Full meter? Press E in the air for an UBER trick!",
	"Hold SHIFT in the air to grab your bike - hold longer for more points.",
	"Land straight for a CLEAN landing and keep your combo going.",
	"Wiped out? Every broken bone, flip and tumble pays Cash!",
	"Race your ghost - it replays your best run. Beat it for a new record!",
	"Open cases for new bikes. Secret Case: a SECRET bike guaranteed within 10 opens!",
	"Unlock new start zones with Cash in the PLAY menu - higher starts, bigger jumps.",
	"Rare bikes glow with their own aura on the slope.",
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
