--!nonstrict
-- DoorSign (ui v1): the sign over a door (GDD §3; ref BreakStealEgg_zone_banner_speed «Recommended: 1K Speed»):
--   Door name (white) · rarity (its colour) · price (green «$1.5K») or owner line · «Speed 5K» with a boot stub —
--   red if MY Speed stat is lower, green if enough («Any Speed» for 0).
-- Replaces coder-core Run/Signs.Make through Bridge.ReplaceDoorSign (same signature, BillboardGui "DoorSign"), so the
-- conveyor and the doors at the bases get this look. Speed colours follow the player attribute Speed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local Gui = require(script.Parent.Gui)

local _ = ReplicatedStorage
local DoorSign = {}

local OK = Color3.fromRGB(110, 255, 120)
local LOW = Color3.fromRGB(255, 70, 70)

local speedRows: { [TextLabel]: number } = setmetatable({}, { __mode = "k" }) :: any

local function stat(): number
	local p = Bridge.Player
	return p and tonumber(p:GetAttribute("Speed")) or 0
end

local function recolor(l: TextLabel, rec: number)
	l.TextColor3 = if stat() < rec then LOW else OK
end

-- content of the sign (also used by stories on a 2D stage): fills `root` (a Frame / BillboardGui)
function DoorSign.Fill(root: Instance, rarity: string, subtitle: string)
	local D = Bridge.Cfg.Door
	local info = D.ById[rarity] or D.List[1]
	Gui.List(root, 0.01)
	Gui.Label(root, "Name", { text = info.Name, height = 0.27, order = 1, thickness = 3.5 })
	Gui.Label(root, "Rarity", { text = info.Id, color = Theme.RarityColor(info.Id), height = 0.2, order = 2 })
	local money = subtitle:sub(1, 1) == "$"
	Gui.Label(root, "Price", {
		text = subtitle,
		color = if money then Theme.Color.Cash else Theme.Color.Gold,
		stroke = if money then Theme.Color.CashStroke else Theme.Color.Ink,
		height = 0.24,
		order = 3,
		thickness = 3.5,
	})
	local sp = Gui.Label(root, "Speed", {
		text = if info.RecSpeed > 0 then ">> Speed " .. Format.Short(info.RecSpeed) else ">> Any Speed",
		height = 0.2,
		order = 4,
	})
	speedRows[sp] = info.RecSpeed
	recolor(sp, info.RecSpeed)
	return sp
end

function DoorSign.Make(adornee: BasePart, rarity: string, subtitle: string): BillboardGui
	local D = Bridge.Cfg.Door
	local gui = Gui.Billboard("DoorSign", adornee, Vector2.new(9, 5.6), Vector3.new(0, adornee.Size.Y / 2 + D.Door.SignHeight + 1.2, 0), D.Door.SignMaxDistance)
	DoorSign.Fill(gui, rarity, subtitle)
	gui.Parent = adornee
	return gui
end

function DoorSign.Start()
	local p = Bridge.Player
	if p then
		p:GetAttributeChangedSignal("Speed"):Connect(function()
			for l, rec in speedRows do
				if l.Parent then
					recolor(l, rec)
				end
			end
		end)
	end
	Bridge.ReplaceDoorSign(DoorSign.Make)
	-- doors already signed by the core look before ui started: re-sign them
	for _, folderName in { "ClientConveyor", "Doors" } do
		local f = workspace:FindFirstChild(folderName)
		for _, door in if f then f:GetChildren() else {} do
			-- coder-core v1.2: the sign hangs on the door's SignAnchor (top of the model); older doors — PrimaryPart
			local anchor = door:IsA("Model") and door:FindFirstChild("SignAnchor")
			local holder = if anchor and anchor:IsA("BasePart") then anchor elseif door:IsA("Model") then door.PrimaryPart else nil
			local old = door:FindFirstChild("DoorSign", true)
			if holder and old then
				local rarity = tostring(door:GetAttribute("Rarity") or "Common")
				local sub = ""
				for _, l in old:GetDescendants() do
					if l:IsA("TextLabel") and (l.Name == "Line3" or l.Name == "Price") then
						sub = l.Text
					end
				end
				old:Destroy()
				DoorSign.Make(holder, rarity, sub)
			end
		end
	end
end

return DoorSign
