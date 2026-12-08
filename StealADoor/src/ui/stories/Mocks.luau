--!nonstrict
-- Mocks (stories): mock PlayerDataSync / BaseSync packets in the shapes of net.zap (coder-systems v1.1).
local Mocks = {}

function Mocks.player(over)
	local d = {
		cash = 12_480,
		income = 18.6,
		speed = 5_900,
		walkSpeed = 54,
		treadmillLevel = 3,
		speedRate = 19.2,
		trail = "Spark",
		trails = { "Spark" },
		groupReward = false,
		rebirths = 0,
		cashMult = 1,
		slots = 10,
		floors = 1,
		base = 1,
		protectSeconds = 60,
		vip = false,
		speedX2 = false,
		cutscenesSeen = {},
		pending = 0,
	}
	for k, v in over or {} do
		d[k] = v
	end
	return d
end

local function pet(slot, id, level, mutation, robux)
	return { slot = slot, kind = "Pet", pet = id, level = level or 1, mutation = mutation or "None", robux = robux == true, world = nil, door = nil, readyAt = 0, carried = false }
end
local function box(slot, world, door, readyAt)
	return { slot = slot, kind = "Lootbox", pet = "", level = 1, mutation = "None", robux = false, world = world, door = door, readyAt = readyAt, carried = false }
end
Mocks.pet = pet
Mocks.box = box

-- my base: Forest pets (one Gold, one Rainbow), a few rarer ones, two lootboxes
function Mocks.base(now: number, over)
	local b = {
		base = 1,
		ownerId = 1,
		ownerName = "You",
		slots = 10,
		floors = 1,
		protectedUntil = 0,
		ownerInWorld = false,
		items = {
			pet(1, "Hedgehog", 3),
			pet(2, "FoxCub", 1, "Gold"),
			pet(3, "Owlet"),
			pet(4, "WoodDragon", 5, "Rainbow"),
			pet(5, "IceWolf", 2),
			pet(6, "Fennec"),
			pet(7, "Scarab", 1),
			pet(8, "Penguin"),
			box(9, "Forest", "Rare", now + 45),
			box(10, "Ice", "Common", now - 1),
		},
	}
	for k, v in over or {} do
		b[k] = v
	end
	return b
end

return Mocks
