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

-- ============================================================================================================
-- AnimeTycoon style (Daniil's approved UI, 05.11): tokens copied 1:1 from AnimeTycoon src/client/ui/theme.luau,
-- hud/tokens.luau, shop/tokens.luau, hud/assets.luau, shop/assets.luau, motion/MotionPresets.luau,
-- util/ViewportLayout.luau. The HUD uses only T.AT.*; the old keys above stay for the dev menu.
-- ============================================================================================================
local AT = {}
T.AT = AT

AT.Colors = {
	bg1 = Color3.fromRGB(8, 10, 18),
	bg2 = Color3.fromRGB(14, 17, 30),
	bg3 = Color3.fromRGB(22, 26, 44),
	bg4 = Color3.fromRGB(30, 36, 58),
	bgChip = Color3.fromRGB(16, 20, 36),
	dockBg = Color3.fromRGB(11, 13, 24),
	dockBorder = Color3.fromRGB(38, 46, 74),
	primary = Color3.fromRGB(82, 126, 255),
	primaryHi = Color3.fromRGB(112, 154, 255),
	gold = Color3.fromRGB(255, 212, 38),
	goldHi = Color3.fromRGB(255, 238, 130),
	sell = Color3.fromRGB(44, 210, 108),
	sellHi = Color3.fromRGB(70, 238, 136),
	panelBg = Color3.fromRGB(18, 22, 38),
	panelBody = Color3.fromRGB(22, 26, 44),
	textMain = Color3.fromRGB(228, 234, 255),
	textSub = Color3.fromRGB(148, 158, 195),
	textMuted = Color3.fromRGB(76, 88, 120),
	white = Color3.fromRGB(255, 255, 255),
	black = Color3.fromRGB(0, 0, 0),
	btnBg = Color3.fromRGB(36, 42, 68),
	error = Color3.fromRGB(255, 100, 80),
	success = Color3.fromRGB(80, 220, 120),
	-- place colours on the stud tiles (AnimeTycoon gold + neutral silver / bronze in the same saturation)
	silver = Color3.fromRGB(196, 206, 226),
	bronze = Color3.fromRGB(226, 136, 70),
}

-- HUD text (hud/tokens + shop/tokens): FredokaOne, white, pure black outline, money = green + dark green outline
AT.Hud = {
	titleWhite = Color3.fromRGB(255, 255, 255),
	titleShadow = Color3.fromRGB(0, 0, 0),
	moneyGreen = Color3.fromRGB(0, 255, 0),
	moneyStroke = Color3.fromRGB(0, 43, 0),
	attentionGlow = Color3.fromRGB(255, 230, 90),
	valueYellow = Color3.fromRGB(255, 220, 40),
	saleRed = Color3.fromRGB(255, 60, 60),
	badgeRed = Color3.fromRGB(255, 40, 40),
	windowBg = Color3.fromRGB(0, 0, 0),
	windowBgTransparency = 0.5,
	strokeShare = 0.09, -- text outline = 9 % of the text size (AnimeTycoon ScaledSize 0.1 on FredokaOne)
	shadowShare = 0.08, -- title drop shadow offset (ShopHeader Shadow text)
}

AT.Font = {
	hud = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Regular),
	title = Font.fromEnum(Enum.Font.GothamBold),
	body = Font.fromEnum(Enum.Font.GothamMedium),
	heavy = Font.fromEnum(Enum.Font.GothamBlack),
}

AT.Radius = { panel = 14, chip = 10, btn = 10, navBtn = 12, stud = 6 }
AT.Stroke = { thin = 1, medium = 1.5, thick = 2, tile = 2.5 }
-- 5 text sizes in design px (720p base), no others
AT.Text = { Huge = 56, Big = 36, Mid = 26, Small = 20, Tiny = 16 }

-- Daniil's own uploaded AnimeTycoon assets (+ free Toolbox studs / crown already used in Kart). Nothing new uploaded.
AT.Assets = {
	moneyIcon = "rbxassetid://139435282900609",
	titleBar = "rbxassetid://100141522068671", -- purple stud window header
	close = "rbxassetid://92496407132733",
	buttonFace = "rbxassetid://102417950500083", -- blue stud button
	buyMoney = "rbxassetid://109524873347335", -- green stud button
	buyYellow = "rbxassetid://89398273168867",
	buyPink = "rbxassetid://132915901456242",
	giftBtn = "rbxassetid://81775488825229", -- purple stud tile
	moneyBg = "rbxassetid://94166043231724",
	studs = "rbxassetid://6927295847", -- tileable stud texture (Kart sample, free) for stud tiles in any colour
	crown = "rbxassetid://11322089611", -- «Crown Icon», EgizianoEG (Toolbox, free)
}

-- MotionPresets
AT.Motion = {
	HOVER_SCALE = 1.06,
	PRESS_SCALE = 0.94,
	POP_PEAK = 1.14,
	HOVER = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	FADE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	MODAL_IN = TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	MODAL_OUT = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	POP = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	SLIDE = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	ATTENTION = { pulse = 0.12, speed = 4.2, wobbleDeg = 7 }, -- HudIcon attention
	SWAY = { periodSec = 2.6, amplitudeDeg = 3.5 }, -- BoostOffers sway
}

-- ViewportLayout: design space 1280×720, one uniform scale, tier decides structure only
AT.Layout = {
	REF_W = 1280,
	REF_H = 720,
	PHONE_MAX = 520,
	TABLET_MAX = 900,
	TIER = {
		phone = { mult = 1.28, min = 0.86, max = 1.06 },
		tablet = { mult = 1.10, min = 0.84, max = 1.10 },
		desktop = { mult = 0.95, min = 1.0, max = 1.25 },
	},
}

function AT.tier(vp: Vector2): string
	local short = math.min(vp.X, vp.Y)
	if short < 420 or vp.X < AT.Layout.PHONE_MAX then
		return "phone"
	elseif short < 580 or vp.X < AT.Layout.TABLET_MAX then
		return "tablet"
	end
	return "desktop"
end

function AT.uiScale(vp: Vector2): (number, string)
	local tier = AT.tier(vp)
	local cfg = AT.Layout.TIER[tier]
	local uniform = math.min(math.max(160, vp.X) / AT.Layout.REF_W, math.max(160, vp.Y) / AT.Layout.REF_H)
	return math.clamp(uniform * cfg.mult, cfg.min, cfg.max), tier
end

-- ============================================================================================================
-- Shop-video palette (Daniil 05.11: «цветовая гамма как в видео магазина → весь UI»). The HUD keeps its
-- AnimeTycoon layout and builders; only the colours / outlines / motion below now come from Shared.UiTheme.
-- ============================================================================================================
local UiTheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiTheme"))
T.UiTheme = UiTheme
do
	local C, S, B, M = UiTheme.Color, UiTheme.Section, UiTheme.Button, UiTheme.Motion
	local AC, AH = AT.Colors, AT.Hud
	AC.bg1 = C.InkDeep
	AC.bg2 = C.InkDeep
	AC.bg3 = C.Panel -- feed rows, HP track
	AC.bg4 = S.Blue.Card[2] -- stud rings (portraits, card slot): blue → purple of «Bundles»
	AC.bgChip = C.Panel
	AC.dockBorder = C.Edge -- chip rim: white, AT.EdgeT transparent (like the shop pill rim)
	AC.primary = C.White -- my portrait rim = the shop's white hover edge
	AC.primaryHi = S.Blue.Header
	AC.gold = C.Gold
	AC.sell = B.Buy.Fill[1]
	AC.sellHi = B.Buy.Light
	AC.bronze = S.Orange.Card[3]
	AH.titleShadow = C.Ink -- every text / tile outline
	AH.saleRed = C.Red
	AH.badgeRed = B.Close.Fill[2]
	AH.moneyGreen = S.Green.Card[1]
	AH.moneyGreen2 = S.Green.Card[2]
	AH.moneyStroke = S.Green.Outline
	AT.EdgeT = UiTheme.Alpha.Edge
	AT.TimerPill = S.Blue.Pill -- timer plate = the active shop tab pill
	AT.Assets.studs = UiTheme.Assets.Dots -- Daniil's dot/stud tile (4×4 studs per tile → TileSize ×4)
	AT.StudTileK = 4
	AT.Motion.HOVER_SCALE = M.HoverScale
	AT.Motion.PRESS_SCALE = M.PressScale
	AT.Motion.HOVER = TweenInfo.new(M.HoverTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	AT.Motion.PRESS = TweenInfo.new(M.ReleaseTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	AT.Motion.MODAL_IN = TweenInfo.new(M.OpenTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	AT.Motion.MODAL_OUT = TweenInfo.new(M.CloseTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

return T
