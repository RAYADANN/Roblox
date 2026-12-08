--!nonstrict
-- ItemTags (ui v1): labels over the items on the bases (workspace.BaseItems.Base<N>.Slot<K>, models + attributes by
-- coder-systems BaseVisuals). Look of Lucky Block / Steal a Brainrot pet labels (refs LuckyBlock_pet_label,
-- StealABrainrot_secret_pet_label), top → bottom:
--   [lock chip «LOCKED 0:45» while protected]  mutation (Gold / Rainbow / Crystal)  NAME  rarity (rainbow for Godly /
--   Secret)  $12.5/s (green)  Lv 3;
--   lootbox: [lock]  «Forest Lootbox»  door rarity  «0:45» timer → «READY!».
-- MY items also get a local ProximityPrompt «UiManage»: pet → «Manage» opens the PetCard window; lootbox still
-- unpacking → «Unpack now (R$29)» → Systems.Buy("SkipUnpack", slot).
-- Timers tick every 0.25 s for all tags in one loop; attribute changes rebuild a tag.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ui = script.Parent.Parent
local Bridge = require(ui.Bridge)
local Theme = require(ui.Theme)
local Format = require(ui.util.Format)
local WindowStore = require(ui.WindowStore)
local Gui = require(script.Parent.Gui)

local _ = ReplicatedStorage
local ItemTags = {}

type Tag = { gui: BillboardGui, model: Model, timer: TextLabel?, lock: Frame?, lockText: TextLabel?, prompt: ProximityPrompt? }
local tags: { [Model]: Tag } = {}

local function worldName(id: string?): string
	local w = id and Bridge.Cfg.World.ById[id]
	return if w then (w.Id == "SkyIslands" and "Sky" or w.Id) else "Mystery"
end

-- protection state text of a base: (protected, "0:45" | "")
local function lockState(base: number, now: number): (boolean, string)
	local b = Bridge.Base(base)
	if not b then
		return false, ""
	end
	if b.ownerInWorld then
		return true, ""
	end
	local left = (b.protectedUntil or 0) - now
	if left > 0 then
		return true, Format.Clock(left)
	end
	return false, ""
end

-- fills `root` (BillboardGui or a story Frame) from item attributes; returns the live parts
function ItemTags.Fill(root: Instance, a: { [string]: any })
	Gui.List(root, 0.0)
	local lock = Gui.Chip(root, "Lock", Theme.Button.Blue.Bot, 0.17, 0)
	local lockText = Gui.Label(lock, "Text", { text = "LOCKED", height = 1 })
	lockText.Size = UDim2.fromScale(1, 0.9)
	lockText.Position = UDim2.fromScale(0, 0.05)
	lock.Visible = false
	local timer: TextLabel? = nil
	if a.Kind == "Lootbox" then
		Gui.Label(root, "Name", { text = worldName(a.World) .. " Lootbox", height = 0.24, order = 2, thickness = 3.5 })
		Gui.Label(root, "Rarity", { text = tostring(a.Door or "Common") .. " Door", color = Theme.RarityColor(a.Door), height = 0.18, order = 3 })
		timer = Gui.Label(root, "Timer", { text = "", color = Theme.Color.Gold, height = 0.24, order = 4, thickness = 3.5 })
	else
		local p = Bridge.Cfg.Pet.ById[a.Pet or ""]
		local mut = a.Mutation
		if mut and mut ~= "None" then
			local m = Theme.Mutation[mut]
			Gui.Label(root, "Mutation", { text = mut, color = m and m.Color, height = 0.17, order = 1, rainbow = m and m.Rainbow })
		end
		Gui.Label(root, "Name", { text = p and p.Name or tostring(a.Pet), height = 0.24, order = 2, thickness = 3.5 })
		Gui.Label(root, "Rarity", {
			text = tostring(a.Rarity or (p and p.Rarity) or ""),
			color = Theme.RarityColor(a.Rarity),
			rainbow = Theme.IsRainbow(a.Rarity),
			height = 0.18,
			order = 3,
		})
		Gui.Label(root, "Income", {
			text = Format.PerSec(tonumber(a.Income) or 0),
			color = Theme.Color.Cash,
			stroke = Theme.Color.CashStroke,
			height = 0.22,
			order = 4,
			thickness = 3.5,
		})
		if (tonumber(a.Level) or 1) > 1 then
			Gui.Label(root, "Level", { text = "Lv " .. tostring(a.Level), color = Theme.Color.Muted, height = 0.13, order = 5 })
		end
	end
	return timer, lock, lockText
end

-- timer / lock refresh (also used by stories)
function ItemTags.Tick(t: { timer: TextLabel?, lock: Frame?, lockText: TextLabel? }, a: { [string]: any }, now: number)
	if t.timer then
		local left = (tonumber(a.ReadyAt) or 0) - now
		if left > 0 then
			t.timer.Text = Format.Clock(left)
			t.timer.TextColor3 = Theme.Color.Gold
		else
			t.timer.Text = "READY!"
			t.timer.TextColor3 = Theme.Color.Safe
		end
	end
	if t.lock and t.lockText then
		local on, text = lockState(tonumber(a.Base) or 0, now)
		on = on or a.Protected == true
		t.lock.Visible = on
		t.lockText.Text = if text ~= "" then "LOCKED " .. text else "LOCKED"
	end
end

local function attrs(model: Model): { [string]: any }
	return model:GetAttributes()
end

local function detach(model: Model)
	local t = tags[model]
	if t then
		t.gui:Destroy()
		if t.prompt then
			t.prompt:Destroy()
		end
		tags[model] = nil
	end
end

local function build(model: Model)
	detach(model)
	local pp = model.PrimaryPart
	if not pp then
		return
	end
	local a = attrs(model)
	local cf, size = model:GetBoundingBox()
	local top = (cf.Position.Y + size.Y / 2) - pp.Position.Y
	local gui = Gui.Billboard("UiTag", pp, Vector2.new(7, 4.4), Vector3.new(0, top + 2.4, 0), 70)
	local timer, lock, lockText = ItemTags.Fill(gui, a)
	gui.Parent = pp
	local t: Tag = { gui = gui, model = model, timer = timer, lock = lock, lockText = lockText }

	local me = Bridge.Player
	if me and a.OwnerUserId == me.UserId then
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "UiManage"
		pr.RequiresLineOfSight = false
		pr.MaxActivationDistance = 10
		pr.HoldDuration = 0
		local slot = tonumber(a.Slot) or 0
		if a.Kind == "Lootbox" then
			pr.ActionText = "Unpack now"
			pr.ObjectText = ("R$ %d"):format(Bridge.Cfg.Money.ByKey.SkipUnpack and Bridge.Cfg.Money.ByKey.SkipUnpack.Price or 0)
			pr.Triggered:Connect(function()
				Bridge.Systems.Buy("SkipUnpack", slot)
			end)
		else
			pr.ActionText = "Manage"
			local p = Bridge.Cfg.Pet.ById[a.Pet or ""]
			pr.ObjectText = p and p.Name or ""
			pr.Triggered:Connect(function()
				WindowStore.open("PetCard", { slot = slot })
			end)
		end
		pr.Parent = pp
		t.prompt = pr
	end
	tags[model] = t
	ItemTags.Tick(t, a, Bridge.Now())
end

local function attach(model: Instance)
	if not model:IsA("Model") then
		return
	end
	task.spawn(function()
		local tries = 0
		while not model.PrimaryPart and model.Parent and tries < 50 do
			tries += 1
			task.wait(0.1)
		end
		if model.Parent then
			build(model)
		end
	end)
	model.AttributeChanged:Connect(function(name)
		if name ~= "ReadyAt" and name ~= "Protected" and tags[model] then
			build(model)
		end
	end)
	model.Destroying:Connect(function()
		detach(model)
	end)
end

local function watchBase(f: Instance)
	f.ChildAdded:Connect(attach)
	f.ChildRemoved:Connect(function(m)
		if m:IsA("Model") then
			detach(m)
		end
	end)
	for _, m in f:GetChildren() do
		attach(m)
	end
end

function ItemTags.Start()
	task.spawn(function()
		local root = workspace:WaitForChild("BaseItems")
		root.ChildAdded:Connect(watchBase)
		for _, f in root:GetChildren() do
			watchBase(f)
		end
	end)
	-- one loop for every timer / lock chip
	task.spawn(function()
		while true do
			task.wait(0.25)
			local now = Bridge.Now()
			for model, t in tags do
				if model.Parent then
					ItemTags.Tick(t, attrs(model), now)
				end
			end
		end
	end)
	RunService.Heartbeat:Connect(function()
		Gui.Sway(os.clock())
	end)
end

return ItemTags
