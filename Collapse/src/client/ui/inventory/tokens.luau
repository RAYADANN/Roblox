--!strict
-- Inventory tokens (StarterGui.Main.Inventory).

local Tokens = {
    --- Outer panel edge (ScaledSize). Was 0.01 — nearly invisible + clipped in CanvasGroup.
    strokePanel = 0.015,
    strokeCard = 0.05,
    strokeBtn = 0.05,
    strokeText = 0.1,
    font = Enum.Font.FredokaOne,
    windowBg = Color3.fromRGB(0, 0, 0),
    windowBgTransparency = 0.5,
    titleWhite = Color3.fromRGB(255, 255, 255),
    titleShadow = Color3.fromRGB(0, 0, 0),
}

return Tokens
