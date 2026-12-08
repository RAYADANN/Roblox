--!strict
-- Меню машины в гараже (решение Даниила, 2б): игрок подходит к СВОЕЙ машине на месте гаража →
-- ProximityPrompt «Машина» (создаётся локально, видит только владелец) → state.nearVehicle = uid,
-- UI показывает кнопки «Улучшить» (ClientActions.upgradeVehicle) и «Продать» (ClientActions.sellVehicle).
-- Отошёл от машины / машины больше нет / начался заход → nearVehicle = nil.
-- Модели машин ставит сервер (GarageDisplay) в Workspace.GarageContent с атрибутами
-- Kind = "Vehicle", VehicleUid, OwnerUserId, SlotIndex.

local Players = game:GetService("Players")

local ClientStore = require(script.Parent.ClientStore)

local VehiclePrompts = {}

local FOLDER = "GarageContent"

local function clear(uid: string?)
    local s = ClientStore.get()
    if s.nearVehicle ~= nil and (uid == nil or s.nearVehicle == uid) then
        ClientStore.set({ nearVehicle = ClientStore.NONE })
    end
end

local function attach(model: Instance)
    if not model:IsA("Model") or model:GetAttribute("Kind") ~= "Vehicle" then
        return
    end
    local uid = model:GetAttribute("VehicleUid")
    if
        typeof(uid) ~= "string"
        or model:GetAttribute("OwnerUserId") ~= Players.LocalPlayer.UserId
        or typeof(model:GetAttribute("SlotIndex")) ~= "number" -- витрина без места — не меню
    then
        return
    end
    local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
    if not part or part:FindFirstChild("VehiclePrompt") then
        return
    end
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "VehiclePrompt"
    prompt.ActionText = "Vehicle"
    prompt.ObjectText = ""
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 9
    prompt.RequiresLineOfSight = false
    prompt:SetAttribute("VehicleUid", uid)
    prompt.Triggered:Connect(function()
        if ClientStore.get().phase == "Hub" then
            ClientStore.set({ nearVehicle = uid })
        end
    end)
    prompt.PromptHidden:Connect(function()
        clear(uid)
    end)
    model.Destroying:Connect(function()
        clear(uid)
    end)
    prompt.Parent = part
end

-- UI закрыл меню машины.
function VehiclePrompts.close()
    clear(nil)
end

function VehiclePrompts.start()
    local function watch(folder: Instance)
        for _, d in folder:GetDescendants() do
            attach(d)
        end
        folder.DescendantAdded:Connect(function(d)
            -- атрибуты сервер ставит до Parent, но PrimaryPart может прийти позже — проверяем на кадр позже
            task.defer(attach, d)
        end)
    end
    local f = workspace:FindFirstChild(FOLDER)
    if f then
        watch(f)
    end
    workspace.ChildAdded:Connect(function(c)
        if c.Name == FOLDER then
            watch(c)
        end
    end)
    -- Машины больше нет (продана/убрана в инвентарь) или игрок ушёл в заход — меню закрыть.
    ClientStore.subscribe(function(s)
        local uid = s.nearVehicle
        if uid == nil then
            return
        end
        local found = false
        for _, v in s.vehicles do
            if v.uid == uid then
                found = true
            end
        end
        if not found or s.phase ~= "Hub" then
            ClientStore.set({ nearVehicle = ClientStore.NONE })
        end
    end)
end

return VehiclePrompts
