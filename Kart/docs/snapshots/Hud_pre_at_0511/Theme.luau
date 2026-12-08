--!nonstrict
-- Theme (client, ui): HUD v2 design tokens — colours, text sizes, rarity frames, card/perk display text.
-- Design space = UIScale'd root (see Hud.Layout): every size below is in design px, never raw screen px.
-- Card names/rarity come from Shared.CardConfig (coder-combat) when it exists; FALLBACK below is only for the
-- prototype until it lands (TODO: delete FALLBACK when CardConfig has Name/Rarity/Description for all 9).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local T = {}

T.Font = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular)
T.FontBody = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)

T.Ink = Color3.fromRGB(22, 17, 38) -- every outline
T.Panel = Color3.fromRGB(34, 30, 62)
T.PanelHi = Color3.fromRGB(62, 56, 104)
T.White = Color3.new(1, 1, 1)
T.Muted = Color3.fromRGB(196, 200, 228)
T.Gold = Color3.fromRGB(255, 206, 44)
T.Silver = Color3.fromRGB(206, 222, 240)
T.Bronze = Color3.fromRGB(236, 136, 62)
T.Red = Color3.fromRGB(255, 68, 84)
T.Green = Color3.fromRGB(88, 232, 104)
T.Yellow = Color3.fromRGB(255, 220, 64)
T.Cyan = Color3.fromRGB(80, 214, 255)
T.Coin = Color3.fromRGB(255, 198, 36)
T.CoinDark = Color3.fromRGB(214, 128, 18)
T.Boss = Color3.fromRGB(230, 40, 60)

-- 5 text sizes, no others (design px)
T.Size = { Huge = 72, Big = 48, Mid = 32, Small = 24, Tiny = 18 }
T.Stroke = { Text = 3, Panel = 4 }
T.PlaceColor = { T.Gold, T.Silver, T.Bronze }

-- one rarity palette for the whole game [Решение ui, вопрос к Daniil]
T.RarityOrder = { "Common", "Rare", "Epic", "Legendary", "Mythic" }
T.Rarity = {
	Common = { Color = Color3.fromRGB(182, 194, 214), Name = "Common" },
	Rare = { Color = Color3.fromRGB(56, 152, 255), Name = "Rare" },
	Epic = { Color = Color3.fromRGB(176, 84, 255), Name = "Epic" },
	Legendary = { Color = Color3.fromRGB(255, 178, 28), Name = "Legendary" },
	Mythic = { Color = Color3.fromRGB(255, 56, 120), Name = "Mythic" },
}
local RARITY_ALIAS = { common = "Common", rare = "Rare", epic = "Epic", legendary = "Legendary", mythic = "Mythic" }

T.CardOrder = { "MachineGun", "FrostCannon", "TrampolineMine", "Shotgun", "Rocket", "BarrelBomb", "SpikeTrap",
	"Firework", "BowlingBall", "Turret", "LaserRifle", "SawBoomerang", "SeekerMissile", "TeslaCoil", "SkyHammer",
	"HomingRockets", "ChainLightning", "ShadowClones", "LightningStorm", "SpiritWave", "RubberFist", "BlackHole",
	"MeteorRain", "SwordRain" } -- = CardConfig.Order (v12, all 24)
local FALLBACK = { -- GDD v2 §5, English (game language = English, GDD §0)
	MachineGun = { Name = "Machine Gun", Rarity = "Common", Description = "Burst of 8 auto-aimed bullets" },
	FrostCannon = { Name = "Frost Cannon", Rarity = "Common", Description = "Icy shot: 35 damage and freezes the target for 1.5 s" },
	TrampolineMine = { Name = "Fire Mine", Rarity = "Common", Description = "Drops 3 mines behind: a rival who drives onto one catches fire" },
	BowlingBall = { Name = "Bowling Ball", Rarity = "Rare", Description = "Heavy ball, 2 bounces, hit 3 for a STRIKE" },
	SkyHammer = { Name = "Sky Hammer", Rarity = "Epic", Description = "Locks onto a rival ahead and slams down" },
	Turret = { Name = "Turret", Rarity = "Rare", Description = "Deploys a turret for 8 s that shoots the nearest rival" },
	HomingRockets = { Name = "Rocket Salvo", Rarity = "Epic", Description = "6 homing rockets fly forward and lock onto rivals ahead" },
	BlackHole = { Name = "Hollow Void", Rarity = "Legendary", Description = "A sphere of void flies forward and destroys every rival inside" },
	SpiritWave = { Name = "Spirit Wave", Rarity = "Legendary", Description = "Charges up, then fires a huge energy beam straight ahead" },
	RubberFist = { Name = "Rubber Fist", Rarity = "Legendary", Description = "A giant rubber fist shoots ahead and destroys the first rival" },
	LaserRifle = { Name = "Laser Rifle", Rarity = "Rare", Description = "A laser straight ahead that destroys every rival on the line" },
	SawBoomerang = { Name = "Saw Boomerang", Rarity = "Rare", Description = "A spinning saw that bounces off walls and flies back" },
	Shotgun = { Name = "Shotgun", Rarity = "Common", Description = "A blast of 9 pellets straight ahead at close range" },
	Rocket = { Name = "Rocket", Rarity = "Common", Description = "A big rocket straight ahead that explodes on contact" },
	SeekerMissile = { Name = "Seeker Missile", Rarity = "Rare", Description = "A missile that locks onto a rival ahead and chases them" },
	TeslaCoil = { Name = "Tesla Coil", Rarity = "Rare", Description = "A Tesla coil behind you that zaps the nearest rival for 6 s" },
	BarrelBomb = { Name = "Barrel Bomb", Rarity = "Common", Description = "An explosive barrel behind you that blows up on rivals" },
	SpikeTrap = { Name = "Spike Trap", Rarity = "Common", Description = "A spike trap behind you that destroys the first rival on it" },
	Firework = { Name = "Firework Show", Rarity = "Common", Description = "Fireworks, then mini rockets dive on 4 to 6 rivals" },
	LightningStorm = { Name = "Lightning Storm", Rarity = "Epic", Description = "6 seconds of lightning striking your rivals" },
	ChainLightning = { Name = "Chain Lightning", Rarity = "Epic", Description = "Lightning on the nearest rival ahead that jumps to 2 more" },
	ShadowClones = { Name = "Shadow Clones", Rarity = "Epic", Description = "3 shadow clones chase the nearest rivals ahead" },
	SwordRain = { Name = "Sword Rain", Rarity = "Mythic", Description = "6 seconds of swords falling from golden portals on your rivals" },
	MeteorRain = { Name = "Meteor Rain", Rarity = "Mythic", Description = "6 seconds of meteors on your rivals" },
}

local cardConfig = nil
local function config()
	if cardConfig == nil then
		local shared = ReplicatedStorage:FindFirstChild("Shared")
		local m = shared and shared:FindFirstChild("CardConfig")
		local ok, res = false, nil
		if m then
			ok, res = pcall(require, m)
		end
		cardConfig = ok and type(res) == "table" and res or false
	end
	return cardConfig
end

function T.RarityKey(r: any): string
	if type(r) ~= "string" then
		return "Common"
	end
	if T.Rarity[r] then
		return r
	end
	return RARITY_ALIAS[string.lower(r)] or "Common"
end

-- { Name, Rarity (key), Description, Color } for a card id ("" / nil → nil)
function T.Card(id: string?)
	if not id or id == "" then
		return nil
	end
	local cfg = config()
	local src = cfg and ((cfg.Cards and cfg.Cards[id]) or cfg[id])
	local fb = FALLBACK[id] or { Name = id, Rarity = "Common", Description = "" }
	-- CardConfig text wins only when it is already English (ASCII); TODO(coder-combat): English Name/Description
	local function en(v, default)
		return type(v) == "string" and not v:find("[\128-\255]") and v or default
	end
	local info = {
		Id = id,
		Name = en(type(src) == "table" and src.Name, fb.Name),
		Rarity = T.RarityKey((type(src) == "table" and src.Rarity) or fb.Rarity),
		Description = en(type(src) == "table" and src.Description, fb.Description),
	}
	info.Color = (cfg and cfg.RarityColor and cfg.RarityColor[info.Rarity]) or T.Rarity[info.Rarity].Color
	return info
end

T.ClassName = { Light = "Light", Medium = "Medium", Heavy = "Heavy", Odd = "Odd" }
T.ClassColor = { Light = T.Cyan, Medium = T.Green, Heavy = T.Bronze, Odd = Color3.fromRGB(196, 110, 255) }
T.PerkText = { -- GDD v2 §6
	BoostOnKO = "1.5 s boost after a knockout",
	BoostOnBox = "1 s boost on every item box",
	QuickRespawn = "Respawns 1 s faster with a boost",
	SeeBoss = "Sees the King through walls",
	FirstHitShield = "Shield absorbs the first hit of every life",
	Hover = "Hovers: immune to mines, lava and bumps",
	SpinDrift = "Sharper auto-drift, mini-turbo lasts 2×",
}

return T
