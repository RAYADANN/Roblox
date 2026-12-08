--!strict
-- FreeRewardKiosk (group-reward, 11.11): the lobby stand «FREE» next to the shop. Daniil: «подходит, ProximityPrompt,
-- открывается окно — можно получить за подписку на группу и лайк».
-- Source = any BasePart (or Model → PrimaryPart / first BasePart) tagged GroupConfig.KIOSK_TAG ("FreeRewardKiosk"),
-- placed by builder. The client adds its own ProximityPrompt «FREE BOARD» (E / gamepad X / tap, HoldDuration 0):
--   not claimed → opens the FreeReward window; claimed → ActionText «CLAIMED», the window does not open (toast).
-- Prompts only in the Lobby phase; state follows Store.DataChanged. FreeRewardKiosk.Start(playerGui) → stop()
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ui = script.Parent.Parent
local Bridge = require(ui.Bridge) :: any
local WindowStore = require(ui.WindowStore)
local Toast = require(ui.components.Toast) :: any
local GroupConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GroupConfig")) :: any

local FreeRewardKiosk = {}

local PROMPT = "FreeRewardPrompt"

local function host(inst: Instance): BasePart?
	if inst:IsA("BasePart") then
		return inst
	elseif inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function claimed(): boolean
	return Bridge.Group ~= nil and Bridge.Group.Claimed()
end

local function boardName(): string
	local b = Bridge.Cfg.Boards.ById[GroupConfig.BOARD]
	return if b then b.Name else "Board"
end

function FreeRewardKiosk.Start(_playerGui: Instance): () -> ()
	local prompts: { [Instance]: ProximityPrompt } = {}
	local conns: { RBXScriptConnection } = {}

	local function update(pr: ProximityPrompt)
		local has = claimed()
		pr.ActionText = if has then "CLAIMED" else "FREE BOARD"
		pr.ObjectText = boardName()
		pr.Enabled = Bridge.Run.Phase() == "Lobby"
	end

	local function setup(inst: Instance)
		if prompts[inst] then
			return
		end
		local part = host(inst)
		if not part then
			warn("[FreeRewardKiosk] " .. inst:GetFullName() .. " has no BasePart for the prompt")
			return
		end
		local pr = Instance.new("ProximityPrompt")
		pr.Name = PROMPT
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.GamepadKeyCode = Enum.KeyCode.ButtonX
		pr.HoldDuration = 0
		pr.MaxActivationDistance = GroupConfig.PROMPT_DIST
		pr.RequiresLineOfSight = false
		pr.ClickablePrompt = true
		pr.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		pr.Triggered:Connect(function()
			if claimed() then
				Toast.show("Already claimed - it's in your boards", "info")
			else
				WindowStore.from("Prompt").open("FreeReward")
			end
		end)
		pr.Parent = part
		prompts[inst] = pr
		update(pr)
	end

	local function teardown(inst: Instance)
		local pr = prompts[inst]
		prompts[inst] = nil
		if pr then
			pr:Destroy()
		end
	end

	local function updateAll()
		for _, pr in prompts do
			update(pr)
		end
	end

	for _, inst in CollectionService:GetTagged(GroupConfig.KIOSK_TAG) do
		setup(inst)
	end
	table.insert(conns, CollectionService:GetInstanceAddedSignal(GroupConfig.KIOSK_TAG):Connect(setup))
	table.insert(conns, CollectionService:GetInstanceRemovedSignal(GroupConfig.KIOSK_TAG):Connect(teardown))
	table.insert(conns, Bridge.Store.DataChanged:Connect(updateAll))
	table.insert(conns, Bridge.Run.PhaseChanged:Connect(updateAll))

	return function()
		for _, c in conns do
			c:Disconnect()
		end
		for inst in prompts do
			teardown(inst)
		end
	end
end

return FreeRewardKiosk
