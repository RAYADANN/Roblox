--!nonstrict
-- MockData (ui 05.11): every mock value the Hoarcekat stories (ReplicatedStorage.UI.stories) show — one place, like
-- the starter template's reference/MockData. Data only: the screens themselves are the real templates / HUD code.
local MockData = {}

-- lobby HUD (StarterGui.KartLobby): coins, account level, menu badges (Menu.<item>.Badge.Text)
MockData.lobby = {
	coins = 1142,
	level = 15,
	xp = 120,
	xpNeed = 420,
	badges = { Inventory = "2", Shop = "1", Settings = "1", Rewards = "3" },
}

-- shop (StarterGui.KartShop): section ids = Section_<id> in the template, tab order
MockData.shopSections = { "VIP", "Bundles", "Cases", "Coins" } -- VIP = «Game Passes», first (ui-fix 06.11)

-- React windows (ui-react 07.11): PlayerData as PlayerDataSync sends it (context/PlayerDataProvider). Inventory:
-- 3 karts + GoKart (OldTaxi on), 12/24 skills, deck of 4 (full → EQUIP on a skill asks for a slot), 3/8 kill effects.
MockData.player = {
	coins = 1142,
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

-- death screen (StarterGui.KartDeath): states for KartDeathView
MockData.death = {
	countdown = { revenge = true, countdownFrom = 5 }, -- RESPAWN dimmed, "%.3f" counts down (loops)
	ready = { revenge = true, countdownFrom = 0 }, -- bright RESPAWN
	noRevenge = { revenge = false, countdownFrom = 5 }, -- no REVENGE (killer gone / last 3 s), countdown → ready
}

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

-- World.Use mock for the combat HUD (Hud/World.luau). variant: "match" | "lobby" | "podium"
function MockData.hudWorld(variant: string?, now: number)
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
	return {
		attrs = { MatchPhase = phase, MatchEndsAt = now + MockData.matchLeft, BossKart = "Bot_Spark" },
		karts = karts,
		me = MockData.me,
		player = {},
		feed = MockData.feed,
	}
end

return MockData
