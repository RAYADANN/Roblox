-- animator_v1: создаёт ReplicatedStorage.Assets.Anims.* (Animation с загруженными id). Повторный запуск безопасен.
-- Источник анимаций: tools/anim/*.py -> assets/anims/*.rbxmx -> Open Cloud (User 7814861363).
local RS = game:GetService("ReplicatedStorage")
local assets = RS:FindFirstChild("Assets") or Instance.new("Folder", RS)
assets.Name = "Assets"
local anims = assets:FindFirstChild("Anims") or Instance.new("Folder")
anims.Name = "Anims"
anims.Parent = assets
local IDS = {
	ForestSleep = 123778258571699,
	ForestWake = 107175256874222,
	ForestRun = 75490350640806,
	ForestHit = 82591565656210,
	ForestCutscene = 119263246696171,
	ForestIdle = 113514729549159,
	PetHedgehogIdle = 122093160205884,
	PetFoxCubIdle = 121762385503996,
	PetOwletIdle = 82119272858698,
	PetBunnyIdle = 130398879673564,
	PetFlowerDeerIdle = 101608471786218,
	PetWoodDragonIdle = 102118296948020,
	PetCrystalUnicornIdle = 99439722872355,
	PetNeonUnicornIdle = 81325779023915,
	PetCrownDragonIdle = 111427722977667,
	IceWake = 131293713757086,
	IceSleep = 73120586915061,
	IceRun = 132158817413627,
	IceHit = 134117216892587,
	IceIdle = 119227554303828,
	PetPenguinIdle = 87926898032435,
	PetArcticFoxIdle = 140356459091788,
	PetSealPupIdle = 109543134908098,
	PetSnowOwlIdle = 102389553301146,
	PetIceWolfIdle = 78208172668047,
	PetFrostDragonIdle = 112553471452154,
	DesertSleep = 105243945367677,
	DesertWake = 79527662948967,
	DesertRun = 113547891651168,
	DesertHit = 103546207515098,
	DesertIdle = 134664829114470,
	PetFennecIdle = 87288163833968,
	PetScarabIdle = 123297416075286,
	PetCamelCalfIdle = 95313211850408,
	PetSandLizardIdle = 120912010314101,
	PetGoldenCobraIdle = 70977398300530,
	PetSphinxCatIdle = 88738435281217,
}
for name, id in IDS do
	local a = anims:FindFirstChild(name) or Instance.new("Animation")
	a.Name = name
	a.AnimationId = "rbxassetid://" .. id
	a.Parent = anims
end
return "Anims: " .. #anims:GetChildren()
