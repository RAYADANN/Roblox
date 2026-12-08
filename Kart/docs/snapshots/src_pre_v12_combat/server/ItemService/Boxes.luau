--!nonstrict
-- Boxes: one "?" box above every ItemBoxSpawn (contract). Drive through → box breaks → roulette → card.
-- A kart that already holds/rolls a card still breaks it, but gets nothing (Mario Kart: deny a box). Respawn 6 s.
-- Box parts: workspace.ItemBoxes.ItemBox (attributes BasePos, Active); the client spins/bobs/pops them.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.CardConfig).Box
local Fx = require(Shared.Fx)
local P = require(script.Parent.Projectiles)

local Boxes = {}
local boxes: { BasePart } = {}

local folder = workspace:FindFirstChild("ItemBoxes") or Instance.new("Folder")
folder.Name = "ItemBoxes"
folder.Parent = workspace

local function make(spawn: BasePart): BasePart
	local pos = spawn.Position + Vector3.new(0, Config.Hover, 0)
	local box = Instance.new("Part")
	box.Name = "ItemBox"
	box.Size = Vector3.one * Config.Size
	box.Anchored = true
	box.CanCollide, box.CanTouch, box.CanQuery, box.CastShadow = false, false, false, false
	box.Material = Enum.Material.Glass
	box.Transparency = 0.45
	box.Reflectance = 0.15
	box.Color = Color3.fromRGB(120, 200, 255)
	box.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(35), math.rad(45), 0)
	box:SetAttribute("BasePos", pos)
	box:SetAttribute("Active", true)
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = Vector3.one * (Config.Size * 0.55)
	core.Anchored = true
	core.CanCollide, core.CanTouch, core.CanQuery, core.CastShadow = false, false, false, false
	core.Material = Enum.Material.Neon
	core.Transparency = 0.35
	core.Color = Color3.fromRGB(255, 120, 220)
	core.CFrame = box.CFrame
	core.Parent = box
	local bb = Instance.new("BillboardGui")
	bb.Name = "Mark"
	bb.Size = UDim2.fromScale(3.2, 3.2)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 220
	bb.Parent = box
	local q = Instance.new("TextLabel")
	q.BackgroundTransparency = 1
	q.Size = UDim2.fromScale(1, 1)
	q.Text = "?"
	q.Font = Enum.Font.FredokaOne
	q.TextScaled = true
	q.TextColor3 = Color3.new(1, 1, 1)
	q.TextStrokeTransparency = 0
	q.TextStrokeColor3 = Color3.fromRGB(60, 40, 120)
	q.Parent = bb
	box.Parent = folder
	return box
end

function Boxes.Start(canBreak: (Model) -> boolean, onBreak: (Model) -> ())
	for _, s in CollectionService:GetTagged("ItemBoxSpawn") do
		if s:IsA("BasePart") then
			table.insert(boxes, make(s))
		end
	end
	print("[Item] boxes", #boxes)
	task.spawn(function()
		while true do
			task.wait(0.05)
			local karts = P.Karts()
			for _, box in boxes do
				if box:GetAttribute("Active") then
					local bp = box:GetAttribute("BasePos") :: Vector3
					for _, e in karts do
						local d = e.Chassis.Position - bp
						if Vector3.new(d.X, 0, d.Z).Magnitude < Config.PickupRadius and math.abs(d.Y) < 8 and canBreak(e.Kart) then
							box:SetAttribute("Active", false)
							Fx.ItemBoxBreak(bp)
							onBreak(e.Kart)
							task.delay(Config.RespawnTime, function()
								box:SetAttribute("Active", true)
							end)
							break
						end
					end
				end
			end
		end
	end)
end

function Boxes.ResetAll()
	for _, box in boxes do
		box:SetAttribute("Active", true)
	end
end

-- for bots: active boxes
function Boxes.Active(): { BasePart }
	local out = {}
	for _, box in boxes do
		if box:GetAttribute("Active") then
			table.insert(out, box)
		end
	end
	return out
end

return Boxes
