# Coder: out-of-map payout (02.11)

Source: `coder-speedbands.md` "For lead" #1; lead rule contracts §34b. No commits, no Play, Workspace/map untouched.

## Cause
- Server paid an out-of-map body by `FlightTracker.lastInsideDepth` = the **last** sample whose downward ray hit `Map.Tunnel`.
- Depth is vertical (`CliffEdge.Y − body.Y`). Fast bodies leave via kicker ramps / ledges: they are first thrown **up** above the tunnel (still "inside" — the ray hits the floor below), depth drops to ~230–315, then they cross the wall. So the last inside sample was the high-in-the-air one, not the 440–740 m the body had reached on the floor. Matches the CSV (paid 231/245/270/315 with stop zones 1–2).
- Ray itself verified in Edit: `Map.Tunnel` floors are hit every 100 studs from z −300 to −3200 (zones 1–6).
- Second hole: body destroyed below `FallenPartsDestroyHeight` → timeout / `onCharacterDied` → `finalize(nil, nil)` with no root → server depth nil, client depth 0, and `endedOutside = false` → paid 0.

## Fix
- `FlightValidator.trackMaxInside(maxInside, depth, inside)` — monotonic max over inside samples (replaces `trackInside`). Tracker field `lastInsideDepth` → `maxInsideDepth`.
- `FlightValidator.outOfMap(depth, flags, maxInside, endedOutside, cap)` → pays `min(maxInside, cap)`, flag `out_of_map`. `cap = FlightValidator.depthCap(flightTime, mapBottom)` (same time/bottom bound as `validate`) — server samples come from a client-owned body, so the time bound stays.
- `RunManager.finalize` (single path for client result, flight timeout and character death): body missing → server depth = last tracker sample; `endedOutside` = last sample outside tunnel. Then, unchanged: ability cap → gate clamp (`reachBottom`) → `payZone` = zone of that depth, capped by the gate rank → stop-zone bonus only for an allowed zone (no bonus abuse).
- In-flight zone unlock (`checkZones`) while outside uses `maxInsideDepth` too.

## Files
- `src/shared/logic/FlightValidator.luau`, `src/server/run/FlightTracker.luau`, `src/server/run/RunManager.luau`
- `tests/DepthValidation.test.luau` — updated out-of-map tests + new: "kicker launch over the wall" (max 452 paid, not last 231; zone Old Mine with real `Balance.Zones`), monotonic max, time/bottom cap.
- Studio (Edit, Source only): all 3 modules synced, byte length + djb2 hash equal to disk (3560 / 4597 / 28811).
- Note: `stylua src tests` also reformatted `src/client/state/StateBridge.luau` (whitespace only, another agent's unformatted edit); not pushed to Studio.

## Test result
- `lune run tests`: 120 passed, 0 failed. `rojo build`: OK. selene: 2 errors / 8 warnings, all pre-existing in other files (DevImageLoader `_G`, Images `Content`, unused vars in vfx).
- Not verified in Play (builder in Studio). Check in the next calibration: an out-of-map run should log `out_of_map` and `вылет из карты — глубина X → Y (наибольшая в тоннеле)`, Y ≈ depth where the body left.

## Contracts
- §34b rule implemented as written; no new keys. §32/§33 "last in-tunnel depth" notes are superseded by §34b (lead may strike them).
