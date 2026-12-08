--!nonstrict
-- PodiumStage (server, flow 07.11): the winners' cut-scene after a match. Top-3 cars + avatars are put on the steps
-- of workspace.PodiumStage, the clients' CameraDirector flies around it for Match.PodiumTime, then everyone goes
-- to the lobby. Builder contract (workspace.PodiumStage, Model):
--   Step1 / Step2 / Step3 — BaseParts; the winner stands on the TOP face, facing the part's LookVector (front).
--   Focus — BasePart (invisible) the camera orbits; attributes CamRadius (default 34), CamHeight (default 12).
--   Winners — Folder made by code (do not build there). Everything else is visual and free to replace.
-- Each winner: Model Winners.Winner<N> = Car (anchored clone of the kart Visual) + Avatar (player's applied
-- HumanoidDescription; bots: a random-colour default one) + Chassis (invisible, Fx.Podium reads it) + Caption.
local Players = game:GetService("Players")

local PodiumStage = {}

local PLACE_COLORS = { Color3.fromRGB(255, 214, 60), Color3.fromRGB(210, 220, 235), Color3.fromRGB(230, 150, 90) }

local function stage(): Model?
	return workspace:FindFirstChild("PodiumStage")
end

local function winnersFolder(s: Instance): Folder
	local f = s:FindFirstChild("Winners")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Winners"
		f.Parent = s
	end
	return f
end

local function anchorAll(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanTouch, d.CanQuery = false, false, false
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("Sound") then
			d:Destroy()
		end
	end
end

local function carClone(kart: Model, top: CFrame): Model?
	local visual = kart:FindFirstChild("Visual")
	local chassis = kart:FindFirstChild("Chassis") :: BasePart?
	if not (visual and chassis) then
		return nil
	end
	local was = visual.Archivable
	visual.Archivable = true
	local ok, car = pcall(function()
		return visual:Clone()
	end)
	visual.Archivable = was
	if not ok or not car then
		return nil
	end
	car.Name = "Car"
	anchorAll(car)
	-- keep the visual's offset from the chassis; the chassis bottom sits on the step
	local rel = chassis.CFrame:ToObjectSpace(car:GetPivot())
	local chassisCF = top * CFrame.new(0, chassis.Size.Y * 0.5 + 0.4, 0)
	car:PivotTo(chassisCF * rel)
	return car
end

local function description(player: Player?): HumanoidDescription
	local char = player and player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local ok, d = pcall(function()
			return hum:GetAppliedDescription()
		end)
		if ok and d then
			return d
		end
	end
	local d = Instance.new("HumanoidDescription") -- bot: default body, random colours (no real accounts)
	local skin = Color3.fromHSV(0.07, math.random(25, 60) / 100, math.random(55, 95) / 100)
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
	d.TorsoColor = Color3.fromHSV(math.random(), 0.7, 0.9)
	d.LeftLegColor = Color3.fromHSV(math.random(), 0.5, 0.5)
	d.RightLegColor = d.LeftLegColor
	return d
end

local function avatar(player: Player?, cf: CFrame): Model?
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description(player), Enum.HumanoidRigType.R15)
	end)
	if not ok or not m then
		warn("[Podium] avatar failed", m)
		return nil
	end
	m.Name = "Avatar"
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	anchorAll(m)
	local _, size = m:GetBoundingBox()
	m:PivotTo(cf * CFrame.new(0, size.Y * 0.5, 0))
	return m
end

local function caption(place: number, name: string, kills: number, adornee: Instance)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Caption"
	bb.Size = UDim2.fromOffset(240, 74)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 400
	bb.Adornee = adornee
	local function label(text: string, y: number, h: number, color: Color3)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, h)
		t.Position = UDim2.fromOffset(0, y)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = color
		t.TextStrokeTransparency = 0
		t.TextStrokeColor3 = Color3.fromRGB(20, 16, 40)
		t.Parent = bb
	end
	label(("#%d  %s"):format(place, name), 0, 42, PLACE_COLORS[place] or Color3.new(1, 1, 1))
	label(("%d KO"):format(kills), 44, 28, Color3.new(1, 1, 1))
	return bb
end

-- entries = { { Kart = Model, Player = Player?, Name = string, Kills = number } } best first (max 3).
-- Returns the winner Models (each has a Chassis part) for Fx.Podium.
function PodiumStage.Build(entries): { Model }
	PodiumStage.Clear()
	local s = stage()
	if not s then
		warn("[Podium] workspace.PodiumStage missing")
		return {}
	end
	local folder = winnersFolder(s)
	local out = {}
	for place = 1, math.min(3, #entries) do
		local en = entries[place]
		local step = s:FindFirstChild("Step" .. place) :: BasePart?
		if step and step:IsA("BasePart") then
			local top = step.CFrame * CFrame.new(0, step.Size.Y * 0.5, 0)
			local m = Instance.new("Model")
			m.Name = "Winner" .. place
			local anchor = Instance.new("Part")
			anchor.Name = "Chassis"
			anchor.Size = Vector3.new(4, 1, 6)
			anchor.Transparency = 1
			anchor.Anchored = true
			anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
			anchor.CFrame = top * CFrame.new(0, 0.5, 0)
			anchor.Parent = m
			local car = en.Kart and en.Kart.Parent and carClone(en.Kart, top * CFrame.new(0, 0, step.Size.Z * 0.18))
			if car then
				car.Parent = m
			end
			local av = avatar(en.Player, top * CFrame.new(0, 0, -step.Size.Z * 0.3))
			if av then
				av.Parent = m
			end
			local head = av and av:FindFirstChild("Head") or anchor
			caption(place, en.Name or "?", en.Kills or 0, head).Parent = m
			m:SetAttribute("Place", place)
			m:SetAttribute("Kart", en.Kart and en.Kart.Name or "")
			m.Parent = folder
			table.insert(out, m)
		end
	end
	return out
end

function PodiumStage.Clear()
	local s = stage()
	local f = s and s:FindFirstChild("Winners")
	if f then
		f:ClearAllChildren()
	end
end

return PodiumStage
