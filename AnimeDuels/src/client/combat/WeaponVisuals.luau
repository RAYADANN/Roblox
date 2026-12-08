--!strict
-- Оружие в руке у всех персонажей (игроки и боты в workspace.Bots). Каждый клиент рисует
-- сам: модель из ReplicatedStorage.Assets.Weapons.<Blades|Guns>.<SkinId> (иначе BladeBase/GunBase)
-- крепится точкой Grip к RightGripAttachment правой руки.
-- Какое оружие в руке: у себя — локальное предсказание; у других — атрибут персонажа
-- "Weapon" ("Blade"|"Gun"|"None", ставит сервер) или вывод из CombatEvent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)

export type Weapon = "Blade" | "Gun"

type Rec = {
	character: Model,
	gun: Model?,
	blade: Model?,
	shown: Weapon,
	bladeAway: boolean,
}

local WeaponVisuals = {}
local recs: { [Model]: Rec } = {}
local warned = false

local function template(kind: Weapon, skin: any): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local weapons = assets and assets:FindFirstChild("Weapons")
	local folder = weapons and weapons:FindFirstChild(if kind == "Blade" then "Blades" else "Guns")
	if folder == nil then
		if not warned then
			warned = true
			Logger.warn("combat", "ReplicatedStorage.Assets.Weapons not found — weapons hidden")
		end
		return nil
	end
	local base = if kind == "Blade" then "BladeBase" else "GunBase"
	local m = (typeof(skin) == "string" and folder:FindFirstChild(skin)) or folder:FindFirstChild(base)
	if m and m:IsA("Model") then
		return m
	end
	return nil
end

local function attach(character: Model, kind: Weapon, skin: any): Model?
	local tpl = template(kind, skin)
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if tpl == nil or hand == nil or not hand:IsA("BasePart") then
		return nil
	end
	local model = tpl:Clone()
	local handle = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if handle == nil then
		model:Destroy()
		return nil
	end
	local grip = handle:FindFirstChild("Grip")
	local handAtt = hand:FindFirstChild("RightGripAttachment")
	local handCF = if handAtt and handAtt:IsA("Attachment") then hand.CFrame * handAtt.CFrame else hand.CFrame
	local gripCF = if grip and grip:IsA("Attachment") then grip.CFrame else CFrame.identity
	model:PivotTo(handCF * gripCF:Inverse() * handle.CFrame:Inverse() * model:GetPivot())
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = handle
	weld.Parent = handle
	model.Name = "Held" .. kind
	return model
end

local function ownerSkin(character: Model, kind: Weapon): any
	local p = Players:GetPlayerFromCharacter(character)
	local attr = if kind == "Blade" then "BladeSkin" else "GunSkin"
	if p then
		return p:GetAttribute(attr)
	end
	return character:GetAttribute(attr)
end

local function refresh(rec: Rec)
	local c = rec.character
	if rec.gun == nil then
		rec.gun = attach(c, "Gun", ownerSkin(c, "Gun"))
	end
	if rec.blade == nil then
		rec.blade = attach(c, "Blade", ownerSkin(c, "Blade"))
	end
	local gun, blade = rec.gun, rec.blade
	if gun then
		gun.Parent = if rec.shown == "Gun" then c else nil
	end
	if blade then
		blade.Parent = if rec.shown == "Blade" and not rec.bladeAway then c else nil
	end
end

local function get(character: Model?): Rec?
	if character == nil or character.Parent == nil then
		return nil
	end
	local rec = recs[character]
	if rec == nil then
		rec = { character = character, gun = nil, blade = nil, shown = "Gun", bladeAway = false }
		recs[character] = rec
		character.Destroying:Connect(function()
			local r = recs[character]
			if r then
				if r.gun then
					r.gun:Destroy()
				end
				if r.blade then
					r.blade:Destroy()
				end
			end
			recs[character] = nil
		end)
	end
	return rec
end

function WeaponVisuals.set(character: Model?, weapon: Weapon, bladeAway: boolean?)
	local rec = get(character)
	if rec == nil then
		return
	end
	rec.shown = weapon
	if bladeAway ~= nil then
		rec.bladeAway = bladeAway
	end
	refresh(rec)
end

function WeaponVisuals.setBladeAway(character: Model?, away: boolean)
	local rec = get(character)
	if rec then
		rec.bladeAway = away
		refresh(rec)
	end
end

function WeaponVisuals.model(character: Model?, kind: Weapon): Model?
	local rec = character and recs[character]
	if rec == nil then
		return nil
	end
	return if kind == "Gun" then rec.gun else rec.blade
end

-- Точка вылета пули: Muzzle у пистолета, иначе голова.
function WeaponVisuals.muzzlePos(character: Model?): Vector3?
	local gun = WeaponVisuals.model(character, "Gun")
	local muzzle = gun and gun:FindFirstChild("Muzzle", true)
	if muzzle and muzzle:IsA("Attachment") and gun and gun.Parent then
		return muzzle.WorldPosition
	end
	local head = character and character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head.Position else nil
end

local function watchCharacter(character: Model, isLocal: boolean)
	task.defer(function()
		character:WaitForChild("RightHand", 5)
		if isLocal then
			WeaponVisuals.set(character, "Gun", false)
			return
		end
		local function fromAttr()
			local w = character:GetAttribute("Weapon")
			if w == "Blade" or w == "Gun" then
				WeaponVisuals.set(character, w)
			end
		end
		character:GetAttributeChangedSignal("Weapon"):Connect(fromAttr)
		WeaponVisuals.set(character, "Gun")
		fromAttr()
	end)
end

local function watchPlayer(p: Player)
	local isLocal = p == Players.LocalPlayer
	p.CharacterAdded:Connect(function(c)
		watchCharacter(c, isLocal)
	end)
	if p.Character then
		watchCharacter(p.Character, isLocal)
	end
end

function WeaponVisuals.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	local function watchBots(folder: Instance)
		folder.ChildAdded:Connect(function(c)
			if c:IsA("Model") then
				watchCharacter(c, false)
			end
		end)
		for _, c in folder:GetChildren() do
			if c:IsA("Model") then
				watchCharacter(c, false)
			end
		end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		watchBots(bots)
	end
	workspace.ChildAdded:Connect(function(c)
		if c.Name == "Bots" and c:IsA("Folder") then
			watchBots(c)
		end
	end)
end

return WeaponVisuals
