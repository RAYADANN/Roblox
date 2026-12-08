--!strict
-- Единый вид бойцов матча (coder-ra 27.11, решение Daniil): боты и игроки в матче — в нарядах RA
-- (shared/config/BotOutfits). Свой аватар игрока — только картинка в UI (headshot) и в лобби.
-- Наряд = номер места в составе (RosterLogic slot 1..Participants): у 8 участников 8 разных нарядов; игрок,
-- вытеснивший бота, получает его наряд. Вне состава (перебор) — по UserId.
-- Клиенту: ReplicatedStorage.BA_Outfits (Model Outfit<i> + атрибуты ключ→наряд), см. BotOutfits.FolderName.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BotOutfits = require(ReplicatedStorage.shared.config.BotOutfits)
local AvatarConfig = require(ReplicatedStorage.shared.config.AvatarConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local OutfitService = {}

local STAGE_CF = CFrame.new(-3000, 3000, -3000) -- где модели нарядов на миг собираются (далеко от карт и лобби)

local byKey: { [string]: number } = {}
local folder: Folder? = nil

local function count(): number
	return #BotOutfits.list
end

local function wrap(i: number): number
	return (i - 1) % count() + 1
end

local function getFolder(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local existing = ReplicatedStorage:FindFirstChild(BotOutfits.FolderName)
	if existing and existing:IsA("Folder") then
		f = existing
	else
		local nf = Instance.new("Folder")
		nf.Name = BotOutfits.FolderName
		nf.Parent = ReplicatedStorage
		f = nf
	end
	folder = f
	return f :: Folder
end

-- Аксессуары (волосы, брови) — только вид: без коллизий, лучей и касаний (хитбокс — части R15 по имени).
function OutfitService.stripAccessories(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Parent and d.Parent:IsA("Accessory") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
end

-- Нормализованное описание наряда i (вызывающий владеет им).
function OutfitService.describe(index: number): HumanoidDescription
	local desc = BotOutfits.build(BotOutfits.list[wrap(index)])
	local d = desc :: any
	for prop, value in AvatarConfig.Scales do
		d[prop] = value
	end
	for _, prop in AvatarConfig.ResetBodyParts do
		d[prop] = 0
	end
	return desc
end

function OutfitService.assign(key: string, slot: number?, userId: number?)
	local index = if slot then wrap(slot) else wrap(math.abs(userId or 0) % count() + 1)
	byKey[key] = index
	getFolder():SetAttribute(BotOutfits.attrFor(key), index)
end

function OutfitService.release(key: string)
	byKey[key] = nil
	local f = folder
	if f then
		f:SetAttribute(BotOutfits.attrFor(key), nil)
	end
end

function OutfitService.indexOf(key: string): number?
	return byKey[key]
end

-- Наряд игрока в матче или nil (не в составе — в лобби, свой аватар).
function OutfitService.forPlayer(player: Player): number?
	return byKey[`p{player.UserId}`]
end

-- Готовые модели нарядов для клиента (снимки голов, подиум). Один раз, в фоне.
function OutfitService.start()
	local f = getFolder()
	task.spawn(function()
		for i = 1, count() do
			if f:FindFirstChild("Outfit" .. i) then
				continue
			end
			local desc = OutfitService.describe(i)
			local ok, result = pcall(function()
				return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
			end)
			desc:Destroy()
			if not ok or typeof(result) ~= "Instance" or not result:IsA("Model") then
				Logger.warn("Outfit", `наряд {i}: модель не собрана: {tostring(result)}`)
				continue
			end
			local m = result :: Model
			for _, d in m:GetDescendants() do
				if d:IsA("Script") or d:IsA("LocalScript") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
				end
			end
			-- Сварки аксессуаров (волосы) встают на голову только в Workspace: кратко ставим модель далеко от карт,
			-- ждём решения сварок, затем замораживаем позу (иначе в RS волосы висят в стороне от головы).
			local root = m:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				root.Anchored = true
			end
			m:PivotTo(STAGE_CF * CFrame.new(i * 8, 0, 0))
			m.Parent = workspace
			for _ = 1, 3 do
				RunService.Heartbeat:Wait()
			end
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			m.Name = "Outfit" .. i
			m:SetAttribute("OutfitName", BotOutfits.list[i].name)
			m.Parent = f
		end
		Logger.info("Outfit", `модели нарядов готовы: {#f:GetChildren()}`)
	end)
end

return OutfitService
