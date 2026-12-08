--!strict
-- Режим качества VFX: High (ПК) / Low (телефон, слабое железо, просадка FPS) + мягкий лимит частиц в секунду.
-- Принудительно: Vfx.setQuality("Low"|"High"|nil) или атрибут ReplicatedStorage.VFX.Quality ("Low"/"High"/"Auto").

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)

local Quality = {}

local override: Config.Tier? = nil
local fpsEma = 60
local autoLow = false
local spent = 0 -- частиц за текущее окно
local windowStart = 0
local started = false

local function savedQualityLow(): boolean
    local ok, level = pcall(function()
        return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
    end)
    -- 0 = авто; 1..3 — игрок сам поставил низкую графику
    return ok and typeof(level) == "number" and level >= 1 and level <= 3
end

local function attributeOverride(): Config.Tier?
    local folder = ReplicatedStorage:FindFirstChild("VFX")
    local v = folder and folder:GetAttribute("Quality")
    if v == "Low" or v == "High" then
        return v :: Config.Tier
    end
    return nil
end

function Quality.start()
    if started then
        return
    end
    started = true
    local acc, frames = 0, 0
    RunService.Heartbeat:Connect(function(dt)
        acc += dt
        frames += 1
        if acc >= 0.5 then
            fpsEma = fpsEma * 0.7 + (frames / acc) * 0.3
            acc, frames = 0, 0
            -- гистерезис: вниз при < AutoLowFps, обратно только при > AutoLowFps + 12
            if fpsEma < Config.AutoLowFps then
                autoLow = true
            elseif fpsEma > Config.AutoLowFps + 12 then
                autoLow = false
            end
        end
    end)
end

function Quality.set(tier: Config.Tier?)
    override = tier
end

function Quality.tier(): Config.Tier
    local forced: Config.Tier? = if override then override else attributeOverride()
    if forced then
        return forced :: Config.Tier
    end
    local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    if phone or autoLow or savedQualityLow() then
        return "Low"
    end
    return "High"
end

function Quality.budget()
    return Config.Budget[Quality.tier()]
end

function Quality.fps(): number
    return fpsEma
end

-- Сколько частиц реально выпустить: множитель качества + мягкий лимит в секунду (важное — priority 1 —
-- режется слабее, мелочь — сильнее). Возвращает целое ≥ 0.
function Quality.count(n: number, priority: number?): number
    local b = Quality.budget()
    local now = os.clock()
    if now - windowStart >= 1 then
        windowStart = now
        spent = 0
    end
    local want = n * b.particleMult
    local load = spent / b.particlesPerSec
    if load > 0.6 then
        local p = priority or 0.5
        want *= math.clamp(1 - (load - 0.6) * (1.5 - p), 0.15, 1)
    end
    local out = math.floor(want + math.random()) -- дробная часть — вероятностью, мелкие эффекты не пропадают
    if n > 0 and out < 1 and (priority or 0) >= 1 then
        out = 1
    end
    spent += out
    return out
end

return Quality
