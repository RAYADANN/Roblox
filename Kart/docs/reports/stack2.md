# Stack stage 2 — network on Zap (coder, 05.11)

Network is fully on Zap 0.6.29 (`net.zap` → `src/server/net/NetServer.luau`, `src/client/net/NetClient.luau`).
Generated files match a fresh `zap` regeneration byte for byte — nothing to regenerate. No `ReplicatedStorage.Remotes`
lookups are left in `src/`.

## Event table (18)

| Event | Direction | Reliability | Who sends → who listens |
|---|---|---|---|
| PlayerDataSync | S→C | Reliable | PlayerData → PlayerState |
| KartState | C→S | Reliable | KartClient → KartService |
| KartFx | C→S | Unreliable | KartClient → KartService |
| KartFell | C→S | Reliable | KartClient → KartService |
| KartFxOut | S→C (all except owner) | Unreliable | KartService → KartClient |
| KartCommand | S→C | Reliable | KartService → KartClient |
| UseItem | C→S | Reliable | ItemClient → ItemService |
| ItemRoll | S→C | Reliable | ItemService → ItemClient |
| Knock | S→C | Reliable | Motion.SendKnock → ItemClient |
| Hit | S→all | Reliable | Health → ItemClient |
| Feed | S→all | Reliable | Health / Growth / ItemService / RoundService → ItemClient |
| RoundState | S→all | Reliable | RoundService → clients |
| RespawnRequest | C→S | Reliable | KartDeath → Health |
| RevengeTest | C→S | Reliable | KartDeath → Monetization (Studio only) |
| SetDeck | C→S | Reliable | DevMenu → ItemService (Studio only) |
| SetCar | C→S | Reliable | DevMenu → KartBoot (Studio only) |
| FxRelay | S→all | Reliable | Shared/Fx |
| FxRelayFast | S→all | Unreliable | Shared/Fx |

## Done in this pass

- Snapshots before edits: `docs/snapshots/stack2b_0511/` (KartLobby.client.luau, CombatBoot.server.luau, ShotPredict.luau).
- `src/client/KartLobby.client.luau`: removed `ReplicatedStorage` / `remotes` and the dead `Remotes.JoinMatch` branch.
  PLAY now only prints `[Lobby] PLAY pressed — JoinMatch event not made yet` (TODO: Zap JoinMatch event when the
  lobby → match flow is made). Header (line 9) and kill-feed comments now say Zap. UI look untouched.
- Stale comments fixed: `src/server/CombatBoot.server.luau:2` (KartService hooks the Zap kart events),
  `src/client/ItemClient/ShotPredict.luau:15` (`Net.UseItem.Fire`).
- `docs/contracts.md` not touched (lead updates it).

## Studio check (1 Play, ~2 min of short probes, 8 bots in the round)

| Check | Result |
|---|---|
| Shot (UseItem C→S) | OK — client `UseItem.Fire({action="Forward"})` → server used BowlingBall, the ball replicated to the client; bots fire and hit all round |
| Hit + damage | OK — `[Card] … used`, HP drops, `[Round] KO …` lines, Hit events |
| KO → kill feed row | OK — CombatHud.Root.Play.Feed got a row with my name (Zap Feed) |
| +25 coins (MatchCoins) | OK — my KO on Bot_2: MatchCoins 0 → 25 |
| Death screen + RESPAWN | OK — KartDeath shows in 0.4 s, RESPAWN dimmed with countdown, then bright; RespawnRequest → respawned before the 5 s auto respawn, screen hides |
| REVENGE test (Studio) | OK — RevengeTest → `[Shop] Studio test REVENGE`, me respawned, killer Bot_4 KO'd (`KO Bot_4 by … (Revenge)`) |
| PlayerDataSync → PlayerState | OK — server Fire(coins=123, kills=1) arrived in PlayerState.Get() on the client. The initial sync on join cannot be read from outside (plugin `require` gets its own module copy), so the check used a copy of NetServer/PlayerState over the same remote |
| Shop opens | OK — `PlayerGui.KartShop.Open:Fire()` → Window.Visible = true |
| Output errors | None from our scripts. Only foreign asset / sound access messages and the Studio DataStore message (ProfileStore MOCK) |

Lobby PLAY itself was not pressed (lobby is shown only with MatchPhase "Lobby" / InLobby / LobbyPreview); the
source synced to Studio by Rojo has no `Remotes` reference.

## Risk: FxRelayFast

- Its arguments are `unknown` in `net.zap`: Zap does not check the shape, it serializes any Luau value. A wrong or
  huge payload is not caught at compile time.
- It is Unreliable: a Roblox UnreliableRemoteEvent payload over ~900–1000 bytes (limit 1000, Zap overhead ~2 bytes →
  998 for us) is **dropped silently**, no error. Today only small data goes through it (short names, a few numbers,
  Vector3), so it is fine.
- Rule: anything that can grow (lists of targets, strings, tables) goes through FxRelay (Reliable), not FxRelayFast.
  Later: give FxRelayFast a typed struct in net.zap instead of `unknown`.

## How Daniil checks it in 1 minute

1. Play in Studio. Drive, press fire: the shot flies, bots get hit.
2. Get knocked out (or knock someone out): a kill-feed row appears; your KO gives +25 coins.
3. On death: death screen, RESPAWN goes bright after the countdown, press it — you come back. REVENGE (Studio, free) kills your killer.
4. Open the shop from the lobby Shop button or set workspace attribute ShopPreview = true.
5. Output: no red lines from our scripts (asset access messages are not ours).
