--!strict
-- KillFxConfig (shared, coder 06.11): kill effects (cosmetic, played on the victim's wreck when the owner gets a KO).
-- 8 PLACEHOLDERS from the inventory mock (ui-inv 06.11, docs/reports/ui_inventory.md) — names / rarities / texts wait
-- for Daniil; the effects themselves are a vfx task (nothing plays yet: Player attribute KillFx only stores the choice).
-- PlayerData.OwnedKillFx keys = these ids. Default is always owned (like KartConfig.DefaultCar) and is not stored.
local KillFxConfig = {}

KillFxConfig.Default = "ClassicBoom"

-- display order = inventory order
KillFxConfig.List = {
	{ id = "ClassicBoom", name = "Classic Boom", rarity = "Common", desc = "A big cartoon explosion with smoke rings" },
	{ id = "ConfettiPop", name = "Confetti Pop", rarity = "Common", desc = "The wreck bursts into party confetti" },
	{ id = "CoinBurst", name = "Coin Burst", rarity = "Rare", desc = "A fountain of gold coins flies out of the wreck" },
	{ id = "IceShatter", name = "Ice Shatter", rarity = "Rare", desc = "The car freezes and shatters into ice shards" },
	{ id = "ThunderStrike", name = "Thunder Strike", rarity = "Epic", desc = "A lightning bolt hits the wreck from the sky" },
	{ id = "GhostRise", name = "Ghost Rise", rarity = "Epic", desc = "A ghost of the car floats up and fades away" },
	{ id = "DragonFlame", name = "Dragon Flame", rarity = "Legendary", desc = "A dragon of fire swallows the wreck" },
	{ id = "GalaxyRift", name = "Galaxy Rift", rarity = "Mythic", desc = "Space tears open and pulls the wreck into the stars" },
}

-- id → entry
KillFxConfig.ById = {} :: { [string]: any }
for _, fx in KillFxConfig.List do
	KillFxConfig.ById[fx.id] = fx
end

return KillFxConfig
