--!strict
-- Таблички гаражей (contracts §2: Garage_N.SignAnchor) с ником хозяина. (Табличка кассы убрана — кассы нет, contracts §13.)
-- Всё на клиенте: хозяин гаража — игрок с атрибутом GarageIndex == N (ставит кодер, contracts §7).
-- SurfaceGui/BillboardGui лежат в PlayerGui с Adornee на детали карты — карту не меняем.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Locale = require(script.Parent.Parent.i18n.Locale)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)
local Theme = require(script.Parent.Parent.theme.Theme)

local e = React.createElement

type GarageRef = { index: number, sign: BasePart? }

local function readGarages(): { GarageRef }
    local list: { GarageRef } = {}
    local map = Workspace:FindFirstChild("Map")
    local garages = map and map:FindFirstChild("Garages")
    if not garages then
        return list
    end
    for _, g in garages:GetChildren() do
        local idx = g:GetAttribute("GarageIndex")
        if type(idx) == "number" then
            local sign = g:FindFirstChild("SignAnchor")
            table.insert(list, {
                index = idx,
                sign = if sign and sign:IsA("BasePart") then sign else nil,
            })
        end
    end
    return list
end

local function readOwners(): { [number]: string }
    local owners: { [number]: string } = {}
    for _, p in Players:GetPlayers() do
        local idx = p:GetAttribute("GarageIndex")
        if type(idx) == "number" then
            owners[idx] = p.DisplayName
        end
    end
    return owners
end

local function useOwners(): { [number]: string }
    local owners, setOwners = React.useState(readOwners)
    React.useEffect(function()
        local conns: { RBXScriptConnection } = {}
        local perPlayer: { [Player]: RBXScriptConnection } = {}
        local function refresh()
            setOwners(readOwners())
        end
        local function watch(p: Player)
            perPlayer[p] = p:GetAttributeChangedSignal("GarageIndex"):Connect(refresh)
            refresh()
        end
        for _, p in Players:GetPlayers() do
            watch(p)
        end
        table.insert(conns, Players.PlayerAdded:Connect(watch))
        table.insert(
            conns,
            Players.PlayerRemoving:Connect(function(p)
                local c = perPlayer[p]
                if c then
                    c:Disconnect()
                    perPlayer[p] = nil
                end
                task.defer(refresh)
            end)
        )
        return function()
            for _, c in conns do
                c:Disconnect()
            end
            for _, c in perPlayer do
                c:Disconnect()
            end
        end
    end, {})
    return owners
end

local function label(text: string, size: number)
    return e("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Text = text,
        TextSize = size,
        TextScaled = true,
        FontFace = Theme.FontBold,
        TextColor3 = Theme.Color.text,
    }, {
        Stroke = e("UIStroke", { Thickness = Theme.TextStroke, Color = Theme.Color.textStroke }),
        Limit = e("UITextSizeConstraint", { MaxTextSize = size }),
        Pad = e("UIPadding", {
            PaddingLeft = UDim.new(0.04, 0),
            PaddingRight = UDim.new(0.04, 0),
        }),
    })
end

local function GarageSigns(props: { playerGui: Instance })
    local garages = React.useMemo(readGarages, {})
    local owners = useOwners()

    local kids: { [string]: any } = {}
    for _, g in garages do
        local owner = owners[g.index]
        if g.sign then
            kids["Sign" .. g.index] = e("SurfaceGui", {
                Adornee = g.sign,
                Face = Enum.NormalId.Front,
                SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
                PixelsPerStud = 40,
                LightInfluence = 0,
                ResetOnSpawn = false,
            }, {
                Bg = e("Frame", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Theme.Color.panel,
                    BackgroundTransparency = 0.1,
                }, {
                    Text = label(
                        if owner
                            then Locale.t("sign_garage", { name = owner })
                            else Locale.t("sign_free"),
                        96
                    ),
                }),
            })
        end
    end

    return ReactRoblox.createPortal(kids, props.playerGui)
end

return GarageSigns
