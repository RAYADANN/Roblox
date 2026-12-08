--!strict
-- Gates (coder-systems): ворота старта в лобби (тег LobbyStart, атрибут Zone; Locked — визуальный флаг builder).
-- Касание своим персонажем или ProximityPrompt (создаётся локально) → onGate(zone). Открыт ли участок, решает
-- RunClient по данным игрока (сервер всё равно проверит). Текст подсказки: "Ride" / "Unlock" — ui может
-- заменить своим, прочитав RunClient.GatePrompt.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Gates = {}

local TOUCH_DEBOUNCE = 1.5 -- с

local bound: { [Instance]: boolean } = {}
local lastFire = 0
local handler: ((zone: number) -> ())? = nil
local isUnlocked: ((zone: number) -> boolean)? = nil
local prompts: { [number]: { ProximityPrompt } } = {}

local function fire(zone: number)
	local now = os.clock()
	if now - lastFire < TOUCH_DEBOUNCE or not handler then
		return
	end
	lastFire = now
	handler(zone)
end

local function bind(inst: Instance)
	if bound[inst] or not inst:IsA("BasePart") then
		return
	end
	local zone = tonumber(inst:GetAttribute("Zone"))
	if not zone then
		warn("[Gates] LobbyStart without Zone attribute:", inst:GetFullName())
		return
	end
	bound[inst] = true
	inst.Touched:Connect(function(hit: BasePart)
		local char = Players.LocalPlayer.Character
		if char and hit:IsDescendantOf(char) then
			fire(zone :: number)
		end
	end)
	local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RunPrompt"
		prompt.ObjectText = "Zone " .. zone
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = inst
	end
	local p = prompt :: ProximityPrompt
	p.Triggered:Connect(function()
		fire(zone :: number)
	end)
	prompts[zone] = prompts[zone] or {}
	table.insert(prompts[zone], p)
	Gates.Refresh()
end

function Gates.Refresh()
	for zone, list in prompts do
		local open = if isUnlocked then isUnlocked(zone) else zone == 1
		for _, p in list do
			p.ActionText = if open then "Ride" else "Unlock"
		end
	end
end

function Gates.SetEnabled(on: boolean)
	for _, list in prompts do
		for _, p in list do
			p.Enabled = on
		end
	end
end

function Gates.Start(onGate: (zone: number) -> (), unlocked: (zone: number) -> boolean)
	handler, isUnlocked = onGate, unlocked
	CollectionService:GetInstanceAddedSignal("LobbyStart"):Connect(bind)
	for _, inst in CollectionService:GetTagged("LobbyStart") do
		bind(inst)
	end
end

return Gates
