--!strict
-- Loading.Config (loading-screen, 11.11): every number / text of the loading screen in one place.
-- Title is NOT final (Daniil): change GAME_TITLE only here.
local V = Vector3.new

local C = {}

C.GAME_TITLE = "SNOWBOARD"

-- timings ---------------------------------------------------------------------------------------------------------
C.MinTime = 4 -- s: the screen never closes faster (the flyover must get going)
C.Timeout = 25 -- s: after this we let the player in even if some assets are still loading
C.SoftCap, C.SoftTime = 0.85, 7 -- bar floor = SoftCap·(1 − e^(−t/SoftTime)) while big packs load in bursts
C.Workers = 6 -- parallel PreloadAsync calls
C.ImageBatch = 8 -- image ids per PreloadAsync call
C.SoundBatch = 4
C.CharacterWait = 8 -- s to wait for the own character (ghost rider is its copy); none → ghost on a mannequin-less board
C.StreamTimeout = 6 -- s per RequestStreamAroundAsync point
C.RevealMax = 7 -- s: the opaque backdrop fades out when the map is streamed or after this

-- tips (ticker under the bar) -----------------------------------------------------------------------------------------
C.TipTime = 4.5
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

-- music / sfx -------------------------------------------------------------------------------------------------------
C.MusicFadeIn = 4 -- s up to full volume
C.MusicVolume = 0.45
C.MusicFadeOut = 1.4 -- on PLAY: lobby music (Audio) takes over
C.WindVolume = 0.18

-- cutscene (map PEAK = workspace.Mountain.Zone1) --------------------------------------------------------------------
C.Zone = "Zone1"
C.Loop = 14 -- s, one flyover; repeats while the player waits
C.GhostBoard = "Celestial" -- Mythic, its aura is the "rare board" moment of the flyover; falls back to any board
C.GhostStart = 2.8 -- s into the loop the ghost pushes off
C.GhostSpeed = 3.2 -- track nodes per second (~50 studs apart → ~160 studs/s)
C.GhostColor = Color3.fromRGB(150, 210, 255)
C.GhostTransparency = 0.35
C.NodeGroundDrop = 1 -- fallback ground = node.Y - this when the terrain under the node is not streamed yet
-- jumps along the track (node index s0 → s1): height, trick = "Backflip" | "Spin" | "Cork"
C.Jumps = {
	{ s0 = 10.2, s1 = 13.2, h = 34, trick = "Backflip" }, -- Kicker_S at node 10
	{ s0 = 16.9, s1 = 20.3, h = 42, trick = "Cork" }, -- Kicker_M between nodes 16–17
	{ s0 = 27.0, s1 = 29.6, h = 26, trick = "Spin" }, -- Kicker_M near node 27
}
-- shot A: drop from the sky over the lobby to the start (cubic Bezier) + where it looks
C.SkyPath = { V(320, 5320, 12700), V(200, 5080, 12470), V(70, 4935, 12200), V(18, 4850, 12090) }
C.SkyLook = { V(0, 4890, 12200), V(0, 4800, 12010) }
C.SkyEnd = 3.4 -- s: hand-over to the chase camera
C.ChaseBlend = 0.8
C.ChaseBack, C.ChaseUp, C.ChaseSide = 26, 15, 7
C.ChaseLookAhead = 22
C.HeroStart = 10.8 -- s: crane shot looking back up to the peak
C.HeroSide, C.HeroUp = 46, 22
C.PeakLook = V(0, 4905, 12200)
C.FovBase, C.FovSpeed = 62, 12
C.LoopDip = 0.35 -- s white dip at the loop seam
-- points streamed in before the flyover (StreamingEnabled): lobby, mid-run, end of the run
C.StreamPoints = { V(0, 4890, 12150), V(55, 4480, 11240), V(-20, 4120, 10540) }
-- fallback track (Zone1 TrackNodes 1..40, 11.11) if the nodes are not streamed in
C.FallbackNodes = {
	V(0,4809,12032), V(7,4745,11978), V(13,4726,11930), V(20,4714,11882), V(26,4699,11828), V(32,4684,11780),
	V(37,4669,11733), V(43,4652,11679), V(48,4635,11631), V(52,4618,11583), V(55,4600,11535), V(58,4579,11481),
	V(60,4560,11433), V(62,4538,11380), V(62,4518,11332), V(62,4497,11284), V(60,4473,11230), V(57,4451,11183),
	V(54,4429,11135), V(49,4402,11081), V(44,4378,11033), V(39,4353,10986), V(32,4327,10932), V(26,4302,10884),
	V(19,4277,10837), V(11,4249,10783), V(4,4222,10735), V(-2,4197,10688), V(-10,4166,10634), V(-16,4140,10586),
	V(-22,4114,10539), V(-28,4084,10485), V(-32,4058,10437), V(-36,4031,10390), V(-40,4001,10336), V(-42,3974,10288),
	V(-43,3948,10240), V(-43,3918,10186), V(-43,3892,10138), V(-42,3866,10090),
}

-- screen ------------------------------------------------------------------------------------------------------------
C.DesignHeight = 720 -- UIScale = viewport height / this, clamped
C.ScaleMin, C.ScaleMax = 0.6, 1.4
C.Snowflakes = 46

return C
