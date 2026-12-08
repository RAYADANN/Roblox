--!strict
-- Race/Pads (coder-systems race, 14.11): пады-очереди в лобби (GDD «RACE — гонка через зоны в лобби»).
--   Пад = Part с тегом RacePad (атрибуты Pad = id из RaceConfig.Pads, Size, Label). Нет в мире — создаём сами
--   (RaceTrack.PadSpots, лобби A) в workspace.Lobby.RacePads: диск + неоновое кольцо + билборд PadSign.
--   Кто внутри: корень персонажа над падом (круг по XZ, у Part builder — его коробка X/Z) и не выше PadHeight;
--   выход — с запасом PadExitMargin. Только RideState == "Lobby".
--   Таймер: вход → endsAt = min(сейчас + QueueTimer, первый вход + QueueCap). Вышли все — сброс.
--   Pads.Poll(now) → список падов, у которых таймер истёк (RaceService формирует гонку и снимает игроков).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceConfig = require(Shared:WaitForChild("RaceConfig"))
local RaceTrack = require(Shared:WaitForChild("RaceTrack"))
local Ground = require(script.Parent:WaitForChild("Ground"))

local Pads = {}

export type PadState = {
	Id: string,
	Cfg: RaceConfig.Pad,
	Part: BasePart,
	Round: boolean, -- создан кодом (круг) / Part builder (коробка)
	Members: { Player }, -- по порядку входа
	FirstAt: number, -- server time первого входа (0 = пусто)
	EndsAt: number, -- server time старта (0 = нет таймера)
	Waiting: boolean, -- таймер вышел, но свободной гонки нет (MaxRaces)
	Label: TextLabel?,
	Dirty: boolean,
}

local pads: { PadState } = {}

local function makeSign(p: BasePart, cfg: RaceConfig.Pad): TextLabel
	local old = p:FindFirstChild("PadSign")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "PadSign"
	bb.Size = UDim2.fromOffset(260, 90)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	bb.MaxDistance = 160
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	t.BackgroundTransparency = 0.25
	t.TextColor3 = cfg.Color
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = cfg.Label
	t.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 14)
	c.Parent = t
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = t
	return t
end

-- Пад кодом: плоский цилиндр-диск на земле + кольцо неона (визуал-заглушка для builder).
local function makePad(folder: Instance, cfg: RaceConfig.Pad, spot: Vector3): BasePart
	local y = Ground.At(spot, 30, 120) or spot.Y
	local r = RaceConfig.PadRadius
	local disc = Instance.new("Part")
	disc.Name = "RacePad_" .. cfg.Id
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.3, r * 2, r * 2)
	disc.CFrame = CFrame.new(spot.X, y + 0.2, spot.Z) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Material = Enum.Material.SmoothPlastic
	disc.Color = Color3.fromRGB(28, 28, 34)
	disc.Transparency = 0.15
	disc.Parent = folder
	local ring = disc:Clone()
	ring.Name = "Ring"
	ring.Size = Vector3.new(0.25, r * 2 + 1.2, r * 2 + 1.2)
	ring.CFrame = disc.CFrame * CFrame.new(-0.05, 0, 0)
	ring.Material = Enum.Material.Neon
	ring.Color = cfg.Color
	ring.Transparency = 0
	ring.Parent = disc
	disc:SetAttribute("Pad", cfg.Id)
	disc:SetAttribute("Size", cfg.Size)
	disc:SetAttribute("Label", cfg.Label)
	disc:SetAttribute("Radius", r)
	CollectionService:AddTag(disc, "RacePad")
	return disc
end

function Pads.Init()
	local found: { [string]: BasePart } = {}
	for _, inst in CollectionService:GetTagged("RacePad") do
		local id = inst:GetAttribute("Pad")
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) and type(id) == "string" and RaceConfig.Pad(id) then
			found[id] = inst
		end
	end
	local folder: Instance? = nil
	for _, cfg in RaceConfig.Pads do
		local p = found[cfg.Id]
		local round = false
		if not p then
			if not folder then
				local lobby = workspace:FindFirstChild("Lobby") or workspace
				local f = Instance.new("Folder")
				f.Name = "RacePads"
				f.Parent = lobby
				folder = f
				Ground.Ignore(f)
			end
			local spot = (RaceTrack.PadSpots :: any)[cfg.Id] :: Vector3?
			if not spot then
				warn("[Race] no PadSpots for pad " .. cfg.Id)
				continue
			end
			p = makePad(folder :: Instance, cfg, spot)
			round = true
		end
		local part = p :: BasePart
		local size = part:GetAttribute("Size")
		local label = part:GetAttribute("Label")
		local c: RaceConfig.Pad = {
			Id = cfg.Id,
			Label = if type(label) == "string" and label ~= "" then label else cfg.Label,
			Size = if type(size) == "number" then math.clamp(math.floor(size), 1, 10) else cfg.Size,
			RewardMul = cfg.RewardMul,
			Color = cfg.Color,
		}
		table.insert(pads, {
			Id = c.Id,
			Cfg = c,
			Part = part,
			Round = round or part:GetAttribute("Radius") ~= nil,
			Members = {},
			FirstAt = 0,
			EndsAt = 0,
			Waiting = false,
			Label = makeSign(part, c),
			Dirty = true,
		})
	end
	print(("[Race] %d race pads (%s)"):format(#pads, if next(found) then "builder" else "code"))
end

function Pads.List(): { PadState }
	return pads
end

function Pads.Get(id: string): PadState?
	for _, p in pads do
		if p.Id == id then
			return p
		end
	end
	return nil
end

-- Корень в паде? margin > 0 — с запасом (для выхода).
local function inside(p: PadState, pos: Vector3, margin: number): boolean
	local part = p.Part
	local rel = part.CFrame:PointToObjectSpace(pos)
	local top = part.Position.Y
	if pos.Y < top - 4 or pos.Y > top + RaceConfig.PadHeight then
		return false
	end
	if p.Round then
		local r = part:GetAttribute("Radius")
		local rad = (if type(r) == "number" then r else RaceConfig.PadRadius) + margin
		local flat = Vector3.new(pos.X - part.Position.X, 0, pos.Z - part.Position.Z)
		return flat.Magnitude <= rad
	end
	return math.abs(rel.X) <= part.Size.X / 2 + margin and math.abs(rel.Z) <= part.Size.Z / 2 + margin
end

local function remove(p: PadState, player: Player)
	local i = table.find(p.Members, player)
	if i then
		table.remove(p.Members, i)
		p.Dirty = true
		if player:GetAttribute("RacePad") == p.Id then
			player:SetAttribute("RacePad", nil)
		end
	end
	if #p.Members == 0 then
		p.FirstAt, p.EndsAt, p.Waiting = 0, 0, false
	end
end

function Pads.Remove(player: Player)
	for _, p in pads do
		remove(p, player)
	end
end

-- Снять первых n игроков пада (гонка сформирована). Остальные остаются в очереди с новым таймером.
function Pads.Take(p: PadState, n: number, now: number): { Player }
	local out = {}
	for _ = 1, math.min(n, #p.Members) do
		local pl = table.remove(p.Members, 1) :: Player
		pl:SetAttribute("RacePad", nil)
		table.insert(out, pl)
	end
	p.Waiting = false
	if #p.Members > 0 then
		p.FirstAt = now
		p.EndsAt = now + RaceConfig.QueueTimer
	else
		p.FirstAt, p.EndsAt = 0, 0
	end
	p.Dirty = true
	return out
end

-- Опрос (RaceConfig.PadPoll): входы/выходы, таймеры. canStart() — есть ли свободная гонка. → пады, готовые к старту.
function Pads.Poll(now: number, canStart: () -> boolean): { PadState }
	local ready = {}
	for _, p in pads do
		if not p.Part.Parent then
			continue
		end
		for i = #p.Members, 1, -1 do -- выходы
			local pl = p.Members[i]
			local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if pl.Parent ~= Players or not root or pl:GetAttribute("RideState") ~= "Lobby"
				or not inside(p, root.Position, RaceConfig.PadExitMargin) then
				remove(p, pl)
			end
		end
		for _, pl in Players:GetPlayers() do -- входы
			if pl:GetAttribute("RacePad") ~= nil or pl:GetAttribute("RideState") ~= "Lobby" then
				continue
			end
			local char = pl.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 and inside(p, root.Position, 0) then
				table.insert(p.Members, pl)
				pl:SetAttribute("RacePad", p.Id)
				if p.FirstAt == 0 then
					p.FirstAt = now
				end
				-- новый игрок сбрасывает таймер до QueueTimer, но не дальше потолка от первого входа
				p.EndsAt = math.min(now + RaceConfig.QueueTimer, p.FirstAt + RaceConfig.QueueCap)
				p.Dirty = true
			end
		end
		if #p.Members > 0 and p.EndsAt > 0 and now >= p.EndsAt then
			if canStart() then
				table.insert(ready, p)
			elseif not p.Waiting then
				p.Waiting = true
				p.Dirty = true
			end
		end
	end
	return ready
end

-- Текст билборда: «QUICK RACE · 2/6 · 0:03» (секунды каждый опрос; сеть — только при изменении состава).
function Pads.Render(now: number)
	for _, p in pads do
		local t = p.Label
		if not t then
			continue
		end
		local n, max = #p.Members, p.Cfg.Size
		local tail: string
		if n == 0 then
			tail = "STAND HERE"
		elseif p.Waiting then
			tail = "WAIT…"
		else
			tail = ("0:%02d"):format(math.clamp(math.ceil(p.EndsAt - now), 0, 59))
		end
		local text = ("%s\n%d/%d · %s"):format(p.Cfg.Label, math.min(n, max), max, tail)
		if t.Text ~= text then
			t.Text = text
		end
	end
end

-- Для net RaceQueueState
function Pads.Net(p: PadState): any
	local ids = {}
	for i, pl in p.Members do
		if i > 10 then
			break
		end
		ids[i] = pl.UserId
	end
	return {
		pad = p.Id,
		label = string.sub(p.Cfg.Label, 1, 24),
		count = math.clamp(#p.Members, 0, 255),
		max = p.Cfg.Size,
		endsAt = if p.Waiting then 0 else p.EndsAt,
		userIds = ids,
	}
end

return Pads
