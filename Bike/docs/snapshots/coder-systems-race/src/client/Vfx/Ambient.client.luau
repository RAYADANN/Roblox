--!nonstrict
-- Vfx/Ambient (Bike v1, coder-systems 13.11; было сноубордное: снегопад, иней, снежный веер — удалено, в Bike снега нет).
-- Постоянные клиентские эффекты по атрибутам персонажа (контракт: Speed, RideActive):
--   * экранные линии скорости — OverlayImage шаблона Assets.Vfx.SpeedLines (как LINES в Snowboard);
--   * события Ride → Fx: "Land" → Fx.Land; Ride.Trick (kind = "Air") → Fx.TrickFlash; старт заезда (RideActive → true)
--     → Fx.DropIn; LevelUp (Store) → Fx.LevelUp;
--   * чужие райдеры (5 Гц): петли по скорости + посадка (Fx.RiderOther), крах по RideState → Fx.Crash; Fx.Sweep.
-- Шаблоны — ReplicatedStorage.Assets.Vfx (vfx v2). Геймплей не трогает.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fx = require(Shared:WaitForChild("Fx"))
local Assets = ReplicatedStorage:WaitForChild("Assets", 15)
local Vfx = Assets and Assets:WaitForChild("Vfx", 15)
if not Vfx then
	warn("[Vfx] ReplicatedStorage.Assets.Vfx missing — ambient effects off")
	return
end

local CONFIG = {
	LinesFrom = 84, -- studs/s: линии на экране появляются (0.6 × 140, как SpeedLines в мире)
	LinesFull = 140,
	LinesMaxAlpha = 0.5,
	OthersHz = 5,
}

pcall(Fx.Prewarm)
local lastState: { [Player]: any } = setmetatable({}, { __mode = "k" }) :: any

-- ── экранные линии скорости ──────────────────────────────────────────────────────────────────────────────────────
local gui = Instance.new("ScreenGui")
gui.Name = "FxScreen"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = -5 -- под HUD
gui.Parent = player:WaitForChild("PlayerGui")

local sl = Vfx:FindFirstChild("SpeedLines")
local lines = Instance.new("ImageLabel")
lines.Name = "SpeedLines"
lines.BackgroundTransparency = 1
lines.Image = sl and sl:GetAttribute("OverlayImage") or ""
lines.ImageTransparency = 1
lines.ScaleType = Enum.ScaleType.Stretch
lines.AnchorPoint = Vector2.new(0.5, 0.5)
lines.Position = UDim2.fromScale(0.5, 0.5)
lines.Size = UDim2.fromScale(1.15, 1.15)
lines.Visible = false
lines.Parent = gui

local linesA, flick = 0, 0
local wasActive = false
RunService.RenderStepped:Connect(function(dt)
	local char = player.Character
	local speed = char and tonumber(char:GetAttribute("Speed")) or 0
	local active = char ~= nil and char:GetAttribute("RideActive") == true
	if active and not wasActive and char then
		pcall(Fx.DropIn, char)
	end
	wasActive = active
	local target = if active then math.clamp((speed - CONFIG.LinesFrom) / (CONFIG.LinesFull - CONFIG.LinesFrom), 0, 1) else 0
	linesA += (target - linesA) * math.min(1, dt * 6)
	lines.Visible = linesA > 0.02 and lines.Image ~= ""
	if lines.Visible then
		flick += dt
		if flick > 0.06 then
			flick = 0
			lines.Rotation = if lines.Rotation == 0 then 180 else 0
			local s = 1.12 + math.random() * 0.06
			lines.Size = UDim2.fromScale(s, s)
		end
		lines.ImageTransparency = 1 - linesA * CONFIG.LinesMaxAlpha * (0.85 + math.random() * 0.15)
	end
end)

-- ── чужие райдеры, 5 Гц ──────────────────────────────────────────────────────────────────────────────────────────
local others: { [Model]: boolean } = {}
task.spawn(function()
	while true do
		task.wait(1 / CONFIG.OthersHz)
		for _, plr in Players:GetPlayers() do
			if plr == player then
				continue
			end
			local c = plr.Character
			local st = plr:GetAttribute("RideState")
			if c and st == "Crashed" and lastState[plr] ~= "Crashed" then
				local root = c:FindFirstChild("HumanoidRootPart")
				if root then
					pcall(Fx.Crash, c, root.AssemblyLinearVelocity.Magnitude)
				end
			end
			lastState[plr] = st
			if c then
				local root = c:FindFirstChild("HumanoidRootPart")
				if root and st == "Riding" then
					others[c] = true
					if not pcall(Fx.RiderOther, c, root.AssemblyLinearVelocity.Magnitude) then
						others[c] = nil
					end
				elseif others[c] then
					others[c] = nil
					pcall(Fx.StopRider, c)
				end
			end
		end
		pcall(Fx.Sweep)
	end
end)

-- ── события своего заезда ────────────────────────────────────────────────────────────────────────────────────────
task.spawn(function()
	local client = script.Parent.Parent
	local rideMod = client:WaitForChild("Ride", 15)
	if not rideMod then
		return
	end
	local ok, Ride = pcall(require, rideMod)
	if not ok or type(Ride) ~= "table" then
		return
	end
	if Ride.Event then
		Ride.Event:Connect(function(kind, value)
			if kind == "Land" and player.Character then
				pcall(Fx.Land, player.Character, value)
			end
		end)
	end
	if Ride.Trick then
		Ride.Trick:Connect(function(info)
			if type(info) == "table" and info.kind == "Air" and player.Character then
				pcall(Fx.TrickFlash, player.Character)
			end
		end)
	end
end)

task.spawn(function()
	local rc = script.Parent.Parent:WaitForChild("RunClient", 15)
	local store = rc and rc:WaitForChild("Store", 15)
	if not store then
		return
	end
	local ok, Store = pcall(require, store)
	if ok and type(Store) == "table" and Store.LevelUp then
		Store.LevelUp:Connect(function()
			if player.Character then
				pcall(Fx.LevelUp, player.Character)
			end
		end)
	end
end)

print("[Vfx] ready (bike v2 templates)", #Vfx:GetChildren() .. " groups")
