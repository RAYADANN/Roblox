--!nonstrict
-- MockData (ui 05.11): every mock value the Hoarcekat stories (ReplicatedStorage.UI.stories) show — one place, like
-- the starter template's reference/MockData. Data only: the screens themselves are the real templates / HUD code.
local MockData = {}

-- lobby HUD (StarterGui.KartLobby): bucks, account level, menu badges (Menu.<item>.Badge.Text)
MockData.lobby = {
	bucks = 1142,
	level = 15,
	xp = 120,
	xpNeed = 420,
	badges = { Inventory = "2", Shop = "1", Settings = "1", Rewards = "3" },
}

-- shop (StarterGui.KartShop): section ids = Section_<id> in the template, tab order
MockData.shopSections = { "VIP", "Bundles", "Cases", "Bucks" } -- VIP = «Game Passes», first (ui-fix 06.11)

-- React windows (ui-react 07.11): PlayerData as PlayerDataSync sends it (context/PlayerDataProvider). Inventory:
-- 3 karts + GoKart (OldTaxi on), 12/24 skills, deck of 4 (full → EQUIP on a skill asks for a slot), 3/8 kill effects.
MockData.player = {
	bucks = 1142,
	vip = false,
	equippedKart = "OldTaxi",
	ownedKarts = { "PizzaScooter", "OldTaxi", "MiniTank" },
	ownedCards = { "MachineGun", "FrostCannon", "TrampolineMine", "Shotgun", "Rocket", "BowlingBall", "LaserRifle",
		"SkyHammer", "HomingRockets", "ChainLightning", "BlackHole", "SpiritWave" },
	deck = { "MachineGun", "FrostCannon", "HomingRockets", "BlackHole" },
	ownedKillFx = { "ClassicBoom", "CoinBurst", "ThunderStrike" },
	equippedKillFx = "CoinBurst",
	kills = 0,
	matches = 0,
}
MockData.inventoryTabs = { "Karts", "Skills", "KillFx" }
MockData.bucksShopTabs = { "Skills", "KillFx", "Karts" } -- BucksShop tabs (ui-react 07.11); prices / chances: Shared.BucksShopConfig
-- Daily calendar (window DailyRewards, no lobby button): today = day 4, not claimed yet
MockData.daily = { day = 4, claimed = false }
MockData.dailyClaimed = { day = 4, claimed = true }
-- Timed track (window Rewards): 12 minutes played, first slot already claimed → r2 is the one to claim
MockData.playtime = { seconds = 12 * 60, claimed = { "r1" } }

-- death screen (React ui/hud/Death, ui-hud 07.11): my kart Dead, RespawnAt = now + countdownFrom, KilledBy = killer
MockData.death = {
	countdown = { revenge = true, countdownFrom = 5 }, -- RESPAWN dimmed, "%.3f" counts down (loops)
	ready = { revenge = true, countdownFrom = 0 }, -- bright RESPAWN
	noRevenge = { revenge = false, countdownFrom = 5 }, -- no REVENGE (killer gone / last 3 s), countdown → ready
}
MockData.killer = "Bot_Nova"

-- combat HUD: 8 karts (kart attributes the HUD reads), me = "You"
MockData.cardsByRarity = { -- one card id per rarity (Shared.CardConfig) for the card slot
	{ rarity = "Common", card = "MachineGun" },
	{ rarity = "Rare", card = "BowlingBall" },
	{ rarity = "Epic", card = "SkyHammer" },
	{ rarity = "Legendary", card = "SpiritWave" },
	{ rarity = "Mythic", card = "SwordRain" },
}

local KARTS = {
	{ Name = "You", DisplayName = "You", Kills = 7, MatchCoins = 245, Color = Color3.fromRGB(80, 170, 255) },
	{ Name = "Bot_Spark", DisplayName = "Spark", Kills = 11, MatchCoins = 410, Color = Color3.fromRGB(255, 196, 40) },
	{ Name = "Bot_Nova", DisplayName = "Nova", Kills = 9, MatchCoins = 330, Color = Color3.fromRGB(255, 90, 140) },
	{ Name = "Bot_Blaze", DisplayName = "Blaze", Kills = 5, MatchCoins = 190, Color = Color3.fromRGB(255, 120, 40) },
	{ Name = "Bot_Frost", DisplayName = "Frost", Kills = 4, MatchCoins = 150, Color = Color3.fromRGB(120, 230, 255) },
	{ Name = "Bot_Viper", DisplayName = "Viper", Kills = 3, MatchCoins = 120, Color = Color3.fromRGB(110, 220, 90) },
	{ Name = "Bot_Rex", DisplayName = "Rex", Kills = 1, MatchCoins = 60, Color = Color3.fromRGB(180, 110, 255) },
	{ Name = "Bot_Echo", DisplayName = "Echo", Kills = 0, MatchCoins = 25, Color = Color3.fromRGB(200, 200, 210) },
}
MockData.me = "You"
MockData.myKart = { HP = 64, MaxHP = 100, Card = "SpiritWave", GrowthLevel = 2 }
MockData.matchLeft = 154 -- s on the match timer
MockData.feed = { -- newest first
	{ Killer = "You", Victim = "Bot_Frost", Card = "SpiritWave" },
	{ Killer = "Bot_Spark", Victim = "Bot_Rex", Card = "BowlingBall" },
	{ Killer = "Bot_Nova", Victim = "You", Card = "SkyHammer" },
}

-- World.Use mock for the React HUD (Hud/World.luau, ui/hud). variant: "match" | "lobby" | "podium" | "death";
-- death = MockData.death.<state> for "death"
function MockData.hudWorld(variant: string?, now: number, death)
	local karts = {}
	for _, d in KARTS do
		local m = Instance.new("Model")
		m.Name = d.Name
		for k, v in d do
			if k ~= "Name" then
				m:SetAttribute(k, v)
			end
		end
		if d.Name == MockData.me then
			for k, v in MockData.myKart do
				m:SetAttribute(k, v)
			end
		else
			m:SetAttribute("HP", 100)
			m:SetAttribute("MaxHP", 100)
		end
		table.insert(karts, m)
	end
	local phase = variant == "lobby" and "Lobby" or variant == "podium" and "Podium" or "Play"
	if variant == "death" then
		local mine = karts[1]
		mine:SetAttribute("Dead", true)
		mine:SetAttribute("HP", 0)
		mine:SetAttribute("RespawnAt", now + (death and death.countdownFrom or 5))
		if not death or death.revenge then
			mine:SetAttribute("KilledBy", MockData.killer)
		end
	end
	return {
		attrs = { MatchPhase = phase, MatchEndsAt = now + MockData.matchLeft, BossKart = "Bot_Spark" },
		karts = karts,
		me = MockData.me,
		-- InLobby is what the HUD uses to show the lobby tiles. Without it a lobby mock still looks like a match,
		-- because the story karts include "me" and the HUD then hides the menu.
		player = if variant == "lobby" then { InLobby = true } else {},
		feed = MockData.feed,
		lobby = { badges = MockData.lobby.badges, level = { level = MockData.lobby.level, xp = MockData.lobby.xp, need = MockData.lobby.xpNeed } },
		playerData = MockData.player,
	}
end

return MockData
