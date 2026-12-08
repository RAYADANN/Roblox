--!strict
-- TargetLock (client, v7 Daniil 04.11 16:34: "with homing skills you can't tell who they lock onto — put a frame on
-- the car the shot will fly at, like good games do"). While the local kart holds a self-targeting card
-- (shared/CardTarget.Supports: MachineGun, HomingRockets, SkyHammer, BlackHole) it runs the SAME pick as the server
-- and draws a lock frame on that car: 4 corner brackets in the card's rarity colour, a light pulse, snaps in on a new
-- lock and glides to the next car when the target changes. No target, no frame.
-- TargetLock.Current() -> Model? goes with UseItem("Forward", target); the server re-checks it (CardTarget.Validate).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CardConfig = require(Shared:WaitForChild("CardConfig"))
local CardTarget = require(Shared:WaitForChild("CardTarget"))

local TargetLock = {}

local LOOK = {
	PickHz = 20, -- target re-pick rate (positions update every frame)
	Follow = 18, -- 1/s: how fast the frame glides to a new car / follows its car
	Pad = 1.15, -- frame width = longest chassis side × Pad (studs)
	Aspect = 0.72, -- height / width
	Lift = 1.6, -- studs above the chassis centre (the body sits on top of the chassis)
	PulseHz = 1.6,
	PulseAmp = 0.05,
	SnapFrom = 1.55, -- scale a new lock starts at, then snaps in
	SnapTime = 0.16,
}

local player = Players.LocalPlayer
local current: Model? = nil
local shown: Model? = nil
local lockAt = 0
local nextPick = 0

local anchor = Instance.new("Attachment")
anchor.Name = "TargetLockAnchor"
-- look = ReplicatedStorage.UI.TargetLock_Template (BillboardGui {Root{Pulse, Arm_* frames}}), edited by Daniil in
-- Studio (05.11 templates). Code clones it and changes only: Enabled, Adornee, Size (car width), Pulse.Scale,
-- arm BackgroundColor3 = card rarity. Arm sizes / thickness / outline are the template's.
local gui: BillboardGui = nil :: any
local scale: UIScale = nil :: any
local aspect = LOOK.Aspect
local arms: { Frame } = {}

local function bindGui()
	local ui = ReplicatedStorage:WaitForChild("UI")
	local tpl = ui:WaitForChild("TargetLock_Template") :: BillboardGui
	gui = tpl:Clone()
	gui.Name = "TargetLock"
	gui.Enabled = false
	gui.ResetOnSpawn = false
	gui.Adornee = anchor
	local a = tpl:GetAttribute("Aspect")
	aspect = type(a) == "number" and a or LOOK.Aspect
	local root = gui:WaitForChild("Root")
	scale = root:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", root)
	for _, f in root:GetChildren() do
		if f:IsA("Frame") then
			table.insert(arms, f)
		end
	end
end

local function myKart(): Model?
	local f = workspace:FindFirstChild("Karts")
	local k = f and f:FindFirstChild(tostring(player.UserId))
	return k and k:IsA("Model") and k or nil
end

local function heldCard(k: Model?): string?
	if not k or k:GetAttribute("Dead") == true or k:GetAttribute("Alive") ~= true then
		return nil
	end
	local card = k:GetAttribute("Card")
	return type(card) == "string" and CardTarget.Supports(card) and card or nil
end

local function colourOf(card: string): Color3
	local cfg = CardConfig.Cards[card] :: any
	return (cfg and CardConfig.RarityColor[cfg.Rarity]) or Color3.new(1, 1, 1)
end

local function setColour(c: Color3)
	for _, f in arms do
		f.BackgroundColor3 = c
	end
end

local function framePos(tc: BasePart): Vector3
	return tc.Position + Vector3.new(0, LOOK.Lift, 0)
end

local function step(dt: number)
	local k = myKart()
	local card = heldCard(k)
	local c = k and k:FindFirstChild("Chassis")
	local now = os.clock()
	if not (card and k and c and c:IsA("BasePart")) then
		current = nil
	elseif now >= nextPick then
		nextPick = now + 1 / LOOK.PickHz
		current = CardTarget.Pick(card, k, c, CardTarget.Karts())
		setColour(colourOf(card))
	end
	local tc = current and current:FindFirstChild("Chassis")
	if not (current and tc and tc:IsA("BasePart")) then
		gui.Enabled = false
		shown = nil
		return
	end
	local w = math.max(tc.Size.X, tc.Size.Z) * LOOK.Pad
	local target = framePos(tc)
	if shown == nil then
		anchor.WorldPosition = target -- fresh lock: appear on the car, snap in
		gui.Size = UDim2.fromScale(w, w * aspect)
		lockAt = now
	elseif shown ~= current then
		lockAt = now - LOOK.SnapTime * 0.5 -- retarget: glide over with a smaller snap
	end
	shown = current
	local a = 1 - math.exp(-LOOK.Follow * dt)
	anchor.WorldPosition = anchor.WorldPosition:Lerp(target, a)
	local cur = gui.Size
	gui.Size = UDim2.fromScale(cur.X.Scale + (w - cur.X.Scale) * a, cur.Y.Scale + (w * aspect - cur.Y.Scale) * a)
	local s = math.clamp((now - lockAt) / LOOK.SnapTime, 0, 1)
	local snap = LOOK.SnapFrom + (1 - LOOK.SnapFrom) * (1 - (1 - s) ^ 3)
	scale.Scale = snap * (1 + LOOK.PulseAmp * math.sin(now * LOOK.PulseHz * 2 * math.pi))
	gui.Enabled = true
end

-- the car the frame is on right now (sent with the shot)
function TargetLock.Current(): Model?
	return current
end

function TargetLock.Start()
	bindGui()
	anchor.Parent = workspace.Terrain
	gui.Parent = player:WaitForChild("PlayerGui")
	RunService.RenderStepped:Connect(step)
end

return TargetLock
