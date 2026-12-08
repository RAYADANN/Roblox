--!strict
-- ПРОТОТИП: иконки «что сломалось» — эмодзи-глифы (рендерятся шрифтом эмодзи Roblox, читаются
-- на телефоне). Финальные иконки — позже, вариантами на выбор Даниила.

local BreakIcons = {}

local BONES: { [string]: string } = {
    Skull = "💀",
    Ribs = "🦴",
    Spine = "🦴",
    Pelvis = "🦴",
    Arm = "💪",
    Leg = "🦵",
}

local CAR = "⚙️"

function BreakIcons.get(kind: string, name: string): string
    if kind == "car" then
        return CAR
    end
    return BONES[name] or "🦴"
end

return BreakIcons
