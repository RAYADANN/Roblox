--!strict
-- Модели для превью UI (contracts: ReplicatedStorage.VehiclePreviews.<VehicleId>,
-- ReplicatedStorage.CasePreviews.<CaseId>). Возвращает НОВУЮ копию — её можно класть в ViewportFrame
-- и уничтожать. nil — модели нет (или сервер ещё не выложил превью; ждём не дольше timeout).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Previews = {}

local function get(folderName: string, id: string, timeout: number?): Model?
    local folder = ReplicatedStorage:FindFirstChild(folderName)
        or ReplicatedStorage:WaitForChild(folderName, timeout or 5)
    if not folder then
        return nil
    end
    local m = folder:FindFirstChild(id)
    if m and m:IsA("Model") then
        return m:Clone()
    end
    return nil
end

-- Машина Lv1 без мутации. Может ждать (до timeout с) — звать не из рендера React, а из useEffect.
function Previews.vehicle(vehicleId: string, timeout: number?): Model?
    return get("VehiclePreviews", vehicleId, timeout)
end

-- Кейс по CaseId (JunkCrate…GoldenTrophy).
function Previews.case(caseId: string, timeout: number?): Model?
    return get("CasePreviews", caseId, timeout)
end

return Previews
