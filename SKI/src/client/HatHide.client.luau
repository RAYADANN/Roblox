--!strict
-- HatHide (coder-systems v4 «hats»): опция «Hide Hats» (Setting_HideHats, по умолчанию ВЫКЛ). Наш шлем всегда надевается
-- ПОВЕРХ аватарных шапок/волос (Gear их не трогает). Если игрок включил опцию и на нём шлем (атрибут Gear_Head),
-- аватарные Hat/Hair-аксессуары скрываются ЛОКАЛЬНО (LocalTransparencyModifier = 1, ничего не удаляется и не реплицируется);
-- выключили опцию / сняли шлем — возвращаются. Сервер (Util/Gear + Shared/HeadFit) поднимает шлем над шляпой для всех;
-- когда шляпы скрыты, этот подъём локально убирается (C0 сварки шлема), чтобы шлем сидел на голове, а не парил.
local Players = game:GetService("Players")

local HIDE_TYPES = { Enum.AccessoryType.Hat, Enum.AccessoryType.Hair }
local player = Players.LocalPlayer
local conns: { RBXScriptConnection } = {}

local function setHidden(acc: Accessory, hidden: boolean)
	for _, d in acc:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
	local h = acc:FindFirstChild("Handle")
	if h and h:IsA("BasePart") then
		h.LocalTransparencyModifier = if hidden then 1 else 0
	end
end

-- локально опустить/вернуть наш головной предмет (атрибут HeadFitLift ставит сервер)
local function settle(acc: Accessory, hidden: boolean)
	local lift = acc:GetAttribute("HeadFitLift")
	local h = acc:FindFirstChild("Handle")
	local w = h and h:FindFirstChild("AccessoryWeld")
	if type(lift) ~= "number" or not (w and w:IsA("Weld")) then
		return
	end
	local base = w:GetAttribute("BaseC0")
	if typeof(base) ~= "CFrame" then
		base = w.C0
		w:SetAttribute("BaseC0", base)
	end
	w.C0 = if hidden then (base :: CFrame) * CFrame.new(0, lift, 0) else base :: CFrame
end

local function refresh(char: Model)
	local want = player:GetAttribute("Setting_HideHats") == true and (char:GetAttribute("Gear_Head") or "") ~= ""
	for _, d in char:GetChildren() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") == "Head" then
			settle(d, want)
		end
	end
	for _, d in char:GetChildren() do
		if d:IsA("Accessory") and d:GetAttribute("SnowGear") == nil and table.find(HIDE_TYPES, d.AccessoryType) then
			setHidden(d, want)
		end
	end
end

local function bind(char: Model)
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	local function go()
		task.defer(refresh, char) -- аксессуары аватара догружаются позже спавна
	end
	table.insert(conns, char:GetAttributeChangedSignal("Gear_Head"):Connect(go))
	table.insert(conns, char.ChildAdded:Connect(function(d)
		if d:IsA("Accessory") then
			go()
		end
	end))
	table.insert(conns, player:GetAttributeChangedSignal("Setting_HideHats"):Connect(go))
	go()
end

player.CharacterAdded:Connect(bind)
if player.Character then
	bind(player.Character)
end
