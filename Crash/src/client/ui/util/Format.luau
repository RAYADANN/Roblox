--!strict
-- Форматирование чисел и времени. Чистые функции (без game API).

local Format = {}

-- 1234567 → "1 234 567" (ru) / "1,234,567" (en)
function Format.int(n: number, lang: string?): string
    local sep = if lang == "ru" then " " else ","
    local neg = n < 0
    local s = tostring(math.floor(math.abs(n) + 0.5))
    local out = ""
    local len = #s
    for i = 1, len do
        out ..= string.sub(s, i, i)
        local left = len - i
        if left > 0 and left % 3 == 0 then
            out ..= sep
        end
    end
    return if neg then "-" .. out else out
end

-- Таймер: 75 → "1:15", 3725 → "1:02:05", отрицательное → "0:00"
function Format.timer(seconds: number): string
    local s = math.max(0, math.ceil(seconds))
    local h = s // 3600
    local m = (s % 3600) // 60
    local sec = s % 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, sec)
    end
    return string.format("%d:%02d", m, sec)
end

-- Длинный таймер с днями: 3 д 04:12:10 (ru) / 3d 04:12:10 (en); меньше суток — как timer.
function Format.longTimer(seconds: number, lang: string?): string
    local s = math.max(0, math.ceil(seconds))
    local d = s // 86400
    if d <= 0 then
        return Format.timer(s)
    end
    local rest = s % 86400
    return string.format(
        "%d%s %02d:%02d:%02d",
        d,
        if lang == "ru" then " д" else "d",
        rest // 3600,
        (rest % 3600) // 60,
        rest % 60
    )
end

-- Проценты из таблицы шансов: 0.5 → "0,5%" (ru) / "0.5%" (en), 70 → "70%"
function Format.percent(p: number, lang: string?): string
    local s: string
    if p == math.floor(p) then
        s = tostring(p)
    else
        s = string.format("%.1f", p)
    end
    if lang == "ru" then
        s = string.gsub(s, "%.", ",")
    end
    return s .. "%"
end

return Format
