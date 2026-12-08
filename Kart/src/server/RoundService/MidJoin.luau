--!nonstrict
-- MidJoin (server, coder 07.11, Daniil: «нажал PLAY — не ждёт конца матча, игрок занимает место бота»).
-- While the phase is Play, every queued player (Lobby queue, in queue order) replaces one bot right away:
--   the bot is picked as the least noticeable one — dead (already hidden) first, then not KING, then fewest kills;
--   an alive bot leaves with the respawn light column (SwapFlash s), a dead one disappears instantly;
--   the player's kart takes the bot's slot (colour/portrait slot), appears on the freest RespawnPoint through
--   Health.Respawn (invulnerability, respawn FX) and starts from 0 kills / 0 coins (the bot's score is not inherited);
--   the podium payout counts the player as a normal participant (Coins.Payout: own kills, Matches +1, Wins on rank 1).
-- Queued during Intro/Countdown → swapped in on GO. No bots left (8 live players) → stays queued for the next match.
-- UI state: workspace attribute MatchBots = bot karts that can still be replaced (0 outside Intro/Countdown/Play);
-- the PLAY button shows «JOINING…» when queued and MatchBots > 0, «WAITING…» otherwise.
local Players = game:GetService("Players")

local MidJoin = {}
MidJoin.SwapFlash = 0.35 -- s between the bot's flash and its removal (clients read the chassis for the FX)
MidJoin.CharWait = 3 -- s to wait for the player's avatar

local ctx = nil :: any -- { Round, Health, KartService, Lobby, Feed, fx, SpawnPlayer(player, slot) -> Model, BossLevel }
local leaving: { [Model]: boolean } = {}
local busy = false

local function bots(): { Model }
	local out = {}
	for kart, e in ctx.Round.Participants do
		if not e.Player and kart.Parent and not leaving[kart] then
			table.insert(out, kart)
		end
	end
	return out
end

local function score(kart: Model): number
	local s = (kart:GetAttribute("Kills") or 0) * 10
	if ctx.Health.IsAlive(kart) then
		s += 1000 -- dead (hidden, waiting for respawn) = invisible swap
	end
	if (kart:GetAttribute("GrowthLevel") or 0) >= ctx.BossLevel then
		s += 500 -- never take away the KING unless nothing else is left
	end
	return s
end

local function pickBot(): Model?
	local list = bots()
	table.sort(list, function(a, b)
		return score(a) < score(b)
	end)
	return list[1]
end

function MidJoin.Publish()
	local phase = ctx.Round.Phase
	local live = phase == "Intro" or phase == "Countdown" or phase == "Play"
	workspace:SetAttribute("MatchBots", live and #bots() or 0)
end

local function swap(player: Player): boolean
	local bot = pickBot()
	if not bot then
		return false
	end
	local slot = ctx.Round.Participants[bot].Slot
	leaving[bot] = true
	ctx.Lobby.SetInLobby(player, false)
	if ctx.Health.IsAlive(bot) then
		ctx.fx("Respawn", bot) -- short light column = the bot "teleports out"
		task.wait(MidJoin.SwapFlash)
	end
	ctx.Round.Participants[bot] = nil
	leaving[bot] = nil
	ctx.KartService.Despawn(bot)
	local t0 = os.clock()
	while not player.Character and os.clock() - t0 < MidJoin.CharWait do
		task.wait(0.1)
	end
	if player.Parent ~= Players or ctx.Round.Phase ~= "Play" then
		-- left / match ended while swapping: the slot goes back to a bot only in Play (as on PlayerRemoving)
		if ctx.Round.Phase == "Play" then
			ctx.Health.Respawn(ctx.SpawnBot(slot))
		end
		if player.Parent == Players then
			ctx.Lobby.SetInLobby(player, true)
		end
		return true
	end
	local kart = ctx.SpawnPlayer(player, slot)
	ctx.Health.Respawn(kart) -- freest RespawnPoint + Invulnerable + unfrozen + respawn FX
	ctx.Feed.FireAll({ text = ("%s joined the fight!"):format(player.DisplayName) })
	print(("[MidJoin] %s replaced %s (slot %d)"):format(player.Name, bot.Name, slot))
	return true
end

-- queued players → bot seats (Play only). One swap at a time.
function MidJoin.Fill()
	if busy or ctx.Round.Phase ~= "Play" then
		MidJoin.Publish()
		return
	end
	busy = true
	while ctx.Round.Phase == "Play" and ctx.Lobby.QueuedCount() > 0 and pickBot() do
		local p = ctx.Lobby.TakeQueued(1)[1]
		if p then
			local ok, err = pcall(swap, p)
			if not ok then
				warn("[MidJoin] swap failed:", err)
			end
		end
		MidJoin.Publish()
	end
	busy = false
	MidJoin.Publish()
end

function MidJoin.Start(c)
	ctx = c
	ctx.Lobby.OnQueueChanged.Event:Connect(function()
		task.spawn(MidJoin.Fill)
	end)
	ctx.Round.OnPhase.Event:Connect(function()
		task.spawn(MidJoin.Fill) -- GO: players queued during Intro/Countdown take bot seats
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			MidJoin.Fill() -- also catches a bot seat freed by a leaving player
		end
	end)
end

return MidJoin
