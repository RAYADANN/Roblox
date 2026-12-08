--!strict
-- Стоит ли игрок рядом с объектом карты (горизонтальное расстояние от корня персонажа до центра
-- детали/модели ≤ radius + полугабарит). Опрос 4 раза в секунду, только пока active.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

local function center(inst: Instance): (Vector3?, number)
    if inst:IsA("BasePart") then
        return inst.Position, math.max(inst.Size.X, inst.Size.Z) / 2
    elseif inst:IsA("Model") then
        local cf, size = inst:GetBoundingBox()
        return cf.Position, math.max(size.X, size.Z) / 2
    end
    return nil, 0
end

local function useNear(getTargets: () -> { Instance }, radius: number, active: boolean): boolean
    local near, setNear = React.useState(false)
    React.useEffect(function(): (() -> ())?
        if not active then
            setNear(false)
            return nil
        end
        local alive = true
        task.spawn(function()
            local targets = getTargets()
            local refreshAt = os.clock() + 5
            while alive do
                if os.clock() > refreshAt or #targets == 0 then
                    targets = getTargets()
                    refreshAt = os.clock() + 5
                end
                local char = Players.LocalPlayer and Players.LocalPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local isNear = false
                if root and root:IsA("BasePart") then
                    for _, t in targets do
                        local pos, half = center(t)
                        if pos then
                            local d = (root.Position - pos) * Vector3.new(1, 0, 1)
                            if d.Magnitude <= radius + half then
                                isNear = true
                                break
                            end
                        end
                    end
                end
                setNear(isNear)
                task.wait(0.25)
            end
        end)
        return function()
            alive = false
        end
    end, { active })
    return near
end

return useNear
