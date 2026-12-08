--!nonstrict
-- Persona (server, ui-hud2 07.11, Daniil: «every participant has an avatar, bots too — it must feel like real
-- players»). Each bot kart gets, once per match:
--   * a plausible Roblox-style nickname → kart attribute DisplayName (overrides ItemConfig.Bot.Names);
--   * a random HumanoidDescription (skin tone + free Roblox-made catalog hair / shirt / pants, sometimes a cap or
--     glasses — ids checked in Studio 07.11 via AvatarEditorService:SearchCatalog, creator Roblox, price 0). NOT
--     somebody's real account. Built once into a stripped model ReplicatedStorage.BotFaces.<id> (head, upper torso
--     and arms, accessories, clothes, the description) → kart attribute BotFace = <id>. The client (ui/hud/BotFace)
--     renders that head in the portraits like a HeadShot.
-- Personas live for one match (kart names Bot_1.. are reused): cleared on MatchPhase Lobby (Persona.Clear).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Persona = {}

local SKIN = {
	Color3.fromRGB(255, 220, 190), Color3.fromRGB(245, 205, 165), Color3.fromRGB(234, 184, 146), Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(175, 115, 80), Color3.fromRGB(124, 82, 56), Color3.fromRGB(90, 60, 42), Color3.fromRGB(253, 234, 141),
}
local HAIR = { -- free, Roblox-made (HairAccessory)
	1103003368, 2956239660, 451221329, 63690008, 451220849, 9243992729, 9244021842, 3814474927, 376524487, 376526888,
	9174355709, 7193442167, 7193448258, 3814476174, 7193386173, 9244095135, 9174354743, 9244038785, 6993754725, 9244089488,
}
local HAT = { 417457461, 607702162, 2646473721, 48474313 } -- free Roblox caps / visor (sometimes)
local GLASSES = { 376527500, 376526673 } -- free Roblox shades (sometimes)
local SHIRT = { 607785314, 3670737444, 398633584, 144076358, 382538059, 398635081, 398634295, 4047886060, 4047884939, 4047884046, 144076436, 382537702 }
local PANTS = { 398633812, 398635338, 398634487, 144076760, 382538503, 382537569, 382537950 }

-- nicknames: how kids really name themselves on Roblox (word + digits / xX..Xx / Its.. / two words / lil_..)
local WORDS = {
	"Shadow", "Toxic", "Pixel", "Blaze", "Frosty", "Ninja", "Turbo", "Ghost", "Noob", "Cookie", "Dino", "Taco", "Panda",
	"Storm", "Sniper", "Wolf", "Kitty", "Bacon", "Lava", "Rocket", "Zero", "Nova", "Venom", "Mango", "Drift", "Speedy",
	"Lucky", "Crazy", "Epic", "Sugar", "Bubble", "Moon", "Fox", "Raptor", "Tiger", "Slime", "Cyber", "Hyper", "Buggy",
}
local NAMES = { "Max", "Leo", "Mia", "Liam", "Zoe", "Alex", "Sam", "Noah", "Emma", "Ben", "Kai", "Lily", "Jake", "Ava", "Ryan", "Ella" }
local SUFFIX = { "Pro", "YT", "Gamer", "King", "Queen", "Master", "TTV", "XD", "Boy", "Girl", "Plays", "Kid" }

local rng = Random.new()
local function pick(t)
	return t[rng:NextInteger(1, #t)]
end

local function nickname(): string
	local r = rng:NextInteger(1, 8)
	if r == 1 then
		return "xX" .. pick(WORDS) .. "Xx"
	elseif r == 2 then
		return pick(WORDS) .. pick(WORDS) .. rng:NextInteger(1, 999)
	elseif r == 3 then
		return "Its" .. pick(NAMES) .. rng:NextInteger(10, 99)
	elseif r == 4 then
		return pick(NAMES) .. "_" .. rng:NextInteger(2008, 2016)
	elseif r == 5 then
		return "lil_" .. string.lower(pick(WORDS))
	elseif r == 6 then
		return pick(WORDS) .. pick(SUFFIX)
	elseif r == 7 then
		return string.lower(pick(WORDS)) .. "_" .. string.lower(pick(WORDS)) .. rng:NextInteger(1, 99)
	end
	return pick(NAMES) .. pick(WORDS) .. rng:NextInteger(100, 9999)
end

local function description(): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	local skin = pick(SKIN)
	d.HeadColor, d.TorsoColor = skin, skin
	d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin
	local hat = rng:NextNumber() < 0.25
	d.HairAccessory = hat and "" or tostring(pick(HAIR))
	d.HatAccessory = hat and tostring(pick(HAT)) or ""
	d.FaceAccessory = rng:NextNumber() < 0.15 and tostring(pick(GLASSES)) or ""
	d.Shirt = pick(SHIRT)
	d.Pants = pick(PANTS)
	return d
end

local KEEP = { Head = true, UpperTorso = true, LeftUpperArm = true, RightUpperArm = true }

local folder
local function faces(): Folder
	if not folder or folder.Parent ~= ReplicatedStorage then
		folder = ReplicatedStorage:FindFirstChild("BotFaces") or Instance.new("Folder")
		folder.Name = "BotFaces"
		folder.Parent = ReplicatedStorage
	end
	return folder
end

local personas: { [string]: { name: string, face: string?, desc: HumanoidDescription } } = {}
local used: { [string]: boolean } = {}
local counter = 0

-- model building yields (asset loads) → runs in its own thread; the attribute is set when the model is in place
local function build(id: string, desc: HumanoidDescription, kartName: string)
	local ok, rig = pcall(Players.CreateHumanoidModelFromDescription, Players, desc, Enum.HumanoidRigType.R15)
	if not ok or not rig then
		warn("[Persona] avatar build failed", kartName, rig)
		return
	end
	for _, c in rig:GetChildren() do
		if c:IsA("BasePart") and not KEEP[c.Name] then
			c:Destroy()
		elseif c:IsA("Script") or c:IsA("LocalScript") then
			c:Destroy()
		end
	end
	for _, d in rig:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	desc:Clone().Parent = rig
	rig.Name = id
	rig.Parent = faces()
	local p = personas[kartName]
	if p and p.face == nil then
		p.face = id
	end
	local kart = workspace:FindFirstChild("Karts") and workspace.Karts:FindFirstChild(kartName)
	if kart and personas[kartName] == p then
		kart:SetAttribute("BotFace", id)
	end
end

-- give this bot kart its persona (same persona again for the same kart name until Clear)
function Persona.Apply(kart: Model)
	local p = personas[kart.Name]
	if not p then
		local nick
		for _ = 1, 20 do
			nick = nickname()
			if not used[nick] then
				break
			end
		end
		used[nick] = true
		counter += 1
		p = { name = nick, desc = description() }
		personas[kart.Name] = p
		task.spawn(build, "F" .. counter, p.desc, kart.Name)
	end
	kart:SetAttribute("DisplayName", p.name)
	if p.face then
		kart:SetAttribute("BotFace", p.face)
	end
end

function Persona.Clear()
	table.clear(personas)
	table.clear(used)
	faces():ClearAllChildren()
end

-- bot karts = karts in workspace.Karts without an owner player (players' karts are named by UserId)
local function isBot(kart: Instance): boolean
	return kart:IsA("Model") and tonumber(kart.Name) == nil
end

function Persona.Start()
	local karts = workspace:WaitForChild("Karts")
	local function onKart(k)
		if isBot(k) then
			task.defer(function() -- after RoundService.spawnBot set its own DisplayName
				if k.Parent then
					Persona.Apply(k)
				end
			end)
		end
	end
	karts.ChildAdded:Connect(onKart)
	for _, k in karts:GetChildren() do
		onKart(k)
	end
end

return Persona
