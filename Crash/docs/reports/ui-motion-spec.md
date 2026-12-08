# UI motion spec (Crash, V2)

Date: 2026-11-01. UI agent. Code: `src/client/ui/v2/Motion.luau` and `Tokens.Motion`.

## References
Sheet: `docs/references/ui_motion_refs.jpg`. Frames from 2026 YouTube videos of Steal A Pet And Ride It! (master style) and Steal An Egg. Older refs: `ui_ref_stud_store`, `ui_ref_beach_shop_settings`.

Still frames show the end state of a motion, not the motion itself. What they show:
- **Gain numbers:** "+33.8", "+$36" and "+1K/step" are big outlined numbers that pop at a larger size, rise and fade.
- **Reward moments:** a confetti / sparkle burst plus a short stamped word ("Ready!", "REBIRTH !!").
- **The paid offer:** x2 Money / x2 Speed "ONLY N R$" is the only element that keeps moving, with a shine and a pulse.
- **Windows:** bright, framed and dense. The stud-store windows open with a pop and a dimmed backdrop; the content scrolls with section headers.

## Why our motion looked cheap
- The same constant sine bob ran on all 8 menu icons, every case model and every title icon. This reads as "floating", not alive.
- Shine bands crawled linearly across a 3.2 s cycle (they were slow and always visible).
- Soft Flipper springs: long, wobbly settles and no sense of weight.
- Windows appeared with no backdrop change. Children and numbers did not react.

## Rules
1. No linear tweens and no free springs. Every motion is a short keyframed tween with a named curve.
2. Enter: fast out with a small overshoot (4–8 %), then a quick settle. Exit: ease-in, about 2× faster than the enter.
3. Idle motion only where it means something:
   - **Main action** (x2 offer, CLAIM, GET): heartbeat + shine sweep.
   - **Badged buttons:** the button wiggles and its badge hops.
   - **Ray bursts:** slow spin.
   Everything else is still.
4. Layer reward moments the VFX way: flash, then rays, then sparkles, then a stamp.
5. Never block input. An animation can always be interrupted.

## Tokens (`Tokens.Motion`)
| Token | Value |
|---|---|
| curves | `outBack` (~8 % overshoot, s=2.2), `outBackSoft` (~4 %, s=1.2), `outCubic`, `outQuart`, `outQuint`, `inCubic`, `inQuad`, `inOutSine` |
| press | squash 0.9 in 0.07 s (outQuad), drop 2 units |
| release (jelly) | 1.06 (0.11 s, outQuad) → 0.985 (0.09 s) → 1 (0.1 s) |
| hover (PC) | scale 1.06 + lift 3 units + deeper contact shadow + gold rim, 0.16 s outBackSoft; out 0.14 s outCubic |
| window open | backdrop dim to 0.45 + camera blur 14 (0.22 s outQuad); window rises 28 units (0.34 s outQuint); scale 0.62 → 1.035 (0.2 s outCubic) → 0.995 → 1 (0.14 s) |
| window title | icon pops 0 → 1.3 → 0.94 → 1 and spins in from −40° (outBack); the title stamps in 1.4 → 1 (0.14 s inQuad) → 1.04 → 1, starting at 0.1 s |
| window close | wind-up 1.03 (0.05 s) → 0.78 (0.11 s inCubic); dim / blur out 0.16 s |
| children | start at 0.1 s, staggered by 35 ms. Pop 0 → 1.08 (0.18 s outCubic) → 1 (0.12 s); cards also land from −6° (outBack) |
| tab switch | active tab lifts 4 units and scales 1.04 (0.22 s outBackSoft); the content re-mounts and its cards stagger in |
| HUD clusters | out 0.18 s inCubic; back in 0.34 s outBackSoft, menu first, offer and settings 70 ms later |
| number ticker | 0.6 s outQuart count, then a punch 1 → 1.16 → 0.98 → 1, and a "+$X" pops (0 → 1.3 → 1) and rises 30 units with a fade over 0.9 s |
| shine | one inOutSine sweep of 0.55 s every 2.8 s (the rest of the time no band is visible) |
| heartbeat | two beats (+6 %, +3 %) at the start of each shine cycle |
| wiggle / hop | badged buttons: a 0.5 s decaying wiggle every 4.2 s; badge: a 6-unit hop every 3.4 s |
| reward burst | 0.7 s: flash glow → ray burst that grows ×2 and fades → 8 sparkles that fly out and blink |
| stamp | 1.8 → 1 (0.14 s inQuad), then a 4-step 6-unit shake (CLAIMED, padlock, reveal tags) |
| toggle / segment | knob or highlight slides 0.18–0.22 s outBackSoft; the slider knob grows to 1.18 while dragged |
| LUCKY fill | grows to the new value over 0.45 s outCubic. "Ready" state = heartbeat + rainbow |

## API (`v2/Motion.luau`)
- `useValue(v)` → `(binding, anim)`, with `anim.play(keys, delay, onDone)`, `anim.to(target, dur, ease, delay)` and `anim.set(v)`.
- `usePress{onClick, hoverScale}` → `{scale, lift, hover, events}`.
- `useAppear(delay, keys?)`.
- `release(rest)`.
- `ClosingContext` / `useClosing()`: exit animations through `AppV2.WindowPresence`.
- `useBlur(active)`.
- Idle helpers that use the shared clock: `shine`, `heartbeat`, `wiggle`, `hop`, `spin`, `twinkle`.
- `useSpring.luau` is now a shim over these tweens (the old screens keep their API, so no screen has a free spring any more).
- `Motion.freezeAt` (preview only) shows every animation frozen at t seconds, for frame captures.
