--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CameraShake = {}

local _connection: RBXScriptConnection? = nil
local _shakeUntil = 0
local _amplitude = 0
local _roughness = 24
local _fade = 0.3
local _seed = 0

local function humanoid(): Humanoid?
    local character = Players.LocalPlayer.Character
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

local function stop()
    if _connection then
        _connection:Disconnect()
        _connection = nil
    end
    local hum = humanoid()
    if hum then
        hum.CameraOffset = Vector3.zero
    end
end

local function ensureLoop()
    if _connection then
        return
    end
    _connection = RunService.RenderStepped:Connect(function()
        local now = os.clock()
        local remaining = _shakeUntil - now
        local hum = humanoid()
        if not hum or remaining <= -_fade then
            if hum then
                hum.CameraOffset = Vector3.zero
            end
            stop()
            return
        end

        local fadeMul = 1
        if remaining < 0 then
            fadeMul = math.clamp(1 + remaining / _fade, 0, 1)
        elseif remaining < _fade then
            fadeMul = remaining / _fade
        end

        local t = now * _roughness + _seed
        local amp = _amplitude * fadeMul
        hum.CameraOffset = Vector3.new(
            math.noise(t, 0.1, _seed) * amp * 2,
            math.noise(0.2, t, _seed) * amp * 2,
            math.noise(_seed, 0.3, t) * amp
        )
    end)
end

function CameraShake.play(payload: { [string]: any })
    local amplitude = tonumber(payload.amplitude) or 0.4
    local duration = tonumber(payload.duration) or 0.4
    local roughness = tonumber(payload.roughness) or 28
    local fade = tonumber(payload.fade) or 0.3

    -- Keep the stronger of current/new; extend window if still shaking.
    if os.clock() < _shakeUntil then
        _amplitude = math.max(_amplitude, amplitude)
        _shakeUntil = math.max(_shakeUntil, os.clock() + duration)
    else
        _amplitude = amplitude
        _shakeUntil = os.clock() + duration
        _seed = math.random() * 100
    end
    _roughness = roughness
    _fade = fade
    ensureLoop()
end

function CameraShake.pulse(amplitude: number, duration: number?, roughness: number?)
    CameraShake.play({
        amplitude = amplitude,
        duration = duration or 0.12,
        roughness = roughness or 34,
        fade = 0.08,
    })
end

return CameraShake
