--!strict
-- Локализация UI. Решение Даниила (contracts §16): вся игра только на английском —
-- язык не переключается и не берётся из настроек игрока. Колонка ru в Strings оставлена
-- неиспользуемой (на случай, если русский вернут), Locale её не читает.

local Format = require(script.Parent.Parent.util.Format)
local Strings = require(script.Parent.Strings)

export type Lang = "en"

local Locale = {}

local CURRENT: Lang = "en"

function Locale.get(): Lang
    return CURRENT
end

function Locale.t(key: string, args: { [string]: any }?): string
    local entry = Strings[key]
    if not entry then
        return key
    end
    local text = entry.en
    if args then
        text = string.gsub(text, "{(%w+)}", function(name: string): string
            local v = args[name]
            if v == nil then
                return "{" .. name .. "}"
            end
            return tostring(v)
        end)
    end
    return text
end

-- Название машины: английское (displayNameEn), запасное — displayName.
function Locale.vehicleName(v: { displayName: string, displayNameEn: string? }): string
    if v.displayNameEn and v.displayNameEn ~= "" then
        return v.displayNameEn
    end
    return v.displayName
end

-- Название зоны: §16 — ZoneName на карте уже английский; zoneNameEn, если сервер его прислал.
function Locale.zoneName(name: string, en: string?): string
    if en and en ~= "" then
        return en
    end
    return name
end

-- Текст уведомления сервера: ключ notice.* + число value.
function Locale.notice(key: string, value: number?): string
    return Locale.t(key, { value = if value then Format.int(value, CURRENT) else "" })
end

return Locale
