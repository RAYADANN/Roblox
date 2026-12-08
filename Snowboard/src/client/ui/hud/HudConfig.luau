--!strict
-- HudConfig (ui v13, 17.11, Daniil): switches for ride HUD pieces. Code stays — only the flag decides.
return {
	-- the FWD/BACK balance gauge at the bottom centre of the ride HUD (RideHud.Balance). Daniil 17.11: hidden.
	ShowBalanceGauge = false,
	-- crash screen (phase Crashed, REVIVE offer): ride stats (progress, speed, STYLE, combo, cash, bones, quests).
	-- Daniil 17.11: only REVIVE / NO THANKS / timer bar stay.
	-- ui v14 (19.11, Daniil): true — everything stays on the crash screen except the bottom block (CrashHidesBottom).
	CrashShowsStats = true,
	-- slide away the bottom block (speed / stance / tuck / key hints) on the crash screen: it overlaps REVIVE.
	CrashHidesBottom = true,
	-- the «KEEP RIDING FROM HERE?» line over the REVIVE button. Daniil 17.11: only buttons + timer.
	ReviveTitle = false,
}
