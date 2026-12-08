# Collapse

Steal an Egg + zone collapse. Built on **roblox-starter** stack/rules.

## Setup

```powershell
rokit install
wally install
zap net.zap
rojo serve
```

Connect the Rojo plugin to this serve — you must see `ReplicatedStorage.Packages`.

## Checks

```powershell
stylua src tests
selene src tests
lune run tests
rojo build -o build.rbxlx
```

## Client UI

On join: loading screen preloads HUD/SFX, `GameAssets` meshes, then server `WarmZones` (`RequestStreamAroundAsync` along the player's lane) + streamed zone MeshParts — cuts first-join hitch with StreamingEnabled. Phones lock to landscape (`LandscapeSensor`).
AnimeTycoon React HUD mounts after that (`GameRoot` → `HudShell`: left Shop / Index, right Rewards / Inventory).
Economy is wired: pen $/s → coins, treadmill/pen buys, timed rewards, offline, Robux receipts (`EconomyManager` + Zap). Set remaining Collapse `ProductIds` (SpeedDouble / VIP / SpeedPacks / TreadmillSkip2..15) in Creator Hub — see `docs/BACKLOG.md`.
Egg hatch reveal stays Collapse-specific (`EggHatchReveal` + `HatchMutation*`).

## Plots (Base1–4)

`BaseClaimManager` assigns each joiner a free `Workspace.BaseN` (`OwnerUserId` / `OwnerName` on the plot, `BaseName` on the Player) and teleports them onto that plot’s `Respawn` part. EggPlace / Upgrade / HatchedHeroes resolve to that plot. Steal arena: each Base has its own `Zones`; steal collapses **only that lane**.

## Tunnel eggs

Each zone has **3 nests** under `Zones.ZoneN.Env`. Eggs clone from `ReplicatedStorage.GameAssets.Eggs/<zone>/{Base,Soft,Deep,Warm,Cool}` (random unique looks per rebuild). Steal empties that nest until the **5 min** tunnel refresh; death while carrying (incl. Baseplate touch) respawns that nest’s egg. Remaining nest eggs fall with the collapse. Nest ids are `lane_zone_slot`.

Authoring preview: `Workspace.EggTemplateRow` — all 25 variants in one row, shared rest orientation (`90°` pitch).

## Docs

- `AGENTS.md` — for Cursor
- `docs/` — architecture, MVP, backlog
- `.cursor/rules/` — always-on project rules
